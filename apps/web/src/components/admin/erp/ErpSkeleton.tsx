'use client';

import React from 'react';

export function ErpSkeleton() {
  return (
    <div className="space-y-5 animate-pulse">
      <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4">
        {Array.from({ length: 4 }).map((_, i) => (
          <div key={i} className="h-[132px] rounded-2xl border border-border bg-card p-5" />
        ))}
      </div>

      <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-3">
        {Array.from({ length: 6 }).map((_, i) => (
          <div key={i} className="h-[88px] rounded-2xl border border-border bg-card" />
        ))}
      </div>

      <div className="grid grid-cols-1 lg:grid-cols-3 gap-4">
        {Array.from({ length: 3 }).map((_, i) => (
          <div key={i} className="h-[108px] rounded-2xl border border-border bg-card" />
        ))}
      </div>

      <div className="grid grid-cols-1 xl:grid-cols-12 gap-5">
        <div className="xl:col-span-8 h-[340px] rounded-2xl border border-border bg-card" />
        <div className="xl:col-span-4 h-[340px] rounded-2xl border border-border bg-card" />
      </div>

      <div className="grid grid-cols-1 xl:grid-cols-12 gap-5">
        <div className="xl:col-span-8 h-[280px] rounded-2xl border border-border bg-card" />
        <div className="xl:col-span-4 h-[280px] rounded-2xl border border-border bg-card" />
      </div>
    </div>
  );
}
