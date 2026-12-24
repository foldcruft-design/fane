import { ArrowLeft, Lock, Check, Play } from 'lucide-react';
import { LIVERIES, MISSILES, MISSILE_ORDER } from '../game/data/catalog';
import { t } from '../game/i18n';
import { getCompletedMissionCount } from '../game/systems/rules';
import type { Language, MissileId, SaveData } from '../game/types';

interface HangarPanelProps {
  lang: Language;
  save: SaveData;
  onSelectMissile: (id: MissileId) => void;
  onSelectLivery: (missileId: MissileId, liveryId: string) => void;
  onBack: () => void;
  onLaunch: () => void;
}

export function HangarPanel({
  lang,
  save,
  onSelectMissile,
  onSelectLivery,
  onBack,
  onLaunch,
}: HangarPanelProps) {
  const activeId = save.selectedMissile;
  const def = MISSILES[activeId];
  const activeLivery = save.selectedLiveries[activeId] || def.defaultLivery;
  const completedMissions = getCompletedMissionCount(save);

  return (
    <div className="fixed inset-0 z-20 pointer-events-none flex flex-col justify-between p-4 md:p-6">
      {/* Top Bar: Back & Active Model Heading */}
      <div className="flex items-start justify-between gap-4">
        <div className="pointer-events-auto flex items-center gap-3">
          <button
            type="button"
            onClick={onBack}
            className="koto-btn h-10 px-3.5 rounded-md text-xs font-medium text-[#e0e6e3] flex items-center gap-1.5 cursor-pointer"
          >
            <ArrowLeft className="w-4 h-4" />
            <span>{t(lang, 'back')}</span>
          </button>
          <div className="koto-panel-subtle rounded-md px-3.5 py-1.5">
            <div className="font-display font-bold text-lg text-[#f0f3f2] leading-tight">
              {def.name}
            </div>
            <div className="text-[11px] text-[#d99b3e]">
              {lang === 'ru' ? def.roleRu : def.roleEn}
            </div>
          </div>
        </div>

        <button
          type="button"
          onClick={onLaunch}
          className="pointer-events-auto koto-btn-primary h-10 px-5 rounded-md font-display font-semibold text-xs tracking-wider uppercase flex items-center gap-2 cursor-pointer"
        >
          <Play className="w-3.5 h-3.5 fill-current" />
          <span>{t(lang, 'launch')}</span>
        </button>
      </div>

      {/* Unified Bottom Control Dock — keeps the 3D hangar centerpiece unobstructed */}
      <div className="pointer-events-auto mx-auto w-full max-w-[1120px] koto-panel rounded-lg p-3.5 md:p-4">
        <div className="flex flex-col xl:flex-row xl:items-center gap-4">
          {/* 5 Missile Selector Strip */}
          <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-5 gap-2 xl:flex-1">
            {MISSILE_ORDER.map((id) => {
              const m = MISSILES[id];
              const unlocked = save.unlockedMissiles.includes(id);
              const selected = activeId === id;
              return (
                <button
                  key={id}
                  type="button"
                  disabled={!unlocked}
                  onClick={() => onSelectMissile(id)}
                  className={`rounded-md px-2.5 py-2 text-left transition-colors cursor-pointer min-w-0 ${
                    selected
                      ? 'bg-[#d99b3e]/20 border border-[#d99b3e]'
                      : unlocked
                        ? 'bg-white/[0.04] border border-white/10 hover:border-white/25'
                        : 'bg-white/[0.02] border border-white/5 opacity-60 cursor-not-allowed'
                  }`}
                >
                  <div className="flex items-center justify-between gap-1">
                    <span className="font-display font-semibold text-sm text-[#eef2f0] truncate">
                      {m.name}
                    </span>
                    {!unlocked ? (
                      <Lock className="w-3 h-3 text-[#9eada8] shrink-0" />
                    ) : selected ? (
                      <Check className="w-3.5 h-3.5 text-[#d99b3e] shrink-0" />
                    ) : null}
                  </div>
                  <div className="text-[10px] text-[#9eb0aa] truncate mt-0.5">
                    {unlocked
                      ? lang === 'ru'
                        ? m.roleRu
                        : m.roleEn
                      : `${m.unlockXp} XP / ${m.unlockMissions}M`}
                  </div>
                </button>
              );
            })}
          </div>

          <div className="hidden xl:block w-px h-14 bg-white/10" />

          {/* Arcade Stats + Decorative Livery Swatches */}
          <div className="flex flex-col sm:flex-row sm:items-center gap-4">
            <div className="grid grid-cols-2 gap-x-4 gap-y-1.5 min-w-[210px]">
              {[
                { label: t(lang, 'statSpeed'), val: def.speedStat },
                { label: t(lang, 'statAgility'), val: def.agilityStat },
                { label: t(lang, 'statEnergy'), val: def.energyStat },
                { label: t(lang, 'statStability'), val: def.stabilityStat },
              ].map((s) => (
                <div key={s.label}>
                  <div className="flex justify-between text-[10px] text-[#a6b5b0]">
                    <span>{s.label}</span>
                    <span className="hud-num text-[#eef2f0]">{s.val}</span>
                  </div>
                  <div className="h-1.5 rounded-sm bg-white/10 overflow-hidden mt-0.5">
                    <div className="h-full bg-[#d99b3e]" style={{ width: `${s.val}%` }} />
                  </div>
                </div>
              ))}
            </div>

            <div>
              <div className="text-[10px] text-[#a6b5b0] mb-1.5">
                {t(lang, 'livery')}
              </div>
              <div className="flex items-center gap-2">
                {LIVERIES.map((liv) => {
                  const chosen = activeLivery === liv.id;
                  return (
                    <button
                      key={liv.id}
                      type="button"
                      title={lang === 'ru' ? liv.nameRu : liv.nameEn}
                      aria-label={lang === 'ru' ? liv.nameRu : liv.nameEn}
                      onClick={() => onSelectLivery(activeId, liv.id)}
                      className={`w-7 h-7 rounded-sm border transition-transform cursor-pointer ${
                        chosen ? 'border-[#e8ecea] scale-110' : 'border-white/20 hover:scale-105'
                      }`}
                      style={{
                        background: `linear-gradient(135deg, ${liv.primary} 55%, ${liv.accent} 55%)`,
                      }}
                    />
                  );
                })}
              </div>
            </div>
          </div>
        </div>
        <div className="mt-2 pt-2 border-t border-white/10 flex items-center justify-between text-[11px] text-[#9eb0aa]">
          <span className="truncate">{lang === 'ru' ? def.descRu : def.descEn}</span>
          <span className="hud-num shrink-0 ml-3">
            {save.xp} XP · {completedMissions}/7
          </span>
        </div>
      </div>
    </div>
  );
}
