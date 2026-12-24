import * as THREE from 'three';
import { LIVERIES, MISSILES } from '../data/catalog';
import type { LiveryDef, MissileId, TargetKind } from '../types';
import type { ProceduralTextureSet } from './textures';

export interface MissileAssembly {
  root: THREE.Group;
  flameCone: THREE.Mesh;
  flameOuter: THREE.Mesh;
  flameLight: THREE.PointLight | null;
  nozzleZ: number;
}

function getLivery(id: string): LiveryDef {
  return LIVERIES.find((l) => l.id === id) ?? LIVERIES[0];
}

function createSweptFinGeometry(
  span: number,
  rootChord: number,
  tipChord: number,
  sweep: number,
  thickness: number,
): THREE.ExtrudeGeometry {
  const shape = new THREE.Shape();
  shape.moveTo(0, 0);
  shape.lineTo(rootChord, 0);
  shape.lineTo(rootChord - sweep, span);
  shape.lineTo(rootChord - sweep - tipChord, span);
  shape.closePath();
  const geo = new THREE.ExtrudeGeometry(shape, {
    depth: thickness,
    bevelEnabled: true,
    bevelThickness: thickness * 0.25,
    bevelSize: thickness * 0.22,
    bevelSegments: 2,
  });
  geo.translate(0, 0, -thickness / 2);
  // Orient so root sits along Z and span extends along +Y
  geo.rotateY(Math.PI / 2);
  return geo;
}

/**
 * Builds an original, composite 10+ part 3D missile pointing along -Z (nose at -length/2).
 */
export function buildMissileModel(
  id: MissileId,
  liveryId: string,
  textures: ProceduralTextureSet,
  withPointLight = false,
): MissileAssembly {
  const def = MISSILES[id];
  const livery = getLivery(liveryId);
  const root = new THREE.Group();
  root.name = `missile_${id}`;

  const primaryMat = new THREE.MeshStandardMaterial({
    color: new THREE.Color(livery.primary),
    metalness: livery.metalness,
    roughness: livery.roughness,
    bumpMap: textures.metalBump,
    bumpScale: 0.03,
  });

  const secondaryMat = new THREE.MeshStandardMaterial({
    color: new THREE.Color(livery.secondary),
    metalness: Math.min(0.9, livery.metalness + 0.15),
    roughness: Math.max(0.2, livery.roughness - 0.12),
    bumpMap: textures.metalBump,
    bumpScale: 0.02,
  });

  const accentMat = new THREE.MeshStandardMaterial({
    color: new THREE.Color(livery.accent),
    metalness: 0.35,
    roughness: 0.38,
  });

  const darkNozzleMat = new THREE.MeshStandardMaterial({
    color: 0x1a1e20,
    metalness: 0.92,
    roughness: 0.26,
  });

  const sensorGlassMat = new THREE.MeshPhysicalMaterial({
    color: 0x162428,
    metalness: 0.1,
    roughness: 0.08,
    clearcoat: 1.0,
    clearcoatRoughness: 0.06,
    emissive: 0x123238,
    emissiveIntensity: 0.4,
  });

  // 1. Lathe fuselage + ogive nose pointing along +Y then rotated to -Z
  const halfLen = def.length * 0.5;
  const r = def.radius;
  const lathePoints: THREE.Vector2[] = [
    new THREE.Vector2(r * 0.72, -halfLen),
    new THREE.Vector2(r * 0.92, -halfLen + def.length * 0.06),
    new THREE.Vector2(r, -halfLen + def.length * 0.14),
    new THREE.Vector2(r, halfLen - def.length * 0.24),
    new THREE.Vector2(r * 0.88, halfLen - def.length * 0.15),
    new THREE.Vector2(r * 0.62, halfLen - def.length * 0.07),
    new THREE.Vector2(r * 0.26, halfLen - def.length * 0.02),
    new THREE.Vector2(0.015, halfLen),
  ];
  const bodyGeo = new THREE.LatheGeometry(lathePoints, 24);
  bodyGeo.rotateX(-Math.PI / 2); // +Y becomes -Z
  const bodyMesh = new THREE.Mesh(bodyGeo, primaryMat);
  bodyMesh.castShadow = true;
  bodyMesh.receiveShadow = true;
  root.add(bodyMesh);

  // 2. Nose sensor dome
  const noseGeo = new THREE.SphereGeometry(r * 0.28, 16, 12);
  noseGeo.scale(1, 1, 1.4);
  const noseMesh = new THREE.Mesh(noseGeo, sensorGlassMat);
  noseMesh.position.z = -halfLen + 0.08;
  root.add(noseMesh);

  // 3. Nose collar & accent identification bands
  const collarGeo = new THREE.CylinderGeometry(r * 1.015, r * 1.015, def.length * 0.04, 24);
  collarGeo.rotateX(Math.PI / 2);
  const collar1 = new THREE.Mesh(collarGeo, accentMat);
  collar1.position.z = -halfLen + def.length * 0.22;
  root.add(collar1);

  const collar2 = new THREE.Mesh(
    new THREE.CylinderGeometry(r * 1.03, r * 1.03, def.length * 0.035, 24).rotateX(Math.PI / 2),
    secondaryMat,
  );
  collar2.position.z = halfLen * 0.02;
  root.add(collar2);

  const collar3 = new THREE.Mesh(
    new THREE.CylinderGeometry(r * 1.02, r * 1.02, def.length * 0.028, 24).rotateX(Math.PI / 2),
    accentMat,
  );
  collar3.position.z = halfLen * 0.52;
  root.add(collar3);

  // 4. Dorsal avionics spine
  const spineGeo = new THREE.BoxGeometry(r * 0.32, r * 0.22, def.length * 0.44);
  const spineMesh = new THREE.Mesh(spineGeo, secondaryMat);
  spineMesh.position.set(0, r * 0.96, 0.1);
  spineMesh.castShadow = true;
  root.add(spineMesh);

  // 5. Rear thruster bell
  const nozzleGeo = new THREE.CylinderGeometry(r * 0.72, r * 0.92, def.length * 0.09, 20, 1, false);
  nozzleGeo.rotateX(Math.PI / 2);
  const nozzle = new THREE.Mesh(nozzleGeo, darkNozzleMat);
  nozzle.position.z = halfLen + def.length * 0.02;
  root.add(nozzle);

  // 6. Inner glowing exhaust ring
  const glowRing = new THREE.Mesh(
    new THREE.CylinderGeometry(r * 0.54, r * 0.54, 0.08, 16).rotateX(Math.PI / 2),
    new THREE.MeshBasicMaterial({ color: new THREE.Color(def.exhaustColor) }),
  );
  glowRing.position.z = halfLen + def.length * 0.055;
  root.add(glowRing);

  // 7. Swept tail fins (3 or 4 depending on silhouette)
  const tailFinGeo = createSweptFinGeometry(
    def.finSpan - r * 0.6,
    def.length * 0.24,
    def.length * 0.09,
    def.length * 0.11,
    Math.max(0.05, r * 0.16),
  );
  for (let i = 0; i < def.finCount; i++) {
    const angle = (i / def.finCount) * Math.PI * 2 + (def.finCount === 4 ? Math.PI / 4 : Math.PI / 6);
    const fin = new THREE.Mesh(tailFinGeo, i % 2 === 0 ? secondaryMat : primaryMat);
    fin.position.set(Math.sin(angle) * r * 0.78, Math.cos(angle) * r * 0.78, halfLen - def.length * 0.04);
    fin.rotation.z = -angle;
    fin.castShadow = true;
    root.add(fin);
  }

  // 8. Optional forward canards (Vector, Storm, Phantom)
  if (def.hasCanards) {
    const canardGeo = createSweptFinGeometry(
      def.finSpan * 0.48,
      def.length * 0.12,
      def.length * 0.045,
      def.length * 0.06,
      0.04,
    );
    for (let i = 0; i < 4; i++) {
      const angle = (i / 4) * Math.PI * 2 + Math.PI / 4;
      const canard = new THREE.Mesh(canardGeo, accentMat);
      canard.position.set(
        Math.sin(angle) * r * 0.74,
        Math.cos(angle) * r * 0.74,
        -halfLen + def.length * 0.34,
      );
      canard.rotation.z = -angle;
      root.add(canard);
    }
  }

  // 9. Optional twin side boosters (Titan)
  if (def.hasSideBoosters) {
    const boostGeo = new THREE.CylinderGeometry(r * 0.36, r * 0.4, def.length * 0.48, 16);
    boostGeo.rotateX(Math.PI / 2);
    const boostConeGeo = new THREE.ConeGeometry(r * 0.36, r * 0.85, 16);
    boostConeGeo.rotateX(-Math.PI / 2);
    for (const side of [-1, 1]) {
      const booster = new THREE.Mesh(boostGeo, secondaryMat);
      booster.position.set(side * r * 1.32, -r * 0.1, halfLen * 0.32);
      booster.castShadow = true;
      root.add(booster);
      const cap = new THREE.Mesh(boostConeGeo, accentMat);
      cap.position.set(side * r * 1.32, -r * 0.1, halfLen * 0.32 - def.length * 0.24 - r * 0.42);
      root.add(cap);
    }
  }

  // Distinct arcade silhouettes: halo, split delta, and a pair of fluted pods.
  const enamel = new THREE.MeshStandardMaterial({ color: 0xe9e9de, metalness: 0.22, roughness: 0.36 });
  const signal = new THREE.MeshBasicMaterial({
    color: id === 'scout' ? 0x71e6ff : id === 'storm' ? 0xfe7841 : 0xffc15e,
  });
  const shell = (
    geometry: THREE.BufferGeometry,
    material: THREE.Material,
    x: number,
    y: number,
    z: number,
  ) => {
    const part = new THREE.Mesh(geometry, material);
    part.position.set(x, y, z);
    part.castShadow = true;
    root.add(part);
    return part;
  };
  for (const z of [-0.46, -0.38, 0.13, 0.61]) {
    shell(new THREE.TorusGeometry(r * 1.003, 0.014, 6, 36), secondaryMat, 0, 0, z * halfLen);
  }
  for (const side of [-1, 1]) {
    for (let i = 0; i < 5; i++) {
      const mark = shell(
        new THREE.BoxGeometry(0.035, r * 0.85, 0.066),
        i === 0 ? signal : enamel,
        side * r,
        0,
        halfLen * 0.2 + i * 0.11,
      );
      mark.rotation.x = -0.36;
    }
  }
  if (id === 'scout') {
    for (const z of [0.63, 0.76]) {
      shell(
        new THREE.TorusGeometry(def.finSpan * 0.97, 0.06, 8, 48),
        z === 0.63 ? signal : secondaryMat,
        0,
        0,
        z * halfLen,
      );
    }
    shell(new THREE.TorusGeometry(r * 1.03, 0.05, 8, 36), accentMat, 0, 0, -halfLen * 0.41);
  }
  if (id === 'vector') {
    const wing = new THREE.Shape();
    wing.moveTo(0, -1.23);
    wing.lineTo(1.95, 0.84);
    wing.lineTo(1.85, 1.16);
    wing.lineTo(0.72, 0.79);
    wing.lineTo(0, 1.04);
    wing.closePath();
    const foil = new THREE.ExtrudeGeometry(wing, {
      depth: 0.07,
      bevelSize: 0.02,
      bevelThickness: 0.018,
      bevelSegments: 2,
    });
    foil.rotateX(Math.PI / 2);
    for (const side of [-1, 1]) {
      const blade = shell(foil, secondaryMat, 0, 0, 0.18);
      blade.scale.x = side;
      blade.rotation.z = side * 0.09;
      shell(new THREE.BoxGeometry(0.12, 0.085, 0.52), accentMat, side * 1.75, 0.12, 1.05);
      shell(new THREE.BoxGeometry(0.126, 0.092, 0.16), signal, side * 1.75, 0.12, 1.26);
      const flash = shell(new THREE.BoxGeometry(0.12, 0.09, 1.87), enamel, side * 0.95, 0.06, 0.12);
      flash.rotation.y = side * 0.747;
      flash.rotation.x = -0.068;
    }
  }
  if (id === 'storm') {
    for (const side of [-1, 1]) {
      const x = side * 0.61;
      const pod = shell(new THREE.SphereGeometry(1, 20, 16), secondaryMat, x, 0, 0.23);
      pod.scale.set(0.34, 0.34, 1.59);
      shell(new THREE.TorusGeometry(0.343, 0.047, 8, 32), accentMat, x, 0, 0.18);
      shell(new THREE.TorusGeometry(0.23, 0.05, 8, 32), signal, x, 0, 1.48);
      shell(new THREE.BoxGeometry(0.071, 0.064, 1.48), enamel, x, 0.31, 0.18);
    }
  }

  // 10. Exhaust flame cones (hidden until ignition)
  const flameColor = new THREE.Color(def.exhaustColor);
  const flameInnerGeo = new THREE.ConeGeometry(r * 0.52, def.length * 0.39, 14);
  flameInnerGeo.rotateX(Math.PI / 2);
  flameInnerGeo.translate(0, 0, def.length * 0.195);
  const flameCone = new THREE.Mesh(
    flameInnerGeo,
    new THREE.MeshBasicMaterial({
      color: 0xffffff,
      transparent: true,
      opacity: 0.92,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
    }),
  );
  flameCone.position.z = halfLen + def.length * 0.05;
  flameCone.visible = false;
  root.add(flameCone);

  const flameOuterGeo = new THREE.ConeGeometry(r * 0.85, def.length * 0.72, 14);
  flameOuterGeo.rotateX(Math.PI / 2);
  flameOuterGeo.translate(0, 0, def.length * 0.36);
  const flameOuter = new THREE.Mesh(
    flameOuterGeo,
    new THREE.MeshBasicMaterial({
      color: flameColor,
      transparent: true,
      opacity: 0.58,
      blending: THREE.AdditiveBlending,
      depthWrite: false,
    }),
  );
  flameOuter.position.z = halfLen + def.length * 0.04;
  flameOuter.visible = false;
  root.add(flameOuter);

  let flameLight: THREE.PointLight | null = null;
  if (withPointLight) {
    flameLight = new THREE.PointLight(flameColor.getHex(), 0, 26, 2);
    flameLight.position.set(0, 0, halfLen + 1.4);
    root.add(flameLight);
  }

  return {
    root,
    flameCone,
    flameOuter,
    flameLight,
    nozzleZ: halfLen + def.length * 0.06,
  };
}

/**
 * Builds the elevated launch pad platform & angled truss gantry for the firing range.
 */
export function buildLaunchPad(textures: ProceduralTextureSet): THREE.Group {
  const g = new THREE.Group();
  const concreteMat = new THREE.MeshStandardMaterial({
    map: textures.concreteMap,
    bumpMap: textures.concreteBump,
    bumpScale: 0.08,
    roughness: 0.88,
    metalness: 0.05,
  });
  const steelMat = new THREE.MeshStandardMaterial({
    color: 0x3b4442,
    metalness: 0.72,
    roughness: 0.42,
    bumpMap: textures.metalBump,
    bumpScale: 0.03,
  });
  const hazardMat = new THREE.MeshStandardMaterial({
    map: textures.hazardMap,
    roughness: 0.58,
    metalness: 0.15,
  });

  // Main reinforced apron
  const base = new THREE.Mesh(new THREE.BoxGeometry(24, 1.2, 24), concreteMat);
  base.position.y = 0.6;
  base.receiveShadow = true;
  g.add(base);

  // Hazard perimeter curb
  const curbGeo = new THREE.BoxGeometry(24.6, 0.36, 1.2);
  const curbFront = new THREE.Mesh(curbGeo, hazardMat);
  curbFront.position.set(0, 1.25, -11.4);
  const curbBack = new THREE.Mesh(curbGeo, hazardMat);
  curbBack.position.set(0, 1.25, 11.4);
  g.add(curbFront, curbBack);

  // Blast deflector trench plate
  const deflector = new THREE.Mesh(new THREE.BoxGeometry(8, 0.6, 12), steelMat);
  deflector.position.set(0, 1.45, 0);
  deflector.receiveShadow = true;
  g.add(deflector);

  // Launch rail cradle legs
  for (const sx of [-2.8, 2.8]) {
    const post = new THREE.Mesh(new THREE.BoxGeometry(0.6, 4.6, 0.6), steelMat);
    post.position.set(sx, 3.5, 3.8);
    post.castShadow = true;
    g.add(post);
  }
  const crossBeam = new THREE.Mesh(new THREE.BoxGeometry(6.2, 0.5, 0.75), hazardMat);
  crossBeam.position.set(0, 4.6, 3.8);
  g.add(crossBeam);

  const stand = new THREE.Mesh(new THREE.BoxGeometry(0.8, 0.3, 4), steelMat);
  stand.rotation.x = 0.24;
  stand.position.set(0, 5.94, 2.85);
  g.add(stand);
  const post = new THREE.Mesh(new THREE.BoxGeometry(0.48, 1.15, 0.42), steelMat);
  post.position.set(0, 5.21, 3.8);
  g.add(post);
  // Twin umbilical mast towers (widened so chase camera has an unobstructed launch corridor)
  for (const sx of [-7.8, 7.8]) {
    const tower = new THREE.Mesh(new THREE.BoxGeometry(0.85, 11.5, 0.85), steelMat);
    tower.position.set(sx, 6.95, 4.5);
    tower.castShadow = true;
    g.add(tower);
    const beacon = new THREE.Mesh(
      new THREE.SphereGeometry(0.28, 12, 12),
      new THREE.MeshBasicMaterial({ color: 0xf59e0b }),
    );
    beacon.position.set(sx, 12.9, 4.5);
    g.add(beacon);
  }

  return g;
}

/**
 * Builds an atmospheric 3D Military Hangar bay for the Title Screen & Hangar viewer.
 */
export function buildHangarScene(textures: ProceduralTextureSet): {
  group: THREE.Group;
  turntable: THREE.Group;
} {
  const group = new THREE.Group();

  const floorMat = new THREE.MeshStandardMaterial({
    map: textures.hangarFloorMap,
    bumpMap: textures.hangarFloorBump,
    bumpScale: 0.04,
    roughness: 0.34,
    metalness: 0.28,
  });

  const wallMat = new THREE.MeshStandardMaterial({
    color: 0x262f31,
    roughness: 0.68,
    metalness: 0.35,
    bumpMap: textures.concreteBump,
    bumpScale: 0.05,
  });

  const ribMat = new THREE.MeshStandardMaterial({
    color: 0x3b4646,
    roughness: 0.42,
    metalness: 0.8,
  });

  const lightStripMat = new THREE.MeshBasicMaterial({ color: 0xd9e8e4 });
  const amberStripMat = new THREE.MeshBasicMaterial({ color: 0xe39e38 });

  // Main hangar floor
  const floor = new THREE.Mesh(new THREE.PlaneGeometry(52, 52), floorMat);
  floor.rotation.x = -Math.PI / 2;
  floor.receiveShadow = true;
  group.add(floor);

  // Turntable platform
  const turntable = new THREE.Group();
  const ttBase = new THREE.Mesh(
    new THREE.CylinderGeometry(5.6, 6.2, 0.38, 48),
    new THREE.MeshStandardMaterial({
      color: 0x2d3536,
      metalness: 0.62,
      roughness: 0.34,
    }),
  );
  ttBase.position.y = 0.19;
  ttBase.receiveShadow = true;
  turntable.add(ttBase);

  const ttRing = new THREE.Mesh(
    new THREE.RingGeometry(5.18, 5.42, 48),
    new THREE.MeshBasicMaterial({ color: 0xd99b3e, side: THREE.DoubleSide }),
  );
  ttRing.rotation.x = -Math.PI / 2;
  ttRing.position.y = 0.4;
  turntable.add(ttRing);

  // Inner technical ring marking
  const ttInnerRing = new THREE.Mesh(
    new THREE.RingGeometry(3.45, 3.55, 48),
    new THREE.MeshBasicMaterial({ color: 0x8ea09a, transparent: true, opacity: 0.4, side: THREE.DoubleSide }),
  );
  ttInnerRing.rotation.x = -Math.PI / 2;
  ttInnerRing.position.y = 0.405;
  turntable.add(ttInnerRing);

  // Sleek hydraulic pedestals centered beneath fuselage away from fins
  const cradleMat = new THREE.MeshStandardMaterial({
    color: 0x3a4342,
    metalness: 0.78,
    roughness: 0.36,
  });
  for (const cz of [-0.9, 0.7]) {
    const leg = new THREE.Mesh(new THREE.BoxGeometry(0.45, 1.95, 0.36), cradleMat);
    leg.position.set(0, 1.32, cz);
    leg.castShadow = true;
    turntable.add(leg);
    const foot = new THREE.Mesh(new THREE.BoxGeometry(1.1, 0.18, 0.75), cradleMat);
    foot.position.set(0, 0.46, cz);
    turntable.add(foot);
    const saddle = new THREE.Mesh(
      new THREE.CylinderGeometry(0.42, 0.42, 0.24, 16, 1, false, 0, Math.PI),
      new THREE.MeshStandardMaterial({ color: 0xd99b3e, roughness: 0.45, metalness: 0.35 }),
    );
    saddle.rotation.z = Math.PI;
    saddle.rotation.x = Math.PI / 2;
    saddle.position.set(0, 2.38, cz);
    turntable.add(saddle);
  }

  group.add(turntable);

  // Arched structural ribs & enclosed bay shell
  for (let i = -3; i <= 3; i++) {
    const z = i * 5.2;
    const archGeo = new THREE.TorusGeometry(13.5, 0.45, 8, 28, Math.PI);
    const arch = new THREE.Mesh(archGeo, ribMat);
    arch.position.set(0, 0, z);
    group.add(arch);

    // Overhead linear bay lights
    const strip = new THREE.Mesh(new THREE.BoxGeometry(3.2, 0.14, 0.22), lightStripMat);
    strip.position.set(0, 12.7, z);
    group.add(strip);

    for (const side of [-1, 1]) {
      const wallLight = new THREE.Mesh(new THREE.BoxGeometry(0.14, 0.24, 2.2), amberStripMat);
      wallLight.position.set(side * 12.8, 3.2, z);
      group.add(wallLight);
    }
  }

  // Side walls and vaulted ceiling
  const shellGeo = new THREE.CylinderGeometry(14.1, 14.1, 38, 28, 1, true, 0, Math.PI);
  shellGeo.rotateZ(Math.PI / 2);
  shellGeo.rotateY(Math.PI / 2);
  const shell = new THREE.Mesh(shellGeo, wallMat);
  shell.material.side = THREE.BackSide;
  group.add(shell);

  // Rear blast door wall
  const rearWall = new THREE.Mesh(new THREE.PlaneGeometry(30, 16), wallMat);
  rearWall.position.set(0, 8, -18.5);
  group.add(rearWall);

  // Front shutter wall with subtle recessed frame
  const frontWall = new THREE.Mesh(new THREE.PlaneGeometry(30, 16), wallMat);
  frontWall.rotation.y = Math.PI;
  frontWall.position.set(0, 8, 18.5);
  group.add(frontWall);

  const wallTrim = new THREE.BoxGeometry(27, 0.12, 0.25);
  for (const z of [-18.25, 18.25]) {
    for (let i = 1; i < 12; i++) {
      const rib = new THREE.Mesh(wallTrim, i === 5 ? lightStripMat : ribMat);
      rib.position.set(0, i * 0.92, z);
      group.add(rib);
    }
    for (const x of [-7, 7]) {
      const pillar = new THREE.Mesh(new THREE.BoxGeometry(0.8, 14, 0.55), ribMat);
      pillar.position.set(x, 7, z);
      group.add(pillar);
    }
  }
  const shade = new THREE.Mesh(
    new THREE.PlaneGeometry(5, 9),
    new THREE.MeshBasicMaterial({
      map: textures.contactShadowMap,
      opacity: 0.76,
      transparent: true,
      depthWrite: false,
    }),
  );
  shade.rotation.x = -Math.PI / 2;
  shade.position.y = 0.414;
  turntable.add(shade);
  // Industrial crate props along the perimeter for scale
  const crateMat = new THREE.MeshStandardMaterial({ color: 0x313a34, roughness: 0.78, metalness: 0.2 });
  for (const [cx, cz, cw, ch, cd] of [
    [-9.5, -10.5, 2.4, 1.5, 1.6],
    [-8.5, -12.6, 1.8, 1.2, 1.4],
    [9.4, -8.5, 2.6, 1.8, 1.8],
    [9.6, 6.2, 2.0, 1.4, 2.2],
  ]) {
    const crate = new THREE.Mesh(new THREE.BoxGeometry(cw, ch, cd), crateMat);
    crate.position.set(cx, ch / 2, cz);
    crate.castShadow = true;
    crate.receiveShadow = true;
    group.add(crate);
  }

  return { group, turntable };
}

/**
 * Builds composite 3D target props matching each target archetype.
 */
export function buildTargetMesh(
  kind: TargetKind,
  radius: number,
  textures: ProceduralTextureSet,
): THREE.Group {
  const g = new THREE.Group();
  const darkMetal = new THREE.MeshStandardMaterial({ color: 0x262c2d, metalness: 0.78, roughness: 0.36 });
  const amberEmissive = new THREE.MeshStandardMaterial({
    color: 0xf59e0b,
    emissive: 0xd97706,
    emissiveIntensity: 1.1,
    roughness: 0.3,
  });
  const cyanEmissive = new THREE.MeshStandardMaterial({
    color: 0x38bdf8,
    emissive: 0x0284c7,
    emissiveIntensity: 1.2,
    roughness: 0.22,
  });
  const redEmissive = new THREE.MeshStandardMaterial({
    color: 0xef4444,
    emissive: 0xb91c1c,
    emissiveIntensity: 1.25,
    roughness: 0.28,
  });

  if (kind === 'ring') {
    const torus = new THREE.Mesh(new THREE.TorusGeometry(radius, 0.72, 12, 32), darkMetal);
    g.add(torus);
    const glow = new THREE.Mesh(new THREE.TorusGeometry(radius - 0.55, 0.28, 10, 32), amberEmissive);
    g.add(glow);
    // 4 directional chevron fins on outer ring
    for (let i = 0; i < 4; i++) {
      const a = (i / 4) * Math.PI * 2;
      const fin = new THREE.Mesh(new THREE.BoxGeometry(1.1, 2.4, 1.3), amberEmissive);
      fin.position.set(Math.cos(a) * (radius + 0.9), Math.sin(a) * (radius + 0.9), 0);
      fin.rotation.z = a + Math.PI / 2;
      g.add(fin);
    }
    return g;
  }

  if (kind === 'drone' || kind === 'threat_drone') {
    const isThreat = kind === 'threat_drone';
    const coreMat = isThreat ? redEmissive : cyanEmissive;
    const hull = new THREE.Mesh(new THREE.CylinderGeometry(2.6, 3.1, 1.4, 8), darkMetal);
    hull.castShadow = true;
    g.add(hull);
    const core = new THREE.Mesh(new THREE.SphereGeometry(1.15, 16, 12), coreMat);
    core.position.y = 0.5;
    g.add(core);
    for (let i = 0; i < 4; i++) {
      const a = (i / 4) * Math.PI * 2 + Math.PI / 4;
      const arm = new THREE.Mesh(new THREE.BoxGeometry(0.45, 0.35, 3.6), darkMetal);
      arm.position.set(Math.sin(a) * 2.8, 0, Math.cos(a) * 2.8);
      arm.rotation.y = a;
      g.add(arm);
      const rotor = new THREE.Mesh(new THREE.TorusGeometry(1.15, 0.16, 8, 18), coreMat);
      rotor.rotation.x = Math.PI / 2;
      rotor.position.set(Math.sin(a) * 4.2, 0.15, Math.cos(a) * 4.2);
      g.add(rotor);
    }
    return g;
  }

  if (kind === 'energy_node') {
    const plinth = new THREE.Mesh(
      new THREE.CylinderGeometry(3.8, 4.6, 2.2, 8),
      new THREE.MeshStandardMaterial({ map: textures.concreteMap, roughness: 0.86 }),
    );
    plinth.position.y = 1.1;
    g.add(plinth);
    const spire = new THREE.Mesh(new THREE.CylinderGeometry(1.2, 2.0, 9.5, 8), darkMetal);
    spire.position.y = 6.5;
    spire.castShadow = true;
    g.add(spire);
    const core = new THREE.Mesh(new THREE.OctahedronGeometry(2.1, 0), cyanEmissive);
    core.position.y = 12.6;
    g.add(core);
    const ring = new THREE.Mesh(new THREE.TorusGeometry(3.4, 0.25, 8, 24), cyanEmissive);
    ring.rotation.x = Math.PI / 2;
    ring.position.y = 9.0;
    g.add(ring);
    return g;
  }

  if (kind === 'robot') {
    const chassis = new THREE.Mesh(new THREE.BoxGeometry(4.4, 2.0, 5.2), darkMetal);
    chassis.position.y = 1.8;
    chassis.castShadow = true;
    g.add(chassis);
    // Treads
    for (const sx of [-2.4, 2.4]) {
      const tread = new THREE.Mesh(
        new THREE.BoxGeometry(0.9, 1.4, 5.8),
        new THREE.MeshStandardMaterial({ color: 0x161919, roughness: 0.92 }),
      );
      tread.position.set(sx, 0.7, 0);
      g.add(tread);
    }
    const turret = new THREE.Mesh(
      new THREE.CylinderGeometry(1.3, 1.6, 1.5, 8),
      new THREE.MeshStandardMaterial({ color: 0x454e4c, metalness: 0.65, roughness: 0.42 }),
    );
    turret.position.y = 3.5;
    g.add(turret);
    const eye = new THREE.Mesh(new THREE.BoxGeometry(1.8, 0.45, 0.6), amberEmissive);
    eye.position.set(0, 3.6, 1.35);
    g.add(eye);
    // Visible floating tactical halo for fast aerial readability
    const beacon = new THREE.Mesh(new THREE.TorusGeometry(3.5, 0.22, 8, 24), amberEmissive);
    beacon.rotation.x = Math.PI / 2;
    beacon.position.y = 6.2;
    g.add(beacon);
    return g;
  }

  if (kind === 'destructible') {
    const block = new THREE.Mesh(
      new THREE.BoxGeometry(5.5, 7.5, 5.5),
      new THREE.MeshStandardMaterial({
        map: textures.concreteMap,
        bumpMap: textures.concreteBump,
        bumpScale: 0.1,
        roughness: 0.88,
      }),
    );
    block.position.y = 3.75;
    block.castShadow = true;
    g.add(block);
    const stripe = new THREE.Mesh(
      new THREE.BoxGeometry(5.7, 1.0, 5.7),
      new THREE.MeshStandardMaterial({ map: textures.hazardMap, roughness: 0.5 }),
    );
    stripe.position.y = 5.4;
    g.add(stripe);
    return g;
  }

  // Static armored polygon target
  const base = new THREE.Mesh(
    new THREE.CylinderGeometry(4.2, 5.0, 1.8, 12),
    new THREE.MeshStandardMaterial({ map: textures.concreteMap, roughness: 0.9 }),
  );
  base.position.y = 0.9;
  g.add(base);
  const body = new THREE.Mesh(new THREE.BoxGeometry(4.8, 5.2, 4.8), darkMetal);
  body.position.y = 4.2;
  body.castShadow = true;
  g.add(body);
  const stripe = new THREE.Mesh(
    new THREE.BoxGeometry(5.0, 0.9, 5.0),
    new THREE.MeshStandardMaterial({ map: textures.hazardMap, roughness: 0.5 }),
  );
  stripe.position.y = 2.6;
  g.add(stripe);
  const beacon = new THREE.Mesh(new THREE.OctahedronGeometry(1.5, 0), amberEmissive);
  beacon.position.y = 8.4;
  g.add(beacon);
  const ring = new THREE.Mesh(new THREE.TorusGeometry(4.2, 0.24, 8, 24), amberEmissive);
  ring.rotation.x = Math.PI / 2;
  ring.position.y = 8.4;
  g.add(ring);
  return g;
}
