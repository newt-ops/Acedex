'use client';

import React from 'react';

type BadgeTone = 'success' | 'warning' | 'danger' | 'info' | 'neutral';

const TONE_MAP: Record<BadgeTone, string> = {
  success:
    'bg-emerald-50 dark:bg-emerald-950/40 text-emerald-700 dark:text-emerald-300 border-emerald-200 dark:border-emerald-800/70',
  warning:
    'bg-amber-50 dark:bg-amber-950/40 text-amber-700 dark:text-amber-300 border-amber-200 dark:border-amber-800/70',
  danger:
    'bg-rose-50 dark:bg-rose-950/40 text-rose-700 dark:text-rose-300 border-rose-200 dark:border-rose-800/70',
  info: 'bg-sky-50 dark:bg-sky-950/40 text-sky-700 dark:text-sky-300 border-sky-200 dark:border-sky-800/70',
  neutral: 'bg-secondary text-muted-foreground border-border',
};

const DOT_MAP: Record<BadgeTone, string> = {
  success: 'bg-emerald-500',
  warning: 'bg-amber-500',
  danger: 'bg-rose-500',
  info: 'bg-sky-500',
  neutral: 'bg-muted-foreground/60',
};

export function StatusBadge({
  label,
  tone = 'neutral',
  dot = false,
}: {
  label: string;
  tone?: BadgeTone;
  dot?: boolean;
}) {
  return (
    <span
      className={`inline-flex items-center gap-1.5 px-2.5 py-0.5 rounded-full border text-[11px] font-semibold uppercase tracking-[0.03em] whitespace-nowrap ${TONE_MAP[tone]}`}
    >
      {dot && <span className={`w-1.5 h-1.5 rounded-full ${DOT_MAP[tone]}`} />}
      <span>{label}</span>
    </span>
  );
}

export function toneForAppStatus(status?: string): BadgeTone {
  if (status === 'published') return 'success';
  if (status === 'unlisted') return 'info';
  return 'warning';
}

export function toneForReleaseStatus(status?: string): BadgeTone {
  if (status === 'published') return 'success';
  if (status === 'halted') return 'danger';
  if (status === 'archived') return 'neutral';
  return 'warning';
}

export function toneForUserStatus(status?: string): BadgeTone {
  if (status === 'active') return 'success';
  if (status === 'suspended') return 'danger';
  return 'warning';
}

export function toneForRole(role?: string): BadgeTone {
  if (role === 'super_admin' || role === 'admin') return 'success';
  if (role === 'content_manager') return 'warning';
  if (role === 'beta_tester') return 'info';
  return 'neutral';
}

export function formatRoleLabel(role?: string): string {
  switch (role) {
    case 'super_admin':
      return 'Super Admin';
    case 'content_manager':
      return 'Content Manager';
    case 'beta_tester':
      return 'Beta Tester';
    case 'admin':
      return 'Admin';
    case 'student':
    default:
      return 'Student';
  }
}

export function safeCount(val: unknown): number {
  if (typeof val === 'number' && Number.isFinite(val)) return val;
  if (val && typeof val === 'object') {
    const obj = val as Record<string, unknown>;
    if (typeof obj.total === 'number' && Number.isFinite(obj.total)) return obj.total;
    if (typeof obj.value === 'number' && Number.isFinite(obj.value)) return obj.value;
    if (typeof obj.count === 'number' && Number.isFinite(obj.count)) return obj.count;
  }
  return 0;
}
