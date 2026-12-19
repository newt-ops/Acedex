'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { StoreAppItem, webApi } from '../../lib/web-api';
import { formatDownloads } from '../../lib/format-store';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  ArrowRight01Icon,
  Download01Icon,
  Store01Icon,
  UserMultipleIcon,
  PresentationBarChart01Icon,
} from '@hugeicons/core-free-icons';

export default function AdminOverviewPage() {
  const [apps, setApps] = useState<StoreAppItem[]>([]);
  const [dashboard, setDashboard] = useState<any>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    Promise.all([
      webApi.listAdminApps().catch(() => []),
      webApi.getAdminDashboard().catch(() => null),
    ])
      .then(([appList, dash]) => {
        setApps(appList || []);
        setDashboard(dash);
      })
      .finally(() => setLoading(false));
  }, []);

  const totalDownloads = apps.reduce((sum, a) => sum + (a.downloadCount || 0), 0);
  const publishedApps = apps.filter((a) => a.status === 'published').length;
  const totalStudents =
    dashboard?.totalStudents ?? dashboard?.users?.total ?? dashboard?.students ?? '—';

  const cards = [
    {
      label: 'Apps',
      value: loading ? '…' : `${publishedApps} / ${apps.length}`,
      href: '/admin/store',
      icon: Store01Icon,
    },
    {
      label: 'Downloads',
      value: loading ? '…' : formatDownloads(totalDownloads),
      href: '/admin/store',
      icon: Download01Icon,
    },
    {
      label: 'Users',
      value: loading ? '…' : String(totalStudents),
      href: '/admin/users',
      icon: UserMultipleIcon,
    },
    {
      label: 'Ads',
      value: 'Config',
      href: '/admin/ads',
      icon: PresentationBarChart01Icon,
    },
  ];

  return (
    <div className="space-y-8">
      <div className="flex items-center justify-between gap-4">
        <h1 className="font-display text-[26px] font-extrabold tracking-[-0.025em] text-foreground">
          Overview
        </h1>
        <Link
          href="/admin/store"
          className="inline-flex items-center gap-1.5 px-4 py-2 rounded-full bg-[#036D3D] dark:bg-[#0A874E] text-white text-[13px] font-semibold hover:bg-[#02532E] transition-colors"
        >
          <span>App Store</span>
          <HugeiconsIcon icon={ArrowRight01Icon} size={14} strokeWidth={2.2} />
        </Link>
      </div>

      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        {cards.map((c) => (
          <Link
            key={c.label}
            href={c.href}
            className="rounded-2xl border border-border bg-card p-5 hover:border-[#036D3D]/40 dark:hover:border-[#34D399]/40 transition-colors space-y-3"
          >
            <div className="flex items-center justify-between text-muted-foreground">
              <span className="text-[12.5px] font-semibold">{c.label}</span>
              <HugeiconsIcon icon={c.icon} size={17} strokeWidth={1.9} />
            </div>
            <div className="font-display text-[26px] font-extrabold text-foreground leading-none">
              {c.value}
            </div>
          </Link>
        ))}
      </div>

      <section className="space-y-3">
        <div className="flex items-center justify-between">
          <h2 className="font-display text-[17px] font-bold text-foreground">Apps</h2>
          <Link
            href="/admin/store"
            className="text-[13px] font-semibold text-[#036D3D] dark:text-[#34D399]"
          >
            Manage
          </Link>
        </div>
        {loading ? (
          <div className="h-28 rounded-2xl border border-border bg-card animate-pulse" />
        ) : apps.length === 0 ? (
          <div className="rounded-2xl border border-border bg-card p-8 text-center">
            <Link
              href="/admin/store"
              className="inline-flex items-center gap-2 px-4 py-2 rounded-full border border-border text-[13px] font-semibold hover:bg-secondary"
            >
              Create first app
            </Link>
          </div>
        ) : (
          <div className="rounded-2xl border border-border bg-card divide-y divide-border overflow-hidden">
            {apps.map((app) => (
              <Link
                key={app.id}
                href={`/admin/store/${app.slug}`}
                className="px-5 py-4 flex items-center justify-between gap-4 hover:bg-secondary/40 transition-colors"
              >
                <div className="min-w-0">
                  <div className="text-[14.5px] font-bold text-foreground truncate">
                    {app.name}
                  </div>
                  <div className="text-[12px] font-mono text-muted-foreground truncate">
                    {app.packageName}
                  </div>
                </div>
                <div className="flex items-center gap-5 text-[13px] shrink-0">
                  <span className="hidden sm:inline text-muted-foreground">
                    {app.latestRelease ? `v${app.latestRelease.versionName}` : 'No release'}
                  </span>
                  <span className="font-semibold text-foreground">
                    {formatDownloads(app.downloadCount)}
                  </span>
                  <HugeiconsIcon icon={ArrowRight01Icon} size={15} className="text-muted-foreground" />
                </div>
              </Link>
            ))}
          </div>
        )}
      </section>
    </div>
  );
}
