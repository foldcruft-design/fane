export type GameScreen =
  | 'title'
  | 'playing'
  | 'paused'
  | 'result'
  | 'hangar'
  | 'missions'
  | 'sandbox'
  | 'settings'
  | 'stats';

export type MissileId = 'scout' | 'vector' | 'storm' | 'titan' | 'phantom';
export type MapId = 'desert_range' | 'northern_facility' | 'island_complex';
export type CameraMode = 'pad' | 'chase' | 'nose' | 'free' | 'replay';
export type TimeOfDay = 'dawn' | 'day' | 'dusk' | 'night';
export type WeatherType = 'clear' | 'haze' | 'storm';
export type TargetKind = 'static' | 'robot' | 'drone' | 'energy_node' | 'ring' | 'threat_drone' | 'destructible';
export type GraphicsPreset = 'low' | 'medium' | 'high' | 'ultra';
export type Language = 'ru' | 'en';

export interface LiveryDef {
  id: string;
  nameRu: string;
  nameEn: string;
  primary: string;
  secondary: string;
  accent: string;
  metalness: number;
  roughness: number;
}

export interface MissileDef {
  id: MissileId;
  name: string;
  roleRu: string;
  roleEn: string;
  descRu: string;
  descEn: string;
  /** Arcade balance values 1..100 */
  speedStat: number;
  agilityStat: number;
  energyStat: number;
  stabilityStat: number;
  /** Actual arcade flight parameters */
  baseSpeed: number;
  boostSpeed: number;
  turnRate: number;
  inertia: number;
  maxEnergy: number;
  energyDrainRate: number;
  blastRadius: number;
  exhaustColor: string;
  smokeTint: string;
  /** Geometry silhouette parameters */
  length: number;
  radius: number;
  finSpan: number;
  finCount: number;
  hasCanards: boolean;
  hasSideBoosters: boolean;
  /** Unlock requirements */
  unlockXp: number;
  unlockMissions: number;
  defaultLivery: string;
}

export interface MapDef {
  id: MapId;
  nameRu: string;
  nameEn: string;
  descRu: string;
  descEn: string;
  playableRadius: number;
  groundColor: string;
  rockColor: string;
  skyDayTop: string;
  skyDayHorizon: string;
  fogDay: string;
  fogDensity: number;
  hasWater: boolean;
  waterLevel: number;
}

export interface MissionTargetSpec {
  id: string;
  kind: TargetKind;
  x: number;
  y: number; // height offset above ground (or absolute for flying/ring)
  z: number;
  radius: number;
  points: number;
  patrolRadius?: number;
  patrolSpeed?: number;
  ringYaw?: number;
  isBonus?: boolean;
}

export interface MissionDef {
  id: string;
  index: number;
  mapId: MapId;
  difficulty: 1 | 2 | 3;
  nameRu: string;
  nameEn: string;
  descRu: string;
  descEn: string;
  objectiveRu: string;
  objectiveEn: string;
  timeLimit: number;
  parTime: number;
  xpReward: number;
  requiredHits: number;
  timeOfDay: TimeOfDay;
  weather: WeatherType;
  targets: MissionTargetSpec[];
  isDefense?: boolean;
}

export interface GraphicsSettings {
  preset: GraphicsPreset;
  renderScale: number; // 0.6..1.0
  drawDistance: number; // 400..1200
  shadows: boolean;
  textureQuality: 'low' | 'high';
  particleQuality: 'low' | 'medium' | 'high';
  postEffects: boolean;
  fpsLimit: 30 | 60 | 120;
  showFps: boolean;
}

export interface ControlSettings {
  sensitivity: number; // 0.5..2.0
  joystickSize: number; // 0.7..1.4
  invertY: boolean;
  gyroEnabled: boolean;
  vibration: boolean;
}

export interface InterfaceSettings {
  language: Language;
  hudScale: number; // 0.8..1.2
  panelOpacity: number; // 0.6..1.0
  animations: boolean;
  muted: boolean;
}

export interface GameSettings {
  graphics: GraphicsSettings;
  controls: ControlSettings;
  ui: InterfaceSettings;
}

export interface MissionProgress {
  completed: boolean;
  bestScore: number;
  bestTime: number;
  stars: number;
  attempts: number;
}

export interface SaveData {
  xp: number;
  totalLaunches: number;
  totalHits: number;
  totalRings: number;
  totalPlayTime: number;
  selectedMissile: MissileId;
  selectedLiveries: Record<MissileId, string>;
  unlockedMissiles: MissileId[];
  missions: Record<string, MissionProgress>;
}

export interface SandboxConfig {
  mapId: MapId;
  timeOfDay: TimeOfDay;
  weather: WeatherType;
}

export interface ReplayFrame {
  t: number;
  x: number;
  y: number;
  z: number;
  qx: number;
  qy: number;
  qz: number;
  qw: number;
  boosting: boolean;
  speed: number;
}

export interface ProjectedMarker {
  id: string;
  x: number; // 0..1 screen normalized
  y: number;
  dist: number;
  kind: TargetKind;
  onScreen: boolean;
}

export interface HudSnapshot {
  screen: GameScreen;
  mode: 'mission' | 'sandbox';
  launched: boolean;
  missionId: string | null;
  missionName: string;
  missionObjective: string;
  missileId: MissileId;
  cameraMode: CameraMode;
  speed: number;
  altitude: number;
  energy: number;
  maxEnergy: number;
  timeRemaining: number;
  elapsed: number;
  score: number;
  hits: number;
  requiredHits: number;
  combo: number;
  boosting: boolean;
  fps: number;
  replayAvailable: boolean;
  replayProgress: number;
  replaySpeed: number;
  sandboxObjectCount: number;
  markers: ProjectedMarker[];
  activeToast: string | null;
}

export interface ResultSnapshot {
  victory: boolean;
  reason: 'complete' | 'timeout' | 'crashed' | 'base_breached';
  missionId: string | null;
  missionName: string;
  score: number;
  bestScore: number;
  elapsed: number;
  hits: number;
  requiredHits: number;
  stars: number;
  xpEarned: number;
  newlyUnlocked: MissileId[];
  replayAvailable: boolean;
}

export interface FlightInput {
  yaw: number;   // -1 left .. +1 right
  pitch: number; // -1 down .. +1 up
  boost: boolean;
}

export interface FlightState {
  x: number;
  y: number;
  z: number;
  vx: number;
  vy: number;
  vz: number;
  yaw: number;
  pitch: number;
  roll: number;
  speed: number;
  energy: number;
  launched: boolean;
  alive: boolean;
  boosting: boolean;
}

export interface RangeHud {
  launched: boolean;
  ended: boolean;
  focus: boolean;
  impact: string|null;
  fps: number;
  score: number;
  hits: number;
  elapsed: number;
  speed: number;
  altitude: number;
  boosting: boolean;
  cameraMode: CameraMode;
  replayAvailable: boolean;
}
