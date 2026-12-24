import { X } from 'lucide-react';
import { MISSIONS, MISSILE_ORDER } from '../game/data/catalog';
import { t } from '../game/i18n';
import { computeLevelFromXp, getCompletedMissionCount } from '../game/systems/rules';
import type { Language, SaveData } from '../game/types';

interface StatsModalProps {
  lang: Language;
  save: SaveData;
  onClose: () => void;
}

export function StatsModal({ lang, save, onClose }: StatsModalProps) {
  const { level, currentXp, nextXp } = computeLevelFromXp(save.xp);
  const completed = getCompletedMissionCount(save);

  const metrics = [
    { label: t(lang, 'statsLevel'), value: String(level) },
    { label: t(lang, 'statsXp'), value: `${save.xp}` },
    { label: t(lang, 'statsMissions'), value: `${completed}/${MISSIONS.length}` },
    { label: t(lang, 'statsUnlocked'), value: `${save.unlockedMissiles.length}/${MISSILE_ORDER.length}` },
    { label: t(lang, 'statsLaunches'), value: String(save.totalLaunches) },
    { label: t(lang, 'statsHits'), value: String(save.totalHits) },
    { label: t(lang, 'statsRings'), value: String(save.totalRings) },
  ];

  return (
    <div className="fixed inset-0 z-30 flex items-center justify-center p-4 bg-black/55">
      <div className="koto-panel rounded-lg w-full max-w-lg overflow-hidden">
        <div className="flex items-center justify-between px-5 py-4 border-b border-white/10">
          <h2 className="font-display font-bold text-xl tracking-wide text-[#eef2f0]">
            {t(lang, 'stats')}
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

        <div className="p-5 flex flex-col gap-4">
          {/* Level progress */}
          <div>
            <div className="flex justify-between text-xs mb-1.5">
              <span className="text-[#c5d1cd]">
                {t(lang, 'statsLevel')} {level}
              </span>
              <span className="hud-num text-[#d99b3e]">
                {currentXp} / {nextXp} XP
              </span>
            </div>
            <div className="h-2 rounded-sm bg-white/10 overflow-hidden">
              <div
                className="h-full bg-[#d99b3e]"
                style={{ width: `${Math.round((currentXp / nextXp) * 100)}%` }}
              />
            </div>
          </div>

          <div className="grid grid-cols-2 sm:grid-cols-3 gap-3">
            {metrics.map((m) => (
              <div key={m.label} className="rounded-md bg-white/[0.04] border border-white/10 p-3">
                <div className="text-[10px] text-[#9eb0aa]">{m.label}</div>
                <div className="hud-num text-xl font-semibold text-[#eef2f0] mt-1">{m.value}</div>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
}
