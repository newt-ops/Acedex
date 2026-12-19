'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { StoreAppItem, webApi } from '../../../lib/web-api';
import { formatDownloads } from '../../../lib/format-store';
import { BrandLogo } from '../../../components/ui/BrandLogo';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  Add01Icon,
  ArrowRight01Icon,
  StarIcon,
  Download01Icon,
} from '@hugeicons/core-free-icons';

export default function AdminStoreListPage() {
  const [apps, setApps] = useState<StoreAppItem[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    webApi
      .listAdminApps()
      .then((data) => setApps(data || []))
      .finally(() => setLoading(false));
  }, []);

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between gap-4">
        <h1 className="font-display text-[26px] font-extrabold tracking-[-0.025em] text-foreground">
          App Store
        </h1>
        <Link
          href="/admin/store/new"
          className="inline-flex items-center gap-1.5 px-4 py-2 rounded-full bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] text-white text-[13px] font-semibold transition-colors"
        >
          <HugeiconsIcon icon={Add01Icon} size={16} strokeWidth={2.2} />
          <span>New App</span>
        </Link>
      </div>

      {loading ? (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
          <div className="h-36 rounded-2xl border border-border bg-card animate-pulse" />
          <div className="h-36 rounded-2xl border border-border bg-card animate-pulse" />
        </div>
      ) : apps.length === 0 ? (
        <div className="rounded-2xl border border-border bg-card p-12 text-center space-y-3">
          <p className="text-[15px] font-semibold text-foreground">No apps yet</p>
          <Link
            href="/admin/store/new"
            className="inline-flex px-5 py-2 rounded-full bg-[#036D3D] dark:bg-[#0A874E] text-white text-[13px] font-semibold"
          >
            Create app
          </Link>
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
          {apps.map((app) => (
            <Link
              key={app.id}
              href={`/admin/store/${app.slug}`}
              className="group rounded-2xl border border-border bg-card p-5 hover:border-[#036D3D]/40 dark:hover:border-[#34D399]/40 transition-colors flex flex-col gap-4"
            >
              <div className="flex items-start gap-4">
                <div className="w-14 h-14 rounded-2xl border border-border bg-secondary overflow-hidden shrink-0 flex items-center justify-center">
                  {app.iconUrl ? (
                    <img src={app.iconUrl} alt={app.name} className="w-full h-full object-cover" />
                  ) : (
                    <BrandLogo className="w-9 h-9 rounded-lg" />
                  )}
                </div>
                <div className="min-w-0 flex-1">
                  <div className="flex items-center justify-between gap-2">
                    <h2 className="text-[16px] font-bold text-foreground truncate">
                      {app.name}
                    </h2>
                    <span className="text-[11px] font-semibold uppercase tracking-wide text-muted-foreground">
                      {app.status}
                    </span>
                  </div>
                  <div className="text-[12px] font-mono text-muted-foreground truncate">
                    {app.packageName}
                  </div>
                </div>
              </div>

              <div className="pt-3 border-t border-border flex items-center justify-between text-[12.5px] text-muted-foreground">
                <div className="flex items-center gap-4">
                  <span className="inline-flex items-center gap-1">
                    <HugeiconsIcon icon={Download01Icon} size={13} />
                    {formatDownloads(app.downloadCount)}
                  </span>
                  <span className="inline-flex items-center gap-1">
                    <HugeiconsIcon icon={StarIcon} size={13} className="text-amber-500 fill-amber-500" />
                    {app.ratingCount > 0 ? app.ratingAverage.toFixed(1) : '—'}
                  </span>
                  <span>
                    {app.latestRelease ? `v${app.latestRelease.versionName}` : 'No release'}
                  </span>
                </div>
                <HugeiconsIcon
                  icon={ArrowRight01Icon}
                  size={15}
                  className="group-hover:translate-x-0.5 transition-transform"
                />
              </div>
            </Link>
          ))}
        </div>
      )}
    </div>
  );
}
