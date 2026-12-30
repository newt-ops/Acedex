'use client';

import React from 'react';

export interface BreakdownBarItem {
  label: string;
  valueLabel: string;
  pct: number;
  barClass?: string;
}

export function ErpBreakdownCard({
  title,
  subtitle,
  items,
  footer,
  emptyLabel = 'No data yet',
}: {
  title: string;
  subtitle?: string;
  items: BreakdownBarItem[];
  footer?: React.ReactNode;
  emptyLabel?: string;
}) {
  return (
    <section className="rounded-2xl border border-border bg-card p-5 flex flex-col h-full">
      <div className="flex items-baseline justify-between gap-2 mb-4">
        <h2 className="font-display text-[15px] font-bold text-foreground">{title}</h2>
        {subtitle && (
          <span className="text-[12px] font-semibold text-muted-foreground tabular-nums">
            {subtitle}
          </span>
        )}
      </div>

      {items.length === 0 ? (
        <div className="flex-1 flex items-center justify-center py-6 text-[12.5px] text-muted-foreground">
          {emptyLabel}
        </div>
      ) : (
        <div className="space-y-3.5 flex-1">
          {items.map((item) => (
            <div key={item.label}>
              <div className="flex items-center justify-between text-[12.5px] mb-1.5 gap-2">
                <span className="font-semibold text-foreground truncate">{item.label}</span>
                <span className="font-bold text-muted-foreground tabular-nums whitespace-nowrap">
                  {item.valueLabel}
                </span>
              </div>
              <div className="h-2 w-full rounded-full bg-secondary overflow-hidden">
                <div
                  className={`h-full rounded-full transition-all duration-500 ${
                    item.barClass || 'bg-[#036D3D] dark:bg-[#0A874E]'
                  }`}
                  style={{ width: `${Math.min(100, Math.max(0, item.pct))}%` }}
                />
              </div>
            </div>
          ))}
        </div>
      )}

      {footer && <div className="mt-4 pt-3.5 border-t border-border">{footer}</div>}
    </section>
  );
}
