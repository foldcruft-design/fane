import { X, Star, Play } from 'lucide-react';
import { MAPS, MISSIONS } from '../game/data/catalog';
import { t } from '../game/i18n';
import type { Language, SaveData } from '../game/types';

interface MissionsModalProps {
  lang: Language;
  save: SaveData;
  onSelectMission: (missionId: string) => void;
  onClose: () => void;
}

export function MissionsModal({ lang, save, onSelectMission, onClose }: MissionsModalProps) {
  return (
    <div className="fixed inset-0 z-30 flex items-center justify-center p-4 bg-black/55">
      <div className="koto-panel rounded-lg w-full max-w-3xl max-h-[86vh] flex flex-col overflow-hidden">
        <div className="flex items-center justify-between px-5 py-4 border-b border-white/10">
          <div>
            <h2 className="font-display font-bold text-xl tracking-wide text-[#eef2f0]">
              {t(lang, 'missions')}
            </h2>
            <p className="text-xs text-[#9eada8] mt-0.5">
              {Object.values(save.missions).filter((m) => m.completed).length} / {MISSIONS.length} {t(lang, 'completed').toLowerCase()}
            </p>
          </div>
          <button
            type="button"
            onClick={onClose}
            aria-label={t(lang, 'close')}
            className="koto-btn w-9 h-9 rounded-md flex items-center justify-center cursor-pointer"
          >
            <X className="w-4 h-4" />
          </button>
        </div>

        <div className="overflow-y-auto koto-scroll p-4 md:p-5 grid grid-cols-1 md:grid-cols-2 gap-3">
          {MISSIONS.map((m) => {
            const prog = save.missions[m.id];
            const map = MAPS[m.mapId];
            const diffText =
              m.difficulty === 1
                ? t(lang, 'difficulty1')
                : m.difficulty === 2
                  ? t(lang, 'difficulty2')
                  : t(lang, 'difficulty3');
            return (
              <div
                key={m.id}
                className="rounded-md bg-white/[0.035] border border-white/10 p-4 flex flex-col justify-between gap-3"
              >
                <div>
                  <div className="flex items-center justify-between text-[11px] text-[#9eb0aa]">
                    <span>
                      0{m.index}. {lang === 'ru' ? map.nameRu : map.nameEn} · {diffText}
                    </span>
                    <div className="flex items-center gap-0.5">
                      {[1, 2, 3].map((st) => (
                        <Star
                          key={st}
                          className={`w-3.5 h-3.5 ${
                            prog && prog.stars >= st
                              ? 'text-[#e2a447] fill-[#e2a447]'
                              : 'text-white/20'
                          }`}
                        />
                      ))}
                    </div>
                  </div>
                  <h3 className="font-display font-semibold text-base text-[#eef2f0] mt-1">
                    {lang === 'ru' ? m.nameRu : m.nameEn}
                  </h3>
                  <p className="text-xs text-[#a8b6b1] leading-relaxed mt-1">
                    {lang === 'ru' ? m.descRu : m.descEn}
                  </p>
                </div>

                <div className="flex items-center justify-between pt-2 border-t border-white/10">
                  <div className="hud-num text-[11px] text-[#9eb0aa]">
                    {t(lang, 'parTime')}: {m.parTime}s
                    {prog && prog.bestScore > 0 ? ` · ${t(lang, 'bestScore')}: ${prog.bestScore}` : ''}
                  </div>
                  <button
                    type="button"
                    onClick={() => onSelectMission(m.id)}
                    className="koto-btn-primary h-8 px-3.5 rounded text-xs font-display font-semibold uppercase tracking-wider flex items-center gap-1.5 cursor-pointer whitespace-nowrap"
                  >
                    <Play className="w-3 h-3 fill-current" />
                    <span>{t(lang, 'launch')}</span>
                  </button>
                </div>
              </div>
            );
          })}
        </div>
      </div>
    </div>
  );
}
