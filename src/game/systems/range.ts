import * as THREE from 'three';
import type { MapId } from '../types';
import { MAPS } from '../data/catalog';
import { getGroundHeight } from './rules';

type Part = {
  box: THREE.Box3;
  center: THREE.Vector3;
  size: THREE.Vector3;
  color: number;

  broken: boolean;
};
type Fragment = {
  index: number;
  pos: THREE.Vector3;
  velocity: THREE.Vector3;
  spin: number;
  angle: number;
  delay: number;
  bounces: number;
};
const steel = 0x364650,
  pale = 0xc3bfb0,
  glass = 0x173749,
  orange = 0xed6125;
const dummy = new THREE.Object3D();
const tint = new THREE.Color();
const ray = new THREE.Ray();
const contact = new THREE.Vector3();
const landing = new THREE.Vector3();

// A batch for all walls, cladding, windows and rubble, including settled pieces.
export class BreakableRange {
  readonly mesh: THREE.InstancedMesh;
  private parts: Part[] = [];
  private structures: { start: number; end: number; bounds: THREE.Box3 }[] = [];
  private moving: Fragment[] = [];
  private ground(x: number, z: number) {
    return Math.max(getGroundHeight(this.map, x, z), MAPS[this.map].waterLevel);
  }
  constructor(private map: MapId) {
    const sites = [
      [0, -110, 0],
      [-44, -74, 1],
      [52, -99, 2],
      [102, -163, 0],
      [-108, -172, 2],
      [-36, -224, 0],
      [36, -220, 1],
      [0, -290, 2],
      [121, -40, 1],
      [-115, -35, 0],
      [56, 90, 0],
      [-60, 97, 2],
    ];
    for (const [x, z, style] of sites) {
      const start = this.parts.length,
        bounds = new THREE.Box3();
      const base = this.ground(x, z);
      const add = (dx: number, y: number, dz: number, w: number, h: number, d: number, color: number) => {
        const center = new THREE.Vector3(x + dx, base + y, z + dz);
        const size = new THREE.Vector3(w, h, d);
        const box = new THREE.Box3().setFromCenterAndSize(center, size);
        bounds.union(box);
        this.parts.push({ box, center, size, color, broken: false });
      };
      if (style === 1) {
        // Segmented observation tower with a wraparound glazed gallery.
        for (let i = 0; i < 6; i++) {
          const y = i * 4;
          add(0, y, 0, 9, 3.98, 9, i % 2 ? 0x9ca6a2 : 0x818b88);
          add(-3, y, 4.6, 1.3, 4, 0.28, orange);
          add(1, y, 4.6, 3, 1, 0.28, glass);
        }
        for (const y of [22, 28]) add(0, y, 0, 16, 0.9, 14, steel);
        for (let i = -2; i <= 2; i++) {
          add(i * 2.9, 25, 0, 2.77, 5.2, 12.4, glass);
          add(i * 2.9, 23, 0, 2.88, 1.7, 12.8, pale);
        }
        add(-4, 31, 0, 0.32, 6, 0.32, steel);
        add(-4, 34, 0, 0.8, 0.8, 0.8, orange);
      } else {
        const color = style === 0 ? 0xb9b8a9 : 0x718276;
        // Portal frames, corrugated door slats, layered fascia and roof cassettes.
        for (let i = -3; i <= 3; i++) {
          const dx = i * 4,
            roof = 15.5 - Math.abs(i) * 0.78;
          for (let j = 0; j < 5; j++) {
            add(dx, j * 3 - 1, -10, 3.99, 2.99, 1, j === 4 ? steel : color);
            const door = Math.abs(i) < 3 && j < 4;
            add(dx, j * 3 - 1, 10, 3.99, 2.99, 1, door ? 0x53656e : j === 4 ? glass : color);
            if (door) add(dx, j * 3 + 0.4, 10.55, 3.98, 0.17, 0.22, steel);
          }
          for (const dz of [-10, 10]) {
            add(dx, (roof + 12.5) / 2, dz, 4, roof - 12.5, 1.12, color);
            add(dx, roof - 0.18, dz * 1.065, 4, 0.64, 0.4, orange);
          }
          for (let k = -2; k <= 2; k++) {
            add(dx, roof, k * 4, 4.04, 0.62, 4.04, steel);
            if (Math.abs(i) === 3) {
              for (let j = 0; j < 4; j++)
                add(Math.sign(i) * 13.6, j * 4, 4 * k, 1, 4, 3.99, j === 2 ? steel : color);
              add(Math.sign(i) * 14.2, 6, k * 4, 0.42, 14, 0.62, pale);
            }
          }
          add(dx - 1.91, 5, 10.68, 0.22, 15, 0.55, steel);
          if (Math.abs(i) === 3) add(dx, 6, 10.57, 1, 12, 0.14, orange);
        }
        if (style === 2)
          for (const side of [-1, 1]) {
            add(side * 8, 16, 0, 5, 4, 7, 0x899899);
            for (let k = -1; k <= 1; k++) add(side * 8, 16 + k, 3.6, 4, 0.48, 0.3, steel);
          }
      }
      this.structures.push({ start, end: this.parts.length, bounds });
    }
    this.mesh = new THREE.InstancedMesh(
      new THREE.BoxGeometry(),
      new THREE.MeshStandardMaterial({ roughness: 0.72, metalness: 0.18 }),
      this.parts.length,
    );
    this.mesh.castShadow = this.mesh.receiveShadow = true;
    this.mesh.frustumCulled = false;
    this.mesh.instanceMatrix.setUsage(THREE.DynamicDrawUsage);
    this.parts.forEach((p, i) => {
      dummy.position.copy(p.center);
      dummy.rotation.set(0, 0, 0);
      dummy.scale.copy(p.size);
      dummy.updateMatrix();
      this.mesh.setMatrixAt(i, dummy.matrix);
      this.mesh.setColorAt(i, tint.setHex(p.color).multiplyScalar(0.92 + (i % 7) * 0.021));
    });
  }

  // Sweep over the frame interval so thin panels also work on slow devices.
  collide(from: THREE.Vector3, to: THREE.Vector3) {
    ray.origin.copy(from);
    ray.direction.subVectors(to, from);
    let distance = ray.direction.length();
    if (distance === 0) return null;
    ray.direction.normalize();
    let hit: (typeof this.structures)[number] | undefined;
    for (const site of this.structures) {
      if (
        !site.bounds.containsPoint(from) &&
        (!ray.intersectBox(site.bounds, contact) || contact.distanceTo(from) > distance)
      )
        continue;
      for (let i = site.start; i < site.end; i++) {
        const p = this.parts[i];
        if (p.broken) continue;
        if (p.box.containsPoint(from)) contact.copy(from);
        else if (!ray.intersectBox(p.box, contact)) continue;
        const d = contact.distanceTo(from);
        if (d > distance) continue;
        distance = d;
        landing.copy(contact);
        hit = site;
      }
    }
    if (!hit) return null;
    let count = 0;
    for (let i = hit.start; i < hit.end; i++) {
      const p = this.parts[i];
      if (p.broken) continue;
      const d = p.box.distanceToPoint(landing);
      const overhang =
        p.center.y > landing.y && Math.hypot(p.center.x - landing.x, p.center.z - landing.z) < 8;
      if (d > 9 && !overhang) continue;
      p.broken = true;
      count++;
      const velocity = p.center
        .clone()
        .sub(landing)
        .normalize()
        .multiplyScalar(5 + Math.random() * 10);
      velocity.y += 6;
      this.moving.push({
        index: i,
        pos: p.center.clone(),
        velocity,
        spin: Math.random() * 5 - 2.5,
        angle: 0,
        delay: d * 0.022,
        bounces: 0,
      });
      this.mesh.setColorAt(i, tint.setHex(p.color).multiplyScalar(0.56));
    }
    if (this.mesh.instanceColor) this.mesh.instanceColor.needsUpdate = true;
    return { point: landing.clone(), count };
  }
  update(dt: number) {
    if (!this.moving.length) return;
    for (let i = this.moving.length - 1; i >= 0; i--) {
      const f = this.moving[i],
        p = this.parts[f.index];
      if ((f.delay -= dt) > 0) continue;
      f.velocity.y -= 33 * dt;
      f.pos.addScaledVector(f.velocity, dt);
      f.angle += f.spin * dt;
      const floor = this.ground(f.pos.x, f.pos.z) + 0.28;
      if (f.pos.y < floor) {
        f.pos.y = floor;
        f.velocity.y = Math.abs(f.velocity.y) * 0.24;
        f.velocity.multiplyScalar(0.62);
        if (++f.bounces >= 2) {
          this.moving.splice(i, 1);
          f.angle *= 0.04;
        }
      }
      dummy.position.copy(f.pos);
      dummy.rotation.set(f.angle, f.index * 1.27 + f.delay * 0.1, f.angle * 0.6);
      dummy.scale.copy(p.size).multiplyScalar(0.7);
      if (f.bounces >= 2) dummy.scale.y = Math.min(0.76, dummy.scale.y);
      dummy.updateMatrix();
      this.mesh.setMatrixAt(f.index, dummy.matrix);
    }
    this.mesh.instanceMatrix.needsUpdate = true;
  }
}
