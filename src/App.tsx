import { useCallback, useEffect, useRef, useState } from 'react';
import { HangarPanel } from './components/HangarPanel';
import { HudOverlay } from './components/HudOverlay';
import { MissionsModal } from './components/MissionsModal';
import { PauseModal, ResultModal } from './components/ResultModal';
import { SandboxPanel } from './components/SandboxPanel';
import { SettingsModal } from './components/SettingsModal';
import { StatsModal } from './components/StatsModal';
import { TitleScreen } from './components/TitleScreen';
import { MISSIONS } from './game/data/catalog';
import { GameEngine } from './game/systems/GameEngine';
import {
  createDefaultSave,
  loadSaveData,
  loadSettings,
  persistSaveData,
  persistSettings,
} from './game/systems/storage';
import type {
  GameScreen,
  GameSettings,
  HudSnapshot,
  MissileId,
  ResultSnapshot,
  SandboxConfig,
  SaveData,
  TargetKind,
} from './game/types';

const EMPTY_HUD: HudSnapshot = {
  screen: 'title',
  mode: 'mission',
  launched: false,
  missionId: null,
  missionName: '',
  missionObjective: '',
  missileId: 'vector',
  cameraMode: 'pad',
  speed: 0,
  altitude: 0,
  energy: 100,
  maxEnergy: 100,
  timeRemaining: 70,
  elapsed: 0,
  score: 0,
  hits: 0,
  requiredHits: 3,
  combo: 0,
  boosting: false,
  fps: 60,
  replayAvailable: false,
  replayProgress: 0,
  replaySpeed: 0.4,
  sandboxObjectCount: 0,
  markers: [],
  activeToast: null,
};

export default function App() {
  const mountRef = useRef<HTMLDivElement | null>(null);
  const engineRef = useRef<GameEngine | null>(null);

  const [save, setSave] = useState<SaveData>(() => loadSaveData());
  const [settings, setSettings] = useState<GameSettings>(() => loadSettings());
  const [screen, setScreen] = useState<GameScreen>('title');
  const [hud, setHud] = useState<HudSnapshot>(EMPTY_HUD);
  const [result, setResult] = useState<ResultSnapshot | null>(null);
  const [sandboxConfig, setSandboxConfig] = useState<SandboxConfig>({
    mapId: 'desert_range',
    timeOfDay: 'day',
    weather: 'clear',
  });

  // Mount isolated Three.js canvas once
  useEffect(() => {
    const mount = mountRef.current;
    if (!mount) return;
    const initSave = loadSaveData();
    const initSettings = loadSettings();
    const engine = new GameEngine(mount, initSettings, initSave, {
      onHudUpdate: (snap) => setHud(snap),
      onResult: (res, nextSave) => {
        setResult(res);
        setSave(nextSave);
        setScreen('result');
      },
      onPauseRequest: () => {
        engine.setScreen('paused');
        setScreen('paused');
      },
      onSaveChange: (nextSave) => setSave(nextSave),
    });
    engineRef.current = engine;

    // Support ?autostart=1 to jump directly into Mission 1
    const params = new URLSearchParams(window.location.search);
    if (params.get('autostart') === '1') {
      engine.startMission(MISSIONS[0].id);
      setScreen('playing');
    }

    return () => {
      engine.dispose();
      engineRef.current = null;
    };
  }, []);

  // Keyboard Enter/Space handshake on Title Screen
  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if (screen === 'title' && (e.code === 'Enter' || e.code === 'Space')) {
        e.preventDefault();
        engineRef.current?.playUiClick();
        engineRef.current?.startMission(MISSIONS[0].id);
        setScreen('playing');
      }
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [screen]);

  const navigate = useCallback((next: GameScreen) => {
    engineRef.current?.playUiClick();
    engineRef.current?.setScreen(next);
    setScreen(next);
  }, []);

  const startMission = useCallback((missionId: string) => {
    engineRef.current?.playUiClick();
    setResult(null);
    engineRef.current?.startMission(missionId);
    setScreen('playing');
  }, []);

  const openSandbox = useCallback(() => {
    engineRef.current?.playUiClick();
    engineRef.current?.startSandbox(sandboxConfig);
    setScreen('sandbox');
  }, [sandboxConfig]);

  const handleSelectMissile = useCallback(
    (id: MissileId) => {
      if (!save.unlockedMissiles.includes(id)) return;
      const next = { ...save, selectedMissile: id };
      setSave(next);
      persistSaveData(next);
      engineRef.current?.playUiClick();
      engineRef.current?.updateSave(next);
    },
    [save]
  );

  const handleSelectLivery = useCallback(
    (missileId: MissileId, liveryId: string) => {
      const next = {
        ...save,
        selectedLiveries: { ...save.selectedLiveries, [missileId]: liveryId },
      };
      setSave(next);
      persistSaveData(next);
      engineRef.current?.playUiClick();
      engineRef.current?.updateSave(next);
    },
    [save]
  );

  const handleSettingsChange = useCallback((next: GameSettings) => {
    setSettings(next);
    persistSettings(next);
    engineRef.current?.updateSettings(next);
  }, []);

  const handleResetProgress = useCallback(() => {
    const fresh = createDefaultSave();
    setSave(fresh);
    persistSaveData(fresh);
    engineRef.current?.updateSave(fresh);
    engineRef.current?.playUiClick();
  }, []);

  const handleSandboxConfig = useCallback(
    (partial: Partial<SandboxConfig>) => {
      const next = { ...sandboxConfig, ...partial };
      setSandboxConfig(next);
      engineRef.current?.updateSandboxEnvironment(partial);
    },
    [sandboxConfig]
  );

  const handleDeploy = useCallback((kind: TargetKind) => {
    engineRef.current?.deploySandboxObject(kind);
  }, []);

  const currentMissionIdx = result?.missionId
    ? MISSIONS.findIndex((m) => m.id === result.missionId)
    : -1;
  const nextMission = currentMissionIdx >= 0 && currentMissionIdx < MISSIONS.length - 1
    ? MISSIONS[currentMissionIdx + 1]
    : null;

  return (
    <div className="relative w-full h-full overflow-hidden bg-[#0b0e0f]">
      {/* Isolated WebGL mount container */}
      <div
        ref={mountRef}
        data-testid="game-canvas-mount"
        className="fixed inset-0 w-full h-full z-0"
      />

      {screen === 'title' && (
        <TitleScreen
          lang={settings.ui.language}
          onStart={() => startMission(MISSIONS[0].id)}
          onMissions={() => navigate('missions')}
          onHangar={() => navigate('hangar')}
          onSandbox={openSandbox}
          onStats={() => navigate('stats')}
          onSettings={() => navigate('settings')}
        />
      )}

      {screen === 'hangar' && (
        <HangarPanel
          lang={settings.ui.language}
          save={save}
          onSelectMissile={handleSelectMissile}
          onSelectLivery={handleSelectLivery}
          onBack={() => navigate('title')}
          onLaunch={() => startMission(MISSIONS[0].id)}
        />
      )}

      {screen === 'missions' && (
        <MissionsModal
          lang={settings.ui.language}
          save={save}
          onSelectMission={startMission}
          onClose={() => navigate('title')}
        />
      )}

      {screen === 'settings' && (
        <SettingsModal
          settings={settings}
          onChange={handleSettingsChange}
          onResetProgress={handleResetProgress}
          onClose={() => navigate('title')}
        />
      )}

      {screen === 'stats' && (
        <StatsModal
          lang={settings.ui.language}
          save={save}
          onClose={() => navigate('title')}
        />
      )}

      {(screen === 'playing' || screen === 'sandbox') && (
        <HudOverlay
          hud={hud}
          settings={settings}
          onLaunch={() => engineRef.current?.launchMissile()}
          onCycleCamera={() => engineRef.current?.cycleCamera()}
          onPause={() => {
            engineRef.current?.setScreen('paused');
            setScreen('paused');
          }}
          onRestart={() => engineRef.current?.restartCurrent()}
          onToggleMute={() =>
            handleSettingsChange({
              ...settings,
              ui: { ...settings.ui, muted: !settings.ui.muted },
            })
          }
          onTouchInput={(yaw, pitch, boost) =>
            engineRef.current?.setTouchInput(yaw, pitch, boost)
          }
          onReplaySpeed={(spd) => engineRef.current?.setReplaySpeed(spd)}
          onExitReplay={() => {
            engineRef.current?.exitReplay();
            if (result) setScreen('result');
          }}
        />
      )}

      {screen === 'sandbox' && (
        <SandboxPanel
          lang={settings.ui.language}
          config={sandboxConfig}
          selectedMissile={save.selectedMissile}
          objectCount={hud.sandboxObjectCount}
          onConfigChange={handleSandboxConfig}
          onSelectMissile={(id) => {
            const next = { ...save, selectedMissile: id };
            setSave(next);
            persistSaveData(next);
            engineRef.current?.updateSave(next);
            engineRef.current?.startSandbox(sandboxConfig);
          }}
          onDeploy={handleDeploy}
          onClear={() => engineRef.current?.clearSandboxObjects()}
          onBack={() => navigate('title')}
        />
      )}

      {screen === 'paused' && (
        <PauseModal
          lang={settings.ui.language}
          onResume={() => navigate(hud.mode === 'sandbox' ? 'sandbox' : 'playing')}
          onRestart={() => {
            engineRef.current?.restartCurrent();
            setScreen(hud.mode === 'sandbox' ? 'sandbox' : 'playing');
          }}
          onMenu={() => navigate('title')}
        />
      )}

      {screen === 'result' && result && (
        <ResultModal
          lang={settings.ui.language}
          result={result}
          hasNextMission={Boolean(nextMission)}
          onRetry={() => {
            if (result.missionId) startMission(result.missionId);
            else startMission(MISSIONS[0].id);
          }}
          onNext={() => {
            if (nextMission) startMission(nextMission.id);
          }}
          onReplay={() => {
            engineRef.current?.startReplay();
            setScreen('playing');
          }}
          onMenu={() => navigate('title')}
        />
      )}
    </div>
  );
}
