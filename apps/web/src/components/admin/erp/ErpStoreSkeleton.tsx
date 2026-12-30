'use client';

import React from 'react';

export function ErpStoreSkeleton({ view = 'grid' }: { view?: 'grid' | 'table' }) {
  return (
    <div className="space-y-5" aria-busy="true" aria-label="Loading apps">
      {/* KPI Strip */}
      <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4">
        {Array.from({ length: 4 }).map((_, i) => (
          <div
            key={i}
            className="rounded-2xl border border-border bg-card p-5 h-[126px] flex flex-col justify-between"
          >
            <div className="flex items-start justify-between">
              <div className="space-y-2.5">
                <div className="erp-shimmer h-3.5 w-24 rounded-md" />
                <div className="erp-shimmer h-7 w-20 rounded-lg" />
              </div>
              <div className="erp-shimmer w-10 h-10 rounded-xl" />
            </div>
            <div className="erp-shimmer h-3 w-28 rounded-md" />
          </div>
        ))}
      </div>

      {/* Toolbar */}
      <div className="rounded-2xl border border-border bg-card p-3 flex flex-wrap items-center justify-between gap-3">
        <div className="flex items-center gap-2 flex-1 min-w-[200px]">
          <div className="erp-shimmer h-9 w-64 rounded-xl" />
          <div className="erp-shimmer h-9 w-56 rounded-xl hidden sm:block" />
        </div>
        <div className="flex items-center gap-2">
          <div className="erp-shimmer h-9 w-24 rounded-xl" />
          <div className="erp-shimmer h-9 w-24 rounded-xl" />
        </div>
      </div>

      {view === 'grid' ? (
        <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
          {Array.from({ length: 6 }).map((_, i) => (
            <div
              key={i}
              className="rounded-2xl border border-border bg-card p-5 space-y-4"
            >
              <div className="flex items-start gap-3.5">
                <div className="erp-shimmer w-12 h-12 rounded-xl shrink-0" />
                <div className="flex-1 space-y-2">
                  <div className="flex items-center justify-between gap-2">
                    <div className="erp-shimmer h-4 w-32 rounded-md" />
                    <div className="erp-shimmer h-5 w-16 rounded-full" />
                  </div>
                  <div className="erp-shimmer h-3 w-44 rounded-md" />
                </div>
              </div>
              <div className="grid grid-cols-3 gap-2 py-3 border-y border-border">
                {Array.from({ length: 3 }).map((_, j) => (
                  <div key={j} className="space-y-1.5">
                    <div className="erp-shimmer h-2.5 w-12 rounded" />
                    <div className="erp-shimmer h-4 w-14 rounded-md" />
                  </div>
                ))}
              </div>
              <div className="space-y-1.5">
                <div className="flex justify-between">
                  <div className="erp-shimmer h-2.5 w-20 rounded" />
                  <div className="erp-shimmer h-2.5 w-8 rounded" />
                </div>
                <div className="erp-shimmer h-1.5 w-full rounded-full" />
              </div>
              <div className="flex items-center justify-between pt-1">
                <div className="flex gap-2">
                  <div className="erp-shimmer h-8 w-20 rounded-lg" />
                  <div className="erp-shimmer h-8 w-24 rounded-lg" />
                </div>
                <div className="erp-shimmer h-3.5 w-12 rounded-md" />
              </div>
            </div>
          ))}
        </div>
      ) : (
        <div className="rounded-2xl border border-border bg-card overflow-hidden">
          <div className="h-10 bg-secondary/40 border-b border-border" />
          <div className="divide-y divide-border">
            {Array.from({ length: 5 }).map((_, i) => (
              <div key={i} className="px-5 py-3.5 flex items-center gap-4">
                <div className="erp-shimmer w-9 h-9 rounded-xl shrink-0" />
                <div className="flex-1 space-y-1.5">
                  <div className="erp-shimmer h-3.5 w-36 rounded-md" />
                  <div className="erp-shimmer h-2.5 w-48 rounded-md" />
                </div>
                <div className="erp-shimmer h-4 w-20 rounded-md" />
                <div className="erp-shimmer h-5 w-16 rounded-full" />
                <div className="erp-shimmer h-2 w-24 rounded-full hidden md:block" />
                <div className="erp-shimmer h-8 w-28 rounded-lg" />
              </div>
            ))}
          </div>
        </div>
      )}
    </div>
  );
}
