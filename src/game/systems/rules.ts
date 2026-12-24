import { MISSILES, MISSILE_ORDER } from '../data/catalog';
import type {
  FlightInput,
  FlightState,
  MapId,
  MissileDef,
  MissileId,
  SaveData,
} from '../types';

export function clamp(val: number, min: number, max: number): number {
  return Math.max(min, Math.min(max, val));
}

export function damp(current: number, target: number, lambda: number, dt: number): number {
  const k = 1 - Math.exp(-lambda * dt);
  return current + (target - current) * k;
}

/**
 * Pure deterministic ground height shared between Three.js terrain generation and physics collisions.
 * Guarantees the launch pad area around (0, 32) is flat and open.
 */
export function getGroundHeight(mapId: MapId, x: number, z: number): number {
  // Flatten around launch pad at (0, 32)
  const dxPad = x;
  const dzPad = z - 32;
  const padDist = Math.hypot(dxPad, dzPad);
  const padMask = clamp((padDist - 24) / 36, 0, 1);

  // Subtle playable corridor clear around center line near spawn
  const corridor = Math.hypot(x * 0.85, (z + 40) * 0.28);
  const outerFactor = clamp((Math.hypot(x, z + 110) - 270) / 140, 0, 1);

  if (mapId === 'desert_range') {
    const dunes =
      Math.sin(x * 0.017) * Math.cos(z * 0.015) * 8.5 +
      Math.sin(x * 0.038 + z * 0.025) * 3.2 +
      Math.cos((x - z) * 0.012) * 5.0;
    const ridge = outerFactor * outerFactor * 68;
    const valley = clamp((corridor - 14) / 40, 0.25, 1);
    return Math.max(0, (dunes * valley + ridge + 3) * padMask);
  }

  if (mapId === 'northern_facility') {
    const slopes =
      Math.sin(x * 0.014 + 0.6) * Math.cos(z * 0.013) * 9.0 +
      Math.cos(x * 0.031 - z * 0.029) * 3.6;
    const peaks = outerFactor * outerFactor * 82;
    const flatBase = clamp((Math.hypot(x, z + 160) - 90) / 90, 0.18, 1);
    return Math.max(0, (slopes * flatBase + peaks + 2.5) * padMask);
  }

  // island_complex
  const islandDist = Math.hypot(x * 0.92, (z + 110) * 0.85);
  const coast = clamp((islandDist - 210) / 110, 0, 1);
  const hills =
    Math.sin(x * 0.021) * Math.cos(z * 0.019) * 7.5 +
    Math.sin(x * 0.045 + z * 0.032) * 2.4;
  const mesa = coast > 0.35 ? -6.5 * coast : 0;
  // Distant rock stacks around the horizon outside the island
  const rimPeaks =
    islandDist > 330 ? Math.max(0, Math.sin(x * 0.04) * Math.cos(z * 0.035)) * 42 : 0;
  return (hills * (1 - coast * 0.7) + 4.5 + mesa + rimPeaks) * padMask + (1 - padMask) * 4.5;
}

export function createInitialFlightState(
  missile: MissileDef,
  startX = 0,
  startY = 6,
  startZ = 32
): FlightState {
  return {
    x: startX,
    y: startY,
    z: startZ,
    vx: 0,
    vy: 0,
    vz: 0,
    yaw: 0,
    pitch: 0.24,
    roll: 0,
    speed: 0,
    energy: missile.maxEnergy,
    launched: false,
    alive: true,
    boosting: false,
  };
}

/**
 * Pure frame-rate independent arcade flight step.
 * Heading yaw = 0 points downrange along -Z.
 */
export function stepArcadeFlight(
  state: FlightState,
  input: FlightInput,
  missile: MissileDef,
  dt: number,
  sensitivity = 1.0,
  invertY = false,
  groundHeightFn: (x: number, z: number) => number = () => 0,
  unlimitedEnergy = false
): { state: FlightState; crashed: boolean; speedRatio: number } {
  const safeDt = clamp(dt, 0, 0.05);
  if (!state.launched || !state.alive || safeDt === 0) {
    return { state: { ...state }, crashed: false, speedRatio: 0 };
  }

  const sens = clamp(sensitivity, 0.4, 2.5);
  const steerYaw = clamp(input.yaw, -1, 1);
  const steerPitch = clamp(invertY ? -input.pitch : input.pitch, -1, 1);

  const yaw = state.yaw - steerYaw * missile.turnRate * sens * safeDt;
  const pitch = clamp(
    state.pitch + steerPitch * missile.turnRate * 0.85 * sens * safeDt,
    -0.82,
    0.88
  );

  // Visual banking tilt proportional to turning rate
  const targetRoll = clamp(-steerYaw * 0.88, -0.95, 0.95);
  const roll = damp(state.roll, targetRoll, 7.5, safeDt);

  const canBoost = input.boost && (unlimitedEnergy || state.energy > 1);
  let energy = state.energy;
  if (canBoost && !unlimitedEnergy) {
    energy = Math.max(0, energy - missile.energyDrainRate * safeDt);
  } else if (!canBoost) {
    energy = Math.min(missile.maxEnergy, energy + missile.energyDrainRate * 0.32 * safeDt);
  }

  const targetSpeed = canBoost ? missile.boostSpeed : missile.baseSpeed;
  const speed = damp(state.speed, targetSpeed, 4.2, safeDt);

  // Forward direction vector in right-handed Three.js space (-Z forward when yaw = 0)
  const cosPitch = Math.cos(pitch);
  const dirX = -Math.sin(yaw) * cosPitch;
  const dirY = Math.sin(pitch);
  const dirZ = -Math.cos(yaw) * cosPitch;

  // Apply arcade inertia smoothing to velocity
  const targetVx = dirX * speed;
  const targetVy = dirY * speed;
  const targetVz = dirZ * speed;
  const vx = damp(state.vx, targetVx, missile.inertia, safeDt);
  const vy = damp(state.vy, targetVy, missile.inertia, safeDt);
  const vz = damp(state.vz, targetVz, missile.inertia, safeDt);

  const x = state.x + vx * safeDt;
  let y = state.y + vy * safeDt;
  const z = state.z + vz * safeDt;

  // Soft ceiling clamp so players stay inside the atmospheric test corridor
  if (y > 165) {
    y = 165;
  }

  const groundY = groundHeightFn(x, z);
  const crashed = y <= groundY + 0.85;
  const alive = !crashed;

  return {
    state: {
      x,
      y: crashed ? groundY + 0.85 : y,
      z,
      vx,
      vy,
      vz,
      yaw,
      pitch,
      roll,
      speed,
      energy,
      launched: true,
      alive,
      boosting: canBoost,
    },
    crashed,
    speedRatio: clamp((speed - missile.baseSpeed * 0.6) / (missile.boostSpeed - missile.baseSpeed * 0.6), 0, 1),
  };
}

export function checkSphereHit(
  ax: number,
  ay: number,
  az: number,
  aRadius: number,
  bx: number,
  by: number,
  bz: number,
  bRadius: number
): boolean {
  const dx = ax - bx;
  const dy = ay - by;
  const dz = az - bz;
  const r = aRadius + bRadius;
  return dx * dx + dy * dy + dz * dz <= r * r;
}

export function calculateHitScore(basePoints: number, combo: number, boosting: boolean): number {
  const mult = 1 + Math.min(combo, 5) * 0.25;
  const boostBonus = boosting ? 1.15 : 1.0;
  return Math.round(basePoints * mult * boostBonus);
}

export function calculateMissionStars(
  score: number,
  elapsed: number,
  parTime: number,
  victory: boolean
): number {
  if (!victory) return 0;
  if (elapsed <= parTime * 1.1 && score >= 900) return 3;
  if (elapsed <= parTime * 1.55 || score >= 750) return 2;
  return 1;
}

export function calculateXpReward(baseXp: number, stars: number, victory: boolean): number {
  if (!victory) return Math.round(baseXp * 0.15);
  return Math.round(baseXp * (0.8 + stars * 0.25));
}

export function computeLevelFromXp(xp: number): { level: number; currentXp: number; nextXp: number } {
  const perLevel = 300;
  const level = Math.floor(Math.max(0, xp) / perLevel) + 1;
  const currentXp = Math.max(0, xp) % perLevel;
  return { level, currentXp, nextXp: perLevel };
}

export function getCompletedMissionCount(save: SaveData): number {
  return Object.values(save.missions).filter((m) => m.completed).length;
}

export function computeNewlyUnlockedMissiles(save: SaveData): MissileId[] {
  const completedCount = getCompletedMissionCount(save);
  const newlyUnlocked: MissileId[] = [];
  for (const id of MISSILE_ORDER) {
    if (save.unlockedMissiles.includes(id)) continue;
    const def = MISSILES[id];
    if (save.xp >= def.unlockXp || completedCount >= def.unlockMissions) {
      newlyUnlocked.push(id);
    }
  }
  return newlyUnlocked;
}

export function applyMissionCompletion(
  save: SaveData,
  missionId: string,
  score: number,
  elapsed: number,
  stars: number,
  xpEarned: number,
  victory: boolean
): { nextSave: SaveData; newlyUnlocked: MissileId[] } {
  const prev = save.missions[missionId] ?? {
    completed: false,
    bestScore: 0,
    bestTime: 0,
    stars: 0,
    attempts: 0,
  };
  const updatedMission = {
    completed: prev.completed || victory,
    bestScore: Math.max(prev.bestScore, score),
    bestTime:
      victory && (prev.bestTime === 0 || elapsed < prev.bestTime)
        ? Number(elapsed.toFixed(1))
        : prev.bestTime,
    stars: Math.max(prev.stars, stars),
    attempts: prev.attempts + 1,
  };
  const draft: SaveData = {
    ...save,
    xp: save.xp + xpEarned,
    missions: {
      ...save.missions,
      [missionId]: updatedMission,
    },
  };
  const newlyUnlocked = computeNewlyUnlockedMissiles(draft);
  if (newlyUnlocked.length > 0) {
    draft.unlockedMissiles = Array.from(new Set([...draft.unlockedMissiles, ...newlyUnlocked]));
  }
  return { nextSave: draft, newlyUnlocked };
}
