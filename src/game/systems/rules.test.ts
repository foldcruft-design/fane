import test from 'node:test';
import assert from 'node:assert/strict';
import { MISSILES } from '../data/catalog';
import {
  applyMissionCompletion,
  calculateHitScore,
  calculateMissionStars,
  checkSphereHit,
  computeLevelFromXp,
  createInitialFlightState,
  getGroundHeight,
  stepArcadeFlight,
} from './rules';
import { createDefaultSave } from './storage';

test('launch pad area is flat and non-negative across maps', () => {
  const desertPad = getGroundHeight('desert_range', 0, 32);
  const northPad = getGroundHeight('northern_facility', 0, 32);
  const islandPad = getGroundHeight('island_complex', 0, 32);
  assert.equal(desertPad, 0);
  assert.equal(northPad, 0);
  assert.ok(islandPad >= 4);
});

test('arcade flight advances downrange, drains boost energy, and detects ground impact', () => {
  const missile = MISSILES.vector;
  let state = createInitialFlightState(missile, 0, 14, 32);
  state.launched = true;
  state.speed = missile.baseSpeed;
  state.vz = -missile.baseSpeed;

  const startZ = state.z;
  const step1 = stepArcadeFlight(state, { yaw: 0, pitch: 0, boost: true }, missile, 0.04, 1, false, () => 0);
  assert.ok(step1.state.z < startZ, 'missile must move downrange along -Z');
  assert.ok(step1.state.energy < missile.maxEnergy, 'boosting must consume energy');
  assert.equal(step1.crashed, false);

  // Steep dive into ground must trigger crash
  let diveState = { ...state, y: 1.4, pitch: -0.75, vy: -45 };
  const stepCrash = stepArcadeFlight(diveState, { yaw: 0, pitch: -1, boost: false }, missile, 0.05, 1, false, () => 0);
  assert.equal(stepCrash.crashed, true);
  assert.equal(stepCrash.state.alive, false);
});

test('yaw steering banks missile visually and turns heading smoothly', () => {
  const missile = MISSILES.scout;
  let state = createInitialFlightState(missile, 0, 25, 0);
  state.launched = true;
  state.speed = missile.baseSpeed;
  const res = stepArcadeFlight(state, { yaw: 1, pitch: 0, boost: false }, missile, 0.05, 1, false, () => 0);
  assert.ok(res.state.yaw < 0, 'right turn decreases yaw in right-handed -Z forward frame');
  assert.ok(res.state.roll < 0, 'right turn banks roll right');
});

test('hit detection, combo scoring, stars, and unlocks work deterministically', () => {
  assert.equal(checkSphereHit(0, 10, 0, 5, 6, 10, 0, 2), true);
  assert.equal(checkSphereHit(0, 10, 0, 2, 10, 10, 0, 2), false);
  assert.ok(calculateHitScore(300, 2, true) > calculateHitScore(300, 0, false));
  assert.equal(calculateMissionStars(1000, 20, 25, true), 3);
  assert.equal(calculateMissionStars(600, 35, 25, true), 2);
  assert.equal(calculateMissionStars(400, 50, 25, true), 1);
  assert.equal(calculateMissionStars(1200, 10, 25, false), 0);

  const lvl = computeLevelFromXp(650);
  assert.equal(lvl.level, 3);
  assert.equal(lvl.currentXp, 50);

  const save = createDefaultSave();
  const { nextSave, newlyUnlocked } = applyMissionCompletion(save, 'm1_tutorial', 950, 20, 3, 420, true);
  assert.equal(nextSave.missions['m1_tutorial'].completed, true);
  assert.ok(newlyUnlocked.includes('titan'), 'crossing 400 XP unlocks Titan-H9');
  assert.ok(nextSave.unlockedMissiles.includes('titan'));
});
