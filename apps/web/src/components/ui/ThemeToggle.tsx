'use client';

import React, { useEffect, useState } from 'react';
import { HugeiconsIcon } from '@hugeicons/react';
import { LaptopIcon, Moon02Icon, Sun02Icon } from '@hugeicons/core-free-icons';

export type ThemeMode = 'system' | 'light' | 'dark';
export type ThemeToggleVariant = 'capsule' | 'labeled' | 'orbit';

interface ThemeToggleProps {
  variant?: ThemeToggleVariant;
  className?: string;
}

const MODES: { id: ThemeMode; label: string; title: string }[] = [
  { id: 'system', label: 'Auto', title: 'System Theme' },
  { id: 'light', label: 'Light', title: 'Light Theme' },
  { id: 'dark', label: 'Dark', title: 'Dark Theme' },
];

export function ThemeToggle({
  variant = 'capsule',
  className = '',
}: ThemeToggleProps) {
  const [mode, setMode] = useState<ThemeMode>('light');
  const [resolvedDark, setResolvedDark] = useState<boolean>(false);
  const [mounted, setMounted] = useState<boolean>(false);

  const applyMode = (nextMode: ThemeMode) => {
    setMode(nextMode);
    try {
      localStorage.setItem('acedex_theme', nextMode);
    } catch (_) {}

    const prefersDark =
      typeof window !== 'undefined' &&
      window.matchMedia('(prefers-color-scheme: dark)').matches;
    const isDark = nextMode === 'dark' || (nextMode === 'system' && prefersDark);

    setResolvedDark(isDark);
    if (isDark) {
      document.documentElement.classList.add('dark');
      document.documentElement.classList.remove('light');
    } else {
      document.documentElement.classList.add('light');
      document.documentElement.classList.remove('dark');
    }
  };

  useEffect(() => {
    setMounted(true);
    let stored: string | null = null;
    try {
      stored = localStorage.getItem('acedex_theme');
    } catch (_) {}

    const initialMode: ThemeMode =
      stored === 'system' || stored === 'light' || stored === 'dark'
        ? stored
        : document.documentElement.classList.contains('dark')
          ? 'dark'
          : 'light';

    setMode(initialMode);
    const mq = window.matchMedia('(prefers-color-scheme: dark)');
    const syncResolved = (m: ThemeMode) => {
      const dark = m === 'dark' || (m === 'system' && mq.matches);
      setResolvedDark(dark);
    };
    syncResolved(initialMode);

    const onMediaChange = () => {
      let latest: string | null = null;
      try {
        latest = localStorage.getItem('acedex_theme');
      } catch (_) {}
      if (latest === 'system') {
        applyMode('system');
      }
    };
    mq.addEventListener('change', onMediaChange);
    return () => mq.removeEventListener('change', onMediaChange);
  }, []);

  if (!mounted) {
    if (variant === 'orbit') {
      return (
        <div
          className={`w-[76px] h-[40px] rounded-full border border-border bg-secondary ${className}`}
        />
      );
    }
    if (variant === 'labeled') {
      return (
        <div
          className={`w-[290px] h-[44px] rounded-full border border-border bg-secondary ${className}`}
        />
      );
    }
    return (
      <div
        className={`w-[114px] h-[40px] rounded-full border border-border bg-secondary ${className}`}
      />
    );
  }

  const activeIndex = Math.max(
    0,
    MODES.findIndex((m) => m.id === mode),
  );

  // Style 03: Single-Tap Binary Orbit Switch (Light <-> Dark, Zero Glow)
  if (variant === 'orbit') {
    return (
      <button
        type="button"
        role="switch"
        aria-checked={resolvedDark}
        aria-label={resolvedDark ? 'Switch to Light Mode' : 'Switch to Dark Mode'}
        onClick={() => applyMode(resolvedDark ? 'light' : 'dark')}
        className={`relative inline-flex items-center justify-between w-[76px] h-[40px] p-[3px] rounded-full bg-secondary border-[1.4px] border-border transition-colors duration-300 active:scale-95 cursor-pointer select-none ${className}`}
      >
        <span
          aria-hidden="true"
          className="w-[30px] h-[30px] flex items-center justify-center text-muted-foreground/80 pointer-events-none"
        >
          <HugeiconsIcon icon={Sun02Icon} size={14} strokeWidth={2} />
        </span>
        <span
          aria-hidden="true"
          className="w-[30px] h-[30px] flex items-center justify-center text-muted-foreground/80 pointer-events-none"
        >
          <HugeiconsIcon icon={Moon02Icon} size={13.5} strokeWidth={2} />
        </span>
        <span
          aria-hidden="true"
          style={{
            transform: resolvedDark ? 'translateX(35px)' : 'translateX(0px)',
            transition: 'transform 340ms cubic-bezier(0.22, 1.15, 0.36, 1)',
          }}
          className="absolute top-[2.5px] left-[2.5px] w-[32px] h-[32px] rounded-full bg-[#036D3D] dark:bg-[#0A874E] border-[1.2px] border-[#02532E] dark:border-[#34D399]/60 text-white flex items-center justify-center pointer-events-none"
        >
          <HugeiconsIcon
            icon={resolvedDark ? Moon02Icon : Sun02Icon}
            size={15}
            strokeWidth={2.1}
          />
        </span>
      </button>
    );
  }

  // Style 02: Expanding Labeled Segment Pill (Auto / Light / Dark, Zero Glow)
  if (variant === 'labeled') {
    return (
      <div
        role="group"
        aria-label="Theme Appearance"
        className={`relative inline-grid grid-cols-3 p-[4px] rounded-full bg-secondary border-[1.2px] border-border select-none ${className}`}
      >
        <div
          aria-hidden="true"
          style={{
            transform: `translateX(${activeIndex * 94}px)`,
            transition: 'transform 360ms cubic-bezier(0.22, 1.15, 0.36, 1)',
          }}
          className="absolute top-[4px] left-[4px] w-[94px] h-[34px] rounded-full bg-card border-[1.4px] border-[#036D3D] dark:border-[#34D399] pointer-events-none"
        />
        {MODES.map((item) => {
          const isActive = mode === item.id;
          const iconData =
            item.id === 'system'
              ? LaptopIcon
              : item.id === 'light'
                ? Sun02Icon
                : Moon02Icon;
          return (
            <button
              key={item.id}
              type="button"
              onClick={() => applyMode(item.id)}
              title={item.title}
              aria-pressed={isActive}
              className={`relative z-10 w-[94px] h-[34px] rounded-full inline-flex items-center justify-center gap-1.5 text-[12.5px] font-bold tracking-[-0.01em] transition-colors duration-200 active:scale-95 cursor-pointer ${
                isActive
                  ? 'text-[#036D3D] dark:text-[#34D399]'
                  : 'text-muted-foreground'
              }`}
            >
              <HugeiconsIcon icon={iconData} size={13.5} strokeWidth={2} />
              <span>{item.label}</span>
            </button>
          );
        })}
      </div>
    );
  }

  // Style 01 (Default): Signature 3-Way Icon Capsule (System / Light / Dark, Zero Glow)
  return (
    <div
      role="group"
      aria-label="Theme Capsule"
      className={`relative inline-grid grid-cols-3 p-[3px] rounded-full bg-secondary border-[1.2px] border-border select-none ${className}`}
    >
      <div
        aria-hidden="true"
        style={{
          transform: `translateX(${activeIndex * 36}px)`,
          transition: 'transform 360ms cubic-bezier(0.22, 1.15, 0.36, 1)',
        }}
        className="absolute top-[3px] left-[3px] w-[36px] h-[32px] rounded-full bg-[#036D3D] dark:bg-[#0A874E] border-[1.2px] border-[#02532E] dark:border-[#34D399]/60 pointer-events-none"
      />
      {MODES.map((item) => {
        const isActive = mode === item.id;
        const iconData =
          item.id === 'system'
            ? LaptopIcon
            : item.id === 'light'
              ? Sun02Icon
              : Moon02Icon;
        const rotateClass =
          isActive && item.id === 'light'
            ? 'rotate-45 scale-105'
            : isActive && item.id === 'dark'
              ? '-rotate-12 scale-105'
              : isActive
                ? 'scale-105'
                : '';
        return (
          <button
            key={item.id}
            type="button"
            onClick={() => applyMode(item.id)}
            aria-label={item.title}
            title={item.title}
            aria-pressed={isActive}
            className={`relative z-10 w-[36px] h-[32px] rounded-full flex items-center justify-center transition-colors duration-200 active:scale-90 cursor-pointer ${
              isActive
                ? 'text-white'
                : 'text-muted-foreground'
            }`}
          >
            <HugeiconsIcon
              icon={iconData}
              size={15}
              strokeWidth={1.95}
              className={`transition-transform duration-300 ${rotateClass}`}
            />
          </button>
        );
      })}
    </div>
  );
}
