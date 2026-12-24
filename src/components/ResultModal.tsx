import { Play, RotateCcw, Film, Star, Home, ArrowRight } from 'lucide-react';
import { MISSILES } from '../game/data/catalog';
import { t } from '../game/i18n';
import type { Language, ResultSnapshot } from '../game/types';

interface PauseModalProps {
  lang: Language;
  onResume: () => void;
  onRestart: () => void;
  onMenu: () => void;
}

export function PauseModal({ lang, onResume, onRestart, onMenu }: PauseModalProps) {
  return (
    <div className="fixed inset-0 z-30 flex items-center justify-center p-4 bg-black/55">
      <div className="koto-panel rounded-lg w-full max-w-xs p-5 flex flex-col gap-2.5">
        <h2 className="font-display font-bold text-xl tracking-wide text-[#eef2f0] text-center mb-2">
          {t(lang, 'pause')}
        </h2>
        <button
          type="button"
          onClick={onResume}
          className="koto-btn-primary h-11 rounded-md font-display font-semibold text-sm uppercase tracking-wider flex items-center justify-center gap-2 cursor-pointer"
        >
          <Play className="w-4 h-4 fill-current" />
          <span>{t(lang, 'resume')}</span>
        </button>
        <button
          type="button"
          onClick={onRestart}
          className="koto-btn h-10 rounded-md text-sm text-[#e0e6e3] flex items-center justify-center gap-2 cursor-pointer"
        >
          <RotateCcw className="w-4 h-4" />
          <span>{t(lang, 'restart')}</span>
        </button>
        <button
          type="button"
          onClick={onMenu}
          className="koto-btn h-10 rounded-md text-sm text-[#c5d1cd] flex items-center justify-center gap-2 cursor-pointer"
        >
          <Home className="w-4 h-4" />
          <span>{t(lang, 'toMenu')}</span>
        </button>
      </div>
    </div>
  );
}

interface ResultModalProps {
  lang: Language;
  result: ResultSnapshot;
  hasNextMission: boolean;
  onRetry: () => void;
  onNext: () => void;
  onReplay: () => void;
  onMenu: () => void;
}

export function ResultModal({
  lang,
  result,
  hasNextMission,
  onRetry,
  onNext,
  onReplay,
  onMenu,
}: ResultModalProps) {
  const reasonText =
    result.reason === 'complete'
      ? t(lang, 'reasonComplete')
      : result.reason === 'timeout'
        ? t(lang, 'reasonTimeout')
        : result.reason === 'base_breached'
          ? t(lang, 'reasonBreached')
          : t(lang, 'reasonCrashed');

  return (
    <div className="fixed inset-0 z-30 flex items-center justify-center p-4 bg-black/60">
      <div className="koto-panel rounded-lg w-full max-w-md p-6 flex flex-col gap-4">
        <div className="text-center">
          <div className="text-xs font-mono uppercase tracking-widest text-[#d99b3e]">
            {result.missionName}
          </div>
          <h2 className="font-display font-bold text-2xl text-[#eef2f0] mt-1">
            {result.victory ? t(lang, 'victory') : t(lang, 'defeat')}
          </h2>
          <p className="text-xs text-[#9eb0aa] mt-1">{reasonText}</p>
          {result.victory && (
            <div className="flex justify-center gap-1.5 mt-3">
              {[1, 2, 3].map((st) => (
                <Star
                  key={st}
                  className={`w-6 h-6 ${
                    result.stars >= st ? 'text-[#e2a447] fill-[#e2a447]' : 'text-white/15'
                  }`}
                />
              ))}
            </div>
          )}
        </div>

        <div className="grid grid-cols-3 gap-2.5">
          <div className="rounded-md bg-white/[0.04] border border-white/10 p-3 text-center">
            <div className="text-[10px] text-[#9eb0aa]">{t(lang, 'score')}</div>
            <div className="hud-num text-lg font-semibold text-[#e2a447] mt-0.5">{result.score}</div>
          </div>
          <div className="rounded-md bg-white/[0.04] border border-white/10 p-3 text-center">
            <div className="text-[10px] text-[#9eb0aa]">{t(lang, 'time')}</div>
            <div className="hud-num text-lg font-semibold text-[#eef2f0] mt-0.5">{result.elapsed}s</div>
          </div>
          <div className="rounded-md bg-white/[0.04] border border-white/10 p-3 text-center">
            <div className="text-[10px] text-[#9eb0aa]">{t(lang, 'xpEarned')}</div>
            <div className="hud-num text-lg font-semibold text-[#86c9a5] mt-0.5">+{result.xpEarned}</div>
          </div>
        </div>

        {result.newlyUnlocked.length > 0 && (
          <div className="rounded-md bg-[#d99b3e]/15 border border-[#d99b3e]/50 px-3.5 py-2 text-xs text-center text-[#f5d59c]">
            {t(lang, 'unlockedNew')}:{' '}
            <strong className="font-display">
              {result.newlyUnlocked.map((id) => MISSILES[id].name).join(', ')}
            </strong>
          </div>
        )}

        <div className="flex flex-col gap-2 pt-1">
          {result.victory && hasNextMission ? (
            <button
              type="button"
              data-start="true"
              onClick={onNext}
              className="koto-btn-primary h-11 rounded-md font-display font-semibold text-sm uppercase tracking-wider flex items-center justify-center gap-2 cursor-pointer"
            >
              <span>{t(lang, 'nextMission')}</span>
              <ArrowRight className="w-4 h-4" />
            </button>
          ) : (
            <button
              type="button"
              data-start="true"
              onClick={onRetry}
              className="koto-btn-primary h-11 rounded-md font-display font-semibold text-sm uppercase tracking-wider flex items-center justify-center gap-2 cursor-pointer"
            >
              <RotateCcw className="w-4 h-4" />
              <span>{t(lang, 'restart')}</span>
            </button>
          )}

          <div className="grid grid-cols-2 gap-2">
            {result.replayAvailable && (
              <button
                type="button"
                onClick={onReplay}
                className="koto-btn h-10 rounded-md text-xs text-[#e0e6e3] flex items-center justify-center gap-1.5 cursor-pointer"
              >
                <Film className="w-3.5 h-3.5 text-[#d99b3e]" />
                <span>{t(lang, 'replay')}</span>
              </button>
            )}
            <button
              type="button"
              onClick={onMenu}
              className={`koto-btn h-10 rounded-md text-xs text-[#c5d1cd] flex items-center justify-center gap-1.5 cursor-pointer ${
                result.replayAvailable ? '' : 'col-span-2'
              }`}
            >
              <Home className="w-3.5 h-3.5" />
              <span>{t(lang, 'toMenu')}</span>
            </button>
          </div>
        </div>
      </div>
    </div>
  );
}
