'use client';

import React, { useCallback, useEffect, useMemo, useState } from 'react';
import Link from 'next/link';
import { StoreAppItem, webApi } from '../../../lib/web-api';
import { formatDownloads } from '../../../lib/format-store';
import { BrandLogo } from '../../../components/ui/BrandLogo';
import {
  StatusBadge,
  toneForAppStatus,
} from '../../../components/admin/console/StatusBadge';
import { ErpKpiCard } from '../../../components/admin/erp/ErpKpiCard';
import { ErpStoreSkeleton } from '../../../components/admin/erp/ErpStoreSkeleton';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  Add01Icon,
  Download01Icon,
  FileValidationIcon,
  RefreshIcon,
  Search01Icon,
  StarIcon,
  Store01Icon,
} from '@hugeicons/core-free-icons';

function computeCompleteness(app: StoreAppItem): { pct: number; missing: string[] } {
  const checks: Array<[boolean, string]> = [
    [Boolean(app.name?.trim()), 'Name'],
    [Boolean(app.shortDescription?.trim()), 'Short desc'],
    [Boolean(app.fullDescription && app.fullDescription.trim().length >= 20), 'Full desc'],
    [Boolean(app.iconUrl), 'Icon'],
    [Boolean(app.privacyUrl), 'Privacy URL'],
    [Boolean(app.latestRelease), 'Release'],
  ];
  const passed = checks.filter(([ok]) => ok).length;
  return {
    pct: Math.round((passed / checks.length) * 100),
    missing: checks.filter(([ok]) => !ok).map(([, label]) => label),
  };
}

function relativeDate(iso?: string): string {
  if (!iso) return '—';
  const diffDays = Math.floor((Date.now() - new Date(iso).getTime()) / 86400000);
  if (diffDays <= 0) return 'Today';
  if (diffDays === 1) return 'Yesterday';
  if (diffDays < 30) return `${diffDays}d ago`;
  return new Date(iso).toLocaleDateString();
}

export default function AdminStoreListPage() {
  const [apps, setApps] = useState<StoreAppItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [search, setSearch] = useState('');
  const [statusFilter, setStatusFilter] = useState<'all' | 'published' | 'draft' | 'unlisted'>('all');
  const [sortBy, setSortBy] = useState<'updated' | 'downloads' | 'rating' | 'name'>('updated');
  const [view, setView] = useState<'grid' | 'table'>('grid');

  const loadApps = useCallback(async (isManual = false) => {
    if (isManual) setRefreshing(true);
    else setLoading(true);
    setError(null);
    try {
      const data = await webApi.listAdminApps();
      setApps(data || []);
    } catch (e: any) {
      setError(e?.message || 'Unable to load store apps');
    } finally {
      setLoading(false);
      setRefreshing(false);
    }
  }, []);

  useEffect(() => {
    void loadApps();
  }, [loadApps]);

  const counts = useMemo(() => {
    const published = apps.filter((a) => a.status === 'published').length;
    const draft = apps.filter((a) => a.status === 'draft').length;
    const unlisted = apps.filter((a) => a.status === 'unlisted').length;
    const totalDownloads = apps.reduce((sum, a) => sum + (a.downloadCount || 0), 0);
    const rated = apps.filter((a) => (a.ratingCount || 0) > 0);
    const avgRating =
      rated.length > 0
        ? rated.reduce((s, a) => s + (a.ratingAverage || 0), 0) / rated.length
        : 0;
    const totalReviews = apps.reduce((sum, a) => sum + (a.ratingCount || 0), 0);
    const missingPrivacy = apps.filter((a) => !a.privacyUrl).length;
    return {
      all: apps.length,
      published,
      draft,
      unlisted,
      totalDownloads,
      avgRating,
      totalReviews,
      missingPrivacy,
    };
  }, [apps]);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    const list = apps.filter((a) => {
      if (statusFilter !== 'all' && a.status !== statusFilter) return false;
      if (!q) return true;
      return (
        a.name.toLowerCase().includes(q) ||
        a.packageName.toLowerCase().includes(q) ||
        a.slug.toLowerCase().includes(q) ||
        (a.category || '').toLowerCase().includes(q)
      );
    });
    return [...list].sort((a, b) => {
      if (sortBy === 'downloads') return (b.downloadCount || 0) - (a.downloadCount || 0);
      if (sortBy === 'rating') return (b.ratingAverage || 0) - (a.ratingAverage || 0);
      if (sortBy === 'name') return a.name.localeCompare(b.name);
      return new Date(b.updatedAt).getTime() - new Date(a.updatedAt).getTime();
    });
  }, [apps, search, statusFilter, sortBy]);

  return (
    <div className="space-y-5">
      {/* Header */}
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="font-display text-[24px] font-extrabold tracking-[-0.025em] text-foreground">
            App Store
          </h1>
          <p className="text-[13px] text-muted-foreground">
            Distribution catalog, releases, and listing readiness
          </p>
        </div>

        <div className="flex items-center gap-2">
          <button
            type="button"
            aria-label="Refresh apps"
            title="Refresh"
            onClick={() => void loadApps(true)}
            className="h-[38px] w-[38px] rounded-xl border border-border bg-card hover:bg-secondary flex items-center justify-center text-muted-foreground hover:text-foreground transition-colors"
          >
            <HugeiconsIcon
              icon={RefreshIcon}
              size={16}
              className={refreshing ? 'animate-spin' : ''}
            />
          </button>
          <Link
            href="/store"
            target="_blank"
            className="px-3.5 py-2 rounded-xl border border-border bg-card hover:bg-secondary text-[13px] font-semibold text-foreground transition-colors"
          >
            Public Store ↗
          </Link>
          <Link
            href="/admin/store/new"
            className="inline-flex items-center gap-1.5 px-4 py-2 rounded-xl bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] text-white text-[13px] font-semibold transition-colors"
          >
            <HugeiconsIcon icon={Add01Icon} size={15} strokeWidth={2.2} />
            <span>New App</span>
          </Link>
        </div>
      </div>

      {loading ? (
        <ErpStoreSkeleton view={view} />
      ) : error ? (
        <div className="rounded-2xl border border-border bg-card p-10 text-center space-y-3">
          <p className="text-[14px] font-semibold text-foreground">{error}</p>
          <button
            type="button"
            onClick={() => void loadApps()}
            className="px-4 py-2 rounded-xl bg-[#036D3D] dark:bg-[#0A874E] text-white text-[13px] font-semibold"
          >
            Retry
          </button>
        </div>
      ) : (
        <>
          {/* Row 1: 4 Hero KPI Cards */}
          <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4">
            <ErpKpiCard
              variant="emerald"
              label="Published Apps"
              value={`${counts.published}`}
              meta={`${counts.all} total in catalog`}
              icon={Store01Icon}
            />
            <ErpKpiCard
              variant="obsidian"
              label="Total Downloads"
              value={formatDownloads(counts.totalDownloads)}
              meta="All store builds"
              icon={Download01Icon}
            />
            <ErpKpiCard
              label="Draft / Unlisted"
              value={`${counts.draft + counts.unlisted}`}
              meta={`${counts.missingPrivacy} missing privacy URL`}
              icon={FileValidationIcon}
              iconToneClass="bg-amber-50 dark:bg-amber-950/40 text-amber-600 dark:text-amber-400"
            />
            <ErpKpiCard
              label="Average Rating"
              value={counts.totalReviews > 0 ? `${counts.avgRating.toFixed(1)} ★` : '—'}
              meta={`${counts.totalReviews.toLocaleString()} reviews`}
              icon={StarIcon}
              iconToneClass="bg-sky-50 dark:bg-sky-950/40 text-sky-600 dark:text-sky-400"
            />
          </div>

          {/* Row 2: ERP Toolbar */}
          <div className="rounded-2xl border border-border bg-card p-3 flex flex-wrap items-center justify-between gap-3">
            <div className="flex flex-wrap items-center gap-2 flex-1 min-w-0">
              <div className="relative flex-1 min-w-[200px] max-w-xs">
                <HugeiconsIcon
                  icon={Search01Icon}
                  size={14}
                  className="absolute left-3 top-1/2 -translate-y-1/2 text-muted-foreground pointer-events-none"
                />
                <input
                  value={search}
                  onChange={(e) => setSearch(e.target.value)}
                  placeholder="Search apps, package, category..."
                  className="w-full rounded-xl border border-border bg-background pl-9 pr-3 py-1.5 text-[13px] focus:outline-none focus:border-[#036D3D]"
                />
              </div>

              <div className="inline-flex items-center rounded-xl border border-border bg-background p-0.5">
                {(['all', 'published', 'draft', 'unlisted'] as const).map((st) => (
                  <button
                    key={st}
                    type="button"
                    onClick={() => setStatusFilter(st)}
                    className={`px-2.5 py-1 rounded-lg text-[12px] font-semibold capitalize transition-colors inline-flex items-center gap-1.5 ${
                      statusFilter === st
                        ? 'bg-[#036D3D] dark:bg-[#0A874E] text-white'
                        : 'text-muted-foreground hover:text-foreground'
                    }`}
                  >
                    <span>{st}</span>
                    <span
                      className={`text-[10.5px] tabular-nums ${
                        statusFilter === st ? 'text-white/80' : 'text-muted-foreground/75'
                      }`}
                    >
                      {counts[st]}
                    </span>
                  </button>
                ))}
              </div>
            </div>

            <div className="flex items-center gap-2 shrink-0">
              <select
                aria-label="Sort apps"
                value={sortBy}
                onChange={(e) => setSortBy(e.target.value as any)}
                className="rounded-xl border border-border bg-background px-3 py-1.5 text-[12.5px] font-semibold"
              >
                <option value="updated">Sort: Updated</option>
                <option value="downloads">Sort: Downloads</option>
                <option value="rating">Sort: Rating</option>
                <option value="name">Sort: Name</option>
              </select>

              <div className="inline-flex rounded-xl border border-border bg-background p-0.5">
                <button
                  type="button"
                  onClick={() => setView('grid')}
                  className={`px-2.5 py-1 rounded-lg text-[12px] font-semibold transition-colors ${
                    view === 'grid'
                      ? 'bg-secondary text-foreground'
                      : 'text-muted-foreground hover:text-foreground'
                  }`}
                >
                  Grid
                </button>
                <button
                  type="button"
                  onClick={() => setView('table')}
                  className={`px-2.5 py-1 rounded-lg text-[12px] font-semibold transition-colors ${
                    view === 'table'
                      ? 'bg-secondary text-foreground'
                      : 'text-muted-foreground hover:text-foreground'
                  }`}
                >
                  Table
                </button>
              </div>
            </div>
          </div>

          {/* Row 3: Catalog Content */}
          {filtered.length === 0 ? (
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
            <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
              {filtered.map((app) => {
                const comp = computeCompleteness(app);
                return (
                  <article
                    key={app.id}
                    className="rounded-2xl border border-border bg-card hover:border-[#036D3D]/35 transition-colors p-5 flex flex-col gap-4"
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
                          <h2 className="text-[15.5px] font-bold text-foreground truncate">{app.name}</h2>
                          <StatusBadge label={app.status} tone={toneForAppStatus(app.status)} dot />
                        </div>
                        <div className="text-[11.5px] font-mono text-muted-foreground truncate mt-0.5">
                          {app.packageName}
                        </div>
                      </div>
                    </div>

                    <div className="grid grid-cols-3 gap-2 py-3 border-y border-border text-[12px]">
                      <div>
                        <div className="text-muted-foreground text-[11px]">Downloads</div>
                        <div className="mt-0.5 font-bold tabular-nums inline-flex items-center gap-1">
                          <HugeiconsIcon icon={Download01Icon} size={12} />
                          {formatDownloads(app.downloadCount)}
                        </div>
                      </div>
                      <div>
                        <div className="text-muted-foreground text-[11px]">Rating</div>
                        <div className="mt-0.5 font-bold tabular-nums inline-flex items-center gap-1">
                          <HugeiconsIcon icon={StarIcon} size={12} className="text-amber-500" />
                          {app.ratingCount > 0 ? app.ratingAverage.toFixed(1) : '—'}
                        </div>
                      </div>
                      <div>
                        <div className="text-muted-foreground text-[11px]">Version</div>
                        <div className="mt-0.5 font-mono font-bold tabular-nums truncate">
                          {app.latestRelease ? `v${app.latestRelease.versionName}` : '—'}
                        </div>
                      </div>
                    </div>

                    {/* Listing Completeness Bar */}
                    <div>
                      <div className="flex items-center justify-between text-[11.5px] mb-1.5">
                        <span className="font-semibold text-muted-foreground">
                          Listing readiness
                        </span>
                        <span className="font-bold text-foreground tabular-nums">{comp.pct}%</span>
                      </div>
                      <div className="h-1.5 w-full rounded-full bg-secondary overflow-hidden">
                        <div
                          className={`h-full rounded-full transition-all duration-500 ${
                            comp.pct === 100
                              ? 'bg-[#036D3D] dark:bg-[#0A874E]'
                              : comp.pct >= 67
                                ? 'bg-amber-500'
                                : 'bg-rose-500'
                          }`}
                          style={{ width: `${comp.pct}%` }}
                        />
                      </div>
                    </div>

                    <div className="flex items-center justify-between gap-2 pt-0.5">
                      <div className="flex items-center gap-1.5">
                        <Link
                          href={`/admin/store/${app.slug}`}
                          className="px-3 py-1.5 rounded-lg border border-border bg-background hover:bg-secondary text-[12px] font-semibold transition-colors"
                        >
                          Manage
                        </Link>
                        <Link
                          href={`/admin/store/${app.slug}/releases/new`}
                          className="px-3 py-1.5 rounded-lg bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] text-white text-[12px] font-semibold transition-colors"
                        >
                          + Release
                        </Link>
                      </div>
                      <div className="flex items-center gap-2.5 text-[11.5px] text-muted-foreground">
                        <span className="tabular-nums">{relativeDate(app.updatedAt)}</span>
                        {app.status === 'published' && (
                          <Link
                            href={`/store/${app.slug}`}
                            target="_blank"
                            className="font-semibold text-[#036D3D] dark:text-[#34D399] hover:underline"
                          >
                            Live ↗
                          </Link>
                        )}
                      </div>
                    </div>
                  </article>
                );
              })}
            </div>
          ) : (
            <div className="rounded-2xl border border-border bg-card overflow-x-auto">
              <table className="w-full text-left text-[13px]">
                <thead className="border-b border-border bg-secondary/40 text-[11px] uppercase tracking-wide text-muted-foreground">
                  <tr>
                    <th className="px-5 py-3 font-semibold">App</th>
                    <th className="px-3 py-3 font-semibold">Version</th>
                    <th className="px-3 py-3 font-semibold">Status</th>
                    <th className="px-3 py-3 font-semibold">Readiness</th>
                    <th className="px-3 py-3 font-semibold text-right">Downloads</th>
                    <th className="px-3 py-3 font-semibold text-right">Rating</th>
                    <th className="px-3 py-3 font-semibold">Updated</th>
                    <th className="px-5 py-3 font-semibold text-right">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-border">
                  {filtered.map((app) => {
                    const comp = computeCompleteness(app);
                    return (
                      <tr key={app.id} className="hover:bg-secondary/35 transition-colors">
                        <td className="px-5 py-3">
                          <div className="flex items-center gap-3 min-w-0">
                            <div className="w-9 h-9 rounded-xl border border-border bg-secondary overflow-hidden shrink-0">
                              {app.iconUrl ? (
                                <img src={app.iconUrl} alt="" className="w-full h-full object-cover" />
                              ) : (
                                <BrandLogo className="w-full h-full" />
                              )}
                            </div>
                            <div className="min-w-0">
                              <div className="font-semibold text-foreground truncate">{app.name}</div>
                              <div className="text-[11px] font-mono text-muted-foreground truncate">
                                {app.packageName}
                              </div>
                            </div>
                          </div>
                        </td>
                        <td className="px-3 py-3 font-mono text-[12px] whitespace-nowrap tabular-nums">
                          {app.latestRelease
                            ? `v${app.latestRelease.versionName} (${app.latestRelease.versionCode})`
                            : '—'}
                        </td>
                        <td className="px-3 py-3">
                          <StatusBadge label={app.status} tone={toneForAppStatus(app.status)} dot />
                        </td>
                        <td className="px-3 py-3 min-w-[120px]">
                          <div className="flex items-center gap-2">
                            <div className="flex-1 h-1.5 rounded-full bg-secondary overflow-hidden">
                              <div
                                className={`h-full rounded-full ${
                                  comp.pct === 100
                                    ? 'bg-[#036D3D] dark:bg-[#0A874E]'
                                    : comp.pct >= 67
                                      ? 'bg-amber-500'
                                      : 'bg-rose-500'
                                }`}
                                style={{ width: `${comp.pct}%` }}
                              />
                            </div>
                            <span className="text-[11px] font-bold text-muted-foreground tabular-nums">
                              {comp.pct}%
                            </span>
                          </div>
                        </td>
                        <td className="px-3 py-3 text-right font-semibold tabular-nums">
                          {formatDownloads(app.downloadCount)}
                        </td>
                        <td className="px-3 py-3 text-right tabular-nums">
                          {app.ratingCount > 0 ? app.ratingAverage.toFixed(1) : '—'}
                        </td>
                        <td className="px-3 py-3 text-[12px] text-muted-foreground whitespace-nowrap tabular-nums">
                          {relativeDate(app.updatedAt)}
                        </td>
                        <td className="px-5 py-3 text-right whitespace-nowrap">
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
                    );
                  })}
                </tbody>
              </table>
            </div>
          )}
        </>
      )}
    </div>
  );
}
