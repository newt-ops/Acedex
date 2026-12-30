'use client';

import React, { useCallback, useEffect, useLayoutEffect, useRef, useState } from 'react';

export interface TabGlideOption<T extends string | number> {
  value: T;
  label: React.ReactNode;
  count?: number;
}

interface TabPillGlideProps<T extends string | number> {
  options: TabGlideOption<T>[];
  value: T;
  onChange: (value: T) => void;
  size?: 'sm' | 'md';
  tone?: 'emerald' | 'surface';
  fullWidth?: boolean;
  className?: string;
}

/**
 * Segmented tab control with a smoothly gliding solid active pill (zero glow).
 */
export function TabPillGlide<T extends string | number>({
  options,
  value,
  onChange,
  size = 'sm',
  tone = 'emerald',
  fullWidth = false,
  className = '',
}: TabPillGlideProps<T>) {
  const containerRef = useRef<HTMLDivElement | null>(null);
  const btnRefs = useRef<(HTMLButtonElement | null)[]>([]);
  const [pill, setPill] = useState<{ left: number; width: number; ready: boolean }>({
    left: 2,
    width: 0,
    ready: false,
  });

  const measure = useCallback(() => {
    const activeIdx = options.findIndex((o) => o.value === value);
    const activeEl = btnRefs.current[activeIdx];
    const container = containerRef.current;
    if (!activeEl || !container) return;
    setPill({
      left: activeEl.offsetLeft,
      width: activeEl.offsetWidth,
      ready: true,
    });
  }, [options, value]);

  useLayoutEffect(() => {
    measure();
  }, [measure]);

  useEffect(() => {
    const container = containerRef.current;
    if (!container || typeof ResizeObserver === 'undefined') return;
    const ro = new ResizeObserver(() => measure());
    ro.observe(container);
    return () => ro.disconnect();
  }, [measure]);

  const padClass = size === 'sm' ? 'px-2.5 py-1 text-[12px]' : 'px-3 py-1.5 text-[12.5px]';
  const pillColor =
    tone === 'emerald'
      ? 'bg-[#036D3D] dark:bg-[#0A874E]'
      : 'bg-secondary border border-border/60';

  return (
    <div
      ref={containerRef}
      role="tablist"
      className={`relative inline-flex items-center rounded-xl border border-border bg-background p-0.5 select-none ${
        fullWidth ? 'w-full' : ''
      } ${className}`}
    >
      {/* Floating active pill */}
      <span
        aria-hidden="true"
        style={{
          width: pill.width,
          transform: `translateX(${pill.left - 2}px)`,
          opacity: pill.ready && pill.width > 0 ? 1 : 0,
        }}
        className={`absolute left-0.5 top-0.5 bottom-0.5 rounded-[9px] pointer-events-none transition-[transform,width,opacity] duration-[280ms] ease-[cubic-bezier(0.32,0.72,0,1)] will-change-[transform,width] ${pillColor}`}
      />

      {options.map((opt, idx) => {
        const selected = opt.value === value;
        return (
          <button
            key={String(opt.value)}
            ref={(el) => {
              btnRefs.current[idx] = el;
            }}
            type="button"
            role="tab"
            aria-selected={selected}
            onClick={() => onChange(opt.value)}
            className={`relative z-10 inline-flex items-center justify-center gap-1.5 rounded-[9px] font-semibold capitalize tabular-nums transition-colors duration-200 whitespace-nowrap ${
              fullWidth ? 'flex-1' : ''
            } ${padClass} ${
              selected
                ? tone === 'emerald'
                  ? 'text-white'
                  : 'text-foreground'
                : 'text-muted-foreground hover:text-foreground'
            }`}
          >
            <span>{opt.label}</span>
            {opt.count !== undefined && (
              <span
                className={`text-[10.5px] tabular-nums ${
                  selected && tone === 'emerald'
                    ? 'text-white/80'
                    : 'text-muted-foreground/75'
                }`}
              >
                {opt.count}
              </span>
            )}
          </button>
        );
      })}
    </div>
  );
}
