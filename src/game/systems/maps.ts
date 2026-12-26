import * as THREE from 'three';
import { MAPS } from '../data/catalog';
import type { MapId } from '../types';
import { getGroundHeight } from './rules';
import type { ProceduralTextureSet } from './textures';

function seeded(seed: number): () => number {
  let s = seed % 2147483647;
  if (s <= 0) s += 2147483646;
  return () => {
    s = (s * 16807) % 2147483647;
    return (s - 1) / 2147483646;
  };
}

/**
 * Generates an expansive 3D outdoor environment with sculpted terrain extending well beyond
 * the playable zone, natural perimeter formations, and InstancedMesh props/buildings.
 */
export function buildMapEnvironment(mapId: MapId, textures: ProceduralTextureSet): THREE.Group {
  const def = MAPS[mapId];
  const group = new THREE.Group();
  group.name = `map_${mapId}`;

  // 1. Sculpted terrain mesh extending beyond fog fade-off
  const size = 1280;
  const segs = 160;
  const geo = new THREE.PlaneGeometry(size, size, segs, segs);
  geo.rotateX(-Math.PI / 2);
  const pos = geo.attributes.position as THREE.BufferAttribute;
  for (let i = 0; i < pos.count; i++) {
    const x = pos.getX(i);
    const z = pos.getZ(i) - 120; // center corridor downrange
    const y = getGroundHeight(mapId, x, z);
    pos.setZ(i, z);
    pos.setY(i, y);
  }
  geo.computeVertexNormals();

  const groundMap =
    mapId === 'desert_range'
      ? textures.desertMap
      : mapId === 'northern_facility'
        ? textures.snowMap
        : textures.islandMap;
  const groundMat = new THREE.MeshStandardMaterial({
    map: groundMap,
    bumpMap: textures.desertBump,
    bumpScale: mapId === 'desert_range' ? 0.25 : 0.12,
    roughness: mapId === 'northern_facility' ? 0.78 : 0.92,
    metalness: 0.04,
  });
  const terrain = new THREE.Mesh(geo, groundMat);
  terrain.receiveShadow = true;
  group.add(terrain);

  // 2. Coastal sea plane for Island Complex
  if (def.hasWater) {
    const waterGeo = new THREE.PlaneGeometry(2400, 2400, 1, 1);
    waterGeo.rotateX(-Math.PI / 2);
    const waterMat = new THREE.MeshStandardMaterial({
      color: 0x1d4d6b,
      roughness: 0.18,
      metalness: 0.55,
      transparent: true,
      opacity: 0.9,
    });
    const water = new THREE.Mesh(waterGeo, waterMat);
    water.position.y = def.waterLevel;
    group.add(water);
  }

  // 3. Instanced rocks / boulders / mesas around the range and perimeter
  const rng = seeded(mapId === 'desert_range' ? 11 : mapId === 'northern_facility' ? 22 : 33);
  const rockGeo = new THREE.DodecahedronGeometry(1, 0);
  const rockMat = new THREE.MeshStandardMaterial({
    color: new THREE.Color(def.rockColor),
    roughness: 0.9,
    metalness: 0.05,
    bumpMap: textures.concreteBump,
    bumpScale: 0.14,
  });
  const rockCount = 72;
  const rocks = new THREE.InstancedMesh(rockGeo, rockMat, rockCount);
  const dummy = new THREE.Object3D();
  const tint = new THREE.Color();
  let placed = 0;
  for (let i = 0; i < 160 && placed < rockCount; i++) {
    const angle = rng() * Math.PI * 2;
    const dist = 225 + rng() * 260;
    const x = Math.cos(angle) * dist;
    const z = -140 + Math.sin(angle) * dist;
    // Keep launch corridor clear
    if (Math.abs(x) < 28 && z > -60 && z < 70) continue;
    const y = getGroundHeight(mapId, x, z);
    if (def.hasWater && y < def.waterLevel - 2) continue;
    const sx = 6 + rng() * 14;
    const sy = 5 + rng() * 15;
    const sz = 6 + rng() * 14;
    dummy.position.set(x, y - sy * 0.12, z);
    dummy.rotation.set(rng() * 0.3, rng() * Math.PI, rng() * 0.3);
    dummy.scale.set(sx, sy, sz);
    dummy.updateMatrix();
    rocks.setMatrixAt(placed, dummy.matrix);
    const bright = 0.85 + rng() * 0.3;
    tint.set(def.rockColor).multiplyScalar(bright);
    rocks.setColorAt(placed, tint);
    placed++;
  }
  rocks.count = placed;
  rocks.computeBoundingSphere();
  rocks.receiveShadow = true;
  group.add(rocks);

  // Follow the same height field as the landscape and blend the apron into the sand.
  const apronGeo = new THREE.PlaneGeometry(34, 292, 10, 90);
  apronGeo.rotateX(-Math.PI / 2);
  const surface = apronGeo.attributes.position;
  for (let i = 0; i < surface.count; i++) {
    const z = surface.getZ(i) - 125;
    surface.setXYZ(i, surface.getX(i), getGroundHeight(mapId, surface.getX(i), z) + 0.17, z);
  }
  apronGeo.computeVertexNormals();
  const apron = new THREE.Mesh(
    apronGeo,
    new THREE.MeshStandardMaterial({
      color: 0x9eaaa9,
      map: textures.concreteMap,
      roughness: 0.88,
    }),
  );
  apron.receiveShadow = true;
  group.add(apron);

  // A second skyline made from ridgelines gives the isolated ranges a distant horizon.
  const ridgeGeo = new THREE.PlaneGeometry(1, 1, 160, 1);
  const ridgePos = ridgeGeo.attributes.position;
  for (let i = 0; i <= 160; i++) {
    const a = (2 * Math.PI * i) / 160;
    const radius = 515 + Math.sin(7 * a) * 18;
    const peak = 115 + 48 * Math.cos(9 * a) + 18 * Math.cos(21 * a) + 9 * Math.sin(58 * a);
    for (const row of [0, 1])
      ridgePos.setXYZ(
        i + row * 161,
        Math.sin(a) * (radius + row * -114),
        row ? -14 : peak,
        Math.cos(a) * (radius + row * -114) - 100,
      );
  }
  ridgeGeo.computeVertexNormals();
  group.add(
    new THREE.Mesh(
      ridgeGeo,
      new THREE.MeshStandardMaterial({ color: def.rockColor, flatShading: true, side: THREE.DoubleSide }),
    ),
  );

  // Paint dashed runway edges directly onto the terrain.
  const markers = new THREE.InstancedMesh(
    new THREE.BoxGeometry(1, 1, 1),
    new THREE.MeshStandardMaterial({ color: 0xffe6ad }),
    48,
  );
  for (let i = 0; i < 48; i++) {
    const x = i % 2 ? 15 : -15,
      z = 10 - Math.floor(i / 2) * 10;
    dummy.position.set(x, getGroundHeight(mapId, x, z) + 0.2, z);
    dummy.rotation.set(0, 0, 0);
    dummy.scale.set(0.55, 0.48, 5);
    dummy.updateMatrix();
    markers.setMatrixAt(i, dummy.matrix);
  }
  group.add(markers);
  return group;
}
