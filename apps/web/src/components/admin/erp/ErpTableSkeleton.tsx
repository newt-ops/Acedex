'use client';

import React from 'react';

export function ErpTableSkeleton({
  rows = 7,
  label = 'Loading queue',
}: {
  rows?: number;
  label?: string;
}) {
  return (
    <div
      className="rounded-2xl border border-border bg-card overflow-hidden"
      aria-busy="true"
      aria-label={label}
    >
      <div className="h-10 bg-secondary/40 border-b border-border px-5 flex items-center gap-6">
        <div className="erp-shimmer h-3 w-20 rounded" />
        <div className="erp-shimmer h-3 w-28 rounded" />
        <div className="erp-shimmer h-3 w-16 rounded hidden sm:block" />
        <div className="erp-shimmer h-3 w-20 rounded hidden md:block" />
        <div className="ml-auto erp-shimmer h-3 w-16 rounded" />
      </div>
      <div className="divide-y divide-border">
        {Array.from({ length: rows }).map((_, i) => (
          <div key={i} className="px-5 py-4 flex items-center gap-4">
            <div className="erp-shimmer w-4 h-4 rounded shrink-0" />
            <div className="erp-shimmer h-5 w-24 rounded-md shrink-0" />
            <div className="flex-1 min-w-[120px] space-y-1.5">
              <div className="erp-shimmer h-3.5 w-48 max-w-full rounded-md" />
              <div className="erp-shimmer h-2.5 w-28 rounded-md" />
            </div>
            <div className="erp-shimmer h-5 w-16 rounded-full hidden sm:block" />
            <div className="erp-shimmer h-5 w-20 rounded-full hidden md:block" />
            <div className="erp-shimmer h-8 w-20 rounded-lg shrink-0" />
          </div>
        ))}
      </div>
    </div>
  );
}
