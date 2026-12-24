import * as THREE from 'three';

export interface ProceduralTextureSet {
  concreteMap: THREE.CanvasTexture;
  concreteBump: THREE.CanvasTexture;
  metalBump: THREE.CanvasTexture;
  desertMap: THREE.CanvasTexture;
  desertBump: THREE.CanvasTexture;
  snowMap: THREE.CanvasTexture;
  islandMap: THREE.CanvasTexture;
  hazardMap: THREE.CanvasTexture;
  hangarFloorMap: THREE.CanvasTexture;
  hangarFloorBump: THREE.CanvasTexture;
  contactShadowMap: THREE.CanvasTexture;
  dispose: () => void;
}

function makeCanvas(size: number): [HTMLCanvasElement, CanvasRenderingContext2D] {
  const c = document.createElement('canvas');
  c.width = size;
  c.height = size;
  const ctx = c.getContext('2d')!;
  return [c, ctx];
}

function seededRandom(seed: number): () => number {
  let s = seed % 2147483647;
  if (s <= 0) s += 2147483646;
  return () => {
    s = (s * 16807) % 2147483647;
    return (s - 1) / 2147483646;
  };
}

function configureRepeat(
  tex: THREE.CanvasTexture,
  repeatX: number,
  repeatY: number,
  isColor: boolean,
  anisotropy: number
): THREE.CanvasTexture {
  tex.wrapS = THREE.RepeatWrapping;
  tex.wrapT = THREE.RepeatWrapping;
  tex.repeat.set(repeatX, repeatY);
  tex.anisotropy = anisotropy;
  tex.colorSpace = isColor ? THREE.SRGBColorSpace : THREE.NoColorSpace;
  tex.needsUpdate = true;
  return tex;
}

export function createProceduralTextures(maxAnisotropy = 4): ProceduralTextureSet {
  const aniso = Math.min(8, Math.max(1, maxAnisotropy));

  // 1. Concrete albedo + bump
  const [cc, cCtx] = makeCanvas(512);
  const [cb, cbCtx] = makeCanvas(512);
  const rngC = seededRandom(101);
  cCtx.fillStyle = '#6c706e';
  cCtx.fillRect(0, 0, 512, 512);
  cbCtx.fillStyle = '#808080';
  cbCtx.fillRect(0, 0, 512, 512);
  for (let i = 0; i < 6000; i++) {
    const x = rngC() * 512;
    const y = rngC() * 512;
    const r = 1 + rngC() * 3.5;
    const v = 90 + Math.floor(rngC() * 44);
    cCtx.fillStyle = `rgba(${v},${v + 2},${v},0.22)`;
    cCtx.fillRect(x, y, r, r);
    const bv = 96 + Math.floor(rngC() * 64);
    cbCtx.fillStyle = `rgba(${bv},${bv},${bv},0.3)`;
    cbCtx.fillRect(x, y, r, r);
  }
  // Panel seam lines (subtle weathered concrete)
  cCtx.strokeStyle = 'rgba(34,38,36,0.28)';
  cCtx.lineWidth = 2;
  cbCtx.strokeStyle = '#525252';
  cbCtx.lineWidth = 3;
  for (let p = 0; p <= 512; p += 128) {
    cCtx.beginPath(); cCtx.moveTo(p, 0); cCtx.lineTo(p, 512); cCtx.stroke();
    cCtx.beginPath(); cCtx.moveTo(0, p); cCtx.lineTo(512, p); cCtx.stroke();
    cbCtx.beginPath(); cbCtx.moveTo(p, 0); cbCtx.lineTo(p, 512); cbCtx.stroke();
    cbCtx.beginPath(); cbCtx.moveTo(0, p); cbCtx.lineTo(512, p); cbCtx.stroke();
  }
  const concreteMap = configureRepeat(new THREE.CanvasTexture(cc), 3, 3, true, aniso);
  const concreteBump = configureRepeat(new THREE.CanvasTexture(cb), 3, 3, false, aniso);

  // 2. Brushed metal panel bump (for missiles & gantry)
  const [mb, mbCtx] = makeCanvas(256);
  const rngM = seededRandom(202);
  mbCtx.fillStyle = '#808080';
  mbCtx.fillRect(0, 0, 256, 256);
  for (let y = 0; y < 256; y++) {
    const shade = 112 + Math.floor(rngM() * 34);
    mbCtx.fillStyle = `rgb(${shade},${shade},${shade})`;
    mbCtx.fillRect(0, y, 256, 1);
  }
  mbCtx.strokeStyle = '#3a3a3a';
  mbCtx.lineWidth = 2;
  for (let y = 32; y < 256; y += 64) {
    mbCtx.beginPath(); mbCtx.moveTo(0, y); mbCtx.lineTo(256, y); mbCtx.stroke();
    for (let x = 16; x < 256; x += 32) {
      mbCtx.fillStyle = '#484848';
      mbCtx.fillRect(x, y - 5, 2, 2);
      mbCtx.fillRect(x, y + 3, 2, 2);
    }
  }
  const metalBump = configureRepeat(new THREE.CanvasTexture(mb), 2, 3, false, aniso);

  // 3. Desert sand & gravel albedo + bump (rich ochre/sandstone, organic mottling)
  const [dc, dCtx] = makeCanvas(512);
  const [db, dbCtx] = makeCanvas(512);
  const rngD = seededRandom(303);
  dCtx.fillStyle = '#9c7d56';
  dCtx.fillRect(0, 0, 512, 512);
  dbCtx.fillStyle = '#808080';
  dbCtx.fillRect(0, 0, 512, 512);
  // Soft organic tonal blotches (no visible periodic stripes)
  for (let i = 0; i < 160; i++) {
    const x = rngD() * 512;
    const y = rngD() * 512;
    const rad = 24 + rngD() * 72;
    const g = dCtx.createRadialGradient(x, y, 2, x, y, rad);
    if (rngD() > 0.5) {
      g.addColorStop(0, 'rgba(176,140,94,0.16)');
      g.addColorStop(1, 'rgba(176,140,94,0)');
    } else {
      g.addColorStop(0, 'rgba(116,86,54,0.18)');
      g.addColorStop(1, 'rgba(116,86,54,0)');
    }
    dCtx.fillStyle = g;
    dCtx.beginPath();
    dCtx.arc(x, y, rad, 0, Math.PI * 2);
    dCtx.fill();
  }
  for (let i = 0; i < 9500; i++) {
    const x = rngD() * 512;
    const y = rngD() * 512;
    const sz = 1 + rngD() * 3.5;
    const warm = 122 + Math.floor(rngD() * 68);
    dCtx.fillStyle = `rgba(${warm},${warm - 28},${warm - 58},0.22)`;
    dCtx.fillRect(x, y, sz, sz);
    const bv = 104 + Math.floor(rngD() * 48);
    dbCtx.fillStyle = `rgba(${bv},${bv},${bv},0.24)`;
    dbCtx.fillRect(x, y, sz, sz);
  }
  const desertMap = configureRepeat(new THREE.CanvasTexture(dc), 18, 18, true, aniso);
  const desertBump = configureRepeat(new THREE.CanvasTexture(db), 20, 20, false, aniso);

  // 4. Snow texture (Northern Facility)
  const [sc, sCtx] = makeCanvas(512);
  const rngS = seededRandom(404);
  sCtx.fillStyle = '#cdd6dc';
  sCtx.fillRect(0, 0, 512, 512);
  for (let i = 0; i < 5000; i++) {
    const x = rngS() * 512;
    const y = rngS() * 512;
    const v = 185 + Math.floor(rngS() * 55);
    sCtx.fillStyle = `rgba(${v},${v + 5},${Math.min(255, v + 10)},0.25)`;
    sCtx.fillRect(x, y, 2 + rngS() * 4, 2 + rngS() * 3);
  }
  const snowMap = configureRepeat(new THREE.CanvasTexture(sc), 24, 24, true, aniso);

  // 5. Coastal island terrain texture
  const [ic, iCtx] = makeCanvas(512);
  const rngI = seededRandom(505);
  iCtx.fillStyle = '#5e6f54';
  iCtx.fillRect(0, 0, 512, 512);
  for (let i = 0; i < 7000; i++) {
    const x = rngI() * 512;
    const y = rngI() * 512;
    const g = 88 + Math.floor(rngI() * 48);
    iCtx.fillStyle = `rgba(${g - 14},${g},${g - 24},0.24)`;
    iCtx.fillRect(x, y, 2 + rngI() * 4, 2 + rngI() * 4);
  }
  const islandMap = configureRepeat(new THREE.CanvasTexture(ic), 22, 22, true, aniso);

  // 6. Hazard stripes
  const [hc, hCtx] = makeCanvas(256);
  hCtx.fillStyle = '#d99b3e';
  hCtx.fillRect(0, 0, 256, 256);
  hCtx.fillStyle = '#1b1f1e';
  for (let i = -256; i < 512; i += 48) {
    hCtx.beginPath();
    hCtx.moveTo(i, 0);
    hCtx.lineTo(i + 24, 0);
    hCtx.lineTo(i + 24 + 256, 256);
    hCtx.lineTo(i + 256, 256);
    hCtx.closePath();
    hCtx.fill();
  }
  const hazardMap = configureRepeat(new THREE.CanvasTexture(hc), 3, 1, true, aniso);

  // 7. Hangar dark polished concrete floor with bay markings
  const [fc, fCtx] = makeCanvas(512);
  const [fb, fbCtx] = makeCanvas(512);
  const rngF = seededRandom(707);
  fCtx.fillStyle = '#252b2b';
  fCtx.fillRect(0, 0, 512, 512);
  fbCtx.fillStyle = '#808080';
  fbCtx.fillRect(0, 0, 512, 512);
  for (let i = 0; i < 4500; i++) {
    const x = rngF() * 512;
    const y = rngF() * 512;
    const v = 28 + Math.floor(rngF() * 28);
    fCtx.fillStyle = `rgba(${v},${v + 3},${v + 3},0.22)`;
    fCtx.fillRect(x, y, 2 + rngF() * 3, 2 + rngF() * 3);
    const bv = 112 + Math.floor(rngF() * 36);
    fbCtx.fillStyle = `rgba(${bv},${bv},${bv},0.2)`;
    fbCtx.fillRect(x, y, 2, 2);
  }
  fCtx.strokeStyle = 'rgba(130, 148, 142, 0.22)';
  fCtx.lineWidth = 2;
  fbCtx.strokeStyle = '#383838';
  fbCtx.lineWidth = 4;
  for (let p = 0; p <= 512; p += 128) {
    fCtx.beginPath(); fCtx.moveTo(p, 0); fCtx.lineTo(p, 512); fCtx.stroke();
    fCtx.beginPath(); fCtx.moveTo(0, p); fCtx.lineTo(512, p); fCtx.stroke();
    fbCtx.beginPath(); fbCtx.moveTo(p, 0); fbCtx.lineTo(p, 512); fbCtx.stroke();
    fbCtx.beginPath(); fbCtx.moveTo(0, p); fbCtx.lineTo(512, p); fbCtx.stroke();
  }
  const hangarFloorMap = configureRepeat(new THREE.CanvasTexture(fc), 8, 8, true, aniso);
  const hangarFloorBump = configureRepeat(new THREE.CanvasTexture(fb), 8, 8, false, aniso);

  // 8. Soft radial contact shadow
  const [cs, csCtx] = makeCanvas(128);
  const grad = csCtx.createRadialGradient(64, 64, 4, 64, 64, 60);
  grad.addColorStop(0, 'rgba(0,0,0,0.62)');
  grad.addColorStop(0.55, 'rgba(0,0,0,0.28)');
  grad.addColorStop(1, 'rgba(0,0,0,0)');
  csCtx.fillStyle = grad;
  csCtx.fillRect(0, 0, 128, 128);
  const contactShadowMap = new THREE.CanvasTexture(cs);
  contactShadowMap.needsUpdate = true;

  return {
    concreteMap,
    concreteBump,
    metalBump,
    desertMap,
    desertBump,
    snowMap,
    islandMap,
    hazardMap,
    hangarFloorMap,
    hangarFloorBump,
    contactShadowMap,
    dispose: () => {
      concreteMap.dispose();
      concreteBump.dispose();
      metalBump.dispose();
      desertMap.dispose();
      desertBump.dispose();
      snowMap.dispose();
      islandMap.dispose();
      hazardMap.dispose();
      hangarFloorMap.dispose();
      hangarFloorBump.dispose();
      contactShadowMap.dispose();
    },
  };
}
