'use client';

import React from 'react';

export function ErpAdsSkeleton() {
  return (
    <div className="space-y-5" aria-busy="true" aria-label="Loading ads analytics">
      {/* 4 Hero KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4">
        {Array.from({ length: 4 }).map((_, i) => (
          <div
            key={i}
            className="rounded-2xl border border-border bg-card p-5 h-[130px] flex flex-col justify-between"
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

      {/* Main Grid */}
      <div className="grid grid-cols-1 xl:grid-cols-12 gap-5">
        <div className="xl:col-span-6 rounded-2xl border border-border bg-card p-5 space-y-4">
          <div className="flex items-center justify-between pb-3 border-b border-border">
            <div className="erp-shimmer h-5 w-40 rounded-md" />
            <div className="erp-shimmer h-8 w-20 rounded-lg" />
          </div>
          <div className="grid grid-cols-2 gap-3.5">
            <div className="erp-shimmer h-10 w-full rounded-xl" />
            <div className="erp-shimmer h-10 w-full rounded-xl" />
          </div>
          <div className="space-y-2.5">
            <div className="erp-shimmer h-10 w-full rounded-xl" />
            <div className="erp-shimmer h-10 w-full rounded-xl" />
            <div className="erp-shimmer h-10 w-full rounded-xl" />
          </div>
        </div>

        <div className="xl:col-span-6 grid grid-cols-1 sm:grid-cols-2 gap-4">
          <div className="sm:col-span-2 rounded-2xl border border-border bg-card p-5 space-y-3">
            <div className="erp-shimmer h-4 w-36 rounded-md" />
            <div className="erp-shimmer h-[170px] w-full rounded-xl" />
          </div>
          <div className="rounded-2xl border border-border bg-card p-5 space-y-3">
            <div className="erp-shimmer h-4 w-28 rounded-md" />
            <div className="erp-shimmer h-3 w-full rounded-full" />
            <div className="erp-shimmer h-3 w-4/5 rounded-full" />
            <div className="erp-shimmer h-3 w-3/5 rounded-full" />
          </div>
          <div className="rounded-2xl border border-border bg-card p-5 space-y-3">
            <div className="erp-shimmer h-4 w-28 rounded-md" />
            <div className="erp-shimmer h-3 w-full rounded-full" />
            <div className="erp-shimmer h-3 w-2/3 rounded-full" />
          </div>
        </div>
      </div>

      {/* Sessions Table */}
      <div className="rounded-2xl border border-border bg-card overflow-hidden">
        <div className="h-12 px-5 flex items-center justify-between border-b border-border">
          <div className="erp-shimmer h-4 w-32 rounded-md" />
          <div className="erp-shimmer h-3 w-16 rounded-md" />
        </div>
        <div className="divide-y divide-border">
          {Array.from({ length: 5 }).map((_, i) => (
            <div key={i} className="px-5 py-3.5 flex items-center gap-4">
              <div className="erp-shimmer h-3.5 w-32 rounded-md" />
              <div className="erp-shimmer h-3.5 w-24 rounded-md" />
              <div className="erp-shimmer h-3.5 w-16 rounded-md" />
              <div className="erp-shimmer h-5 w-16 rounded-full" />
              <div className="ml-auto erp-shimmer h-3.5 w-28 rounded-md" />
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
