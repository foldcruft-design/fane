import { useRef, useState } from 'react';
import { Camera, Pause, RotateCcw, Volume2, VolumeX, Flame, Play, X } from 'lucide-react';
import { t } from '../game/i18n';
import type { CameraMode, GameSettings, HudSnapshot } from '../game/types';

interface HudOverlayProps {
  hud: HudSnapshot;
  settings: GameSettings;
  onLaunch: () => void;
  onCycleCamera: () => void;
  onPause: () => void;
  onRestart: () => void;
  onToggleMute: () => void;
  onTouchInput: (yaw: number, pitch: number, boost: boolean) => void;
  onReplaySpeed: (speed: number) => void;
  onExitReplay: () => void;
}

const CAM_LABEL_KEY: Record<CameraMode, 'camPad' | 'camChase' | 'camNose' | 'camFree' | 'camReplay'> = {
  pad: 'camPad',
  chase: 'camChase',
  nose: 'camNose',
  free: 'camFree',
  replay: 'camReplay',
};

export function HudOverlay({
  hud,
  settings,
  onLaunch,
  onCycleCamera,
  onPause,
  onRestart,
  onToggleMute,
  onTouchInput,
  onReplaySpeed,
  onExitReplay,
}: HudOverlayProps) {
  const lang = settings.ui.language;
  const padRef = useRef<HTMLDivElement | null>(null);
  const [knob, setKnob] = useState({ x: 0, y: 0 });
  const boostHeld = useRef(false);
  const joyVec = useRef({ x: 0, y: 0 });

  const updateTouch = (clientX: number, clientY: number) => {
    const el = padRef.current;
    if (!el) return;
    const rect = el.getBoundingClientRect();
    const cx = rect.left + rect.width / 2;
    const cy = rect.top + rect.height / 2;
    const maxR = rect.width * 0.36;
    const dx = clientX - cx;
    const dy = clientY - cy;
    const len = Math.hypot(dx, dy);
    const scale = len > maxR ? maxR / len : 1;
    const kx = dx * scale;
    const ky = dy * scale;
    setKnob({ x: kx, y: ky });
    joyVec.current = { x: kx / maxR, y: -ky / maxR };
    onTouchInput(joyVec.current.x, joyVec.current.y, boostHeld.current);
  };

  const resetStick = () => {
    setKnob({ x: 0, y: 0 });
    joyVec.current = { x: 0, y: 0 };
    onTouchInput(0, 0, boostHeld.current);
  };

  const energyPct = Math.max(0, Math.min(100, (hud.energy / Math.max(1, hud.maxEnergy)) * 100));
  const joyPx = Math.round(108 * settings.controls.joystickSize);

  return (
    <div
      className="fixed inset-0 z-10 pointer-events-none flex flex-col justify-between p-3.5 md:p-5"
      style={{ fontSize: `${Math.round(14 * settings.ui.hudScale)}px` }}
    >
      {/* Projected 3D Target Markers */}
      {hud.cameraMode !== 'replay' &&
        hud.markers.map((m) => {
          const isRing = m.kind === 'ring';
          const isThreat = m.kind === 'threat_drone';
          const isEnergy = m.kind === 'energy_node';
          const stroke = isThreat ? '#ef4444' : isEnergy ? '#38bdf8' : '#e2a447';
          return (
            <div
              key={m.id}
              className="fixed pointer-events-none -translate-x-1/2 -translate-y-1/2 flex flex-col items-center"
              style={{ left: `${m.x * 100}%`, top: `${m.y * 100}%` }}
            >
              <svg viewBox="0 0 28 28" className="w-6 h-6" aria-hidden="true">
                {isRing ? (
                  <circle cx="14" cy="14" r="9" fill="none" stroke={stroke} strokeWidth="2" />
                ) : (
                  <polygon
                    points="14,3 25,14 14,25 3,14"
                    fill="none"
                    stroke={stroke}
                    strokeWidth="2"
                  />
                )}
                <circle cx="14" cy="14" r="2" fill={stroke} />
              </svg>
              <span className="hud-num text-[10px] leading-none text-[#f2f5f4] mt-0.5">
                {m.dist}m
              </span>
            </div>
          );
        })}

      {/* Center subtle flight reticle when airborne */}
      {hud.launched && hud.cameraMode !== 'replay' && hud.cameraMode !== 'pad' && (
        <div className="fixed left-1/2 top-1/2 -translate-x-1/2 -translate-y-1/2 pointer-events-none opacity-65">
          <svg viewBox="0 0 48 48" className="w-10 h-10" aria-hidden="true">
            <line x1="8" y1="24" x2="18" y2="24" stroke="#e8ecea" strokeWidth="1.5" />
            <line x1="30" y1="24" x2="40" y2="24" stroke="#e8ecea" strokeWidth="1.5" />
            <line x1="24" y1="10" x2="24" y2="18" stroke="#e8ecea" strokeWidth="1.5" />
            <line x1="24" y1="30" x2="24" y2="38" stroke="#e8ecea" strokeWidth="1.5" />
            <circle cx="24" cy="24" r="1.8" fill="#d99b3e" />
          </svg>
        </div>
      )}

      {/* Top Row: Objective & Utility Icons */}
      <div className="flex items-start justify-between gap-3">
        {/* Top-Left Mission Cluster */}
        <div className="koto-panel-subtle rounded-md px-3.5 py-2.5 min-w-[180px] max-w-[300px]">
          <div className="text-[10px] font-mono tracking-widest uppercase text-[#d99b3e]">
            {hud.missionName}
          </div>
          <div className="text-xs text-[#d6dfdc] truncate mt-0.5">
            {hud.missionObjective}
          </div>
          {hud.mode === 'mission' && (
            <div className="flex items-center gap-4 mt-1.5 hud-num text-xs">
              <span>
                <span className="text-[#8e9e98] mr-1">{t(lang, 'targets')}:</span>
                <strong className="text-[#eef2f0]">{hud.hits}/{hud.requiredHits}</strong>
              </span>
              <span>
                <span className="text-[#8e9e98] mr-1">{t(lang, 'time')}:</span>
                <strong className={hud.timeRemaining <= 12 ? 'text-[#ef4444]' : 'text-[#eef2f0]'}>
                  {hud.timeRemaining}s
                </strong>
              </span>
              <span>
                <span className="text-[#8e9e98] mr-1">{t(lang, 'score')}:</span>
                <strong className="text-[#e2a447]">{hud.score}</strong>
              </span>
            </div>
          )}
        </div>

        {/* Top-Right Compact Utility Controls */}
        <div className="flex items-center gap-1.5 pointer-events-auto">
          {settings.graphics.showFps && (
            <div className="koto-panel-subtle rounded-md px-2.5 h-9 flex items-center hud-num text-[11px] text-[#9eb0aa]">
              {hud.fps} FPS
            </div>
          )}
          <button
            type="button"
            tabIndex={-1}
            aria-label={t(lang, 'camChase')}
            onClick={(e) => {
              e.currentTarget.blur();
              onCycleCamera();
            }}
            className="koto-btn h-9 px-2.5 rounded-md text-xs text-[#e0e6e3] flex items-center gap-1.5 cursor-pointer whitespace-nowrap"
          >
            <Camera className="w-3.5 h-3.5 text-[#d99b3e]" />
            <span className="hidden sm:inline">{t(lang, CAM_LABEL_KEY[hud.cameraMode])}</span>
          </button>
          <button
            type="button"
            tabIndex={-1}
            aria-label={t(lang, 'sound')}
            onClick={(e) => {
              e.currentTarget.blur();
              onToggleMute();
            }}
            className="koto-btn w-9 h-9 rounded-md flex items-center justify-center text-[#dce4e1] cursor-pointer"
          >
            {settings.ui.muted ? <VolumeX className="w-4 h-4 text-[#9aa8a3]" /> : <Volume2 className="w-4 h-4" />}
          </button>
          <button
            type="button"
            tabIndex={-1}
            aria-label={t(lang, 'restart')}
            onClick={(e) => {
              e.currentTarget.blur();
              onRestart();
            }}
            className="koto-btn w-9 h-9 rounded-md flex items-center justify-center text-[#dce4e1] cursor-pointer"
          >
            <RotateCcw className="w-4 h-4" />
          </button>
          <button
            type="button"
            tabIndex={-1}
            aria-label={t(lang, 'pause')}
            onClick={(e) => {
              e.currentTarget.blur();
              onPause();
            }}
            className="koto-btn w-9 h-9 rounded-md flex items-center justify-center text-[#dce4e1] cursor-pointer"
          >
            <Pause className="w-4 h-4" />
          </button>
        </div>
      </div>

      {/* Transient center-top feedback toast (hit / ring pass) */}
      {hud.activeToast && (
        <div className="fixed top-20 left-1/2 -translate-x-1/2 pointer-events-none koto-panel px-4 py-1.5 rounded-md text-xs font-display tracking-wider uppercase text-[#f0be67]">
          {hud.activeToast}
        </div>
      )}

      {/* Pre-Launch Ignition CTA */}
      {!hud.launched && hud.cameraMode !== 'replay' && (
        <div className="pointer-events-auto self-center mt-auto mb-6 flex flex-col items-center gap-2">
          <button
            type="button"
            data-launch="true"
            onClick={onLaunch}
            className="koto-btn-primary h-12 px-9 rounded-md font-display font-bold text-base tracking-widest uppercase flex items-center gap-2.5 cursor-pointer"
          >
            <Play className="w-4 h-4 fill-current" />
            <span>{t(lang, 'launch')}</span>
          </button>
          <span className="hud-num text-[11px] text-[#eef2f0] bg-black/55 px-2.5 py-0.5 rounded">
            {t(lang, 'launchHint')}
          </span>
        </div>
      )}

      {/* Replay Slow-Mo Controls */}
      {hud.cameraMode === 'replay' && (
        <div className="pointer-events-auto self-center koto-panel rounded-md px-4 py-2.5 flex items-center gap-3">
          <span className="text-[11px] font-mono uppercase tracking-wider text-[#d99b3e]">
            {t(lang, 'replaySlow')}
          </span>
          {[0.25, 0.5, 1.0].map((spd) => (
            <button
              key={spd}
              type="button"
              onClick={() => onReplaySpeed(spd)}
              className={`h-8 px-2.5 rounded text-xs font-mono cursor-pointer ${
                hud.replaySpeed === spd ? 'koto-btn-primary font-semibold' : 'koto-btn text-[#dce4e1]'
              }`}
            >
              {spd}x
            </button>
          ))}
          <div className="w-24 h-1.5 rounded bg-white/15 overflow-hidden">
            <div className="h-full bg-[#d99b3e]" style={{ width: `${Math.round(hud.replayProgress * 100)}%` }} />
          </div>
          <button
            type="button"
            onClick={onExitReplay}
            className="koto-btn h-8 px-2.5 rounded text-xs flex items-center gap-1 cursor-pointer"
          >
            <X className="w-3.5 h-3.5" />
            <span>{t(lang, 'replayExit')}</span>
          </button>
        </div>
      )}

      {/* Bottom Row: Telemetry Cluster + Mobile Touch Controls */}
      {hud.cameraMode !== 'replay' && (
        <div className="flex items-end justify-between gap-4">
          {/* Left side: Virtual Joystick for touch/mobile */}
          <div className="flex items-end gap-4">
            {hud.launched && (
              <div
                ref={padRef}
                onPointerDown={(e) => {
                  e.currentTarget.setPointerCapture(e.pointerId);
                  updateTouch(e.clientX, e.clientY);
                }}
                onPointerMove={(e) => {
                  if (e.buttons === 0 && e.pointerType === 'mouse') return;
                  updateTouch(e.clientX, e.clientY);
                }}
                onPointerUp={resetStick}
                onPointerCancel={resetStick}
                className="pointer-events-auto relative rounded-full border border-[#c4d2cc]/25 bg-[#0e1414]/65 touch-none md:opacity-75 md:hover:opacity-100 transition-opacity"
                style={{ width: joyPx, height: joyPx }}
                aria-label="Flight Steering Joystick"
              >
                <div className="absolute inset-3 rounded-full border border-dashed border-[#c4d2cc]/15" />
                <div
                  className="absolute left-1/2 top-1/2 rounded-full bg-[#d99b3e] border border-[#ffe4b5] shadow-md"
                  style={{
                    width: 34,
                    height: 34,
                    transform: `translate(calc(-50% + ${knob.x}px), calc(-50% + ${knob.y}px))`,
                  }}
                />
              </div>
            )}

            {/* Compact Speed / Alt / Energy readout */}
            <div className="koto-panel-subtle rounded-md px-3.5 py-2 flex items-center gap-4">
              <div>
                <div className="text-[9px] font-mono uppercase tracking-wider text-[#90a09a]">
                  {t(lang, 'speed')}
                </div>
                <div className="hud-num text-xl font-semibold text-[#eef2f0] leading-tight">
                  {hud.speed}
                  <span className="text-[10px] text-[#90a09a] ml-1">km/h</span>
                </div>
              </div>
              <div className="w-px h-7 bg-white/10" />
              <div>
                <div className="text-[9px] font-mono uppercase tracking-wider text-[#90a09a]">
                  {t(lang, 'alt')}
                </div>
                <div className="hud-num text-xl font-semibold text-[#eef2f0] leading-tight">
                  {hud.altitude}
                  <span className="text-[10px] text-[#90a09a] ml-1">m</span>
                </div>
              </div>
              <div className="w-px h-7 bg-white/10 hidden sm:block" />
              <div className="hidden sm:block w-24">
                <div className="flex justify-between text-[9px] font-mono uppercase tracking-wider text-[#90a09a] mb-1">
                  <span>{t(lang, 'energy')}</span>
                  <span>{Math.round(energyPct)}%</span>
                </div>
                <div className="h-2 rounded-sm bg-white/10 overflow-hidden">
                  <div
                    className={`h-full transition-[width] duration-75 ${
                      hud.boosting ? 'bg-[#ffb74d]' : 'bg-[#d99b3e]'
                    }`}
                    style={{ width: `${energyPct}%` }}
                  />
                </div>
              </div>
            </div>
          </div>

          {/* Right side: Boost button */}
          {hud.launched && (
            <button
              type="button"
              onPointerDown={(e) => {
                e.currentTarget.setPointerCapture(e.pointerId);
                boostHeld.current = true;
                onTouchInput(joyVec.current.x, joyVec.current.y, true);
              }}
              onPointerUp={() => {
                boostHeld.current = false;
                onTouchInput(joyVec.current.x, joyVec.current.y, false);
              }}
              onPointerCancel={() => {
                boostHeld.current = false;
                onTouchInput(joyVec.current.x, joyVec.current.y, false);
              }}
              className={`pointer-events-auto h-14 px-5 rounded-md font-display font-semibold text-xs tracking-wider uppercase flex items-center gap-2 cursor-pointer ${
                hud.boosting ? 'koto-btn-primary' : 'koto-btn text-[#e8ecea]'
              }`}
            >
              <Flame className="w-4 h-4 text-[#f59e0b]" />
              <span>{t(lang, 'boostLabel')}</span>
            </button>
          )}
        </div>
      )}
    </div>
  );
}
