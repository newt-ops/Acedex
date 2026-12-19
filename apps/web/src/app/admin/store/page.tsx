'use client';

import React, { useEffect, useMemo, useState } from 'react';
import Link from 'next/link';
import { StoreAppItem, webApi } from '../../../lib/web-api';
import { formatDownloads } from '../../../lib/format-store';
import { BrandLogo } from '../../../components/ui/BrandLogo';
import {
  StatusBadge,
  toneForAppStatus,
} from '../../../components/admin/console/StatusBadge';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  Add01Icon,
  Download01Icon,
  Search01Icon,
  StarIcon,
} from '@hugeicons/core-free-icons';

export default function AdminStoreListPage() {
  const [apps, setApps] = useState<StoreAppItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState<'all' | 'published' | 'draft' | 'unlisted'>('all');
  const [sortBy, setSortBy] = useState<'updated' | 'downloads' | 'name'>('updated');
  const [view, setView] = useState<'grid' | 'table'>('grid');

  useEffect(() => {
    webApi
      .listAdminApps()
      .then((data) => setApps(data || []))
      .finally(() => setLoading(false));
  }, []);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    const list = apps.filter((a) => {
      if (statusFilter !== 'all' && a.status !== statusFilter) return false;
      if (!q) return true;
      return (
        a.name.toLowerCase().includes(q) ||
        a.packageName.toLowerCase().includes(q) ||
        a.slug.toLowerCase().includes(q)
      );
    });
    return [...list].sort((a, b) => {
      if (sortBy === 'downloads') return (b.downloadCount || 0) - (a.downloadCount || 0);
      if (sortBy === 'name') return a.name.localeCompare(b.name);
      return new Date(b.updatedAt).getTime() - new Date(a.updatedAt).getTime();
    });
  }, [apps, search, statusFilter, sortBy]);

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="font-display text-[24px] font-extrabold tracking-[-0.025em] text-foreground">
            App Store
          </h1>
          <p className="text-[13px] text-muted-foreground tabular-nums">
            {apps.length} {apps.length === 1 ? 'app' : 'apps'}
          </p>
        </div>
        <Link
          href="/admin/store/new"
          className="inline-flex items-center gap-1.5 px-4 py-2 rounded-xl bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] text-white text-[13px] font-semibold transition-colors"
        >
          <HugeiconsIcon icon={Add01Icon} size={15} strokeWidth={2.2} />
          <span>New App</span>
        </Link>
      </div>

      {/* Toolbar */}
      <div className="rounded-xl border border-border bg-card p-3 flex flex-wrap items-center justify-between gap-3">
        <div className="flex flex-wrap items-center gap-2 flex-1 min-w-0">
          <div className="relative flex-1 min-w-[180px] max-w-xs">
            <HugeiconsIcon
              icon={Search01Icon}
              size={14}
              className="absolute left-3 top-1/2 -translate-y-1/2 text-muted-foreground pointer-events-none"
            />
            <input
              value={search}
              onChange={(e) => setSearch(e.target.value)}
              placeholder="Search apps or package..."
              className="w-full rounded-lg border border-border bg-background pl-8 pr-3 py-1.5 text-[13px] focus:outline-none focus:border-[#036D3D]"
            />
          </div>

          <div className="inline-flex items-center rounded-lg border border-border bg-background p-0.5">
            {(['all', 'published', 'draft', 'unlisted'] as const).map((st) => (
              <button
                key={st}
                type="button"
                onClick={() => setStatusFilter(st)}
                className={`px-2.5 py-1 rounded-md text-[12px] font-semibold capitalize transition-colors ${
                  statusFilter === st
                    ? 'bg-[#036D3D] dark:bg-[#0A874E] text-white'
                    : 'text-muted-foreground hover:text-foreground'
                }`}
              >
                {st}
              </button>
            ))}
          </div>
        </div>

        <div className="flex items-center gap-2 shrink-0">
          <select
            aria-label="Sort apps"
            value={sortBy}
            onChange={(e) => setSortBy(e.target.value as any)}
            className="rounded-lg border border-border bg-background px-2.5 py-1.5 text-[12.5px] font-semibold"
          >
            <option value="updated">Updated</option>
            <option value="downloads">Downloads</option>
            <option value="name">Name</option>
          </select>

          <div className="inline-flex rounded-lg border border-border bg-background p-0.5">
            <button
              type="button"
              onClick={() => setView('grid')}
              className={`px-2.5 py-1 rounded-md text-[12px] font-semibold ${
                view === 'grid' ? 'bg-secondary text-foreground' : 'text-muted-foreground'
              }`}
            >
              Grid
            </button>
            <button
              type="button"
              onClick={() => setView('table')}
              className={`px-2.5 py-1 rounded-md text-[12px] font-semibold ${
                view === 'table' ? 'bg-secondary text-foreground' : 'text-muted-foreground'
              }`}
            >
              Table
            </button>
          </div>
        </div>
      </div>

      {loading ? (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
          <div className="h-44 rounded-2xl border border-border bg-card animate-pulse" />
          <div className="h-44 rounded-2xl border border-border bg-card animate-pulse" />
        </div>
      ) : filtered.length === 0 ? (
        <div className="rounded-2xl border border-border bg-card p-12 text-center space-y-3">
          <p className="text-[14.5px] font-semibold text-foreground">No matching apps</p>
          <Link
            href="/admin/store/new"
            className="inline-flex px-4 py-2 rounded-xl bg-[#036D3D] dark:bg-[#0A874E] text-white text-[13px] font-semibold"
          >
            Create App
          </Link>
        </div>
      ) : view === 'grid' ? (
        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-4">
          {filtered.map((app) => (
            <div
              key={app.id}
              className="rounded-2xl border border-border bg-card p-4 flex flex-col gap-4"
            >
              <div className="flex items-start gap-3.5">
                <div className="w-12 h-12 rounded-xl border border-border bg-secondary overflow-hidden shrink-0 flex items-center justify-center">
                  {app.iconUrl ? (
                    <img src={app.iconUrl} alt={app.name} className="w-full h-full object-cover" />
                  ) : (
                    <BrandLogo className="w-8 h-8 rounded-lg" />
                  )}
                </div>
                <div className="min-w-0 flex-1">
                  <div className="flex items-center justify-between gap-2">
                    <h2 className="text-[15px] font-bold text-foreground truncate">{app.name}</h2>
                    <StatusBadge label={app.status} tone={toneForAppStatus(app.status)} dot />
                  </div>
                  <div className="text-[11.5px] font-mono text-muted-foreground truncate">
                    {app.packageName}
                  </div>
                </div>
              </div>

              <div className="grid grid-cols-3 gap-2 py-2.5 border-y border-border text-[12px]">
                <div>
                  <div className="text-muted-foreground">Downloads</div>
                  <div className="font-bold tabular-nums inline-flex items-center gap-1">
                    <HugeiconsIcon icon={Download01Icon} size={12} />
                    {formatDownloads(app.downloadCount)}
                  </div>
                </div>
                <div>
                  <div className="text-muted-foreground">Rating</div>
                  <div className="font-bold tabular-nums inline-flex items-center gap-1">
                    <HugeiconsIcon icon={StarIcon} size={12} className="text-amber-500 fill-amber-500" />
                    {app.ratingCount > 0 ? app.ratingAverage.toFixed(1) : '—'}
                  </div>
                </div>
                <div>
                  <div className="text-muted-foreground">Version</div>
                  <div className="font-mono font-bold tabular-nums">
                    {app.latestRelease ? `v${app.latestRelease.versionName}` : '—'}
                  </div>
                </div>
              </div>

              <div className="flex items-center justify-between gap-2">
                <div className="flex items-center gap-1.5">
                  <Link
                    href={`/admin/store/${app.slug}`}
                    className="px-3 py-1.5 rounded-lg border border-border bg-background hover:bg-secondary text-[12px] font-semibold"
                  >
                    Manage
                  </Link>
                  <Link
                    href={`/admin/store/${app.slug}/releases/new`}
                    className="px-3 py-1.5 rounded-lg bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] text-white text-[12px] font-semibold"
                  >
                    + Release
                  </Link>
                </div>
                {app.status === 'published' && (
                  <Link
                    href={`/store/${app.slug}`}
                    target="_blank"
                    className="text-[12px] font-semibold text-muted-foreground hover:text-foreground"
                  >
                    Live ↗
                  </Link>
                )}
              </div>
            </div>
          ))}
        </div>
      ) : (
        <div className="rounded-2xl border border-border bg-card overflow-x-auto">
          <table className="w-full text-left text-[13px]">
            <thead className="border-b border-border bg-secondary/40 text-[11px] uppercase tracking-wide text-muted-foreground">
              <tr>
                <th className="px-4 py-2.5 font-semibold">App</th>
                <th className="px-3 py-2.5 font-semibold">Version</th>
                <th className="px-3 py-2.5 font-semibold">Status</th>
                <th className="px-3 py-2.5 font-semibold text-right">Downloads</th>
                <th className="px-3 py-2.5 font-semibold text-right">Rating</th>
                <th className="px-4 py-2.5 font-semibold text-right">Actions</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-border">
              {filtered.map((app) => (
                <tr key={app.id} className="hover:bg-secondary/40">
                  <td className="px-4 py-3">
                    <div className="flex items-center gap-3">
                      <div className="w-8 h-8 rounded-lg border border-border bg-secondary overflow-hidden shrink-0">
                        {app.iconUrl ? (
                          <img src={app.iconUrl} alt="" className="w-full h-full object-cover" />
                        ) : (
                          <BrandLogo className="w-full h-full" />
                        )}
                      </div>
                      <div className="min-w-0">
                        <div className="font-semibold truncate">{app.name}</div>
                        <div className="text-[11px] font-mono text-muted-foreground truncate">
                          {app.packageName}
                        </div>
                      </div>
                    </div>
                  </td>
                  <td className="px-3 py-3 font-mono text-[12px] tabular-nums">
                    {app.latestRelease
                      ? `v${app.latestRelease.versionName} (${app.latestRelease.versionCode})`
                      : '—'}
                  </td>
                  <td className="px-3 py-3">
                    <StatusBadge label={app.status} tone={toneForAppStatus(app.status)} dot />
                  </td>
                  <td className="px-3 py-3 text-right font-semibold tabular-nums">
                    {formatDownloads(app.downloadCount)}
                  </td>
                  <td className="px-3 py-3 text-right tabular-nums">
                    {app.ratingCount > 0 ? app.ratingAverage.toFixed(1) : '—'}
                  </td>
                  <td className="px-4 py-3 text-right whitespace-nowrap">
                    <div className="inline-flex items-center gap-1.5">
                      <Link
                        href={`/admin/store/${app.slug}`}
                        className="px-2.5 py-1 rounded-lg border border-border text-[12px] font-semibold hover:bg-secondary"
                      >
                        Manage
                      </Link>
                      <Link
                        href={`/admin/store/${app.slug}/releases/new`}
                        className="px-2.5 py-1 rounded-lg bg-[#036D3D] dark:bg-[#0A874E] text-white text-[12px] font-semibold"
                      >
                        + Release
                      </Link>
                    </div>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      )}
    </div>
  );
}
