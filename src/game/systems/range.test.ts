import test from 'node:test';
import assert from 'node:assert/strict';
import { Vector3, Box3 } from 'three';
import { MAP_ORDER, MISSILES } from '../data/catalog';
import { BreakableRange } from './range';
import { buildMissileModel } from './models';
import type { ProceduralTextureSet } from './textures';
import { getGroundHeight } from './rules';

for (const map of MAP_ORDER) {
  test(map + ' | fast movement, permanent openings, stable debris and reset', () => {
    const range = new BreakableRange(map);
    const y = getGroundHeight(map, 0, -110) + 6;
    const start = new Vector3(0, y, -91),
      end = new Vector3(0, y, -105);
    assert.equal(range.collide(start, start), null);
    assert.equal(range.collide(start, new Vector3(0, y, -92)), null);
    const impact = range.collide(start, end);
    assert.ok(impact && impact.count > 1 && impact.count < range.mesh.count);
    assert.equal(range.collide(start, end), null);
    assert.ok(range.collide(end, new Vector3(0, y, -130)));
    for (let i = 0; i < 240; i++) range.update(1 / 30);
    assert.ok(range.mesh.instanceMatrix.array.every(Number.isFinite));
    const version = range.mesh.instanceMatrix.version;
    range.update(0.05);
    assert.equal(range.mesh.instanceMatrix.version, version);
    assert.equal(range.collide(start, end), null);
    assert.ok(new BreakableRange(map).collide(start, end));
  });
}
test('three distinct original arcade shells fit the preview', () => {
  const sizes = new Set<number>();
  for (const id of ['scout', 'vector', 'storm'] as const) {
    const model = buildMissileModel(id, MISSILES[id].defaultLivery, {
      metalBump: null,
    } as unknown as ProceduralTextureSet);
    model.root.updateMatrixWorld(true);
    const box = new Box3();
    for (const child of model.root.children) if (child.visible) box.expandByObject(child);
    const size = box.getSize(new Vector3());
    assert.ok(size.z >= MISSILES[id].length && size.z < 8);
    assert.ok(size.x > 1 && size.x < 5);
    sizes.add(size.x);
  }
  assert.equal(sizes.size, 3);
});
