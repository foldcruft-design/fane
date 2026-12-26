import { useEffect, useRef, useState, type PointerEvent } from 'react';
import {
  ArrowLeft,
  Camera,
  ChevronLeft,
  ChevronRight,
  ChevronsUp,
  Cloud,
  Film,
  Hourglass,
  Map as MapIcon,
  Pause,
  Play,
  RotateCcw,
  Settings2,
  Sun,
  Warehouse,
  X,
} from 'lucide-react';
import { SettingsModal } from './components/SettingsModal';
import { GameEngine } from './game/systems/GameEngine';
import {
  createDefaultSave,
  loadSaveData,
  loadSettings,
  persistSaveData,
  persistSettings,
} from './game/systems/storage';
import { MAP_ORDER, MAPS, MISSILES, MISSILE_ORDER, LIVERIES } from './game/data/catalog';
import type { GameSettings, RangeHud, SandboxConfig, SaveData } from './game/types';
import './cockpit.css';

const initial: SandboxConfig = { mapId: 'desert_range', timeOfDay: 'dawn', weather: 'clear' };
const hours = ['dawn', 'day', 'dusk', 'night'] as const;
const skies = ['clear', 'haze', 'storm'] as const;
function cycle<T>(values: readonly T[], current: T, direction = 1) {
  return values[(values.indexOf(current) + direction + values.length) % values.length];
}
type View = 'sandbox' | 'hangar' | 'settings' | 'paused';

function Controls({
  engine,
  settings,
  hud,
  pause,
}: {
  engine: GameEngine;
  settings: GameSettings;
  hud: RangeHud;
  pause: () => void;
}) {
  const ru = settings.ui.language === 'ru';
  const knob = useRef<HTMLSpanElement>(null);
  const state = useRef({ id: -1, x: 0, y: 0, boost: false });
  const send = () => {
    const { x, y, boost } = state.current;
    engine.setTouchInput(x, y, boost);
  };
  const move = (e: PointerEvent<HTMLButtonElement>) => {
    const f = state.current;
    if (f.id !== e.pointerId) return;
    const rect = e.currentTarget.getBoundingClientRect();
    const x = (e.clientX - rect.left - rect.width / 2) / (rect.width * 0.36);
    const y = (e.clientY - rect.top - rect.height / 2) / (rect.width * 0.36);
    const len = Math.hypot(x, y);
    const out = Math.pow(Math.max(0, Math.min(1, (len - 0.08) / 0.92)), 1.55) / (len || 1);
    f.x = x * out;
    f.y = -y * out;
    if (knob.current)
      knob.current.style.transform =
        'translate(' +
        (x / Math.max(1, len)) * rect.width * 0.33 +
        'px,' +
        (y / Math.max(1, len)) * rect.width * 0.33 +
        'px)';
    send();
  };
  const reset = (e?: PointerEvent<HTMLButtonElement>) => {
    const f = state.current;
    if (e && e.pointerId !== f.id) return;
    f.id = -1;
    f.x = f.y = 0;
    if (knob.current) knob.current.style.transform = '';
    send();
  };
  useEffect(() => {
    const clear = () => {
      state.current.boost = false;
      reset();
      engine.setFocus(false);
    };
    window.addEventListener('blur', clear);
    return () => {
      window.removeEventListener('blur', clear);
      clear();
    };
  }, [engine]);
  function hold(onChange: (v: boolean) => void) {
    return {
      onPointerDown: (e: PointerEvent<HTMLButtonElement>) => {
        e.currentTarget.setPointerCapture(e.pointerId);
        onChange(true);
      },
      onLostPointerCapture: () => onChange(false),
      onPointerCancel: () => onChange(false),
      onPointerUp: () => onChange(false),
    };
  }
  return (
    <div className="flight" style={{ zoom: settings.ui.hudScale }}>
      <div className="rail">
        <div className="readouts">
          {ru ? 'ВЫС' : 'ALT'} <b>{hud.altitude}</b> {ru ? 'СКР' : 'SPD'} <b>{hud.speed}</b>{' '}
          {settings.graphics.showFps && hud.fps + ' FPS'}
        </div>
        <button aria-label={ru ? 'Камера' : 'Camera'} onClick={() => engine.cycleCamera()}>
          <Camera />
        </button>
        <button aria-label={ru ? 'Пауза' : 'Pause'} onClick={pause}>
          <Pause />
        </button>
      </div>
      <button
        className="stick"
        aria-label={ru ? 'Джойстик' : 'Stick'}
        style={{ width: 'clamp(94px,' + settings.controls.joystickSize * 31 + 'vmin,200px)' }}
        onPointerDown={(e) => {
          if (state.current.id !== -1) return;
          state.current.id = e.pointerId;
          e.currentTarget.setPointerCapture(e.pointerId);
          move(e);
        }}
        onPointerMove={move}
        onLostPointerCapture={reset}
        onPointerCancel={reset}
        onPointerUp={reset}
      >
        <span ref={knob} />
      </button>
      <div className="pedals">
        <button className={hud.focus ? 'lit' : ''} {...hold((v) => engine.setFocus(v))}>
          <Hourglass />
          {ru ? 'Замедление' : 'Slow motion'}
        </button>
        <button
          className={hud.boosting ? 'lit' : ''}
          {...hold((v) => {
            state.current.boost = v;
            send();
          })}
        >
          <ChevronsUp />
          {ru ? 'Ускорение' : 'Boost'}
        </button>
      </div>
    </div>
  );
}

export default function App() {
  const mount = useRef<HTMLDivElement>(null);
  const [engine, setEngine] = useState<GameEngine>();
  const [config, setConfig] = useState(initial);
  const [view, setView] = useState<View>('sandbox');
  const [settings, setSettings] = useState(loadSettings);
  const [save, setSave] = useState(loadSaveData);
  const [hud, setHud] = useState<RangeHud>();
  const [error, setError] = useState('');
  const [confirmReset, setConfirmReset] = useState(false);
  const ru = settings.ui.language === 'ru';
  const tr = (a: string, b: string) => (ru ? a : b);
  useEffect(() => {
    let game: GameEngine;
    try {
      game = new GameEngine(mount.current!, loadSettings(), loadSaveData(), {
        onHudUpdate: setHud,
        onSaveChange: setSave,
        onPauseRequest: () => {
          game.setScreen('paused');
          setView('paused');
        },
      });
      game.startSandbox(initial);
      setEngine(game);
    } catch (e) {
      console.error(e);
      setError('Не удалось запустить 3D. Проверьте поддержку WebGL 2.');
      return;
    }
    const hide = () => {
      if (document.hidden && document.body.dataset.state === 'playing' && game.inFlight()) {
        game.setScreen('paused');
        setView('paused');
      }
    };
    document.addEventListener('visibilitychange', hide);
    return () => {
      document.removeEventListener('visibilitychange', hide);
      game.dispose();
    };
  }, []);
  const show = (next: View) => {
    engine?.setScreen(next);
    setView(next);
    setConfirmReset(false);
  };
  const cabin = () => {
    engine?.returnToCabin();
    setView('sandbox');
    setConfirmReset(false);
  };
  const update = (patch: Partial<SandboxConfig>) => {
    setConfig({ ...config, ...patch });
    engine?.updateSandboxEnvironment(patch);
  };
  const change = (next: SaveData) => {
    setSave(next);
    persistSaveData(next);
    engine?.updateSave(next);
    if (view === 'sandbox') engine?.returnToCabin();
  };
  const choose = (dir: number) =>
    change({ ...save, selectedMissile: cycle(MISSILE_ORDER, save.selectedMissile, dir) });
  const model = MISSILES[save.selectedMissile];
  const map = MAPS[config.mapId];
  const selector = (
    <div className="selector">
      <button aria-label={tr('Предыдущая модель', 'Previous model')} onClick={() => choose(-1)}>
        <ChevronLeft />
      </button>
      <button onClick={() => choose(1)}>{model.name}</button>
      <button aria-label={tr('Следующая модель', 'Next model')} onClick={() => choose(1)}>
        <ChevronRight />
      </button>
    </div>
  );
  const inCabin = view === 'sandbox' && hud && !hud.launched;
  return (
    <main
      className="console-root"
      data-phase={
        view !== 'sandbox'
          ? view
          : hud?.cameraMode === 'replay'
            ? 'replay'
            : hud?.ended
              ? 'impact'
              : hud?.launched
                ? 'flight'
                : 'cabin'
      }
    >
      <div className="fixed inset-0" ref={mount} data-testid="game-canvas-mount" />
      {error && <div className="overlay">{error}</div>}
      {inCabin && (
        <div className="cockpit">
          <div className="canopy" />
          <div className="beam left" />
          <div className="beam right" />
          <header className="rail">
            <div className="brand">
              <i />
              IMPACT
            </div>
            <button onClick={() => show('hangar')}>
              <Warehouse />
              {tr('Ангар', 'Hangar')}
            </button>
            <button aria-label={tr('Настройки', 'Settings')} onClick={() => show('settings')}>
              <Settings2 />
            </button>
          </header>
          <div className="deck">
            <div className="display">
              <div className="status">
                <i />
                {tr('ГОТОВО', 'READY')}
                <span>
                  {tr('СЕКЦИИ', 'PANELS')} {hud.score}
                </span>
              </div>
              {selector}
            </div>
            <div className="location">
              <button onClick={() => update({ mapId: cycle(MAP_ORDER, config.mapId) })}>
                <MapIcon />
                {ru ? map.nameRu : map.nameEn}
              </button>
              <div>
                <button onClick={() => update({ timeOfDay: cycle(hours, config.timeOfDay) })}>
                  <Sun />
                  {
                    (ru ? ['Рассвет', 'День', 'Закат', 'Ночь'] : ['Dawn', 'Day', 'Dusk', 'Night'])[
                      hours.indexOf(config.timeOfDay)
                    ]
                  }
                </button>
                <button onClick={() => update({ weather: cycle(skies, config.weather) })}>
                  <Cloud />
                  {
                    (ru ? ['Ясно', 'Дымка', 'Шторм'] : ['Clear', 'Haze', 'Storm'])[
                      skies.indexOf(config.weather)
                    ]
                  }
                </button>
              </div>
            </div>
            <button className="launch" onClick={() => engine?.launchMissile()}>
              <Play fill="currentColor" />
              {tr('ПУСК', 'PLAY')}
            </button>
          </div>
          {hud.hits > 0 && (
            <button className="restore" onClick={() => setConfirmReset(true)}>
              <RotateCcw />
              {tr('Восстановить', 'Rebuild')}
            </button>
          )}
        </div>
      )}
      {view === 'hangar' && (
        <div className="showroom">
          <div className="rail">
            <button onClick={cabin}>
              <ArrowLeft />
              {tr('В кабину', 'Cockpit')}
            </button>
          </div>
          <div className="paint">
            {selector}
            <div>
              {LIVERIES.map((l) => (
                <button
                  key={l.id}
                  aria-label={ru ? l.nameRu : l.nameEn}
                  aria-pressed={save.selectedLiveries[model.id] === l.id}
                  style={{
                    background:
                      'linear-gradient(115deg,' +
                      l.primary +
                      ' 58%,' +
                      l.accent +
                      ' 59% 68%,' +
                      l.secondary +
                      ' 69%)',
                  }}
                  onClick={() =>
                    change({ ...save, selectedLiveries: { ...save.selectedLiveries, [model.id]: l.id } })
                  }
                />
              ))}
            </div>
          </div>
        </div>
      )}
      {view === 'settings' && (
        <SettingsModal
          settings={settings}
          onChange={(s) => {
            setSettings(s);
            persistSettings(s);
            engine?.updateSettings(s);
          }}
          onClose={cabin}
          onResetProgress={() => {
            if (
              window.confirm(
                tr('Сбросить сохранённый прогресс и окраски?', 'Reset saved progress and paints?'),
              )
            )
              change(createDefaultSave());
          }}
        />
      )}
      {view === 'sandbox' && hud?.launched && !hud.ended && engine && (
        <Controls pause={() => show('paused')} engine={engine} settings={settings} hud={hud} />
      )}
      {view === 'sandbox' && hud?.ended && (
        <div className="recap">
          {hud.cameraMode === 'replay' ? (
            <span>{tr('Повтор', 'Replay')}</span>
          ) : (
            <>
              <strong>{hud.impact}</strong>
              {hud.replayAvailable && (
                <button onClick={() => engine?.startReplay()}>
                  <Film />
                  {tr('Повтор', 'Replay')}
                </button>
              )}
            </>
          )}
          <button onClick={cabin}>
            <X />
            {tr('В кабину', 'Cockpit')}
          </button>
        </div>
      )}
      {(view === 'paused' || confirmReset) && (
        <div className="overlay" role="dialog" aria-modal="true">
          <div className="pausebox">
            {confirmReset ? (
              <>
                <strong>
                  {tr(
                    'Восстановить постройки и сбросить очки полигона?',
                    'Restore buildings and reset range score?',
                  )}
                </strong>
                <button
                  onClick={() => {
                    engine?.startSandbox(config);
                    setConfirmReset(false);
                  }}
                >
                  {tr('Восстановить', 'Rebuild')}
                </button>
                <button onClick={() => setConfirmReset(false)}>{tr('Отмена', 'Cancel')}</button>
              </>
            ) : (
              <>
                <button onClick={() => show('sandbox')}>
                  <Play />
                  {tr('Продолжить', 'Resume')}
                </button>
                <button onClick={cabin}>
                  <ArrowLeft />
                  {tr('В кабину', 'Cockpit')}
                </button>
              </>
            )}
          </div>
        </div>
      )}
    </main>
  );
}
