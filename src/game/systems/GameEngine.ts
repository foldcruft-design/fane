import * as THREE from 'three';
import { OrbitControls } from 'three/examples/jsm/controls/OrbitControls.js';
import { RoomEnvironment } from 'three/examples/jsm/environments/RoomEnvironment.js';
import { LAUNCH_ORIGIN, MAPS, MISSIONS, MISSILES } from '../data/catalog';
import { t } from '../i18n';
import type {
  CameraMode,
  FlightInput,
  FlightState,
  GameScreen,
  GameSettings,
  HudSnapshot,
  MapId,
  MissionDef,
  MissionTargetSpec,
  MissileId,
  ProjectedMarker,
  ReplayFrame,
  ResultSnapshot,
  SandboxConfig,
  SaveData,
  TargetKind,
  TimeOfDay,
  WeatherType,
} from '../types';
import { SoundEngine } from './audio';
import { buildMapEnvironment } from './maps';
import {
  buildHangarScene,
  buildLaunchPad,
  buildMissileModel,
  buildTargetMesh,
  type MissileAssembly,
} from './models';
import { ParticlePool } from './particles';
import {
  applyMissionCompletion,
  calculateHitScore,
  calculateMissionStars,
  calculateXpReward,
  checkSphereHit,
  clamp,
  createInitialFlightState,
  damp,
  getGroundHeight,
  stepArcadeFlight,
} from './rules';
import { persistSaveData } from './storage';
import { createProceduralTextures, type ProceduralTextureSet } from './textures';

interface ActiveTarget {
  spec: MissionTargetSpec;
  mesh: THREE.Group;
  x: number;
  y: number;
  z: number;
  baseX: number;
  baseY: number;
  baseZ: number;
  phase: number;
  hit: boolean;
  hitFlash: number;
  koTimer: number;
}

export interface EngineCallbacks {
  onHudUpdate: (hud: HudSnapshot) => void;
  onResult: (result: ResultSnapshot, nextSave: SaveData) => void;
  onPauseRequest: () => void;
  onSaveChange: (save: SaveData) => void;
}

// Pre-allocated scratch math helpers (zero GC inside render loop)
const _vecA = new THREE.Vector3();
const _vecB = new THREE.Vector3();
const _vecC = new THREE.Vector3();
const _euler = new THREE.Euler(0, 0, 0, 'YXZ');
const _quat = new THREE.Quaternion();
const _proj = new THREE.Vector3();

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
  private targets: ActiveTarget[] = [];
  private currentMapId: MapId = 'desert_range';

  // State
  private screen: GameScreen = 'title';
  private mode: 'mission' | 'sandbox' = 'mission';
  private activeMission: MissionDef | null = null;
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
  private timeRemaining = 70;
  private score = 0;
  private hits = 0;
  private requiredHits = 3;
  private combo = 0;
  private comboTimer = 0;
  private smokeAccum = 0;
  private toastText: string | null = null;
  private toastTimer = 0;
  private resultSent = false;
  private finishDelay = 0;
  private pendingResult: { victory: boolean; reason: ResultSnapshot['reason'] } | null = null;

  // Replay recorder
  private replayFrames: ReplayFrame[] = [];
  private replayTime = 0;
  private replaySpeed = 0.4;
  private replayRecordAccum = 0;
  private preReplayScreen: GameScreen = 'result';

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
  private sandboxCounter = 0;
  private envTarget: THREE.WebGLRenderTarget | null = null;

  constructor(
    mount: HTMLElement,
    initialSettings: GameSettings,
    initialSave: SaveData,
    callbacks: EngineCallbacks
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
    this.renderer.shadowMap.type = THREE.PCFSoftShadowMap;
    this.applyPixelRatio();

    const width = Math.max(1, mount.clientWidth || window.innerWidth);
    const height = Math.max(1, mount.clientHeight || window.innerHeight);
    this.renderer.setSize(width, height);
    this.renderer.domElement.style.display = 'block';
    this.renderer.domElement.style.width = '100%';
    this.renderer.domElement.style.height = '100%';
    mount.appendChild(this.renderer.domElement);

    this.camera = new THREE.PerspectiveCamera(58, width / height, 0.4, initialSettings.graphics.drawDistance + 400);

    // Studio environment map for metallic reflections on both scenes
    const pmrem = new THREE.PMREMGenerator(this.renderer);
    this.envTarget = pmrem.fromScene(new RoomEnvironment(), 0.04);
    this.hangarScene.environment = this.envTarget.texture;
    this.flightScene.environment = this.envTarget.texture;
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
    const skyGeo = new THREE.SphereGeometry(950, 24, 16);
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
          float h = normalize(vWorldPos).y;
          vec3 col = h >= 0.0
            ? mix(uHorizon, uTop, pow(clamp(h, 0.0, 1.0), 0.52))
            : mix(uHorizon, uBottom, clamp(-h * 3.0, 0.0, 1.0));
          gl_FragColor = vec4(col, 1.0);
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
    this.touchInput = { yaw: 0, pitch: 0, boost: false };
    this.sound.updateThrust(false, false);
  };

  private handleOrientation = (e: DeviceOrientationEvent): void => {
    if (!this.settings.controls.gyroEnabled || this.screen !== 'playing') {
      this.gyroInput.yaw = 0;
      this.gyroInput.pitch = 0;
      return;
    }
    const gamma = e.gamma ?? 0; // left/right tilt
    const beta = (e.beta ?? 45) - 45; // forward/back tilt relative to holding phone at 45°
    this.gyroInput.yaw = clamp(gamma / 28, -1, 1);
    this.gyroInput.pitch = clamp(-beta / 28, -1, 1);
  };

  private handleKeyDown = (e: KeyboardEvent): void => {
    const code = e.code;
    if (
      code === 'ArrowUp' ||
      code === 'ArrowDown' ||
      code === 'ArrowLeft' ||
      code === 'ArrowRight' ||
      code === 'Space'
    ) {
      e.preventDefault();
    }

    if (this.screen === 'playing') {
      if (code === 'Escape' || code === 'KeyP') {
        this.callbacks.onPauseRequest();
        return;
      }
      if (code === 'KeyC') {
        this.cycleCamera();
        return;
      }
      if (code === 'KeyR') {
        this.restartCurrent();
        return;
      }
      if (code === 'Space' && !this.flight.launched) {
        this.launchMissile();
        return;
      }
    } else if (this.screen === 'paused') {
      if (code === 'Escape' || code === 'KeyP') {
        this.setScreen('playing');
        return;
      }
    }

    this.keys.add(code);
  };

  private handleKeyUp = (e: KeyboardEvent): void => {
    this.keys.delete(e.code);
  };

  updateSettings(next: GameSettings): void {
    this.settings = next;
    this.sound.setMuted(next.ui.muted);
    this.applyPixelRatio();
    this.renderer.shadowMap.enabled = !this.isSoftwareGl && next.graphics.shadows;
    this.sunLight.castShadow = !this.isSoftwareGl && next.graphics.shadows;
    this.camera.far = next.graphics.drawDistance + 400;
    this.camera.updateProjectionMatrix();
    if (this.screen === 'playing' || this.screen === 'sandbox') {
      const tod = this.mode === 'sandbox' ? this.sandboxConfig.timeOfDay : (this.activeMission?.timeOfDay ?? 'day');
      const wx = this.mode === 'sandbox' ? this.sandboxConfig.weather : (this.activeMission?.weather ?? 'clear');
      this.applyAtmosphere(this.currentMapId, tod, wx);
    }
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
      this.controls.target.set(0, 2.5, 0);
      this.camera.position.set(6.4, 4.1, 7.6);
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
    this.pushHudSnapshot();
  }

  private refreshHangarMissile(): void {
    const id = this.save.selectedMissile;
    const livery = this.save.selectedLiveries[id] || MISSILES[id].defaultLivery;
    const key = `${id}:${livery}`;
    if (this.hangarMissileKey === key && this.hangarMissile) return;
    if (this.hangarMissile) {
      this.hangarTurntable.remove(this.hangarMissile.root);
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
      this.flightScene.remove(this.mapGroup);
      this.mapGroup = null;
    }
    if (this.launchPadGroup) {
      this.flightScene.remove(this.launchPadGroup);
      this.launchPadGroup = null;
    }
    this.currentMapId = mapId;
    this.mapGroup = buildMapEnvironment(mapId, this.textures);
    this.flightScene.add(this.mapGroup);

    const padY = getGroundHeight(mapId, LAUNCH_ORIGIN.x, LAUNCH_ORIGIN.z);
    this.launchPadGroup = buildLaunchPad(this.textures);
    this.launchPadGroup.position.set(LAUNCH_ORIGIN.x, padY, LAUNCH_ORIGIN.z);
    this.flightScene.add(this.launchPadGroup);

    this.applyAtmosphere(mapId, timeOfDay, weather);
    this.spawnPlayerMissile();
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
      this.flightScene.remove(this.activeMissile.root);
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

  private clearTargets(): void {
    for (const tObj of this.targets) {
      this.flightScene.remove(tObj.mesh);
    }
    this.targets = [];
  }

  private spawnTarget(spec: MissionTargetSpec): void {
    const mesh = buildTargetMesh(spec.kind, spec.radius, this.textures);
    const groundY = getGroundHeight(this.currentMapId, spec.x, spec.z);
    const y =
      spec.kind === 'ring' || spec.kind === 'drone' || spec.kind === 'threat_drone'
        ? Math.max(groundY + 12, spec.y)
        : groundY;
    mesh.position.set(spec.x, y, spec.z);
    if (spec.kind === 'ring' && spec.ringYaw) {
      mesh.rotation.y = spec.ringYaw;
    }
    this.flightScene.add(mesh);
    this.targets.push({
      spec,
      mesh,
      x: spec.x,
      y,
      z: spec.z,
      baseX: spec.x,
      baseY: y,
      baseZ: spec.z,
      phase: Math.random() * Math.PI * 2,
      hit: false,
      hitFlash: 0,
      koTimer: 0,
    });
  }

  startMission(missionId: string): void {
    const mission = MISSIONS.find((m) => m.id === missionId) ?? MISSIONS[0];
    this.mode = 'mission';
    this.activeMission = mission;
    this.clearTargets();
    this.particles.clear();
    this.rebuildFlightWorld(mission.mapId, mission.timeOfDay, mission.weather);
    for (const spec of mission.targets) {
      this.spawnTarget(spec);
    }
    this.elapsed = 0;
    this.timeRemaining = mission.timeLimit;
    this.score = 0;
    this.hits = 0;
    this.requiredHits = mission.requiredHits;
    this.combo = 0;
    this.comboTimer = 0;
    this.replayFrames = [];
    this.resultSent = false;
    this.pendingResult = null;
    this.finishDelay = 0;
    this.cameraMode = 'pad';
    this.camera.position.set(LAUNCH_ORIGIN.x + 15, this.flight.y + 8, LAUNCH_ORIGIN.z + 24);
    this.camera.lookAt(LAUNCH_ORIGIN.x, this.flight.y + 1, LAUNCH_ORIGIN.z - 25);
    this.setScreen('playing');
  }

  startSandbox(config?: Partial<SandboxConfig>): void {
    if (config) {
      this.sandboxConfig = { ...this.sandboxConfig, ...config };
    }
    this.mode = 'sandbox';
    this.activeMission = null;
    this.clearTargets();
    this.particles.clear();
    this.rebuildFlightWorld(
      this.sandboxConfig.mapId,
      this.sandboxConfig.timeOfDay,
      this.sandboxConfig.weather
    );
    // Seed a welcoming trio of sandbox props downrange
    this.spawnTarget({ id: 'sb_r1', kind: 'ring', x: 0, y: 26, z: -70, radius: 13, points: 100 });
    this.spawnTarget({ id: 'sb_t1', kind: 'static', x: -24, y: 0, z: -145, radius: 9.5, points: 250 });
    this.spawnTarget({ id: 'sb_d1', kind: 'drone', x: 30, y: 38, z: -175, radius: 9.5, points: 300, patrolRadius: 24, patrolSpeed: 0.7 });

    this.elapsed = 0;
    this.timeRemaining = 999;
    this.score = 0;
    this.hits = 0;
    this.requiredHits = 0;
    this.combo = 0;
    this.replayFrames = [];
    this.resultSent = false;
    this.pendingResult = null;
    this.cameraMode = 'pad';
    this.camera.position.set(LAUNCH_ORIGIN.x + 15, this.flight.y + 8, LAUNCH_ORIGIN.z + 24);
    this.camera.lookAt(LAUNCH_ORIGIN.x, this.flight.y + 1, LAUNCH_ORIGIN.z - 25);
    this.setScreen('sandbox');
  }

  updateSandboxEnvironment(partial: Partial<SandboxConfig>): void {
    const mapChanged = partial.mapId && partial.mapId !== this.sandboxConfig.mapId;
    this.sandboxConfig = { ...this.sandboxConfig, ...partial };
    if (mapChanged) {
      this.startSandbox(this.sandboxConfig);
    } else {
      this.applyAtmosphere(this.currentMapId, this.sandboxConfig.timeOfDay, this.sandboxConfig.weather);
    }
  }

  deploySandboxObject(kind: TargetKind): void {
    this.sandboxCounter++;
    const angle = (Math.random() - 0.5) * 0.9;
    const dist = 75 + Math.random() * 190;
    const x = Math.sin(angle) * dist;
    const z = LAUNCH_ORIGIN.z - Math.cos(angle) * dist;
    const y = kind === 'ring' || kind === 'drone' ? 28 + Math.random() * 34 : 0;
    this.spawnTarget({
      id: `sb_u_${this.sandboxCounter}`,
      kind,
      x,
      y,
      z,
      radius: kind === 'ring' ? 13 : 9.5,
      points: 200,
      patrolRadius: kind === 'robot' || kind === 'drone' ? 24 : undefined,
      patrolSpeed: kind === 'robot' || kind === 'drone' ? 0.65 : undefined,
    });
    this.sound.playClick();
    this.pushHudSnapshot();
  }

  clearSandboxObjects(): void {
    this.clearTargets();
    this.pushHudSnapshot();
  }

  launchMissile(): void {
    if (this.flight.launched) return;
    const def = MISSILES[this.save.selectedMissile];
    this.flight.launched = true;
    this.flight.speed = def.baseSpeed * 0.65;
    this.flight.vx = 0;
    this.flight.vy = def.baseSpeed * 0.16;
    this.flight.vz = -def.baseSpeed * 0.62;
    this.cameraMode = 'chase';
    this.cameraShake = 0.65;
    this.sound.playLaunch();
    this.particles.emitDustBurst(this.flight.x, getGroundHeight(this.currentMapId, this.flight.x, this.flight.z), this.flight.z, 18);
    if (this.save.totalLaunches >= 0) {
      this.save = { ...this.save, totalLaunches: this.save.totalLaunches + 1 };
      persistSaveData(this.save);
      this.callbacks.onSaveChange(this.save);
    }
    this.pushHudSnapshot();
  }

  restartCurrent(): void {
    if (this.mode === 'sandbox') {
      this.startSandbox();
    } else if (this.activeMission) {
      this.startMission(this.activeMission.id);
    } else {
      this.startMission(MISSIONS[0].id);
    }
  }

  cycleCamera(): void {
    const order: CameraMode[] = ['pad', 'chase', 'nose', 'free'];
    const idx = order.indexOf(this.cameraMode);
    this.cameraMode = order[(idx + 1) % order.length];
    this.controls.enabled = this.cameraMode === 'free';
    if (this.cameraMode === 'free') {
      this.controls.target.set(this.flight.x, this.flight.y, this.flight.z);
      this.controls.minDistance = 8;
      this.controls.maxDistance = 120;
      this.controls.update();
    }
    this.sound.playClick();
    this.pushHudSnapshot();
  }

  setCameraMode(mode: CameraMode): void {
    this.cameraMode = mode;
    this.controls.enabled = mode === 'free';
    if (mode === 'free') {
      this.controls.target.set(this.flight.x, this.flight.y, this.flight.z);
      this.controls.minDistance = 8;
      this.controls.maxDistance = 120;
      this.controls.update();
    }
    this.pushHudSnapshot();
  }

  startReplay(): void {
    if (this.replayFrames.length < 4) return;
    this.preReplayScreen = this.screen;
    this.cameraMode = 'replay';
    this.replayTime = 0;
    this.sound.updateThrust(false, false);
    this.screen = 'playing';
    this.pushHudSnapshot();
  }

  exitReplay(): void {
    this.cameraMode = 'chase';
    this.setScreen(this.preReplayScreen);
  }

  setReplaySpeed(speed: number): void {
    this.replaySpeed = speed;
    this.pushHudSnapshot();
  }

  private showToast(msg: string): void {
    this.toastText = msg;
    this.toastTimer = 2.0;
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

    if (this.toastTimer > 0) {
      this.toastTimer -= dt;
      if (this.toastTimer <= 0) this.toastText = null;
    }
    if (this.comboTimer > 0) {
      this.comboTimer -= dt;
      if (this.comboTimer <= 0) this.combo = 0;
    }

    // Move dynamic targets (patrolling robots, orbiting drones, incoming threat drones)
    let breach = false;
    for (const tgt of this.targets) {
      if (tgt.hit) {
        if (tgt.koTimer > 0) {
          tgt.koTimer -= dt;
          const s = Math.max(0.01, tgt.koTimer / 0.35);
          tgt.mesh.scale.setScalar(s);
          tgt.mesh.rotation.y += dt * 7;
          if (tgt.koTimer <= 0) tgt.mesh.visible = false;
        }
        continue;
      }
      tgt.phase += dt * (tgt.spec.patrolSpeed ?? 1.0);
      if (tgt.spec.kind === 'robot' && tgt.spec.patrolRadius) {
        tgt.x = tgt.baseX + Math.sin(tgt.phase) * tgt.spec.patrolRadius;
        tgt.z = tgt.baseZ + Math.cos(tgt.phase * 0.6) * (tgt.spec.patrolRadius * 0.5);
        tgt.y = getGroundHeight(this.currentMapId, tgt.x, tgt.z);
        tgt.mesh.position.set(tgt.x, tgt.y, tgt.z);
        tgt.mesh.rotation.y = Math.atan2(Math.cos(tgt.phase), -Math.sin(tgt.phase * 0.6) * 0.3);
      } else if (tgt.spec.kind === 'drone' && tgt.spec.patrolRadius) {
        tgt.x = tgt.baseX + Math.cos(tgt.phase) * tgt.spec.patrolRadius;
        tgt.z = tgt.baseZ + Math.sin(tgt.phase) * tgt.spec.patrolRadius * 0.65;
        tgt.y = tgt.baseY + Math.sin(tgt.phase * 2.1) * 4.5;
        tgt.mesh.position.set(tgt.x, tgt.y, tgt.z);
        tgt.mesh.rotation.y += dt * 1.4;
      } else if (tgt.spec.kind === 'energy_node') {
        tgt.mesh.children[2]?.rotation && (tgt.mesh.children[2].rotation.y += dt * 1.8);
      } else if (tgt.spec.kind === 'ring') {
        tgt.mesh.rotation.z += dt * 0.4;
      } else if (tgt.spec.kind === 'threat_drone' && this.flight.launched) {
        // Slowly approach launch pad
        const dx = LAUNCH_ORIGIN.x - tgt.x;
        const dz = LAUNCH_ORIGIN.z - tgt.z;
        const dist = Math.hypot(dx, dz) || 1;
        const spd = tgt.spec.patrolSpeed ?? 7.5;
        tgt.x += (dx / dist) * spd * dt;
        tgt.z += (dz / dist) * spd * dt;
        tgt.y = tgt.baseY + Math.sin(tgt.phase * 2.5) * 3.0;
        tgt.mesh.position.set(tgt.x, tgt.y, tgt.z);
        tgt.mesh.rotation.y += dt * 2.4;
        if (dist < 16) {
          breach = true;
        }
      }
    }

    if (breach && this.mode === 'mission' && !this.pendingResult) {
      this.pendingResult = { victory: false, reason: 'base_breached' };
      this.finishDelay = 0.45;
      this.showToast(t(this.settings.ui.language, 'baseAlert'));
    }

    // If pending end state, count down brief dramatic beat
    if (this.pendingResult) {
      this.finishDelay -= dt;
      this.sound.updateThrust(false, false);
      if (this.finishDelay <= 0 && !this.resultSent) {
        this.finalizeMission(this.pendingResult.victory, this.pendingResult.reason);
      }
      return;
    }

    if (!this.flight.launched) {
      this.sound.updateThrust(false, false);
      return;
    }

    this.elapsed += dt;
    if (this.mode === 'mission') {
      this.timeRemaining = Math.max(0, this.timeRemaining - dt);
      if (this.timeRemaining <= 0) {
        this.pendingResult = { victory: false, reason: 'timeout' };
        this.finishDelay = 0.35;
        return;
      }
    }

    const input = this.gatherInput();
    const res = stepArcadeFlight(
      this.flight,
      input,
      missileDef,
      dt,
      this.settings.controls.sensitivity,
      this.settings.controls.invertY,
      (x, z) => getGroundHeight(this.currentMapId, x, z),
      this.mode === 'sandbox'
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
        this.flight.boosting ? 0.95 : 0.72,
        this.flight.boosting ? 2.6 : 3.2,
        this.flight.boosting ? 0.42 : 0.85,
        0.4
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

    // Check target collisions
    for (const tgt of this.targets) {
      if (tgt.hit) continue;
      const isRing = tgt.spec.kind === 'ring';
      const checkRadius = isRing ? tgt.spec.radius * 0.95 : tgt.spec.radius + missileDef.blastRadius * 0.55;
      const centerOffsetY =
        tgt.spec.kind === 'static' || tgt.spec.kind === 'destructible' || tgt.spec.kind === 'energy_node'
          ? 5.0
          : tgt.spec.kind === 'robot'
            ? 2.8
            : 0;
      if (
        checkSphereHit(
          this.flight.x,
          this.flight.y,
          this.flight.z,
          1.4,
          tgt.x,
          tgt.y + centerOffsetY,
          tgt.z,
          checkRadius
        )
      ) {
        tgt.hit = true;
        tgt.koTimer = 0.35;
        this.combo++;
        this.comboTimer = 6.0;
        const pts = calculateHitScore(tgt.spec.points, this.combo - 1, this.flight.boosting);
        this.score += pts;

        if (isRing) {
          this.sound.playRingPass();
          this.showToast(`${t(this.settings.ui.language, 'ringPass')} +${pts}`);
          this.save = { ...this.save, totalRings: this.save.totalRings + 1 };
        } else {
          this.sound.playExplosion(1.1);
          this.particles.emitExplosion(tgt.x, tgt.y + centerOffsetY, tgt.z, 26, missileDef.exhaustColor);
          this.cameraShake = 0.85;
          this.hitstopTimer = 0.045;
          this.showToast(`${t(this.settings.ui.language, 'hitTarget')} +${pts}`);
          this.save = { ...this.save, totalHits: this.save.totalHits + 1 };
          if (this.settings.controls.vibration && navigator.vibrate) {
            navigator.vibrate(45);
          }
        }

        if (!tgt.spec.isBonus) {
          this.hits++;
        }

        if (this.mode === 'mission' && this.requiredHits > 0 && this.hits >= this.requiredHits) {
          this.pendingResult = { victory: true, reason: 'complete' };
          this.finishDelay = 0.55;
        }
      }
    }

    // Check ground crash
    if (res.crashed) {
      this.sound.playExplosion(1.3);
      this.particles.emitExplosion(this.flight.x, this.flight.y, this.flight.z, 34, '#ff6d24');
      this.cameraShake = 1.0;
      this.hitstopTimer = 0.055;
      if (this.mode === 'sandbox') {
        // Respawn automatically in sandbox
        this.spawnPlayerMissile();
        this.cameraMode = 'pad';
      } else {
        this.pendingResult = { victory: false, reason: 'crashed' };
        this.finishDelay = 0.65;
      }
    }
  }

  private finalizeMission(victory: boolean, reason: ResultSnapshot['reason']): void {
    this.resultSent = true;
    const m = this.activeMission!;
    const stars = calculateMissionStars(this.score, this.elapsed, m.parTime, victory);
    const xpEarned = calculateXpReward(m.xpReward, stars, victory);
    const { nextSave, newlyUnlocked } = applyMissionCompletion(
      this.save,
      m.id,
      this.score,
      this.elapsed,
      stars,
      xpEarned,
      victory
    );
    this.save = nextSave;
    persistSaveData(nextSave);
    this.callbacks.onSaveChange(nextSave);
    if (victory) this.sound.playVictory();
    this.screen = 'result';
    document.body.dataset.state = 'gameover';
    this.callbacks.onResult(
      {
        victory,
        reason,
        missionId: m.id,
        missionName: this.settings.ui.language === 'ru' ? m.nameRu : m.nameEn,
        score: this.score,
        bestScore: nextSave.missions[m.id]?.bestScore ?? this.score,
        elapsed: Number(this.elapsed.toFixed(1)),
        hits: this.hits,
        requiredHits: this.requiredHits,
        stars,
        xpEarned,
        newlyUnlocked,
        replayAvailable: this.replayFrames.length >= 6,
      },
      nextSave
    );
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
    if (this.activeMissile) {
      this.activeMissile.root.position.set(f.x, f.y, f.z);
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

    if (this.cameraMode === 'pad' || !this.flight.launched) {
      const targetPos = _vecA.set(
        LAUNCH_ORIGIN.x + 15.5,
        getGroundHeight(this.currentMapId, LAUNCH_ORIGIN.x, LAUNCH_ORIGIN.z) + 12.5,
        LAUNCH_ORIGIN.z + 25.5
      );
      this.camera.position.lerp(targetPos, 1 - Math.exp(-4.2 * dt));
      this.camera.lookAt(LAUNCH_ORIGIN.x, this.flight.y + 1.5, LAUNCH_ORIGIN.z - 22);
      this.camera.fov = damp(this.camera.fov, 54, 5, dt);
      this.camera.updateProjectionMatrix();
      return;
    }

    _euler.set(this.flight.pitch, this.flight.yaw, 0, 'YXZ');
    _quat.setFromEuler(_euler);

    if (this.cameraMode === 'nose') {
      _vecA.set(0, 0.75, -3.2).applyQuaternion(_quat);
      this.camera.position.set(this.flight.x + _vecA.x, this.flight.y + _vecA.y, this.flight.z + _vecA.z);
      _vecB.set(0, 0.2, -35).applyQuaternion(_quat);
      this.camera.lookAt(this.flight.x + _vecB.x, this.flight.y + _vecB.y, this.flight.z + _vecB.z);
      this.camera.fov = damp(this.camera.fov, this.flight.boosting ? 76 : 64, 6, dt);
      this.camera.updateProjectionMatrix();
    } else {
      // Chase 3rd person cam with smooth exponential damping + ground clearance
      _vecA.set(0, 4.4, 15.5).applyQuaternion(_quat);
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

  private computeProjectedMarkers(): ProjectedMarker[] {
    const out: ProjectedMarker[] = [];
    for (const tgt of this.targets) {
      if (tgt.hit) continue;
      const offsetY =
        tgt.spec.kind === 'static' || tgt.spec.kind === 'energy_node' ? 8.2 : tgt.spec.kind === 'robot' ? 5.5 : 0;
      _proj.set(tgt.x, tgt.y + offsetY, tgt.z);
      const dist = _proj.distanceTo(this.camera.position);
      _proj.project(this.camera);
      const onScreen = _proj.z >= -1 && _proj.z <= 1 && Math.abs(_proj.x) <= 0.96 && Math.abs(_proj.y) <= 0.94;
      out.push({
        id: tgt.spec.id,
        x: clamp((_proj.x + 1) * 0.5, 0.04, 0.96),
        y: clamp((1 - _proj.y) * 0.5, 0.06, 0.92),
        dist: Math.round(dist),
        kind: tgt.spec.kind,
        onScreen,
      });
    }
    return out;
  }

  private pushHudSnapshot(): void {
    const lang = this.settings.ui.language;
    const m = this.activeMission;
    const groundY = getGroundHeight(this.currentMapId, this.flight.x, this.flight.z);
    const totalReplayT =
      this.replayFrames.length > 1 ? this.replayFrames[this.replayFrames.length - 1].t : 1;

    this.callbacks.onHudUpdate({
      screen: this.screen,
      mode: this.mode,
      launched: this.flight.launched,
      missionId: m?.id ?? null,
      missionName: m ? (lang === 'ru' ? m.nameRu : m.nameEn) : lang === 'ru' ? 'Песочница' : 'Sandbox',
      missionObjective: m ? (lang === 'ru' ? m.objectiveRu : m.objectiveEn) : lang === 'ru' ? 'Свободный полигон' : 'Free Range',
      missileId: this.save.selectedMissile,
      cameraMode: this.cameraMode,
      speed: Math.round(this.flight.speed * 3.6),
      altitude: Math.max(0, Math.round(this.flight.y - groundY)),
      energy: Math.round(this.flight.energy),
      maxEnergy: MISSILES[this.save.selectedMissile].maxEnergy,
      timeRemaining: Math.ceil(this.timeRemaining),
      elapsed: this.elapsed,
      score: this.score,
      hits: this.hits,
      requiredHits: this.requiredHits,
      combo: this.combo,
      boosting: this.flight.boosting,
      fps: Math.round(this.fpsValue),
      replayAvailable: this.replayFrames.length >= 6,
      replayProgress: clamp(this.replayTime / Math.max(0.1, totalReplayT), 0, 1),
      replaySpeed: this.replaySpeed,
      sandboxObjectCount: this.targets.filter((x) => !x.hit).length,
      markers:
        this.screen === 'playing' || this.screen === 'sandbox'
          ? this.computeProjectedMarkers()
          : [],
      activeToast: this.toastText,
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
        this.frameId = window.setTimeout(cb, 80);
      }
    };
    this.frameId = window.setTimeout(poll, 5);
  }

  private loop = (now: number): void => {
    if (this.disposed) return;
    const rawDt = Math.max(0.001, (now - this.lastTime) / 1000);
    this.lastTime = now;
    const dt = Math.min(rawDt, 0.05);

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
          Math.cos(this.titleOrbitAngle) * dist
        );
        // Frame rocket slightly right of center so left-side title lockup sits over calm negative space
        this.camera.lookAt(-1.6, 2.5, 0);
      }
      this.hangarTurntable.rotation.y += dt * (this.screen === 'hangar' ? 0.12 : 0.06);
      this.renderer.render(this.hangarScene, this.camera);
    } else {
      if (this.screen === 'playing' || this.screen === 'sandbox') {
        if (this.cameraMode !== 'replay') {
          this.updateFlightSimulation(dt);
        }
        this.particles.update(dt);
      }
      this.updateFlightCamera(dt);
      this.renderer.render(this.flightScene, this.camera);

      this.hudAccum += dt;
      if (this.hudAccum >= 0.085) {
        this.hudAccum = 0;
        this.pushHudSnapshot();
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
    this.particles.dispose();
    this.textures.dispose();
    this.sound.dispose();
    this.envTarget?.dispose();
    this.renderer.dispose();
    if (this.renderer.domElement.parentElement === this.mount) {
      this.mount.removeChild(this.renderer.domElement);
    }
  }
}
