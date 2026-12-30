'use client';

import React from 'react';
import Link from 'next/link';
import { HugeiconsIcon } from '@hugeicons/react';
import { ArrowDown01Icon, ArrowUp01Icon } from '@hugeicons/core-free-icons';

export type ErpKpiVariant = 'emerald' | 'obsidian' | 'surface';

interface ErpKpiCardProps {
  label: string;
  value: string;
  meta?: string;
  deltaPct?: number;
  deltaLabel?: string;
  icon: any;
  iconToneClass?: string;
  variant?: ErpKpiVariant;
  href?: string;
}

export function ErpKpiCard({
  label,
  value,
  meta,
  deltaPct,
  deltaLabel,
  icon,
  iconToneClass = 'bg-secondary text-foreground',
  variant = 'surface',
  href,
}: ErpKpiCardProps) {
  const isEmerald = variant === 'emerald';
  const isObsidian = variant === 'obsidian';
  const isDarkSurface = isEmerald || isObsidian;

  const containerClass = isEmerald
    ? 'bg-gradient-to-br from-[#036D3D] to-[#024E2B] text-white border-[#024E2B]'
    : isObsidian
      ? 'bg-[#1D1B18] dark:bg-[#2B2825] text-white border-[#2E2B28]'
      : 'bg-card text-foreground border-border hover:border-[#036D3D]/35';

  const iconBoxClass = isDarkSurface
    ? 'bg-white/15 text-white'
    : iconToneClass;

  const hasDelta = typeof deltaPct === 'number' && Number.isFinite(deltaPct);
  const isPositive = (deltaPct ?? 0) >= 0;

  const content = (
    <div
      className={`group relative h-full rounded-2xl border p-5 transition-colors flex flex-col justify-between overflow-hidden ${containerClass}`}
    >
      <div className="flex items-start justify-between gap-3">
        <div className="min-w-0">
          <p
            className={`text-[12.5px] font-semibold tracking-[-0.01em] ${
              isDarkSurface ? 'text-white/80' : 'text-muted-foreground'
            }`}
          >
            {label}
          </p>
          <p className="mt-2 font-display text-[30px] font-extrabold leading-none tracking-[-0.03em] tabular-nums">
            {value}
          </p>
        </div>

        <div
          className={`w-10 h-10 rounded-xl flex items-center justify-center shrink-0 ${iconBoxClass}`}
        >
          <HugeiconsIcon icon={icon} size={19} strokeWidth={1.9} />
        </div>
      </div>

      <div className="mt-4 flex flex-wrap items-center justify-between gap-2 text-[12px]">
        {hasDelta ? (
          <span
            className={`inline-flex items-center gap-1 font-bold tabular-nums ${
              isDarkSurface
                ? isPositive
                  ? 'text-emerald-200'
                  : 'text-rose-200'
                : isPositive
                  ? 'text-[#036D3D] dark:text-[#34D399]'
                  : 'text-rose-600 dark:text-rose-400'
            }`}
          >
            <HugeiconsIcon
              icon={isPositive ? ArrowUp01Icon : ArrowDown01Icon}
              size={13}
              strokeWidth={2.5}
            />
            {isPositive ? '+' : ''}
            {deltaPct!.toFixed(1)}%
            {deltaLabel && (
              <span
                className={`font-medium ml-0.5 ${
                  isDarkSurface ? 'text-white/70' : 'text-muted-foreground'
                }`}
              >
                {deltaLabel}
              </span>
            )}
          </span>
        ) : (
          <span />
        )}

        {meta && (
          <span
            className={`font-medium tabular-nums truncate ${
              isDarkSurface ? 'text-white/75' : 'text-muted-foreground'
            }`}
          >
            {meta}
          </span>
        )}
      </div>
    </div>
  );

  if (href) {
    return (
      <Link href={href} className="block h-full focus:outline-none focus-visible:ring-2 focus-visible:ring-[#036D3D] rounded-2xl">
        {content}
      </Link>
    );
  }
  return content;
}
