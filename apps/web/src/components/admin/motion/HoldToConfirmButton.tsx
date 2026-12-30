'use client';

import React, { useEffect, useRef, useState } from 'react';
import { Check, Loader2 } from 'lucide-react';

interface HoldToConfirmButtonProps {
  label: string;
  doneLabel?: string;
  durationMs?: number;
  variant?: 'danger' | 'primary';
  disabled?: boolean;
  loading?: boolean;
  resetAfterMs?: number;
  onConfirm: () => void | Promise<void>;
  className?: string;
}

/**
 * Press-and-hold confirmation button (1.2s fill sweep, early release rewinds).
 * Strictly zero glow; supports mouse, touch, and keyboard Space/Enter hold.
 */
export function HoldToConfirmButton({
  label,
  doneLabel = 'Done',
  durationMs = 1200,
  variant = 'danger',
  disabled = false,
  loading = false,
  resetAfterMs = 2000,
  onConfirm,
  className = '',
}: HoldToConfirmButtonProps) {
  const [progress, setProgress] = useState(0);
  const [confirmed, setConfirmed] = useState(false);

  const progressRef = useRef(0);
  const holdingRef = useRef(false);
  const confirmedRef = useRef(false);
  const rafRef = useRef<number | null>(null);
  const lastTimeRef = useRef(0);
  const resetTimerRef = useRef<number | null>(null);

  useEffect(() => {
    return () => {
      if (rafRef.current) cancelAnimationFrame(rafRef.current);
      if (resetTimerRef.current) window.clearTimeout(resetTimerRef.current);
    };
  }, []);

  const tick = (now: number) => {
    if (!lastTimeRef.current) lastTimeRef.current = now;
    const dt = now - lastTimeRef.current;
    lastTimeRef.current = now;

    if (holdingRef.current) {
      progressRef.current = Math.min(1, progressRef.current + dt / durationMs);
      setProgress(progressRef.current);

      if (progressRef.current >= 1) {
        holdingRef.current = false;
        confirmedRef.current = true;
        setConfirmed(true);
        setProgress(0);
        progressRef.current = 0;
        rafRef.current = null;
        void onConfirm();

        if (resetAfterMs > 0) {
          resetTimerRef.current = window.setTimeout(() => {
            confirmedRef.current = false;
            setConfirmed(false);
          }, resetAfterMs);
        }
        return;
      }
    } else {
      progressRef.current = Math.max(0, progressRef.current - dt / 420);
      setProgress(progressRef.current);
      if (progressRef.current <= 0) {
        rafRef.current = null;
        return;
      }
    }

    rafRef.current = requestAnimationFrame(tick);
  };

  const startHold = () => {
    if (disabled || loading || confirmedRef.current) return;
    holdingRef.current = true;
    lastTimeRef.current = 0;
    if (!rafRef.current) rafRef.current = requestAnimationFrame(tick);
  };

  const endHold = () => {
    if (!holdingRef.current) return;
    holdingRef.current = false;
    lastTimeRef.current = 0;
    if (!rafRef.current) rafRef.current = requestAnimationFrame(tick);
  };

  const inverted = progress > 0.45 && !confirmed;

  const baseTone =
    variant === 'danger'
      ? 'border-rose-300 dark:border-rose-800/80 bg-rose-50 dark:bg-rose-950/30 text-rose-600 dark:text-rose-400'
      : 'border-[#036D3D]/35 dark:border-[#0A874E]/50 bg-[#E5F0E7] dark:bg-[#162920] text-[#036D3D] dark:text-[#34D399]';

  const fillTone =
    variant === 'danger'
      ? 'bg-rose-600 dark:bg-rose-600'
      : 'bg-[#036D3D] dark:bg-[#0A874E]';

  const confirmedTone =
    'border-[#036D3D]/40 dark:border-[#0A874E]/60 bg-[#E5F0E7] dark:bg-[#162920] text-[#036D3D] dark:text-[#34D399]';

  return (
    <button
      type="button"
      disabled={disabled || loading}
      onPointerDown={startHold}
      onPointerUp={endHold}
      onPointerLeave={endHold}
      onPointerCancel={endHold}
      onKeyDown={(e) => {
        if ((e.key === ' ' || e.key === 'Enter') && !e.repeat) {
          e.preventDefault();
          startHold();
        }
      }}
      onKeyUp={(e) => {
        if (e.key === ' ' || e.key === 'Enter') {
          endHold();
        }
      }}
      aria-label={label}
      className={`relative inline-flex items-center justify-center gap-2 px-4 py-2 rounded-xl border text-[13px] font-semibold overflow-hidden select-none touch-none transition-colors duration-200 disabled:opacity-55 disabled:cursor-not-allowed active:scale-[0.98] ${
        confirmed ? confirmedTone : baseTone
      } ${className}`}
    >
      {/* Sweep fill layer */}
      <span
        aria-hidden="true"
        style={{ transform: `scaleX(${progress})` }}
        className={`absolute inset-0 origin-left pointer-events-none ${fillTone}`}
      />

      {/* Content */}
      <span
        className={`relative z-10 inline-flex items-center gap-1.5 transition-colors duration-150 ${
          inverted ? 'text-white' : ''
        }`}
      >
        {loading ? (
          <Loader2 className="w-3.5 h-3.5 animate-spin" />
        ) : confirmed ? (
          <Check className="w-3.5 h-3.5" strokeWidth={2.6} />
        ) : null}
        <span>{confirmed ? doneLabel : label}</span>
      </span>
    </button>
  );
}
