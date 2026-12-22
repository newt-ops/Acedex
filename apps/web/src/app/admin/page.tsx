'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { StoreAppItem, webApi } from '../../lib/web-api';
import { formatDownloads } from '../../lib/format-store';
import { BrandLogo } from '../../components/ui/BrandLogo';
import {
  StatusBadge,
  safeCount,
  toneForAppStatus,
} from '../../components/admin/console/StatusBadge';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  Add01Icon,
  ArrowRight01Icon,
  BookOpen01Icon,
  CheckmarkCircle02Icon,
  Download01Icon,
  FileValidationIcon,
  PresentationBarChart01Icon,
  Store01Icon,
  UserMultipleIcon,
} from '@hugeicons/core-free-icons';

export default function AdminOverviewPage() {
  const [apps, setApps] = useState<StoreAppItem[]>([]);
  const [dashboard, setDashboard] = useState<any>(null);
  const [adsAnalytics, setAdsAnalytics] = useState<any>(null);
  const [adsConfig, setAdsConfig] = useState<any>(null);
  const [auditLogs, setAuditLogs] = useState<any[]>([]);
  const [storageOk, setStorageOk] = useState<boolean | null>(null);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    Promise.all([
      webApi.listAdminApps().catch(() => []),
      webApi.getAdminDashboard().catch(() => null),
      webApi.getAdsAnalytics().catch(() => null),
      webApi.getAdsConfig().catch(() => null),
      webApi.listAuditLogs(1).catch(() => ({ items: [] })),
      webApi.getStorageStatus().catch(() => ({ r2Configured: false })),
    ])
      .then(([appList, dash, adsStats, adsCfg, logsRes, storage]) => {
        setApps(appList || []);
        setDashboard(dash);
        setAdsAnalytics(adsStats);
        setAdsConfig(adsCfg);
        setAuditLogs((logsRes?.logs || logsRes?.items || []).slice(0, 6));
        setStorageOk(Boolean(storage?.r2Configured));
      })
      .finally(() => setLoading(false));
  }, []);

  const totalDownloads = apps.reduce((sum, a) => sum + safeCount(a.downloadCount), 0);
  const publishedApps = apps.filter((a) => a.status === 'published').length;
  const draftApps = apps.filter((a) => a.status === 'draft').length;

  const studentTotal = safeCount(dashboard?.students?.total ?? dashboard?.students);
  const studentActive = safeCount(dashboard?.students?.active);
  const studentToday = safeCount(dashboard?.students?.activeToday);
  const totalUnits = safeCount(dashboard?.curriculum?.totalUnits);
  const publishedUnits = safeCount(dashboard?.curriculum?.publishedUnits);
  const draftUnits = safeCount(dashboard?.curriculum?.draftUnits);
  const totalQuestions = safeCount(dashboard?.curriculum?.totalQuestions);

  const adsCompleted = safeCount(adsAnalytics?.summary?.totalAdsCompleted);
  const adsRate = safeCount(adsAnalytics?.summary?.completionFunnelRate);
  const adsEnabled = Boolean(adsConfig?.enabled ?? adsConfig?.isAdsEnabled);

  const missingPrivacyCount = apps.filter((a) => !a.privacyUrl).length;

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="font-display text-[24px] font-extrabold tracking-[-0.025em] text-foreground">
            Overview
          </h1>
          <p className="text-[13px] text-muted-foreground">
            Distribution, curriculum, and system operations
          </p>
        </div>

        <div className="flex items-center gap-2">
          <Link
            href="/store"
            className="px-3.5 py-2 rounded-xl border border-border bg-card hover:bg-secondary text-[13px] font-semibold text-foreground transition-colors"
          >
            View Store ↗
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

      {/* KPI Strip */}
      <div className="grid grid-cols-2 lg:grid-cols-5 gap-3.5">
        <Link
          href="/admin/store"
          className="rounded-xl border border-border bg-card p-4 hover:border-[#036D3D]/40 transition-colors"
        >
          <div className="flex items-center justify-between mb-2.5">
            <span className="text-[12px] font-semibold text-muted-foreground">Apps</span>
            <div className="w-7 h-7 rounded-lg bg-emerald-50 dark:bg-emerald-950/40 text-[#036D3D] dark:text-[#34D399] flex items-center justify-center">
              <HugeiconsIcon icon={Store01Icon} size={15} />
            </div>
          </div>
          <div className="font-display text-[24px] font-extrabold tabular-nums leading-none">
            {loading ? '—' : `${publishedApps}/${apps.length}`}
          </div>
          <div className="mt-1.5 text-[11.5px] text-muted-foreground tabular-nums">
            {loading ? ' ' : `${draftApps} draft`}
          </div>
        </Link>

        <Link
          href="/admin/store"
          className="rounded-xl border border-border bg-card p-4 hover:border-[#036D3D]/40 transition-colors"
        >
          <div className="flex items-center justify-between mb-2.5">
            <span className="text-[12px] font-semibold text-muted-foreground">Downloads</span>
            <div className="w-7 h-7 rounded-lg bg-sky-50 dark:bg-sky-950/40 text-sky-600 dark:text-sky-400 flex items-center justify-center">
              <HugeiconsIcon icon={Download01Icon} size={15} />
            </div>
          </div>
          <div className="font-display text-[24px] font-extrabold tabular-nums leading-none">
            {loading ? '—' : formatDownloads(totalDownloads)}
          </div>
          <div className="mt-1.5 text-[11.5px] text-muted-foreground">All apps</div>
        </Link>

        <Link
          href="/admin/users"
          className="rounded-xl border border-border bg-card p-4 hover:border-[#036D3D]/40 transition-colors"
        >
          <div className="flex items-center justify-between mb-2.5">
            <span className="text-[12px] font-semibold text-muted-foreground">Students</span>
            <div className="w-7 h-7 rounded-lg bg-emerald-50 dark:bg-emerald-950/40 text-[#036D3D] dark:text-[#34D399] flex items-center justify-center">
              <HugeiconsIcon icon={UserMultipleIcon} size={15} />
            </div>
          </div>
          <div className="font-display text-[24px] font-extrabold tabular-nums leading-none">
            {loading ? '—' : studentTotal.toLocaleString()}
          </div>
          <div className="mt-1.5 text-[11.5px] text-muted-foreground tabular-nums">
            {loading ? ' ' : `${studentActive} active · ${studentToday} today`}
          </div>
        </Link>

        <Link
          href="/admin/ads"
          className="rounded-xl border border-border bg-card p-4 hover:border-[#036D3D]/40 transition-colors"
        >
          <div className="flex items-center justify-between mb-2.5">
            <span className="text-[12px] font-semibold text-muted-foreground">Rewarded Ads</span>
            <div className="w-7 h-7 rounded-lg bg-amber-50 dark:bg-amber-950/40 text-amber-600 dark:text-amber-400 flex items-center justify-center">
              <HugeiconsIcon icon={PresentationBarChart01Icon} size={15} />
            </div>
          </div>
          <div className="font-display text-[24px] font-extrabold tabular-nums leading-none">
            {loading ? '—' : adsCompleted.toLocaleString()}
          </div>
          <div className="mt-1.5 text-[11.5px] text-muted-foreground tabular-nums">
            {loading ? ' ' : `${adsRate}% rate · ${adsEnabled ? 'Active' : 'Paused'}`}
          </div>
        </Link>

        <Link
          href="/admin/questions"
          className="col-span-2 lg:col-span-1 rounded-xl border border-border bg-card p-4 hover:border-[#036D3D]/40 transition-colors"
        >
          <div className="flex items-center justify-between mb-2.5">
            <span className="text-[12px] font-semibold text-muted-foreground">Curriculum</span>
            <div className="w-7 h-7 rounded-lg bg-secondary text-foreground flex items-center justify-center">
              <HugeiconsIcon icon={BookOpen01Icon} size={15} />
            </div>
          </div>
          <div className="font-display text-[24px] font-extrabold tabular-nums leading-none">
            {loading ? '—' : `${publishedUnits}/${totalUnits}`}
          </div>
          <div className="mt-1.5 text-[11.5px] text-muted-foreground tabular-nums">
            {loading ? ' ' : `${totalQuestions} Qs live`}
          </div>
        </Link>
      </div>

      {/* Main ERP Grid */}
      <div className="grid grid-cols-1 xl:grid-cols-12 gap-5">
        {/* Left: Apps Table */}
        <div className="xl:col-span-8 space-y-5">
          <section className="rounded-2xl border border-border bg-card overflow-hidden">
            <div className="px-5 py-3.5 border-b border-border flex items-center justify-between">
              <h2 className="font-display text-[15px] font-bold text-foreground">
                Apps &amp; Releases
              </h2>
              <Link
                href="/admin/store"
                className="text-[12.5px] font-semibold text-[#036D3D] dark:text-[#34D399] hover:underline"
              >
                View all
              </Link>
            </div>

            <div className="overflow-x-auto">
              <table className="w-full text-left text-[13px]">
                <thead className="border-b border-border bg-secondary/40 text-[11px] uppercase tracking-wide text-muted-foreground">
                  <tr>
                    <th className="px-5 py-2.5 font-semibold">App</th>
                    <th className="px-3 py-2.5 font-semibold">Version</th>
                    <th className="px-3 py-2.5 font-semibold">Status</th>
                    <th className="px-3 py-2.5 font-semibold text-right">Downloads</th>
                    <th className="px-5 py-2.5 font-semibold text-right">Actions</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-border">
                  {loading ? (
                    <tr>
                      <td colSpan={5} className="px-5 py-8 text-center text-muted-foreground">
                        Loading...
                      </td>
                    </tr>
                  ) : apps.length === 0 ? (
                    <tr>
                      <td colSpan={5} className="px-5 py-10 text-center text-muted-foreground">
                        No apps yet —{' '}
                        <Link href="/admin/store/new" className="text-[#036D3D] dark:text-[#34D399] font-semibold">
                          create your first app
                        </Link>
                      </td>
                    </tr>
                  ) : (
                    apps.map((app) => (
                      <tr key={app.id} className="hover:bg-secondary/40 transition-colors">
                        <td className="px-5 py-3">
                          <div className="flex items-center gap-3 min-w-0">
                            <div className="w-9 h-9 rounded-xl border border-border bg-secondary overflow-hidden shrink-0 flex items-center justify-center">
                              {app.iconUrl ? (
                                <img src={app.iconUrl} alt="" className="w-full h-full object-cover" />
                              ) : (
                                <BrandLogo className="w-6 h-6 rounded-md" />
                              )}
                            </div>
                            <div className="min-w-0">
                              <div className="font-semibold text-foreground truncate">{app.name}</div>
                              <div className="text-[11.5px] font-mono text-muted-foreground truncate">
                                {app.packageName}
                              </div>
                            </div>
                          </div>
                        </td>
                        <td className="px-3 py-3 font-mono text-[12px] text-foreground whitespace-nowrap tabular-nums">
                          {app.latestRelease
                            ? `v${app.latestRelease.versionName} (${app.latestRelease.versionCode})`
                            : '—'}
                        </td>
                        <td className="px-3 py-3">
                          <StatusBadge
                            label={app.status}
                            tone={toneForAppStatus(app.status)}
                            dot
                          />
                        </td>
                        <td className="px-3 py-3 text-right font-semibold tabular-nums">
                          {formatDownloads(app.downloadCount)}
                        </td>
                        <td className="px-5 py-3 text-right whitespace-nowrap">
                          <div className="inline-flex items-center gap-1.5">
                            <Link
                              href={`/admin/store/${app.slug}`}
                              className="px-2.5 py-1 rounded-lg border border-border bg-background hover:bg-secondary text-[12px] font-semibold"
                            >
                              Manage
                            </Link>
                            <Link
                              href={`/admin/store/${app.slug}/releases/new`}
                              className="px-2.5 py-1 rounded-lg bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] text-white text-[12px] font-semibold"
                            >
                              + Release
                            </Link>
                          </div>
                        </td>
                      </tr>
                    ))
                  )}
                </tbody>
              </table>
            </div>
          </section>

          {/* Assessments Summary */}
          <section className="rounded-2xl border border-border bg-card p-5">
            <h2 className="font-display text-[15px] font-bold mb-3">Assessments</h2>
            <div className="grid grid-cols-3 gap-4 text-[13px]">
              <div>
                <div className="text-muted-foreground text-[12px]">Taken</div>
                <div className="mt-0.5 font-display text-[20px] font-extrabold tabular-nums">
                  {safeCount(dashboard?.assessments?.totalTaken).toLocaleString()}
                </div>
              </div>
              <div>
                <div className="text-muted-foreground text-[12px]">Pass rate</div>
                <div className="mt-0.5 font-display text-[20px] font-extrabold tabular-nums">
                  {safeCount(dashboard?.assessments?.passRate)}%
                </div>
              </div>
              <div>
                <div className="text-muted-foreground text-[12px]">Avg score</div>
                <div className="mt-0.5 font-display text-[20px] font-extrabold tabular-nums">
                  {safeCount(dashboard?.assessments?.averageScore)}%
                </div>
              </div>
            </div>
          </section>
        </div>

        {/* Right Operational Rail */}
        <div className="xl:col-span-4 space-y-5">
          {/* System Status */}
          <section className="rounded-2xl border border-border bg-card p-4 space-y-3">
            <h2 className="font-display text-[14.5px] font-bold">System Status</h2>
            <div className="divide-y divide-border text-[13px]">
              <div className="py-2 flex items-center justify-between">
                <span className="text-muted-foreground">API</span>
                <StatusBadge
                  label={dashboard ? 'Online' : loading ? 'Checking' : 'Degraded'}
                  tone={dashboard ? 'success' : loading ? 'neutral' : 'danger'}
                  dot
                />
              </div>
              <div className="py-2 flex items-center justify-between">
                <span className="text-muted-foreground">File Storage</span>
                <StatusBadge
                  label={storageOk ? 'Connected' : storageOk === null ? 'Checking' : 'Pending'}
                  tone={storageOk ? 'success' : 'warning'}
                  dot
                />
              </div>
              <div className="py-2 flex items-center justify-between">
                <span className="text-muted-foreground">Unity Ads</span>
                <StatusBadge
                  label={adsEnabled ? 'Active' : 'Paused'}
                  tone={adsEnabled ? 'success' : 'warning'}
                  dot
                />
              </div>
            </div>
          </section>

          {/* Pending Queues */}
          <section className="rounded-2xl border border-border bg-card p-4 space-y-2.5">
            <h2 className="font-display text-[14.5px] font-bold">Attention Needed</h2>
            <div className="space-y-1.5 text-[13px]">
              <Link
                href="/admin/store"
                className="px-3 py-2 rounded-xl border border-border bg-background hover:bg-secondary flex items-center justify-between"
              >
                <span className="text-muted-foreground">Draft apps</span>
                <span className="font-bold tabular-nums">{draftApps}</span>
              </Link>
              <Link
                href="/admin/questions"
                className="px-3 py-2 rounded-xl border border-border bg-background hover:bg-secondary flex items-center justify-between"
              >
                <span className="text-muted-foreground">Draft units</span>
                <span className="font-bold tabular-nums">{draftUnits}</span>
              </Link>
              <Link
                href="/admin/store"
                className="px-3 py-2 rounded-xl border border-border bg-background hover:bg-secondary flex items-center justify-between"
              >
                <span className="text-muted-foreground">Missing privacy URL</span>
                <span className="font-bold tabular-nums">{missingPrivacyCount}</span>
              </Link>
            </div>
          </section>

          {/* Recent Activity */}
          <section className="rounded-2xl border border-border bg-card p-4 space-y-3">
            <div className="flex items-center justify-between">
              <h2 className="font-display text-[14.5px] font-bold">Recent Activity</h2>
              <Link
                href="/admin/audit"
                className="text-[12px] font-semibold text-[#036D3D] dark:text-[#34D399]"
              >
                All <HugeiconsIcon icon={ArrowRight01Icon} size={11} className="inline" />
              </Link>
            </div>
            {auditLogs.length === 0 ? (
              <div className="py-4 text-center text-[12.5px] text-muted-foreground flex flex-col items-center gap-1">
                <HugeiconsIcon icon={FileValidationIcon} size={18} />
                <span>No recent events</span>
              </div>
            ) : (
              <div className="space-y-2.5">
                {auditLogs.map((log, i) => (
                  <div key={log._id || log.id || i} className="flex items-start gap-2.5 text-[12.5px]">
                    <HugeiconsIcon
                      icon={CheckmarkCircle02Icon}
                      size={14}
                      className="text-[#036D3D] dark:text-[#34D399] mt-0.5 shrink-0"
                    />
                    <div className="min-w-0 flex-1">
                      <div className="font-mono text-[11.5px] font-semibold text-foreground truncate">
                        {log.action}
                      </div>
                      <div className="text-[11px] text-muted-foreground">
                        {log.createdAt ? new Date(log.createdAt).toLocaleString() : '—'}
                      </div>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </section>
        </div>
      </div>
    </div>
  );
}
