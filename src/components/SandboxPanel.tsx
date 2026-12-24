import { useState } from 'react';
import { ArrowLeft, ChevronDown, ChevronUp, Plus, Trash2 } from 'lucide-react';
import { MAPS, MAP_ORDER, MISSILES, MISSILE_ORDER } from '../game/data/catalog';
import { t } from '../game/i18n';
import type {
  Language,
  MissileId,
  SandboxConfig,
  TargetKind,
  TimeOfDay,
  WeatherType,
} from '../game/types';

interface SandboxPanelProps {
  lang: Language;
  config: SandboxConfig;
  selectedMissile: MissileId;
  objectCount: number;
  onConfigChange: (partial: Partial<SandboxConfig>) => void;
  onSelectMissile: (id: MissileId) => void;
  onDeploy: (kind: TargetKind) => void;
  onClear: () => void;
  onBack: () => void;
}

export function SandboxPanel({
  lang,
  config,
  selectedMissile,
  objectCount,
  onConfigChange,
  onSelectMissile,
  onDeploy,
  onClear,
  onBack,
}: SandboxPanelProps) {
  const [open, setOpen] = useState(true);

  return (
    <div className="fixed inset-x-0 bottom-0 z-20 pointer-events-none flex flex-col items-center p-3">
      <div className="pointer-events-auto flex items-center gap-2 mb-1.5">
        <button
          type="button"
          onClick={onBack}
          className="koto-btn h-8 px-3 rounded-md text-xs text-[#e0e6e3] flex items-center gap-1.5 cursor-pointer"
        >
          <ArrowLeft className="w-3.5 h-3.5" />
          <span>{t(lang, 'toMenu')}</span>
        </button>
        <button
          type="button"
          onClick={() => setOpen((v) => !v)}
          className="koto-btn h-8 px-3 rounded-md text-xs text-[#e0e6e3] flex items-center gap-1.5 cursor-pointer"
        >
          {open ? <ChevronDown className="w-3.5 h-3.5" /> : <ChevronUp className="w-3.5 h-3.5" />}
          <span>{open ? t(lang, 'hideControls') : t(lang, 'showControls')}</span>
        </button>
      </div>

      {open && (
        <div className="pointer-events-auto w-full max-w-[960px] koto-panel rounded-lg p-3 flex flex-col gap-2.5">
          <div className="flex flex-wrap items-center gap-x-4 gap-y-2 text-xs">
            {/* Map */}
            <div className="flex items-center gap-1.5">
              <span className="text-[#9eb0aa]">{t(lang, 'sandboxMap')}:</span>
              {MAP_ORDER.map((id) => (
                <button
                  key={id}
                  type="button"
                  onClick={() => onConfigChange({ mapId: id })}
                  className={`h-7 px-2.5 rounded text-[11px] cursor-pointer whitespace-nowrap ${
                    config.mapId === id ? 'koto-btn-primary font-semibold' : 'koto-btn text-[#d8e0dd]'
                  }`}
                >
                  {lang === 'ru' ? MAPS[id].nameRu : MAPS[id].nameEn}
                </button>
              ))}
            </div>

            {/* Missile */}
            <div className="flex items-center gap-1.5">
              <select
                aria-label={t(lang, 'hangar')}
                value={selectedMissile}
                onChange={(e) => onSelectMissile(e.target.value as MissileId)}
                className="koto-btn h-7 px-2 rounded text-[11px] text-[#eef2f0] bg-[#161c1c] cursor-pointer"
              >
                {MISSILE_ORDER.map((id) => (
                  <option key={id} value={id} className="bg-[#161c1c]">
                    {MISSILES[id].name}
                  </option>
                ))}
              </select>
            </div>

            {/* Time of Day */}
            <div className="flex items-center gap-1">
              {(['dawn', 'day', 'dusk', 'night'] as TimeOfDay[]).map((tod) => (
                <button
                  key={tod}
                  type="button"
                  onClick={() => onConfigChange({ timeOfDay: tod })}
                  className={`h-7 px-2 rounded text-[11px] cursor-pointer ${
                    config.timeOfDay === tod ? 'bg-[#d99b3e]/25 border border-[#d99b3e] text-[#f5d59c]' : 'koto-btn text-[#cfd8d5]'
                  }`}
                >
                  {tod === 'dawn'
                    ? t(lang, 'timeDawn')
                    : tod === 'day'
                      ? t(lang, 'timeDay')
                      : tod === 'dusk'
                        ? t(lang, 'timeDusk')
                        : t(lang, 'timeNight')}
                </button>
              ))}
            </div>

            {/* Weather */}
            <div className="flex items-center gap-1">
              {(['clear', 'haze', 'storm'] as WeatherType[]).map((wx) => (
                <button
                  key={wx}
                  type="button"
                  onClick={() => onConfigChange({ weather: wx })}
                  className={`h-7 px-2 rounded text-[11px] cursor-pointer ${
                    config.weather === wx ? 'bg-[#d99b3e]/25 border border-[#d99b3e] text-[#f5d59c]' : 'koto-btn text-[#cfd8d5]'
                  }`}
                >
                  {wx === 'clear'
                    ? t(lang, 'weatherClear')
                    : wx === 'haze'
                      ? t(lang, 'weatherHaze')
                      : t(lang, 'weatherStorm')}
                </button>
              ))}
            </div>
          </div>

          <div className="flex flex-wrap items-center justify-between gap-2 pt-2 border-t border-white/10 text-xs">
            <div className="flex flex-wrap items-center gap-1.5">
              <span className="text-[#9eb0aa] mr-1">{t(lang, 'sandboxAdd')}:</span>
              {(
                [
                  ['static', 'addTarget'],
                  ['robot', 'addRobot'],
                  ['drone', 'addDrone'],
                  ['ring', 'addRing'],
                ] as const
              ).map(([kind, labelKey]) => (
                <button
                  key={kind}
                  type="button"
                  onClick={() => onDeploy(kind)}
                  className="koto-btn h-7 px-2.5 rounded text-[11px] text-[#e0e6e3] flex items-center gap-1 cursor-pointer"
                >
                  <Plus className="w-3 h-3 text-[#d99b3e]" />
                  <span>{t(lang, labelKey)}</span>
                </button>
              ))}
            </div>
            <button
              type="button"
              onClick={onClear}
              className="koto-btn h-7 px-2.5 rounded text-[11px] text-[#d8e0dd] flex items-center gap-1 cursor-pointer"
            >
              <Trash2 className="w-3 h-3 text-[#9eb0aa]" />
              <span>
                {t(lang, 'clearObjects')} ({objectCount})
              </span>
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
