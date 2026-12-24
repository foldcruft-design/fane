import { MISSILES, MISSILE_ORDER } from '../data/catalog';
import type { GameSettings, GraphicsPreset, MissileId, SaveData } from '../types';

const SAVE_KEY = 'impact_missile_ops_save_v1';
const SETTINGS_KEY = 'impact_missile_ops_settings_v1';

export function createDefaultSave(): SaveData {
  const selectedLiveries = {} as Record<MissileId, string>;
  for (const id of MISSILE_ORDER) {
    selectedLiveries[id] = MISSILES[id].defaultLivery;
  }
  return {
    xp: 0,
    totalLaunches: 0,
    totalHits: 0,
    totalRings: 0,
    totalPlayTime: 0,
    selectedMissile: 'vector',
    selectedLiveries,
    unlockedMissiles: ['scout', 'vector', 'storm'],
    missions: {},
  };
}

export function createPresetGraphics(preset: GraphicsPreset): GameSettings['graphics'] {
  switch (preset) {
    case 'low':
      return {
        preset: 'low',
        renderScale: 0.7,
        drawDistance: 520,
        shadows: false,
        textureQuality: 'low',
        particleQuality: 'low',
        postEffects: false,
        fpsLimit: 60,
        showFps: false,
      };
    case 'medium':
      return {
        preset: 'medium',
        renderScale: 0.85,
        drawDistance: 720,
        shadows: true,
        textureQuality: 'high',
        particleQuality: 'medium',
        postEffects: true,
        fpsLimit: 60,
        showFps: false,
      };
    case 'ultra':
      return {
        preset: 'ultra',
        renderScale: 1.0,
        drawDistance: 1100,
        shadows: true,
        textureQuality: 'high',
        particleQuality: 'high',
        postEffects: true,
        fpsLimit: 120,
        showFps: false,
      };
    case 'high':
    default:
      return {
        preset: 'high',
        renderScale: 1.0,
        drawDistance: 920,
        shadows: true,
        textureQuality: 'high',
        particleQuality: 'high',
        postEffects: true,
        fpsLimit: 60,
        showFps: false,
      };
  }
}

export function createDefaultSettings(): GameSettings {
  return {
    graphics: createPresetGraphics('high'),
    controls: {
      sensitivity: 1.0,
      joystickSize: 1.0,
      invertY: false,
      gyroEnabled: false,
      vibration: true,
    },
    ui: {
      language: 'ru',
      hudScale: 1.0,
      panelOpacity: 0.92,
      animations: true,
      muted: false,
    },
  };
}

export function loadSaveData(): SaveData {
  const def = createDefaultSave();
  try {
    const raw = window.localStorage.getItem(SAVE_KEY);
    if (!raw) return def;
    const parsed = JSON.parse(raw) as Partial<SaveData>;
    const unlocked = Array.isArray(parsed.unlockedMissiles)
      ? parsed.unlockedMissiles.filter((id): id is MissileId => MISSILE_ORDER.includes(id))
      : def.unlockedMissiles;
    if (!unlocked.includes('scout')) unlocked.push('scout');
    if (!unlocked.includes('vector')) unlocked.push('vector');
    if (!unlocked.includes('storm')) unlocked.push('storm');
    const selectedMissile: MissileId =
      parsed.selectedMissile && unlocked.includes(parsed.selectedMissile)
        ? parsed.selectedMissile
        : def.selectedMissile;
    return {
      xp: typeof parsed.xp === 'number' && Number.isFinite(parsed.xp) ? Math.max(0, parsed.xp) : 0,
      totalLaunches: Number(parsed.totalLaunches) || 0,
      totalHits: Number(parsed.totalHits) || 0,
      totalRings: Number(parsed.totalRings) || 0,
      totalPlayTime: Number(parsed.totalPlayTime) || 0,
      selectedMissile,
      selectedLiveries: { ...def.selectedLiveries, ...(parsed.selectedLiveries || {}) },
      unlockedMissiles: Array.from(new Set(unlocked)),
      missions: parsed.missions && typeof parsed.missions === 'object' ? parsed.missions : {},
    };
  } catch {
    return def;
  }
}

export function persistSaveData(save: SaveData): void {
  try {
    window.localStorage.setItem(SAVE_KEY, JSON.stringify(save));
  } catch {
    // ignore storage quota errors
  }
}

export function loadSettings(): GameSettings {
  const def = createDefaultSettings();
  try {
    const raw = window.localStorage.getItem(SETTINGS_KEY);
    if (!raw) return def;
    const parsed = JSON.parse(raw) as Partial<GameSettings>;
    return {
      graphics: { ...def.graphics, ...(parsed.graphics || {}) },
      controls: { ...def.controls, ...(parsed.controls || {}) },
      ui: { ...def.ui, ...(parsed.ui || {}) },
    };
  } catch {
    return def;
  }
}

export function persistSettings(settings: GameSettings): void {
  try {
    window.localStorage.setItem(SETTINGS_KEY, JSON.stringify(settings));
  } catch {
    // ignore
  }
}
