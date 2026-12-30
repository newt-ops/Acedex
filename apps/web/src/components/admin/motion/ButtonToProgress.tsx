'use client';

import React from 'react';
import { Check, X } from 'lucide-react';

export type ButtonProgressStatus = 'idle' | 'progress' | 'done' | 'error';

interface ButtonToProgressProps {
  label: string;
  doneLabel?: string;
  errorLabel?: string;
  status: ButtonProgressStatus;
  /** 0 to 100 */
  progress?: number;
  icon?: React.ReactNode;
  disabled?: boolean;
  type?: 'button' | 'submit';
  onClick?: () => void;
  className?: string;
}

/**
 * Morphs a pill button into a thin horizontal progress bar with live %,
 * then springs into an emerald Done state (strictly zero glow).
 */
export function ButtonToProgress({
  label,
  doneLabel = 'Done',
  errorLabel = 'Failed',
  status,
  progress = 0,
  icon,
  disabled = false,
  type = 'button',
  onClick,
  className = '',
}: ButtonToProgressProps) {
  const clamped = Math.max(0, Math.min(100, Math.round(progress)));
  const isProgress = status === 'progress';
  const isDone = status === 'done';
  const isError = status === 'error';

  return (
    <div className={`inline-flex flex-col items-center gap-1.5 ${className}`}>
      <button
        type={type}
        disabled={disabled || isProgress}
        onClick={onClick}
        style={{
          width: isProgress ? 220 : isDone ? 140 : undefined,
          height: isProgress ? 10 : 40,
        }}
        className={`relative inline-flex items-center justify-center rounded-full overflow-hidden font-semibold text-[13px] min-w-[148px] px-5 transition-[width,height,background-color,border-color,color,transform] duration-[420ms] ease-[cubic-bezier(0.32,0.72,0,1)] active:scale-[0.97] disabled:cursor-not-allowed ${
          isProgress
            ? 'bg-[#DCE3DF] dark:bg-[#2E2B28] border border-transparent min-w-0 px-0'
            : isDone
            ? 'bg-[#E5F0E7] dark:bg-[#162920] text-[#036D3D] dark:text-[#34D399] border border-[#036D3D]/35 dark:border-[#0A874E]/50'
            : isError
            ? 'bg-rose-50 dark:bg-rose-950/40 text-rose-600 dark:text-rose-400 border border-rose-300 dark:border-rose-800/70'
            : 'bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] dark:hover:bg-[#0C9C5B] text-white border border-transparent'
        }`}
      >
        {/* Solid progress bar */}
        <span
          aria-hidden="true"
          style={{ transform: `scaleX(${clamped / 100})` }}
          className={`absolute inset-0 origin-left bg-[#036D3D] dark:bg-[#0A874E] transition-opacity duration-200 ${
            isProgress ? 'opacity-100' : 'opacity-0'
          }`}
        />

        {/* Button label */}
        <span
          className={`relative z-10 inline-flex items-center gap-1.5 whitespace-nowrap transition-[opacity,transform] duration-200 ${
            isProgress ? 'opacity-0 scale-90 pointer-events-none' : 'opacity-100 scale-100'
          }`}
        >
          {isDone ? (
            <>
              <Check className="w-4 h-4" strokeWidth={2.5} />
              <span>{doneLabel}</span>
            </>
          ) : isError ? (
            <>
              <X className="w-4 h-4" strokeWidth={2.5} />
              <span>{errorLabel}</span>
            </>
          ) : (
            <>
              {icon}
              <span>{label}</span>
            </>
          )}
        </span>
      </button>

      <span
        aria-live="polite"
        className={`h-4 text-[11.5px] font-semibold tabular-nums text-muted-foreground transition-[opacity,transform] duration-200 ${
          isProgress ? 'opacity-100 translate-y-0' : 'opacity-0 -translate-y-1 pointer-events-none'
        }`}
      >
        {clamped}%
      </span>
    </div>
  );
}
