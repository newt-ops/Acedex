'use client';

import React, { useEffect, useState } from 'react';

export const ADMIN_SPLASH_SEEN_KEY = 'acedex_admin_splash_seen';
export const ADMIN_SPLASH_PENDING_KEY = 'acedex_admin_splash_pending';

/**
 * Call right before redirecting an admin into `/admin` after login
 * so the one-time liquid fill splash plays cleanly on entry.
 */
export function markAdminSplashPending() {
  try {
    sessionStorage.setItem(ADMIN_SPLASH_PENDING_KEY, '1');
    sessionStorage.removeItem(ADMIN_SPLASH_SEEN_KEY);
  } catch {}
}

/**
 * Clear splash seen flag on logout so next sign-in replays the loader once.
 */
export function resetAdminSplashState() {
  try {
    sessionStorage.removeItem(ADMIN_SPLASH_SEEN_KEY);
    sessionStorage.removeItem(ADMIN_SPLASH_PENDING_KEY);
  } catch {}
}

function shouldShowInitialSplash(): boolean {
  if (typeof window === 'undefined') return false;
  try {
    if (sessionStorage.getItem(ADMIN_SPLASH_PENDING_KEY) === '1') {
      sessionStorage.removeItem(ADMIN_SPLASH_PENDING_KEY);
      return true;
    }
    const navEntries = performance.getEntriesByType?.('navigation') as
      | PerformanceNavigationTiming[]
      | undefined;
    const isReload = navEntries?.[0]?.type === 'reload';
    const seen = sessionStorage.getItem(ADMIN_SPLASH_SEEN_KEY) === '1';
    if (isReload || !seen) {
      return true;
    }
  } catch {
    return false;
  }
  return false;
}

interface LiquidFillLoaderProps {
  /** Controlled preview mode (used in /admin/ui-kit). */
  preview?: boolean;
  /** Increment to replay when used in preview mode. */
  replayKey?: number;
  /** Optional callback when animation completes. */
  onComplete?: () => void;
}

/**
 * Exact Acedex logo silhouette liquid-fill splash screen.
 * Strictly zero-glow, respects prefers-reduced-motion, and runs only once
 * per login or hard browser refresh so it never conflicts with .erp-shimmer skeletons.
 */
export function LiquidFillLogo({
  filling,
  popped,
  size = 84,
}: {
  filling: boolean;
  popped: boolean;
  size?: number;
}) {
  const maskLight = `url(/images/acedex-logo-emerald.png)`;
  const maskDark = `url(/images/acedex-logo.png)`;

  const renderMaskedLogo = (maskUrl: string, themeClass: string) => (
    <div
      style={{
        width: size,
        height: size,
        WebkitMaskImage: maskUrl,
        maskImage: maskUrl,
        WebkitMaskSize: 'contain',
        maskSize: 'contain',
        WebkitMaskRepeat: 'no-repeat',
        maskRepeat: 'no-repeat',
        WebkitMaskPosition: 'center',
        maskPosition: 'center',
      }}
      className={`relative overflow-hidden ${themeClass}`}
    >
      {/* Muted unfilled silhouette */}
      <div className="absolute inset-0 bg-[#036D3D]/15 dark:bg-[#34D399]/18" />

      {/* Rising emerald liquid column + horizontal sine crest */}
      <div
        className="absolute inset-x-0 bottom-0 h-[118%] transition-transform duration-[880ms] ease-[cubic-bezier(0.22,1,0.36,1)] will-change-transform"
        style={{
          transform: filling ? 'translateY(0%)' : 'translateY(102%)',
        }}
      >
        {/* Seamless 200%-wide SVG wave crest */}
        <svg
          viewBox="0 0 200 20"
          preserveAspectRatio="none"
          aria-hidden="true"
          className="w-[200%] h-[18px] -mb-[1px] acedex-wave-slide fill-[#036D3D] dark:fill-[#0A874E]"
        >
          <path d="M0 10 Q25 0 50 10 T100 10 T150 10 T200 10 V20 H0 Z" />
        </svg>
        <div className="w-full h-full bg-gradient-to-t from-[#02532E] via-[#036D3D] to-[#0A874E] dark:from-[#036D3D] dark:via-[#0A874E] dark:to-[#34D399]" />
      </div>
    </div>
  );

  return (
    <div
      className="relative inline-flex items-center justify-center"
      style={{ width: size, height: size }}
    >
      {/* Single crisp hairline burst ring (zero glow) */}
      <span
        aria-hidden="true"
        className={`pointer-events-none absolute inset-0 rounded-[26px] border border-[#036D3D]/60 dark:border-[#34D399]/60 opacity-0 ${
          popped ? 'acedex-splash-ring' : ''
        }`}
      />
      <div className={popped ? 'acedex-splash-pop' : ''}>
        {renderMaskedLogo(maskLight, 'dark:hidden')}
        {renderMaskedLogo(maskDark, 'hidden dark:block')}
      </div>
    </div>
  );
}

export function LiquidFillLoader({
  preview = false,
  replayKey = 0,
  onComplete,
}: LiquidFillLoaderProps) {
  const [visible, setVisible] = useState(preview);
  const [filling, setFilling] = useState(false);
  const [popped, setPopped] = useState(false);
  const [exiting, setExiting] = useState(false);

  useEffect(() => {
    if (!preview && !shouldShowInitialSplash()) {
      return;
    }

    const prefersReduced =
      typeof window !== 'undefined' &&
      window.matchMedia?.('(prefers-reduced-motion: reduce)').matches;

    setVisible(true);
    setFilling(false);
    setPopped(false);
    setExiting(false);

    if (prefersReduced) {
      setFilling(true);
      const tDone = window.setTimeout(() => {
        if (!preview) {
          try {
            sessionStorage.setItem(ADMIN_SPLASH_SEEN_KEY, '1');
          } catch {}
          setVisible(false);
        }
        onComplete?.();
      }, 250);
      return () => window.clearTimeout(tDone);
    }

    const raf1 = requestAnimationFrame(() => {
      const raf2 = requestAnimationFrame(() => setFilling(true));
      return () => cancelAnimationFrame(raf2);
    });

    const tPop = window.setTimeout(() => setPopped(true), 860);
    const tExit = window.setTimeout(() => {
      if (!preview) {
        setExiting(true);
        try {
          sessionStorage.setItem(ADMIN_SPLASH_SEEN_KEY, '1');
        } catch {}
      }
    }, 1160);
    const tHide = window.setTimeout(() => {
      if (!preview) setVisible(false);
      onComplete?.();
    }, 1460);

    return () => {
      cancelAnimationFrame(raf1);
      window.clearTimeout(tPop);
      window.clearTimeout(tExit);
      window.clearTimeout(tHide);
    };
  }, [preview, replayKey, onComplete]);

  if (!visible) return null;

  if (preview) {
    return (
      <div className="flex flex-col items-center justify-center gap-4 py-4">
        <LiquidFillLogo filling={filling} popped={popped} size={76} />
        <div className="w-24 h-[2px] rounded-full bg-border overflow-hidden">
          <div
            className="h-full bg-[#036D3D] dark:bg-[#34D399] transition-transform duration-[880ms] ease-[cubic-bezier(0.22,1,0.36,1)] origin-left"
            style={{ transform: filling ? 'scaleX(1)' : 'scaleX(0)' }}
          />
        </div>
      </div>
    );
  }

  return (
    <div
      role="status"
      aria-label="Loading"
      className={`fixed inset-0 z-[120] flex flex-col items-center justify-center gap-5 bg-[#EFF4F1] dark:bg-[#161412] transition-all duration-300 ease-[cubic-bezier(0.16,1,0.3,1)] ${
        exiting ? 'opacity-0 -translate-y-2 pointer-events-none' : 'opacity-100 translate-y-0'
      }`}
    >
      <LiquidFillLogo filling={filling} popped={popped} size={88} />
      <div className="w-28 h-[2px] rounded-full bg-[#D7E0DB] dark:bg-[#2E2B28] overflow-hidden">
        <div
          className="h-full bg-[#036D3D] dark:bg-[#0A874E] transition-transform duration-[880ms] ease-[cubic-bezier(0.22,1,0.36,1)] origin-left"
          style={{ transform: filling ? 'scaleX(1)' : 'scaleX(0)' }}
        />
      </div>
    </div>
  );
}
