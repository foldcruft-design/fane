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
  const segs = 96;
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
    const dist = 85 + rng() * 320;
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

  // 4. Facility landmark structures (bunkers, radar tower, hangars)
  const concreteMat = new THREE.MeshStandardMaterial({
    map: textures.concreteMap,
    bumpMap: textures.concreteBump,
    bumpScale: 0.08,
    roughness: 0.85,
    metalness: 0.08,
  });
  const metalMat = new THREE.MeshStandardMaterial({
    color: mapId === 'northern_facility' ? 0x4b5b66 : 0x3a4341,
    metalness: 0.65,
    roughness: 0.42,
  });

  // Range control observation tower landmark (visible right from launch camera!)
  const towerX = 36;
  const towerZ = -10;
  const towerY = getGroundHeight(mapId, towerX, towerZ);
  const tower = new THREE.Group();
  const tBase = new THREE.Mesh(new THREE.BoxGeometry(9, 14, 9), concreteMat);
  tBase.position.y = 7;
  tBase.castShadow = true;
  tower.add(tBase);
  const tDeck = new THREE.Mesh(new THREE.BoxGeometry(12.5, 4.2, 12.5), metalMat);
  tDeck.position.y = 15.8;
  tDeck.castShadow = true;
  tower.add(tDeck);
  const tGlass = new THREE.Mesh(
    new THREE.BoxGeometry(12.7, 1.8, 12.7),
    new THREE.MeshStandardMaterial({ color: 0x1e2c32, metalness: 0.9, roughness: 0.12 })
  );
  tGlass.position.y = 16.0;
  tower.add(tGlass);
  const tDish = new THREE.Mesh(new THREE.CylinderGeometry(0.3, 0.3, 8, 8), metalMat);
  tDish.position.set(0, 21, 0);
  tower.add(tDish);
  const tBeacon = new THREE.Mesh(
    new THREE.SphereGeometry(0.45, 10, 10),
    new THREE.MeshBasicMaterial({ color: 0xf59e0b })
  );
  tBeacon.position.set(0, 25.2, 0);
  tower.add(tBeacon);
  tower.position.set(towerX, towerY, towerZ);
  group.add(tower);

  // Side hangars / bunkers downrange for scale
  const bunkerCoords: Array<[number, number, number, number, number]> =
    mapId === 'northern_facility'
      ? [
          [-92, -65, 22, 12, 34],
          [94, -140, 24, 13, 36],
          [-88, -210, 20, 11, 28],
          [82, -255, 22, 12, 30],
        ]
      : [
          [-78, -55, 18, 8.5, 26],
          [88, -125, 16, 7.5, 22],
          [-98, -195, 20, 9.5, 28],
          [92, -235, 16, 7, 20],
        ];
  for (const [bx, bz, bw, bh, bd] of bunkerCoords) {
    const by = getGroundHeight(mapId, bx, bz);
    const bunker = new THREE.Group();
    const hull = new THREE.Mesh(new THREE.BoxGeometry(bw, bh, bd), concreteMat);
    hull.position.y = bh / 2;
    hull.castShadow = true;
    hull.receiveShadow = true;
    bunker.add(hull);
    const roof = new THREE.Mesh(new THREE.BoxGeometry(bw + 1.2, 1.2, bd + 1.2), metalMat);
    roof.position.y = bh + 0.6;
    bunker.add(roof);
    bunker.position.set(bx, by - 0.5, bz);
    group.add(bunker);
  }

  // Range distance markers along the central desert runway apron
  const stripeMat = new THREE.MeshBasicMaterial({
    color: mapId === 'northern_facility' ? 0xf59e0b : 0xe4c27c,
    transparent: true,
    opacity: 0.42,
    polygonOffset: true,
    polygonOffsetFactor: -1,
    polygonOffsetUnits: -1,
  });
  for (let z = -30; z >= -260; z -= 45) {
    const gy = getGroundHeight(mapId, 0, z);
    const bar = new THREE.Mesh(new THREE.PlaneGeometry(18, 1.4), stripeMat);
    bar.rotation.x = -Math.PI / 2;
    bar.position.set(0, gy + 0.12, z);
    group.add(bar);
  }

  return group;
}
