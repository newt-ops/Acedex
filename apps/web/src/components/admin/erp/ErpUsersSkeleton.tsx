'use client';

import React from 'react';

export function ErpUsersSkeleton() {
  return (
    <div className="space-y-5" aria-busy="true" aria-label="Loading users">
      {/* 4 Hero KPI Cards */}
      <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4">
        {Array.from({ length: 4 }).map((_, i) => (
          <div
            key={i}
            className="rounded-2xl border border-border bg-card p-5 h-[126px] flex flex-col justify-between"
          >
            <div className="flex items-start justify-between">
              <div className="space-y-2.5">
                <div className="erp-shimmer h-3.5 w-20 rounded-md" />
                <div className="erp-shimmer h-7 w-16 rounded-lg" />
              </div>
              <div className="erp-shimmer w-10 h-10 rounded-xl" />
            </div>
            <div className="erp-shimmer h-3 w-24 rounded-md" />
          </div>
        ))}
      </div>

      {/* Unified Toolbar */}
      <div className="rounded-2xl border border-border bg-card p-3 flex flex-wrap items-center justify-between gap-3">
        <div className="flex flex-wrap items-center gap-2 flex-1">
          <div className="erp-shimmer h-9 w-64 rounded-xl" />
          <div className="erp-shimmer h-9 w-28 rounded-xl" />
          <div className="erp-shimmer h-9 w-28 rounded-xl" />
          <div className="erp-shimmer h-9 w-28 rounded-xl" />
        </div>
        <div className="erp-shimmer h-9 w-9 rounded-xl" />
      </div>

      {/* Table Rows */}
      <div className="rounded-2xl border border-border bg-card overflow-hidden">
        <div className="h-10 bg-secondary/40 border-b border-border" />
        <div className="divide-y divide-border">
          {Array.from({ length: 8 }).map((_, i) => (
            <div key={i} className="px-4 py-3.5 flex items-center gap-4">
              <div className="erp-shimmer w-8 h-8 rounded-full shrink-0" />
              <div className="flex-1 min-w-[140px]">
                <div className="erp-shimmer h-3.5 w-32 rounded-md" />
              </div>
              <div className="erp-shimmer h-3.5 w-24 rounded-md hidden sm:block" />
              <div className="erp-shimmer h-3.5 w-28 rounded-md hidden md:block" />
              <div className="erp-shimmer h-3.5 w-20 rounded-md hidden lg:block" />
              <div className="erp-shimmer h-5 w-20 rounded-full" />
              <div className="erp-shimmer h-5 w-16 rounded-full" />
              <div className="erp-shimmer h-7 w-20 rounded-lg" />
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}
