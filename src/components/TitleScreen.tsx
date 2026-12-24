import { Crosshair, Wrench, Compass, BarChart3, SlidersHorizontal, Play } from 'lucide-react';
import { t } from '../game/i18n';
import type { Language } from '../game/types';

interface TitleScreenProps {
  lang: Language;
  onStart: () => void;
  onMissions: () => void;
  onHangar: () => void;
  onSandbox: () => void;
  onStats: () => void;
  onSettings: () => void;
}

export function TitleScreen({
  lang,
  onStart,
  onMissions,
  onHangar,
  onSandbox,
  onStats,
  onSettings,
}: TitleScreenProps) {
  return (
    <div className="fixed inset-0 z-20 pointer-events-none flex flex-col justify-between p-6 md:p-12">
      {/* Subtle left-edge vignette scrim for clean contrast over the live 3D hangar */}
      <div
        className="fixed inset-0 pointer-events-none"
        style={{
          background:
            'linear-gradient(90deg, rgba(10,14,14,0.88) 0%, rgba(10,14,14,0.48) 38%, rgba(10,14,14,0.0) 72%)',
        }}
      />

      <div className="relative z-10 my-auto max-w-md pointer-events-auto">
        {/* Bespoke inline SVG Title Lockup */}
        <div className="mb-3">
          <svg
            viewBox="0 0 380 86"
            className="w-full max-w-[360px] h-auto"
            role="img"
            aria-label="Impact: Missile Operations"
          >
            <g fill="none">
              <path
                d="M4 16 L18 6 L34 6 L20 16 Z"
                fill="#d99b3e"
              />
              <path
                d="M4 22 L18 12 L24 12 L10 22 Z"
                fill="#94a39e"
                fillOpacity="0.65"
              />
              <line x1="42" y1="12" x2="368" y2="12" stroke="#c4d2cc" strokeOpacity="0.22" strokeWidth="1" />
              <text
                x="2"
                y="68"
                fill="#eef2f0"
                fontFamily="'Chakra Petch', sans-serif"
                fontWeight="700"
                fontSize="60"
                letterSpacing="7"
              >
                IMPACT
              </text>
              <line x1="4" y1="80" x2="124" y2="80" stroke="#d99b3e" strokeWidth="2.5" />
              <text
                x="136"
                y="84"
                fill="#b8c4c0"
                fontFamily="'IBM Plex Mono', monospace"
                fontWeight="500"
                fontSize="12"
                letterSpacing="3.2"
              >
                MISSILE OPS
              </text>
            </g>
          </svg>
        </div>

        <p className="text-xs tracking-wide text-[#9eada8] mb-7">
          {t(lang, 'subtitle')}
        </p>

        {/* Primary CTA */}
        <div className="flex flex-col gap-2.5 w-full max-w-[290px]">
          <button
            type="button"
            data-start="true"
            onClick={onStart}
            className="koto-btn-primary h-12 px-6 rounded-md font-display font-semibold text-base tracking-wider uppercase flex items-center justify-between cursor-pointer"
          >
            <span>{t(lang, 'startGame')}</span>
            <Play className="w-4 h-4 fill-current" />
          </button>

          <div className="grid grid-cols-2 gap-2 pt-1">
            <button
              type="button"
              onClick={onMissions}
              className="koto-btn h-11 px-3.5 rounded-md text-sm font-medium text-[#e0e6e3] flex items-center gap-2 whitespace-nowrap cursor-pointer"
            >
              <Crosshair className="w-4 h-4 text-[#d99b3e] shrink-0" />
              <span className="truncate">{t(lang, 'missions')}</span>
            </button>
            <button
              type="button"
              onClick={onHangar}
              className="koto-btn h-11 px-3.5 rounded-md text-sm font-medium text-[#e0e6e3] flex items-center gap-2 whitespace-nowrap cursor-pointer"
            >
              <Wrench className="w-4 h-4 text-[#d99b3e] shrink-0" />
              <span className="truncate">{t(lang, 'hangar')}</span>
            </button>
            <button
              type="button"
              onClick={onSandbox}
              className="koto-btn h-11 px-3.5 rounded-md text-sm font-medium text-[#e0e6e3] flex items-center gap-2 whitespace-nowrap cursor-pointer"
            >
              <Compass className="w-4 h-4 text-[#8ea89c] shrink-0" />
              <span className="truncate">{t(lang, 'sandbox')}</span>
            </button>
            <button
              type="button"
              onClick={onStats}
              className="koto-btn h-11 px-3.5 rounded-md text-sm font-medium text-[#e0e6e3] flex items-center gap-2 whitespace-nowrap cursor-pointer"
            >
              <BarChart3 className="w-4 h-4 text-[#8ea89c] shrink-0" />
              <span className="truncate">{t(lang, 'stats')}</span>
            </button>
          </div>

          <button
            type="button"
            onClick={onSettings}
            className="koto-btn h-10 px-3.5 rounded-md text-sm font-medium text-[#c5d1cd] flex items-center justify-center gap-2 whitespace-nowrap cursor-pointer"
          >
            <SlidersHorizontal className="w-3.5 h-3.5 text-[#8ea89c]" />
            <span>{t(lang, 'settings')}</span>
          </button>
        </div>
      </div>

      {/* Single flat borderless control hint line */}
      <div className="relative z-10 text-[11px] font-mono text-[#9eada8]/85 tracking-wide">
        <span className="hidden md:inline">{t(lang, 'hintDesktop')}</span>
        <span className="md:hidden">{t(lang, 'hintMobile')}</span>
      </div>
    </div>
  );
}
