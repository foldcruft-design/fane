import * as THREE from 'three';
import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js';
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js';
import { LAUNCH_ORIGIN, MAPS, MISSILES } from '../data/catalog';
import { BreakableRange } from './range';
import type {
  CameraMode,
  FlightInput,
  FlightState,
  GameScreen,
  GameSettings,
  RangeHud,
  MapId,
  ReplayFrame,
  SandboxConfig,
  SaveData,
  TimeOfDay,
  WeatherType,
} from '../types';
import { SoundEngine } from './audio';
import { buildMapEnvironment } from './maps';
import { buildHangarScene, buildLaunchPad, buildMissileModel, type MissileAssembly } from './models';
import { ParticlePool } from './particles';
import { clamp, createInitialFlightState, damp, getGroundHeight, stepArcadeFlight } from './rules';
import { persistSaveData } from './storage';
import { createProceduralTextures, type ProceduralTextureSet } from './textures';

// Shared maps and bump textures live until engine disposal.
function release(root: THREE.Object3D) {
  const materials = new Set<THREE.Material>();
  const geometry = new Set<THREE.BufferGeometry>();
  root.traverse((obj) => {
    if (obj instanceof THREE.Mesh) {
      geometry.add(obj.geometry);
      for (const m of Array.isArray(obj.material) ? obj.material : [obj.material]) materials.add(m);
      if (obj instanceof THREE.InstancedMesh) obj.dispose();
    }
  });
  materials.forEach((m) => m.dispose());
  geometry.forEach((g) => g.dispose());
  root.removeFromParent();
}

export interface EngineCallbacks {
  onHudUpdate: (hud: RangeHud) => void;
  onPauseRequest: () => void;
  onSaveChange: (save: SaveData) => void;
}

// Pre-allocated scratch math helpers (zero GC inside render loop)
const _vecA = new THREE.Vector3();
const _vecB = new THREE.Vector3();
const _vecC = new THREE.Vector3();
const _euler = new THREE.Euler(0, 0, 0, 'YXZ');
const _quat = new THREE.Quaternion();

function detectSoftwareGl(): boolean {
  try {
    const c = document.createElement('canvas');
    const gl = c.getContext('webgl2') || c.getContext('webgl');
    if (!gl) return true;
    const ext = gl.getExtension('WEBGL_debug_renderer_info');
    const param = ext ? ext.UNMASKED_RENDERER_WEBGL : gl.RENDERER;
    const gpu = String(gl.getParameter(param));
    gl.getExtension('WEBGL_lose_context')?.loseContext();
    return /SwiftShader|llvmpipe|softpipe|Software|Basic Render/i.test(gpu);
  } catch {
    return true;
  }
}

export class GameEngine {
  private readonly mount: HTMLElement;
  private readonly callbacks: EngineCallbacks;
  private readonly renderer: THREE.WebGLRenderer;
  private readonly isSoftwareGl: boolean;
  private readonly camera: THREE.PerspectiveCamera;
  private readonly textures: ProceduralTextureSet;
  private readonly sound = new SoundEngine();
  private readonly controls: OrbitControls;

  // Hangar Scene
  private readonly hangarScene = new THREE.Scene();
  private readonly hangarTurntable: THREE.Group;
  private hangarMissile: MissileAssembly | null = null;
  private hangarMissileKey = '';
  private titleOrbitAngle = 0.55;

  // Flight Scene
  private readonly flightScene = new THREE.Scene();
  private readonly sunLight: THREE.DirectionalLight;
  private readonly hemiLight: THREE.HemisphereLight;
  private readonly fillLight: THREE.DirectionalLight;
  private readonly skyDome: THREE.Mesh;
  private readonly skyUniforms: {
    uTop: { value: THREE.Color };
    uHorizon: { value: THREE.Color };
    uBottom: { value: THREE.Color };
  };
  private readonly particles: ParticlePool;
  private mapGroup: THREE.Group | null = null;
  private launchPadGroup: THREE.Group | null = null;
  private activeMissile: MissileAssembly | null = null;
  private range?: BreakableRange;
  private impactTime = 0;
  private impactSpot = new THREE.Vector3();
  private viewOffset = new THREE.Vector3();
  private focus = false;
  private previous = new THREE.Vector3();
  private gyroCenter: [number, number] | null = null;
  private currentMapId: MapId = 'desert_range';

  // State
  private screen: GameScreen = 'title';
  private sandboxConfig: SandboxConfig = {
    mapId: 'desert_range',
    timeOfDay: 'day',
    weather: 'clear',
  };
  private settings: GameSettings;
  private save: SaveData;
  private flight: FlightState;
  private cameraMode: CameraMode = 'pad';
  private cameraShake = 0;
  private hitstopTimer = 0;
  private elapsed = 0;
  private score = 0;
  private hits = 0;
  private smokeAccum = 0;
  private toastText: string | null = null;

  private replayFrames: ReplayFrame[] = [];
  private replayTime = 0;
  private replaySpeed = 0.4;
  private replayRecordAccum = 0;

  // Input state
  private keys = new Set<string>();
  private touchInput: FlightInput = { yaw: 0, pitch: 0, boost: false };
  private gyroInput = { yaw: 0, pitch: 0 };

  // Loop & perf tracking
  private frameId = 0;
  private disposed = false;
  private lastTime = 0;
  private hudAccum = 0;
  private fpsFrames = 0;
  private fpsTimer = 0;
  private fpsValue = 60;
  private envTarget: THREE.WebGLRenderTarget | null = null;

  constructor(
    mount: HTMLElement,
    initialSettings: GameSettings,
    initialSave: SaveData,
    callbacks: EngineCallbacks,
  ) {
    this.mount = mount;
    this.settings = initialSettings;
    this.save = initialSave;
    this.callbacks = callbacks;
    this.sound.setMuted(initialSettings.ui.muted);
    this.flight = createInitialFlightState(MISSILES[initialSave.selectedMissile]);

    this.isSoftwareGl = detectSoftwareGl();
    this.renderer = new THREE.WebGLRenderer({
      antialias: !this.isSoftwareGl,
      powerPreference: 'high-performance',
    });
    this.renderer.outputColorSpace = THREE.SRGBColorSpace;
    this.renderer.toneMapping = THREE.ACESFilmicToneMapping;
    this.renderer.toneMappingExposure = 0.94;
    this.renderer.shadowMap.enabled = !this.isSoftwareGl && initialSettings.graphics.shadows;
    this.renderer.shadowMap.type = THREE.PCFShadowMap;
    this.applyPixelRatio();

    const width = Math.max(1, mount.clientWidth || window.innerWidth);
    const height = Math.max(1, mount.clientHeight || window.innerHeight);
    this.renderer.setSize(width, height);
    this.renderer.domElement.style.display = 'block';
    this.renderer.domElement.style.width = '100%';
    this.renderer.domElement.style.height = '100%';
    mount.appendChild(this.renderer.domElement);

    this.camera = new THREE.PerspectiveCamera(
      58,
      width / height,
      0.4,
      initialSettings.graphics.drawDistance + 400,
    );

    // Studio environment map for metallic reflections on both scenes
    const pmrem = new THREE.PMREMGenerator(this.renderer);
    this.envTarget = pmrem.fromScene(new RoomEnvironment(), 0.04);
    this.hangarScene.environment = this.envTarget.texture;
    this.flightScene.environment = this.envTarget.texture;
    this.flightScene.environmentIntensity = 0.58;
    pmrem.dispose();

    const maxAniso = this.renderer.capabilities.getMaxAnisotropy();
    this.textures = createProceduralTextures(maxAniso);

    // Build Hangar scene
    this.hangarScene.background = new THREE.Color(0x141b1d);
    this.hangarScene.fog = new THREE.FogExp2(0x141b1d, 0.016);
    const hangar = buildHangarScene(this.textures);
    this.hangarScene.add(hangar.group);
    this.hangarTurntable = hangar.turntable;

    const hHemi = new THREE.HemisphereLight(0xe4eff2, 0x38423f, 1.35);
    this.hangarScene.add(hHemi);
    const hKey = new THREE.DirectionalLight(0xfff0d4, 2.3);
    hKey.position.set(8, 12, 9);
    hKey.castShadow = !this.isSoftwareGl;
    hKey.shadow.mapSize.set(1024, 1024);
    hKey.shadow.bias = -0.0005;
    this.hangarScene.add(hKey);
    const hRim = new THREE.DirectionalLight(0x74b7dc, 1.55);
    hRim.position.set(-9, 6, -10);
    this.hangarScene.add(hRim);

    // Gradient atmospheric sky dome for outdoor flight scenes
    this.skyUniforms = {
      uTop: { value: new THREE.Color('#3b6a94') },
      uHorizon: { value: new THREE.Color('#dfcca9') },
      uBottom: { value: new THREE.Color('#8c7456') },
    };
    const skyGeo = new THREE.SphereGeometry(800, 24, 16);
    const skyMat = new THREE.ShaderMaterial({
      side: THREE.BackSide,
      depthWrite: false,
      fog: false,
      uniforms: this.skyUniforms,
      vertexShader: `
        varying vec3 vWorldPos;
        void main() {
          vec4 wp = modelMatrix * vec4(position, 1.0);
          vWorldPos = wp.xyz;
          gl_Position = projectionMatrix * viewMatrix * wp;
        }
      `,
      fragmentShader: `
        uniform vec3 uTop;
        uniform vec3 uHorizon;
        uniform vec3 uBottom;
        varying vec3 vWorldPos;
        void main() {
          vec3 viewDir=normalize(vWorldPos-cameraPosition);
          float h = viewDir.y;
          vec3 col = h >= 0.0
            ? mix(uHorizon, uTop, pow(clamp(h, 0.0, 1.0), 0.52))
            : mix(uHorizon, uBottom, clamp(-h * 3.0, 0.0, 1.0));
          float sun=max(dot(viewDir,normalize(vec3(-.44,.285,-1.))),0.);
          col+=uHorizon*(0.6*pow(sun,18.)+1.8*pow(sun,350.)+5.*smoothstep(.99965,.99974,sun));
          gl_FragColor = vec4(col, 1.0);
          #include <colorspace_fragment>
        }
      `,
    });
    this.skyDome = new THREE.Mesh(skyGeo, skyMat);
    this.flightScene.add(this.skyDome);

    // Build Flight scene lighting
    this.hemiLight = new THREE.HemisphereLight(0xcfe4f2, 0x806a4a, 0.78);
    this.flightScene.add(this.hemiLight);
    this.sunLight = new THREE.DirectionalLight(0xfff0cc, 1.95);
    this.sunLight.position.set(120, 150, 90);
    this.sunLight.castShadow = !this.isSoftwareGl && initialSettings.graphics.shadows;
    this.sunLight.shadow.mapSize.set(1024, 1024);
    this.sunLight.shadow.camera.near = 20;
    this.sunLight.shadow.camera.far = 520;
    this.sunLight.shadow.camera.left = -200;
    this.sunLight.shadow.camera.right = 200;
    this.sunLight.shadow.camera.top = 200;
    this.sunLight.shadow.camera.bottom = -200;
    this.sunLight.shadow.bias = -0.0005;
    this.flightScene.add(this.sunLight);
    this.fillLight = new THREE.DirectionalLight(0x7fa4c2, 0.55);
    this.fillLight.position.set(-100, 60, -120);
    this.flightScene.add(this.fillLight);

    // Particle pool
    this.particles = new ParticlePool(this.isSoftwareGl ? 180 : 280);
    this.flightScene.add(this.particles.mesh);

    // OrbitControls shared by Hangar viewer & Free camera mode
    this.controls = new OrbitControls(this.camera, this.renderer.domElement);
    this.controls.enableDamping = !this.isSoftwareGl;
    this.controls.dampingFactor = 0.08;
    this.controls.enablePan = false;
    this.controls.minDistance = 4.2;
    this.controls.maxDistance = 15;
    this.controls.maxPolarAngle = Math.PI * 0.49;
    this.controls.enabled = false;

    this.refreshHangarMissile();
    this.setScreen('title');

    this.bindEvents();
    this.lastTime = performance.now();
    this.loop(this.lastTime);
  }

  private applyPixelRatio(): void {
    const scale = clamp(this.settings.graphics.renderScale, 0.6, 1.0);
    const pr = this.isSoftwareGl ? 1 : Math.min(window.devicePixelRatio || 1, 2) * scale;
    this.renderer.setPixelRatio(pr);
  }

  private bindEvents(): void {
    window.addEventListener('resize', this.handleResize);
    window.addEventListener('keydown', this.handleKeyDown);
    window.addEventListener('keyup', this.handleKeyUp);
    window.addEventListener('blur', this.handleBlur);
    window.addEventListener('deviceorientation', this.handleOrientation);
    this.renderer.domElement.addEventListener('webglcontextlost', this.handleContextLost);
  }

  private handleContextLost = (e: Event): void => {
    e.preventDefault();
  };

  private handleResize = (): void => {
    const w = Math.max(1, this.mount.clientWidth || window.innerWidth);
    const h = Math.max(1, this.mount.clientHeight || window.innerHeight);
    this.camera.aspect = w / h;
    this.camera.updateProjectionMatrix();
    this.renderer.setSize(w, h);
  };

  private handleBlur = (): void => {
    this.keys.clear();
    this.focus = false;
    this.gyroCenter = null;
    this.gyroInput = { yaw: 0, pitch: 0 };
    this.touchInput = { yaw: 0, pitch: 0, boost: false };
    this.sound.updateThrust(false, false);
  };

  private handleOrientation = (e: DeviceOrientationEvent): void => {
    if (
      !this.settings.controls.gyroEnabled ||
      this.screen !== 'sandbox' ||
      !this.flight.launched ||
      e.beta == null ||
      e.gamma == null
    )
      return;
    const angle = ((window.screen.orientation?.angle ?? 0) * Math.PI) / 180;
    const x = e.gamma * Math.cos(angle) + e.beta * Math.sin(angle);
    const y = e.beta * Math.cos(angle) - e.gamma * Math.sin(angle);
    this.gyroCenter ??= [x, y];
    this.gyroInput.yaw = clamp((x - this.gyroCenter[0]) / 32, -1, 1);
    this.gyroInput.pitch = clamp((this.gyroCenter[1] - y) / 32, -1, 1);
  };

  private handleKeyDown = (e: KeyboardEvent): void => {
    if (this.screen !== 'sandbox' || e.repeat || document.querySelector('[aria-modal=true]')) return;
    const code = e.code;
    if (code === 'Escape' || code === 'KeyP') {
      this.callbacks.onPauseRequest();
      return;
    }
    if (e.target instanceof HTMLButtonElement && (code === 'Enter' || code === 'Space')) return;
    if (code === 'KeyC' && this.flight.launched) this.cycleCamera();
    if (code === 'KeyR') this.returnToCabin();
    if (code === 'Space' && !this.flight.launched) {
      this.launchMissile();
      return;
    }
    if (code === 'KeyF') this.setFocus(true);
    this.keys.add(code);
  };

  private handleKeyUp = (e: KeyboardEvent): void => {
    this.keys.delete(e.code);
    if (e.code === 'KeyF') this.setFocus(false);
  };

  updateSettings(next: GameSettings): void {
    this.settings = next;
    this.sound.setMuted(next.ui.muted);
    this.applyPixelRatio();
    this.renderer.shadowMap.enabled = !this.isSoftwareGl && next.graphics.shadows;
    this.sunLight.castShadow = !this.isSoftwareGl && next.graphics.shadows;
    this.camera.far = next.graphics.drawDistance + 400;
    this.camera.updateProjectionMatrix();
    this.gyroCenter = null;
    this.gyroInput = { yaw: 0, pitch: 0 };
    this.applyAtmosphere(this.currentMapId, this.sandboxConfig.timeOfDay, this.sandboxConfig.weather);
  }

  updateSave(next: SaveData): void {
    this.save = next;
    this.refreshHangarMissile();
  }

  setTouchInput(yaw: number, pitch: number, boost: boolean): void {
    this.touchInput.yaw = clamp(yaw, -1, 1);
    this.touchInput.pitch = clamp(pitch, -1, 1);
    this.touchInput.boost = boost;
  }

  playUiClick(): void {
    this.sound.playClick();
  }

  setScreen(screen: GameScreen): void {
    this.screen = screen;
    this.handleBlur();
    this.controls.enabled = false;
    document.body.dataset.state =
      screen === 'playing'
        ? 'playing'
        : screen === 'paused'
          ? 'paused'
          : screen === 'result'
            ? 'gameover'
            : screen === 'hangar' || screen === 'sandbox'
              ? 'playing'
              : 'title';

    if (screen === 'hangar') {
      this.sound.updateThrust(false, false);
      this.refreshHangarMissile();
      this.controls.enabled = true;
      this.controls.enablePan = false;
      this.controls.minDistance = 4.2;
      this.controls.maxDistance = 14.5;
      this.controls.target.set(0, 2.1, 0);
      this.camera.fov = 45;
      this.camera.updateProjectionMatrix();
      this.camera.position.set(6.1, 4.4, 3.8);
      this.hangarTurntable.rotation.y = 0;
      this.controls.update();
    } else if (screen === 'title' || screen === 'missions' || screen === 'settings' || screen === 'stats') {
      this.sound.updateThrust(false, false);
      this.controls.enabled = false;
      this.refreshHangarMissile();
    } else if (screen === 'playing') {
      this.keys.clear();
      this.touchInput = { yaw: 0, pitch: 0, boost: false };
      this.controls.enabled = this.cameraMode === 'free';
    } else if (screen === 'paused') {
      this.sound.updateThrust(false, false);
      this.keys.clear();
    } else if (screen === 'sandbox') {
      this.controls.enabled = this.cameraMode === 'free';
    }
    this.pushRangeHud();
  }

  private refreshHangarMissile(): void {
    const id = this.save.selectedMissile;
    const livery = this.save.selectedLiveries[id] || MISSILES[id].defaultLivery;
    const key = `${id}:${livery}`;
    if (this.hangarMissileKey === key && this.hangarMissile) return;
    if (this.hangarMissile) {
      release(this.hangarMissile.root);
      this.hangarMissile = null;
    }
    this.hangarMissile = buildMissileModel(id, livery, this.textures, false);
    this.hangarMissile.root.position.set(0, 2.68, 0);
    this.hangarMissile.root.rotation.set(0.02, 0, 0);
    this.hangarTurntable.add(this.hangarMissile.root);
    this.hangarMissileKey = key;
  }

  private rebuildFlightWorld(mapId: MapId, timeOfDay: TimeOfDay, weather: WeatherType): void {
    if (this.mapGroup) {
      release(this.mapGroup);
      this.mapGroup = null;
    }
    if (this.launchPadGroup) {
      release(this.launchPadGroup);
      this.launchPadGroup = null;
    }
    this.currentMapId = mapId;
    this.mapGroup = buildMapEnvironment(mapId, this.textures);
    this.range = new BreakableRange(mapId);
    this.mapGroup.add(this.range.mesh);
    this.flightScene.add(this.mapGroup);

    const padY = getGroundHeight(mapId, LAUNCH_ORIGIN.x, LAUNCH_ORIGIN.z);
    this.launchPadGroup = buildLaunchPad(this.textures);
    this.launchPadGroup.position.set(LAUNCH_ORIGIN.x, padY, LAUNCH_ORIGIN.z);
    this.flightScene.add(this.launchPadGroup);

    this.applyAtmosphere(mapId, timeOfDay, weather);
  }

  private applyAtmosphere(mapId: MapId, timeOfDay: TimeOfDay, weather: WeatherType): void {
    const map = MAPS[mapId];
    let topCol = new THREE.Color(map.skyDayTop);
    let bg = new THREE.Color(map.skyDayHorizon);
    let botCol = new THREE.Color(map.groundColor).multiplyScalar(0.8);
    let sunColor = 0xfff0cc;
    let sunInt = 1.95;
    let hemiSky = 0xcfe4f2;
    let hemiGnd = 0x806a4a;
    let hemiInt = 0.78;
    let sunPos: [number, number, number] = [120, 150, 90];
    let fogScale = 0.92;

    if (timeOfDay === 'dawn') {
      topCol = new THREE.Color('#3b5575');
      bg = new THREE.Color('#d9a47c');
      sunColor = 0xffb37a;
      sunInt = 1.85;
      hemiSky = 0x9aaec4;
      hemiGnd = 0x5c4636;
      hemiInt = 0.68;
      sunPos = [190, 62, -40];
      fogScale = 1.05;
    } else if (timeOfDay === 'dusk') {
      topCol = new THREE.Color('#28344c');
      bg = new THREE.Color('#a67162');
      sunColor = 0xff9254;
      sunInt = 1.72;
      hemiSky = 0x5c6882;
      hemiGnd = 0x453530;
      hemiInt = 0.62;
      sunPos = [-180, 50, -90];
      fogScale = 1.15;
    } else if (timeOfDay === 'night') {
      topCol = new THREE.Color('#091019');
      bg = new THREE.Color('#182430');
      botCol = new THREE.Color('#0c1116');
      sunColor = 0x8cb3d9;
      sunInt = 0.95;
      hemiSky = 0x2a3b52;
      hemiGnd = 0x161b20;
      hemiInt = 0.52;
      sunPos = [-80, 140, 60];
      fogScale = 1.35;
    }

    if (weather === 'haze') {
      fogScale *= 1.45;
      sunInt *= 0.86;
    } else if (weather === 'storm') {
      topCol.lerp(new THREE.Color('#2a343d'), 0.65);
      bg.lerp(new THREE.Color('#4b5760'), 0.6);
      fogScale *= 1.85;
      sunInt *= 0.62;
      hemiInt *= 0.72;
    }

    this.flightScene.environmentIntensity = timeOfDay === 'night' ? 0.13 : 0.54;
    this.skyUniforms.uTop.value.copy(topCol);
    this.skyUniforms.uHorizon.value.copy(bg);
    this.skyUniforms.uBottom.value.copy(botCol);
    this.flightScene.background = bg;
    this.flightScene.fog = new THREE.FogExp2(bg.getHex(), map.fogDensity * fogScale);
    this.sunLight.color.setHex(sunColor);
    this.sunLight.intensity = sunInt;
    this.sunLight.position.set(sunPos[0], sunPos[1], sunPos[2]);
    this.hemiLight.color.setHex(hemiSky);
    this.hemiLight.groundColor.setHex(hemiGnd);
    this.hemiLight.intensity = hemiInt;
  }

  private spawnPlayerMissile(): void {
    if (this.activeMissile) {
      release(this.activeMissile.root);
      this.activeMissile = null;
    }
    const id = this.save.selectedMissile;
    const livery = this.save.selectedLiveries[id] || MISSILES[id].defaultLivery;
    this.activeMissile = buildMissileModel(id, livery, this.textures, !this.isSoftwareGl);
    this.flightScene.add(this.activeMissile.root);

    const padY = getGroundHeight(this.currentMapId, LAUNCH_ORIGIN.x, LAUNCH_ORIGIN.z);
    this.flight = createInitialFlightState(MISSILES[id], LAUNCH_ORIGIN.x, padY + 6.4, LAUNCH_ORIGIN.z + 2.8);
    this.syncMissileTransform();
  }

  inFlight(): boolean {
    return this.screen === 'sandbox' && this.flight.launched;
  }

  startSandbox(config?: Partial<SandboxConfig>): void {
    this.sandboxConfig = { ...this.sandboxConfig, ...config };
    this.particles.clear();
    this.rebuildFlightWorld(
      this.sandboxConfig.mapId,
      this.sandboxConfig.timeOfDay,
      this.sandboxConfig.weather,
    );
    this.score = this.hits = 0;
    this.returnToCabin();
  }

  updateSandboxEnvironment(partial: Partial<SandboxConfig>): void {
    if (partial.mapId && partial.mapId !== this.currentMapId) return this.startSandbox(partial);
    this.sandboxConfig = { ...this.sandboxConfig, ...partial };
    this.applyAtmosphere(this.currentMapId, this.sandboxConfig.timeOfDay, this.sandboxConfig.weather);
  }

  returnToCabin(): void {
    this.impactTime = this.cameraShake = this.hitstopTimer = this.elapsed = this.smokeAccum = 0;
    this.toastText = null;
    this.cameraMode = 'pad';
    this.replayFrames = [];
    this.replayTime = this.replayRecordAccum = 0;
    this.spawnPlayerMissile();
    this.setScreen('sandbox');
    this.updateFlightCamera(0);
  }

  setFocus(enabled: boolean): void {
    this.focus = enabled && this.flight.launched && this.flight.alive;
  }

  launchMissile(): void {
    if (this.screen !== 'sandbox' || this.flight.launched) return;
    this.handleBlur();
    const def = MISSILES[this.save.selectedMissile];
    this.flight.launched = true;
    this.flight.speed = def.baseSpeed * 0.65;
    this.flight.vx = 0;
    this.flight.pitch = 0.028;
    this.flight.vy = 1.5;
    this.flight.vz = -def.baseSpeed * 0.62;
    this.cameraMode = 'chase';
    this.cameraShake = 0.32;
    this.sound.playLaunch();
    this.particles.emitDustBurst(
      this.flight.x,
      getGroundHeight(this.currentMapId, this.flight.x, this.flight.z),
      this.flight.z,
      18,
    );
    if (this.save.totalLaunches >= 0) {
      this.save = { ...this.save, totalLaunches: this.save.totalLaunches + 1 };
      persistSaveData(this.save);
      this.callbacks.onSaveChange(this.save);
    }
    this.pushRangeHud();
  }

  cycleCamera(): void {
    if (!this.flight.alive || !this.flight.launched || this.cameraMode === 'replay') return;
    this.cameraMode = this.cameraMode === 'chase' ? 'nose' : 'chase';
    this.sound.playClick();
    this.pushRangeHud();
  }

  startReplay(): void {
    if (this.replayFrames.length < 4 || this.flight.alive) return;
    this.cameraMode = 'replay';
    this.replayTime = 0;
    this.particles.clear();
    if (this.activeMissile) this.activeMissile.root.visible = true;
    this.pushRangeHud();
  }

  setReplaySpeed(speed: number): void {
    this.replaySpeed = speed;
    this.pushRangeHud();
  }

  private gatherInput(): FlightInput {
    let yaw = this.touchInput.yaw + this.gyroInput.yaw;
    let pitch = this.touchInput.pitch + this.gyroInput.pitch;
    let boost = this.touchInput.boost;

    if (this.keys.has('KeyA') || this.keys.has('ArrowLeft')) yaw -= 1;
    if (this.keys.has('KeyD') || this.keys.has('ArrowRight')) yaw += 1;
    if (this.keys.has('KeyW') || this.keys.has('ArrowUp')) pitch += 1;
    if (this.keys.has('KeyS') || this.keys.has('ArrowDown')) pitch -= 1;
    if (this.keys.has('Space') || this.keys.has('ShiftLeft') || this.keys.has('ShiftRight')) boost = true;

    return {
      yaw: clamp(yaw, -1, 1),
      pitch: clamp(pitch, -1, 1),
      boost,
    };
  }

  private syncMissileTransform(): void {
    if (!this.activeMissile) return;
    this.activeMissile.root.position.set(this.flight.x, this.flight.y, this.flight.z);
    _euler.set(this.flight.pitch, this.flight.yaw, this.flight.roll, 'YXZ');
    this.activeMissile.root.quaternion.setFromEuler(_euler);

    const flameOn = this.flight.launched && this.flight.alive;
    this.activeMissile.flameCone.visible = flameOn;
    this.activeMissile.flameOuter.visible = flameOn;
    if (flameOn) {
      const flicker = 0.85 + Math.random() * 0.35;
      const boostMul = this.flight.boosting ? 1.55 : 0.95;
      this.activeMissile.flameCone.scale.set(1, 1, flicker * boostMul);
      this.activeMissile.flameOuter.scale.set(1, 1, flicker * boostMul * 1.05);
      if (this.activeMissile.flameLight) {
        this.activeMissile.flameLight.intensity = this.flight.boosting ? 9 : 4.5;
      }
    } else if (this.activeMissile.flameLight) {
      this.activeMissile.flameLight.intensity = 0;
    }
  }

  private updateFlightSimulation(dt: number): void {
    if (this.hitstopTimer > 0) {
      this.hitstopTimer = Math.max(0, this.hitstopTimer - dt);
      return;
    }

    const missileDef = MISSILES[this.save.selectedMissile];

    if (!this.flight.launched || !this.flight.alive) return;
    this.elapsed += dt;
    this.previous.set(this.flight.x, this.flight.y, this.flight.z);
    const inputScale = this.focus ? 0.65 : 1;
    const input = this.gatherInput();
    const res = stepArcadeFlight(
      this.flight,
      input,
      missileDef,
      dt,
      this.settings.controls.sensitivity * inputScale,
      this.settings.controls.invertY,
      (x, z) => Math.max(MAPS[this.currentMapId].waterLevel, getGroundHeight(this.currentMapId, x, z)),
      true,
    );
    this.flight = res.state;
    this.syncMissileTransform();
    this.sound.updateThrust(this.flight.alive, this.flight.boosting);

    // Emit pooled smoke trail behind nozzle
    this.smokeAccum += dt;
    const smokeRate = this.settings.graphics.particleQuality === 'low' ? 0.055 : 0.025;
    if (this.smokeAccum >= smokeRate && this.activeMissile) {
      this.smokeAccum = 0;
      _vecA.set(0, 0, this.activeMissile.nozzleZ).applyQuaternion(this.activeMissile.root.quaternion);
      this.particles.emit(
        this.flight.x + _vecA.x,
        this.flight.y + _vecA.y,
        this.flight.z + _vecA.z,
        (Math.random() - 0.5) * 1.4,
        0.5 + Math.random() * 1.2,
        (Math.random() - 0.5) * 1.4,
        this.flight.boosting ? missileDef.exhaustColor : missileDef.smokeTint,
        this.flight.boosting ? 1.15 : 1.12,
        this.flight.boosting ? 2.95 : 3.7,
        this.flight.boosting ? 0.42 : 0.85,
        0.4,
      );
    }

    // Record replay frames
    this.replayRecordAccum += dt;
    if (this.replayRecordAccum >= 0.04 && this.activeMissile) {
      this.replayRecordAccum = 0;
      this.replayFrames.push({
        t: this.elapsed,
        x: this.flight.x,
        y: this.flight.y,
        z: this.flight.z,
        qx: this.activeMissile.root.quaternion.x,
        qy: this.activeMissile.root.quaternion.y,
        qz: this.activeMissile.root.quaternion.z,
        qw: this.activeMissile.root.quaternion.w,
        boosting: this.flight.boosting,
        speed: this.flight.speed,
      });
      if (this.replayFrames.length > 900) this.replayFrames.shift();
    }

    const f = this.flight;
    const end = _vecC.set(f.x, f.y, f.z);
    const impact = this.range?.collide(this.previous, end);
    const beyond = Math.hypot(f.x, f.z + 100) > MAPS[this.currentMapId].playableRadius;
    if (!impact && !res.crashed && !beyond) return;

    this.impactSpot.copy(impact?.point ?? end);
    this.viewOffset.copy(this.camera.position).sub(this.impactSpot);
    this.viewOffset.y = 0;
    if (this.viewOffset.lengthSq() < 1) this.viewOffset.set(0, 0, 1);
    this.viewOffset.normalize().multiplyScalar(28);
    this.viewOffset.y = 13;
    this.impactTime = 3.1;
    f.alive = false;
    f.boosting = false;
    this.handleBlur();
    this.syncMissileTransform();
    if (this.activeMissile) this.activeMissile.root.visible = false;
    const ru = this.settings.ui.language === 'ru';
    const { x, y, z } = this.impactSpot;
    if (!beyond) {
      this.sound.playExplosion(1.1);
      this.particles.emitExplosion(x, y, z, this.settings.graphics.particleQuality === 'low' ? 22 : 52);
      this.particles.emitDustBurst(x, y, z, 18);
      if (this.settings.controls.vibration) navigator.vibrate?.(35);
    }
    if (impact) {
      this.hits++;
      this.score += impact.count;
      this.toastText = (ru ? 'Секции' : 'Panels') + '  +' + impact.count;
    } else {
      this.toastText = beyond
        ? ru
          ? 'Граница карты'
          : 'Map boundary'
        : ru
          ? 'Конец полёта'
          : 'Flight complete';
    }
    this.save = {
      ...this.save,
      totalHits: this.save.totalHits + (impact ? 1 : 0),
      totalPlayTime: this.save.totalPlayTime + this.elapsed,
    };
    persistSaveData(this.save);
    this.callbacks.onSaveChange(this.save);
    this.pushRangeHud();
  }

  private updateReplay(dt: number): void {
    if (this.replayFrames.length < 2) return;
    const totalT = this.replayFrames[this.replayFrames.length - 1].t;
    this.replayTime = (this.replayTime + dt * this.replaySpeed) % Math.max(0.1, totalT);
    let idx = 0;
    while (idx < this.replayFrames.length - 1 && this.replayFrames[idx + 1].t < this.replayTime) {
      idx++;
    }
    const f = this.replayFrames[idx];
    const next = this.replayFrames[idx + 1] ?? f;
    const alpha = clamp((this.replayTime - f.t) / Math.max(0.0001, next.t - f.t), 0, 1);
    if (this.activeMissile) {
      this.activeMissile.root.position.set(f.x, f.y, f.z).lerp(_vecB.set(next.x, next.y, next.z), alpha);
      this.activeMissile.root.quaternion.set(f.qx, f.qy, f.qz, f.qw);
      this.activeMissile.flameCone.visible = true;
      this.activeMissile.flameOuter.visible = true;
    }
    // Sweeping cinematic orbit around missile
    const orbitA = this.replayTime * 0.55;
    _vecA.set(f.x + Math.cos(orbitA) * 18, f.y + 6.5, f.z + Math.sin(orbitA) * 18);
    this.camera.position.lerp(_vecA, 1 - Math.exp(-5 * dt));
    this.camera.lookAt(f.x, f.y, f.z);
  }

  private updateFlightCamera(dt: number): void {
    if (this.cameraMode === 'replay') {
      this.updateReplay(dt);
      return;
    }
    if (this.cameraMode === 'free') {
      this.controls.update();
      return;
    }

    if (!this.flight.alive) {
      this.camera.position.lerp(_vecA.copy(this.impactSpot).add(this.viewOffset), 1 - Math.exp(-7 * dt));
      this.camera.lookAt(this.impactSpot);
      return;
    }
    if (!this.flight.launched) {
      const narrow = this.camera.aspect < 1;
      this.camera.position.set(narrow ? 6.2 : 5.35, this.flight.y + 1.6, narrow ? 46 : 41);
      this.camera.lookAt(0, this.flight.y - (narrow ? 1.95 : 1.04), 34.8);
      this.camera.fov = narrow ? 56 : 49;
      this.camera.updateProjectionMatrix();
      return;
    }

    _euler.set(this.flight.pitch, this.flight.yaw, 0, 'YXZ');
    _quat.setFromEuler(_euler);

    if (this.cameraMode === 'nose') {
      _vecA.set(0, 0.5, -4.5).applyQuaternion(_quat);
      this.camera.position.set(this.flight.x + _vecA.x, this.flight.y + _vecA.y, this.flight.z + _vecA.z);
      _vecB.set(0, 0.2, -35).applyQuaternion(_quat);
      this.camera.lookAt(this.flight.x + _vecB.x, this.flight.y + _vecB.y, this.flight.z + _vecB.z);
      this.camera.fov = damp(this.camera.fov, this.flight.boosting ? 76 : 64, 6, dt);
      this.camera.updateProjectionMatrix();
    } else {
      // Chase 3rd person cam with smooth exponential damping + ground clearance
      _vecA.set(0, 3.2, 11.5).applyQuaternion(_quat);
      const desiredX = this.flight.x + _vecA.x;
      let desiredY = this.flight.y + _vecA.y;
      const desiredZ = this.flight.z + _vecA.z;
      const minY = getGroundHeight(this.currentMapId, desiredX, desiredZ) + 2.8;
      if (desiredY < minY) desiredY = minY;
      _vecC.set(desiredX, desiredY, desiredZ);
      this.camera.position.lerp(_vecC, 1 - Math.exp(-8.5 * dt));

      _vecB.set(0, 0.9, -20).applyQuaternion(_quat);
      this.camera.lookAt(this.flight.x + _vecB.x, this.flight.y + _vecB.y, this.flight.z + _vecB.z);
      this.camera.fov = damp(this.camera.fov, this.flight.boosting ? 68 : 58, 5, dt);
      this.camera.updateProjectionMatrix();
    }

    if (this.cameraShake > 0.005) {
      const mag = this.cameraShake * this.cameraShake * 0.9;
      this.camera.position.x += (Math.random() - 0.5) * mag;
      this.camera.position.y += (Math.random() - 0.5) * mag;
      this.cameraShake = Math.max(0, this.cameraShake - dt * 2.4);
    }
  }

  private pushRangeHud(): void {
    const f = this.flight;
    this.callbacks.onHudUpdate({
      launched: f.launched,
      ended: !f.alive,
      focus: this.focus,
      impact: this.toastText,
      fps: this.fpsValue,
      score: this.score,
      hits: this.hits,
      elapsed: this.elapsed,
      speed: Math.round(f.speed),
      altitude: Math.max(0, Math.round(f.y - getGroundHeight(this.currentMapId, f.x, f.z))),
      boosting: f.boosting,
      cameraMode: this.cameraMode,
      replayAvailable: this.replayFrames.length >= 4,
    });
  }

  private afterDraw(cb: () => void): void {
    const gl = this.renderer.getContext() as WebGL2RenderingContext;
    if (!gl || !gl.fenceSync) {
      this.frameId = window.setTimeout(cb, 85);
      return;
    }
    const sync = gl.fenceSync(gl.SYNC_GPU_COMMANDS_COMPLETE, 0);
    gl.flush();
    const poll = () => {
      if (this.disposed) {
        if (sync) gl.deleteSync(sync);
        return;
      }
      const state = sync ? gl.getSyncParameter(sync, gl.SYNC_STATUS) : gl.SIGNALED;
      if (state === gl.UNSIGNALED) {
        this.frameId = window.setTimeout(poll, 5);
      } else {
        if (sync) gl.deleteSync(sync);
        this.frameId = window.setTimeout(cb, 8);
      }
    };
    this.frameId = window.setTimeout(poll, 5);
  }

  private loop = (now: number): void => {
    if (this.disposed) return;
    if (!this.isSoftwareGl && now - this.lastTime < 1000 / this.settings.graphics.fpsLimit - 1) {
      this.frameId = requestAnimationFrame(this.loop);
      return;
    }
    const rawDt = Math.max(0.001, (now - this.lastTime) / 1000);
    this.lastTime = now;
    const dt = Math.min(rawDt, 0.16);

    this.fpsFrames++;
    this.fpsTimer += rawDt;
    if (this.fpsTimer >= 0.5) {
      this.fpsValue = Math.round(this.fpsFrames / this.fpsTimer);
      this.fpsFrames = 0;
      this.fpsTimer = 0;
    }

    const isHangarView =
      this.screen === 'title' ||
      this.screen === 'hangar' ||
      this.screen === 'missions' ||
      this.screen === 'settings' ||
      this.screen === 'stats';

    if (isHangarView) {
      if (this.screen === 'hangar') {
        this.controls.update();
      } else {
        // Live slow orbit showcasing the rocket inside the hangar on Title / Menu screens
        this.titleOrbitAngle += dt * 0.14;
        const dist = 10.6;
        this.camera.position.set(
          Math.sin(this.titleOrbitAngle) * dist,
          3.9 + Math.sin(this.titleOrbitAngle * 0.6) * 0.45,
          Math.cos(this.titleOrbitAngle) * dist,
        );
        // Frame rocket slightly right of center so left-side title lockup sits over calm negative space
        this.camera.lookAt(-1.6, 2.5, 0);
      }
      this.hangarTurntable.rotation.y += dt * (this.screen === 'hangar' ? 0.12 : 0.06);
      this.renderer.render(this.hangarScene, this.camera);
    } else {
      if (this.screen === 'sandbox') {
        const simDt = dt * (this.focus ? 0.38 : 1);
        if (this.cameraMode !== 'replay') {
          const steps = Math.ceil(simDt / (1 / 60));
          for (let i = 0; i < steps; i++) {
            this.updateFlightSimulation(simDt / steps);
            this.particles.update(simDt / steps);
            this.range?.update(simDt / steps);
          }
          if (this.impactTime > 0 && (this.impactTime -= dt) <= 0) this.returnToCabin();
        }
        this.updateFlightCamera(simDt);
        this.skyDome.position.copy(this.camera.position);
      }
      this.renderer.render(this.flightScene, this.camera);

      this.hudAccum += dt;
      if (this.hudAccum >= 0.085) {
        this.hudAccum = 0;
        this.pushRangeHud();
      }
    }

    if (this.isSoftwareGl) {
      this.afterDraw(() => this.loop(performance.now()));
    } else {
      this.frameId = requestAnimationFrame(this.loop);
    }
  };

  dispose(): void {
    this.disposed = true;
    cancelAnimationFrame(this.frameId);
    window.clearTimeout(this.frameId);
    window.removeEventListener('resize', this.handleResize);
    window.removeEventListener('keydown', this.handleKeyDown);
    window.removeEventListener('keyup', this.handleKeyUp);
    window.removeEventListener('blur', this.handleBlur);
    window.removeEventListener('deviceorientation', this.handleOrientation);
    this.renderer.domElement.removeEventListener('webglcontextlost', this.handleContextLost);
    this.controls.dispose();
    this.particles.mesh.removeFromParent();
    this.particles.dispose();
    release(this.hangarScene);
    release(this.flightScene);
    this.textures.dispose();
    this.sound.dispose();
    this.envTarget?.dispose();
    this.renderer.dispose();
    if (this.renderer.domElement.parentElement === this.mount) {
      this.mount.removeChild(this.renderer.domElement);
    }
  }
}
