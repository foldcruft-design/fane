import { useState } from 'react';
import { X } from 'lucide-react';
import { t } from '../game/i18n';
import { createPresetGraphics } from '../game/systems/storage';
import type { GameSettings, GraphicsPreset, Language } from '../game/types';

interface SettingsModalProps {
  settings: GameSettings;
  onChange: (next: GameSettings) => void;
  onResetProgress: () => void;
  onClose: () => void;
}

export function SettingsModal({ settings, onChange, onResetProgress, onClose }: SettingsModalProps) {
  const [tab, setTab] = useState<'graphics' | 'controls' | 'interface'>('graphics');
  const lang = settings.ui.language;

  const updateGraphics = (patch: Partial<GameSettings['graphics']>) =>
    onChange({ ...settings, graphics: { ...settings.graphics, ...patch } });
  const updateControls = (patch: Partial<GameSettings['controls']>) =>
    onChange({ ...settings, controls: { ...settings.controls, ...patch } });
  const updateUi = (patch: Partial<GameSettings['ui']>) =>
    onChange({ ...settings, ui: { ...settings.ui, ...patch } });

  return (
    <div className="fixed inset-0 z-30 flex items-center justify-center p-4 bg-black/55">
      <div className="koto-panel rounded-lg w-full max-w-xl max-h-[85vh] flex flex-col overflow-hidden">
        <div className="flex items-center justify-between px-5 py-4 border-b border-white/10">
          <h2 className="font-display font-bold text-xl tracking-wide text-[#eef2f0]">
            {t(lang, 'settings')}
          </h2>
          <button
            type="button"
            onClick={onClose}
            aria-label={t(lang, 'close')}
            className="koto-btn w-9 h-9 rounded-md flex items-center justify-center cursor-pointer"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        {/* Tabs */}
        <div className="flex gap-1.5 px-5 pt-3 border-b border-white/10 pb-3">
          {(
            [
              ['graphics', 'tabGraphics'],
              ['controls', 'tabControls'],
              ['interface', 'tabInterface'],
            ] as const
          ).map(([id, label]) => (
            <button
              key={id}
              type="button"
              onClick={() => setTab(id)}
              className={`h-8 px-3.5 rounded text-xs font-medium cursor-pointer ${
                tab === id ? 'koto-btn-primary font-semibold' : 'koto-btn text-[#d6dfdc]'
              }`}
            >
              {t(lang, label)}
            </button>
          ))}
        </div>

        <div className="overflow-y-auto koto-scroll p-5 flex flex-col gap-4 text-sm">
          {tab === 'graphics' && (
            <>
              <div>
                <div className="text-xs text-[#9eb0aa] mb-2">{t(lang, 'preset')}</div>
                <div className="grid grid-cols-4 gap-2">
                  {(['low', 'medium', 'high', 'ultra'] as GraphicsPreset[]).map((preset) => (
                    <button
                      key={preset}
                      type="button"
                      onClick={() => updateGraphics(createPresetGraphics(preset))}
                      className={`h-9 rounded text-xs cursor-pointer ${
                        settings.graphics.preset === preset
                          ? 'koto-btn-primary font-semibold'
                          : 'koto-btn text-[#d6dfdc]'
                      }`}
                    >
                      {preset === 'low'
                        ? t(lang, 'presetLow')
                        : preset === 'medium'
                          ? t(lang, 'presetMed')
                          : preset === 'high'
                            ? t(lang, 'presetHigh')
                            : t(lang, 'presetUltra')}
                    </button>
                  ))}
                </div>
              </div>

              <label className="flex flex-col gap-1.5">
                <div className="flex justify-between text-xs">
                  <span className="text-[#c5d1cd]">{t(lang, 'renderScale')}</span>
                  <span className="hud-num text-[#d99b3e]">
                    {Math.round(settings.graphics.renderScale * 100)}%
                  </span>
                </div>
                <input
                  type="range"
                  min="0.6"
                  max="1"
                  step="0.05"
                  value={settings.graphics.renderScale}
                  onChange={(e) => updateGraphics({ renderScale: Number(e.target.value) })}
                  className="koto-range"
                />
              </label>

              <label className="flex flex-col gap-1.5">
                <div className="flex justify-between text-xs">
                  <span className="text-[#c5d1cd]">{t(lang, 'drawDistance')}</span>
                  <span className="hud-num text-[#d99b3e]">{settings.graphics.drawDistance}m</span>
                </div>
                <input
                  type="range"
                  min="450"
                  max="1200"
                  step="50"
                  value={settings.graphics.drawDistance}
                  onChange={(e) => updateGraphics({ drawDistance: Number(e.target.value) })}
                  className="koto-range"
                />
              </label>

              <div className="grid grid-cols-2 gap-3 pt-1">
                <button
                  type="button"
                  onClick={() => updateGraphics({ shadows: !settings.graphics.shadows })}
                  className={`h-9 px-3 rounded text-xs flex justify-between items-center cursor-pointer ${
                    settings.graphics.shadows ? 'bg-[#d99b3e]/20 border border-[#d99b3e]' : 'koto-btn'
                  }`}
                >
                  <span>{t(lang, 'shadows')}</span>
                  <span className="hud-num">{settings.graphics.shadows ? t(lang, 'on') : t(lang, 'off')}</span>
                </button>
                <button
                  type="button"
                  onClick={() => updateGraphics({ showFps: !settings.graphics.showFps })}
                  className={`h-9 px-3 rounded text-xs flex justify-between items-center cursor-pointer ${
                    settings.graphics.showFps ? 'bg-[#d99b3e]/20 border border-[#d99b3e]' : 'koto-btn'
                  }`}
                >
                  <span>{t(lang, 'showFps')}</span>
                  <span className="hud-num">{settings.graphics.showFps ? t(lang, 'on') : t(lang, 'off')}</span>
                </button>
              </div>
            </>
          )}

          {tab === 'controls' && (
            <>
              <label className="flex flex-col gap-1.5">
                <div className="flex justify-between text-xs">
                  <span className="text-[#c5d1cd]">{t(lang, 'sensitivity')}</span>
                  <span className="hud-num text-[#d99b3e]">{settings.controls.sensitivity.toFixed(1)}x</span>
                </div>
                <input
                  type="range"
                  min="0.5"
                  max="2"
                  step="0.1"
                  value={settings.controls.sensitivity}
                  onChange={(e) => updateControls({ sensitivity: Number(e.target.value) })}
                  className="koto-range"
                />
              </label>

              <label className="flex flex-col gap-1.5">
                <div className="flex justify-between text-xs">
                  <span className="text-[#c5d1cd]">{t(lang, 'joystickSize')}</span>
                  <span className="hud-num text-[#d99b3e]">{Math.round(settings.controls.joystickSize * 100)}%</span>
                </div>
                <input
                  type="range"
                  min="0.7"
                  max="1.4"
                  step="0.1"
                  value={settings.controls.joystickSize}
                  onChange={(e) => updateControls({ joystickSize: Number(e.target.value) })}
                  className="koto-range"
                />
              </label>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 pt-1">
                <button
                  type="button"
                  onClick={() => updateControls({ invertY: !settings.controls.invertY })}
                  className={`h-9 px-3 rounded text-xs flex justify-between items-center cursor-pointer ${
                    settings.controls.invertY ? 'bg-[#d99b3e]/20 border border-[#d99b3e]' : 'koto-btn'
                  }`}
                >
                  <span>{t(lang, 'invertY')}</span>
                  <span>{settings.controls.invertY ? t(lang, 'on') : t(lang, 'off')}</span>
                </button>
                <button
                  type="button"
                  onClick={() => updateControls({ gyroEnabled: !settings.controls.gyroEnabled })}
                  className={`h-9 px-3 rounded text-xs flex justify-between items-center cursor-pointer ${
                    settings.controls.gyroEnabled ? 'bg-[#d99b3e]/20 border border-[#d99b3e]' : 'koto-btn'
                  }`}
                >
                  <span>{t(lang, 'gyro')}</span>
                  <span>{settings.controls.gyroEnabled ? t(lang, 'on') : t(lang, 'off')}</span>
                </button>
                <button
                  type="button"
                  onClick={() => updateControls({ vibration: !settings.controls.vibration })}
                  className={`h-9 px-3 rounded text-xs flex justify-between items-center cursor-pointer ${
                    settings.controls.vibration ? 'bg-[#d99b3e]/20 border border-[#d99b3e]' : 'koto-btn'
                  }`}
                >
                  <span>{t(lang, 'vibration')}</span>
                  <span>{settings.controls.vibration ? t(lang, 'on') : t(lang, 'off')}</span>
                </button>
              </div>
            </>
          )}

          {tab === 'interface' && (
            <>
              <div>
                <div className="text-xs text-[#9eb0aa] mb-2">{t(lang, 'language')}</div>
                <div className="grid grid-cols-2 gap-2">
                  {(['ru', 'en'] as Language[]).map((l) => (
                    <button
                      key={l}
                      type="button"
                      onClick={() => updateUi({ language: l })}
                      className={`h-9 rounded text-xs cursor-pointer ${
                        settings.ui.language === l ? 'koto-btn-primary font-semibold' : 'koto-btn'
                      }`}
                    >
                      {l === 'ru' ? 'Русский' : 'English'}
                    </button>
                  ))}
                </div>
              </div>

              <label className="flex flex-col gap-1.5">
                <div className="flex justify-between text-xs">
                  <span className="text-[#c5d1cd]">{t(lang, 'hudScale')}</span>
                  <span className="hud-num text-[#d99b3e]">{Math.round(settings.ui.hudScale * 100)}%</span>
                </div>
                <input
                  type="range"
                  min="0.8"
                  max="1.2"
                  step="0.05"
                  value={settings.ui.hudScale}
                  onChange={(e) => updateUi({ hudScale: Number(e.target.value) })}
                  className="koto-range"
                />
              </label>

              <button
                type="button"
                onClick={() => updateUi({ muted: !settings.ui.muted })}
                className={`h-9 px-3 rounded text-xs flex justify-between items-center cursor-pointer ${
                  !settings.ui.muted ? 'bg-[#d99b3e]/20 border border-[#d99b3e]' : 'koto-btn'
                }`}
              >
                <span>{t(lang, 'sound')}</span>
                <span>{!settings.ui.muted ? t(lang, 'on') : t(lang, 'off')}</span>
              </button>

              <div className="pt-3 border-t border-white/10">
                <button
                  type="button"
                  onClick={onResetProgress}
                  className="koto-btn h-9 px-4 rounded text-xs text-[#ef4444] border-[#ef4444]/35 hover:border-[#ef4444]/70 cursor-pointer"
                >
                  {t(lang, 'resetProgress')}
                </button>
              </div>
            </>
          )}
        </div>
      </div>
    </div>
  );
}
