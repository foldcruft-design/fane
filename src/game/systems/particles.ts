import * as THREE from 'three';

interface ParticleItem {
  active: boolean;
  life: number;
  maxLife: number;
  x: number;
  y: number;
  z: number;
  vx: number;
  vy: number;
  vz: number;
  scale0: number;
  scale1: number;
  gravity: number;
  color: THREE.Color;
}

const _dummy = new THREE.Object3D();

/**
 * Zero-allocation pooled InstancedMesh particle engine (smoke, exhaust, sparks, explosion, dust).
 */
export class ParticlePool {
  readonly mesh: THREE.InstancedMesh;
  private readonly items: ParticleItem[];
  private cursor = 0;
  private readonly capacity: number;

  constructor(capacity = 260) {
    this.capacity = capacity;
    const geo = new THREE.PlaneGeometry(1, 1);
    // Each instance carries size on X/Y and lifetime opacity on Z.
    const mat = new THREE.ShaderMaterial({
      transparent: true,
      depthWrite: false,
      vertexShader: `
        varying vec2 offset;
        varying vec3 tint;
        varying float opacity;
        void main(){
          offset=uv*2.-1.;
          tint=instanceColor;
          opacity=instanceMatrix[2].z;
          vec4 center=modelViewMatrix*instanceMatrix[3];
          center.xy+=position.xy*instanceMatrix[0].x*2.;
          gl_Position=projectionMatrix*center;
        }
      `,
      fragmentShader: `
        varying vec2 offset;
        varying vec3 tint;
        varying float opacity;
        void main(){
          float r=dot(offset,offset);
          float haze=pow(max(0.,1.-r),2.);
          gl_FragColor=vec4(tint,opacity*haze);
          #include <colorspace_fragment>
        }
      `,
    });
    this.mesh = new THREE.InstancedMesh(geo, mat, capacity);
    this.mesh.frustumCulled = false;
    this.items = [];
    for (let i = 0; i < capacity; i++) {
      this.items.push({
        active: false,
        life: 0,
        maxLife: 1,
        x: 0,
        y: -999,
        z: 0,
        vx: 0,
        vy: 0,
        vz: 0,
        scale0: 0,
        scale1: 0,
        gravity: 0,
        color: new THREE.Color(0xffffff),
      });
      _dummy.position.set(0, -999, 0);
      _dummy.scale.set(0, 0, 0);
      _dummy.updateMatrix();
      this.mesh.setMatrixAt(i, _dummy.matrix);
      this.mesh.setColorAt(i, this.items[i].color);
    }
    this.mesh.instanceMatrix.needsUpdate = true;
    if (this.mesh.instanceColor) this.mesh.instanceColor.needsUpdate = true;
  }

  emit(
    x: number,
    y: number,
    z: number,
    vx: number,
    vy: number,
    vz: number,
    colorHex: string | number,
    scale0: number,
    scale1: number,
    maxLife: number,
    gravity = 0,
  ): void {
    const p = this.items[this.cursor];
    this.cursor = (this.cursor + 1) % this.capacity;
    p.active = true;
    p.life = 0;
    p.maxLife = Math.max(0.08, maxLife);
    p.x = x;
    p.y = y;
    p.z = z;
    p.vx = vx;
    p.vy = vy;
    p.vz = vz;
    p.scale0 = scale0;
    p.scale1 = scale1;
    p.gravity = gravity;
    p.color.set(colorHex);
  }

  emitExplosion(x: number, y: number, z: number, count = 28, primaryColor = '#ff8a2a'): void {
    for (let i = 0; i < count; i++) {
      const a = Math.random() * Math.PI * 2;
      const elev = Math.random() * Math.PI - Math.PI * 0.25;
      const spd = 8 + Math.random() * 28;
      const isFire = i < count * 0.55;
      this.emit(
        x + (Math.random() - 0.5) * 2,
        y + (Math.random() - 0.5) * 2,
        z + (Math.random() - 0.5) * 2,
        Math.cos(a) * Math.cos(elev) * spd,
        Math.abs(Math.sin(elev)) * spd + 3,
        Math.sin(a) * Math.cos(elev) * spd,
        isFire ? primaryColor : '#4a4d4c',
        isFire ? 1.8 : 2.2,
        isFire ? 0.2 : 5.2,
        isFire ? 0.45 + Math.random() * 0.35 : 0.9 + Math.random() * 0.6,
        isFire ? -6 : 2,
      );
    }
  }

  emitDustBurst(x: number, y: number, z: number, count = 12): void {
    for (let i = 0; i < count; i++) {
      const a = Math.random() * Math.PI * 2;
      const spd = 4 + Math.random() * 12;
      this.emit(
        x,
        y + 0.5,
        z,
        Math.cos(a) * spd,
        1.5 + Math.random() * 4,
        Math.sin(a) * spd,
        '#c7b59a',
        1.6,
        5.5,
        0.75 + Math.random() * 0.45,
        -1,
      );
    }
  }

  update(dt: number): void {
    let dirty = false;
    for (let i = 0; i < this.capacity; i++) {
      const p = this.items[i];
      if (!p.active) continue;
      p.life += dt;
      if (p.life >= p.maxLife) {
        p.active = false;
        _dummy.position.set(0, -999, 0);
        _dummy.scale.set(0, 0, 0);
        _dummy.updateMatrix();
        this.mesh.setMatrixAt(i, _dummy.matrix);
        dirty = true;
        continue;
      }
      p.vy += p.gravity * dt;
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.z += p.vz * dt;
      const t = p.life / p.maxLife;
      const s = p.scale0 + (p.scale1 - p.scale0) * t;
      _dummy.position.set(p.x, p.y, p.z);
      _dummy.scale.set(s, s, (1 - t) * 0.84);
      _dummy.rotation.set(0, 0, 0);
      _dummy.updateMatrix();
      this.mesh.setMatrixAt(i, _dummy.matrix);
      this.mesh.setColorAt(i, p.color);
      dirty = true;
    }
    if (dirty) {
      this.mesh.instanceMatrix.needsUpdate = true;
      if (this.mesh.instanceColor) this.mesh.instanceColor.needsUpdate = true;
    }
  }

  clear(): void {
    for (let i = 0; i < this.capacity; i++) {
      this.items[i].active = false;
      _dummy.position.set(0, -999, 0);
      _dummy.scale.set(0, 0, 0);
      _dummy.updateMatrix();
      this.mesh.setMatrixAt(i, _dummy.matrix);
    }
    this.mesh.instanceMatrix.needsUpdate = true;
  }

  dispose(): void {
    this.mesh.dispose();
    this.mesh.geometry.dispose();
    (this.mesh.material as THREE.Material).dispose();
  }
}
