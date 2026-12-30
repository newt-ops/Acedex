'use client';

import React from 'react';

export function ErpSkeleton() {
  return (
    <div className="space-y-5" aria-busy="true" aria-label="Loading overview">
      {/* Row 1: 4 Hero KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4">
        {Array.from({ length: 4 }).map((_, i) => (
          <div
            key={i}
            className="rounded-2xl border border-border bg-card p-5 flex flex-col justify-between h-[136px]"
          >
            <div className="flex items-start justify-between gap-3">
              <div className="space-y-2.5 flex-1">
                <div className="erp-shimmer h-3.5 w-24 rounded-md" />
                <div className="erp-shimmer h-8 w-28 rounded-lg" />
              </div>
              <div className="erp-shimmer w-10 h-10 rounded-xl shrink-0" />
            </div>
            <div className="flex items-center justify-between pt-3">
              <div className="erp-shimmer h-3 w-20 rounded-md" />
              <div className="erp-shimmer h-3 w-16 rounded-md" />
            </div>
          </div>
        ))}
      </div>

      {/* Row 2: 6 Quick-Access Module Cards */}
      <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-3">
        {Array.from({ length: 6 }).map((_, i) => (
          <div
            key={i}
            className="rounded-2xl border border-border bg-card p-3.5 flex flex-col items-center gap-2.5"
          >
            <div className="erp-shimmer w-9 h-9 rounded-xl" />
            <div className="erp-shimmer h-3.5 w-16 rounded-md" />
            <div className="erp-shimmer h-2.5 w-12 rounded-md" />
          </div>
        ))}
      </div>

      {/* Row 3: 3 Grouped Multi-Metric Cards */}
      <div className="grid grid-cols-1 lg:grid-cols-3 gap-4">
        {Array.from({ length: 3 }).map((_, i) => (
          <div key={i} className="rounded-2xl border border-border bg-card p-4 space-y-3.5">
            <div className="flex items-center justify-between">
              <div className="erp-shimmer h-3.5 w-28 rounded-md" />
              <div className="erp-shimmer h-3 w-16 rounded-md" />
            </div>
            <div className="grid grid-cols-3 gap-3">
              {Array.from({ length: 3 }).map((_, j) => (
                <div key={j} className="space-y-1.5">
                  <div className="erp-shimmer h-2.5 w-12 rounded" />
                  <div className="erp-shimmer h-6 w-14 rounded-md" />
                </div>
              ))}
            </div>
          </div>
        ))}
      </div>

      {/* Row 4: Spline Chart + Donut Chart */}
      <div className="grid grid-cols-1 xl:grid-cols-12 gap-5">
        <div className="xl:col-span-8 rounded-2xl border border-border bg-card p-5 space-y-4">
          <div className="flex items-center justify-between">
            <div className="space-y-1.5">
              <div className="erp-shimmer h-4 w-32 rounded-md" />
              <div className="erp-shimmer h-3 w-44 rounded-md" />
            </div>
            <div className="erp-shimmer h-8 w-44 rounded-xl" />
          </div>
          <div className="erp-shimmer h-[250px] w-full rounded-xl" />
        </div>
        <div className="xl:col-span-4 rounded-2xl border border-border bg-card p-5 flex flex-col items-center gap-4">
          <div className="w-full flex items-center justify-between">
            <div className="erp-shimmer h-4 w-24 rounded-md" />
            <div className="erp-shimmer h-7 w-28 rounded-xl" />
          </div>
          <div className="erp-shimmer w-[160px] h-[160px] rounded-full my-2" />
          <div className="w-full space-y-2.5">
            <div className="erp-shimmer h-3 w-full rounded-md" />
            <div className="erp-shimmer h-3 w-4/5 rounded-md" />
          </div>
        </div>
      </div>

      {/* Row 5: Apps Table + Timeline */}
      <div className="grid grid-cols-1 xl:grid-cols-12 gap-5">
        <div className="xl:col-span-8 rounded-2xl border border-border bg-card p-5 space-y-3.5">
          <div className="flex items-center justify-between pb-2">
            <div className="erp-shimmer h-4 w-36 rounded-md" />
            <div className="erp-shimmer h-3.5 w-14 rounded-md" />
          </div>
          {Array.from({ length: 4 }).map((_, i) => (
            <div key={i} className="flex items-center gap-3 py-2">
              <div className="erp-shimmer w-9 h-9 rounded-xl shrink-0" />
              <div className="flex-1 space-y-1.5">
                <div className="erp-shimmer h-3.5 w-36 rounded-md" />
                <div className="erp-shimmer h-2.5 w-48 rounded-md" />
              </div>
              <div className="erp-shimmer h-5 w-16 rounded-full" />
              <div className="erp-shimmer h-7 w-20 rounded-lg" />
            </div>
          ))}
        </div>
        <div className="xl:col-span-4 rounded-2xl border border-border bg-card p-5 space-y-4">
          <div className="erp-shimmer h-4 w-32 rounded-md" />
          {Array.from({ length: 5 }).map((_, i) => (
            <div key={i} className="flex items-start gap-3">
              <div className="erp-shimmer w-7 h-7 rounded-lg shrink-0" />
              <div className="flex-1 space-y-1.5">
                <div className="erp-shimmer h-3 w-3/4 rounded-md" />
                <div className="erp-shimmer h-2.5 w-1/2 rounded-md" />
              </div>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
