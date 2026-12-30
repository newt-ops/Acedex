'use client';

import React, { useEffect, useRef } from 'react';
import { Check, Loader2, X } from 'lucide-react';

export type ButtonMorphState = 'idle' | 'loading' | 'success' | 'error';

interface ButtonMorphProps
  extends React.ButtonHTMLAttributes<HTMLButtonElement> {
  variant?: 'primary' | 'secondary' | 'danger' | 'obsidian';
  state?: ButtonMorphState;
  magnetic?: boolean;
  icon?: React.ReactNode;
  successLabel?: string;
  errorLabel?: string;
  loadingLabel?: string;
  size?: 'sm' | 'md';
}

/**
 * Magnetic spring + state-morphing button (zero glow, 60fps pointer physics).
 */
export function ButtonMorph({
  variant = 'primary',
  state = 'idle',
  magnetic = true,
  icon,
  successLabel = 'Done',
  errorLabel = 'Failed',
  loadingLabel,
  size = 'md',
  className = '',
  children,
  disabled,
  ...rest
}: ButtonMorphProps) {
  const btnRef = useRef<HTMLButtonElement | null>(null);
  const innerRef = useRef<HTMLSpanElement | null>(null);
  const rafRef = useRef<number | null>(null);
  const targetRef = useRef({ x: 0, y: 0 });
  const currentRef = useRef({ x: 0, y: 0 });
  const velRef = useRef({ x: 0, y: 0 });

  useEffect(() => {
    return () => {
      if (rafRef.current) cancelAnimationFrame(rafRef.current);
    };
  }, []);

  const canMagnet = () => {
    if (!magnetic || disabled || state === 'loading') return false;
    if (typeof window === 'undefined') return false;
    if (window.matchMedia?.('(prefers-reduced-motion: reduce)').matches) return false;
    if (window.matchMedia?.('(pointer: coarse)').matches) return false;
    return true;
  };

  const animate = () => {
    const stiffness = 0.14;
    const damping = 0.72;
    const t = targetRef.current;
    const c = currentRef.current;
    const v = velRef.current;

    v.x = (v.x + (t.x - c.x) * stiffness) * damping;
    v.y = (v.y + (t.y - c.y) * stiffness) * damping;
    c.x += v.x;
    c.y += v.y;

    if (btnRef.current) {
      btnRef.current.style.transform = `translate3d(${c.x.toFixed(2)}px, ${c.y.toFixed(2)}px, 0)`;
    }
    if (innerRef.current) {
      innerRef.current.style.transform = `translate3d(${(c.x * 0.35).toFixed(2)}px, ${(c.y * 0.35).toFixed(2)}px, 0)`;
    }

    if (
      Math.abs(t.x - c.x) > 0.05 ||
      Math.abs(t.y - c.y) > 0.05 ||
      Math.abs(v.x) > 0.05 ||
      Math.abs(v.y) > 0.05
    ) {
      rafRef.current = requestAnimationFrame(animate);
    } else {
      rafRef.current = null;
    }
  };

  const handlePointerMove = (e: React.PointerEvent<HTMLButtonElement>) => {
    rest.onPointerMove?.(e);
    if (!canMagnet() || !btnRef.current) return;
    const rect = btnRef.current.getBoundingClientRect();
    const dx = e.clientX - (rect.left + rect.width / 2);
    const dy = e.clientY - (rect.top + rect.height / 2);
    targetRef.current = {
      x: Math.max(-10, Math.min(10, dx * 0.22)),
      y: Math.max(-7, Math.min(7, dy * 0.22)),
    };
    if (!rafRef.current) rafRef.current = requestAnimationFrame(animate);
  };

  const handlePointerLeave = (e: React.PointerEvent<HTMLButtonElement>) => {
    rest.onPointerLeave?.(e);
    targetRef.current = { x: 0, y: 0 };
    if (!rafRef.current) rafRef.current = requestAnimationFrame(animate);
  };

  const variantClasses = {
    primary:
      'bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] dark:hover:bg-[#0C9C5B] text-white border border-transparent',
    obsidian:
      'bg-[#18181B] dark:bg-[#F5F3EC] hover:bg-[#27272A] dark:hover:bg-white text-white dark:text-[#161412] border border-transparent',
    secondary:
      'bg-card hover:bg-secondary text-foreground border border-border',
    danger:
      'bg-rose-600 hover:bg-rose-700 text-white border border-transparent',
  }[variant];

  const stateClasses =
    state === 'success'
      ? '!bg-[#E5F0E7] dark:!bg-[#162920] !text-[#036D3D] dark:!text-[#34D399] !border-[#036D3D]/35 dark:!border-[#0A874E]/50'
      : state === 'error'
      ? '!bg-rose-50 dark:!bg-rose-950/40 !text-rose-600 dark:!text-rose-400 !border-rose-300 dark:!border-rose-800/70'
      : variantClasses;

  const sizeClasses =
    size === 'sm' ? 'px-3 py-1.5 text-[12px] rounded-lg' : 'px-4 py-2 text-[13px] rounded-xl';

  return (
    <button
      ref={btnRef}
      disabled={disabled || state === 'loading'}
      onPointerMove={handlePointerMove}
      onPointerLeave={handlePointerLeave}
      className={`inline-flex items-center justify-center font-semibold transition-colors duration-200 active:scale-[0.96] disabled:opacity-60 disabled:cursor-not-allowed will-change-transform select-none ${sizeClasses} ${stateClasses} ${className}`}
      {...rest}
    >
      <span
        ref={innerRef}
        className="inline-flex items-center gap-1.5 will-change-transform"
      >
        {state === 'loading' ? (
          <>
            <Loader2 className="w-3.5 h-3.5 animate-spin shrink-0" />
            {loadingLabel ? <span>{loadingLabel}</span> : children}
          </>
        ) : state === 'success' ? (
          <>
            <Check className="w-3.5 h-3.5 shrink-0" strokeWidth={2.6} />
            <span>{successLabel}</span>
          </>
        ) : state === 'error' ? (
          <>
            <X className="w-3.5 h-3.5 shrink-0" strokeWidth={2.6} />
            <span>{errorLabel}</span>
          </>
        ) : (
          <>
            {icon}
            {children}
          </>
        )}
      </span>
    </button>
  );
}
