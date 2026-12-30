'use client';

import React, { useCallback, useEffect, useState } from 'react';
import Link from 'next/link';
import { AdminErpOverview, webApi } from '../../lib/web-api';
import { formatDownloads } from '../../lib/format-store';
import { BrandLogo } from '../../components/ui/BrandLogo';
import {
  StatusBadge,
  toneForAppStatus,
} from '../../components/admin/console/StatusBadge';
import { ErpKpiCard } from '../../components/admin/erp/ErpKpiCard';
import {
  ErpActivityBarChart,
  ErpDistributionDonut,
  ErpGrowthChart,
} from '../../components/admin/erp/ErpCharts';
import { ErpBreakdownCard } from '../../components/admin/erp/ErpBreakdownCard';
import { ErpTimelineCard } from '../../components/admin/erp/ErpTimelineCard';
import { ErpSkeleton } from '../../components/admin/erp/ErpSkeleton';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  Add01Icon,
  Award01Icon,
  BookOpen01Icon,
  Coins01Icon,
  Download01Icon,
  FileValidationIcon,
  Note01Icon,
  PresentationBarChart01Icon,
  RefreshIcon,
  SmartPhone01Icon,
  Store01Icon,
  UserMultipleIcon,
} from '@hugeicons/core-free-icons';

export default function AdminOverviewPage() {
  const [days, setDays] = useState<7 | 30 | 90>(30);
  const [data, setData] = useState<AdminErpOverview | null>(null);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const loadOverview = useCallback(async (targetDays: 7 | 30 | 90, isManual = false) => {
    if (isManual) setRefreshing(true);
    else setLoading(true);
    setError(null);
    try {
      const res = await webApi.getAdminOverview(targetDays);
      setData(res);
    } catch (e: any) {
      setError(e?.message || 'Unable to load dashboard analytics');
    } finally {
      setLoading(false);
      setRefreshing(false);
    }
  }, []);

  useEffect(() => {
    void loadOverview(days);
  }, [days, loadOverview]);

  const moduleShortcuts = data
    ? [
        {
          href: '/admin/store',
          label: 'App Store',
          meta: `${data.apps.length} apps`,
          icon: Store01Icon,
          tone: 'bg-emerald-50 dark:bg-emerald-950/40 text-[#036D3D] dark:text-[#34D399]',
          badge: data.queues.draftApps,
        },
        {
          href: '/admin/users',
          label: 'Users',
          meta: `${data.users.active} active`,
          icon: UserMultipleIcon,
          tone: 'bg-sky-50 dark:bg-sky-950/40 text-sky-600 dark:text-sky-400',
          badge: 0,
        },
        {
          href: '/admin/questions',
          label: 'Questions',
          meta: `${data.curriculum.totalQuestions.toLocaleString()} live`,
          icon: Note01Icon,
          tone: 'bg-indigo-50 dark:bg-indigo-950/40 text-indigo-600 dark:text-indigo-400',
          badge: data.queues.pendingQuestions,
        },
        {
          href: '/admin/notes',
          label: 'Notes',
          meta: `${data.curriculum.publishedUnits} units`,
          icon: SmartPhone01Icon,
          tone: 'bg-teal-50 dark:bg-teal-950/40 text-teal-600 dark:text-teal-400',
          badge: data.queues.pendingNotes,
        },
        {
          href: '/admin/ads',
          label: 'Ads',
          meta: data.ads.enabled ? 'Active' : 'Paused',
          icon: PresentationBarChart01Icon,
          tone: 'bg-amber-50 dark:bg-amber-950/40 text-amber-600 dark:text-amber-400',
          badge: 0,
        },
        {
          href: '/admin/audit',
          label: 'Audit Logs',
          meta: `${data.recentAuditLogs.length}+ events`,
          icon: FileValidationIcon,
          tone: 'bg-secondary text-foreground',
          badge: 0,
        },
      ]
    : [];

  return (
    <div className="space-y-5">
      {/* Header Row */}
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="font-display text-[24px] font-extrabold tracking-[-0.025em] text-foreground">
            Overview
          </h1>
          <p className="text-[13px] text-muted-foreground">
            Platform operations, analytics, and system health
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          {/* Date Range Segmented Pill */}
          <div className="inline-flex rounded-xl border border-border bg-card p-0.5 text-[12px] font-semibold">
            {([7, 30, 90] as const).map((d) => (
              <button
                key={d}
                type="button"
                onClick={() => setDays(d)}
                className={`px-3 py-1.5 rounded-lg tabular-nums transition-colors ${
                  days === d
                    ? 'bg-[#036D3D] dark:bg-[#0A874E] text-white'
                    : 'text-muted-foreground hover:text-foreground'
                }`}
              >
                {d}d
              </button>
            ))}
          </div>

          <button
            type="button"
            aria-label="Refresh analytics"
            title="Refresh"
            onClick={() => void loadOverview(days, true)}
            className="h-[36px] w-[36px] rounded-xl border border-border bg-card hover:bg-secondary flex items-center justify-center text-muted-foreground hover:text-foreground transition-colors"
          >
            <HugeiconsIcon
              icon={RefreshIcon}
              size={16}
              className={refreshing ? 'animate-spin' : ''}
            />
          </button>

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

      {loading && !data ? (
        <ErpSkeleton />
      ) : error && !data ? (
        <div className="rounded-2xl border border-border bg-card p-10 text-center space-y-3">
          <p className="text-[14px] font-semibold text-foreground">{error}</p>
          <button
            type="button"
            onClick={() => void loadOverview(days)}
            className="px-4 py-2 rounded-xl bg-[#036D3D] dark:bg-[#0A874E] text-white text-[13px] font-semibold"
          >
            Retry
          </button>
        </div>
      ) : data ? (
        <>
          {/* Row 1: 4 Hero KPI Cards (Emerald · Obsidian · Surface · Surface) */}
          <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4">
            <ErpKpiCard
              variant="emerald"
              label="Students"
              value={data.users.total.toLocaleString()}
              deltaPct={data.users.deltaPct}
              deltaLabel={`${data.users.newInPeriod} new`}
              meta={`${data.users.betaTesters} beta`}
              icon={UserMultipleIcon}
              href="/admin/users"
            />
            <ErpKpiCard
              variant="obsidian"
              label="App Downloads"
              value={formatDownloads(data.downloads.total)}
              deltaPct={data.downloads.deltaPct}
              deltaLabel={`${data.downloads.inPeriod} in ${data.periodDays}d`}
              meta={`${data.apps.length} apps`}
              icon={Download01Icon}
              href="/admin/store"
            />
            <ErpKpiCard
              label="Assessments"
              value={data.assessments.totalTaken.toLocaleString()}
              deltaPct={data.assessments.deltaPct}
              deltaLabel={`${data.assessments.inPeriod} in ${data.periodDays}d`}
              meta={`${data.assessments.passRate}% pass · ${data.mockExams.totalAttempts} mocks`}
              icon={Award01Icon}
              iconToneClass="bg-sky-50 dark:bg-sky-950/40 text-sky-600 dark:text-sky-400"
              href="/admin/questions"
            />
            <ErpKpiCard
              label="Rewarded Ads"
              value={data.ads.totalCompleted.toLocaleString()}
              deltaPct={data.ads.deltaPct}
              deltaLabel={`${data.ads.completionRate}% rate`}
              meta={`$${data.ads.estimatedRevenueInPeriodUsd.toFixed(2)} est.`}
              icon={PresentationBarChart01Icon}
              iconToneClass="bg-amber-50 dark:bg-amber-950/40 text-amber-600 dark:text-amber-400"
              href="/admin/ads"
            />
          </div>

          {/* Row 2: 6 Quick-Access Department Tiles (DropX style) */}
          <div className="grid grid-cols-2 sm:grid-cols-3 lg:grid-cols-6 gap-3">
            {moduleShortcuts.map((item) => (
              <Link
                key={item.href}
                href={item.href}
                className="relative rounded-2xl border border-border bg-card p-3.5 hover:border-[#036D3D]/40 transition-colors flex flex-col items-center text-center gap-2"
              >
                {item.badge > 0 && (
                  <span className="absolute top-2.5 right-2.5 px-1.5 py-0.5 rounded-md bg-amber-50 dark:bg-amber-950/60 border border-amber-200 dark:border-amber-800/70 text-[10px] font-bold text-amber-700 dark:text-amber-300 tabular-nums">
                    {item.badge}
                  </span>
                )}
                <div className={`w-9 h-9 rounded-xl flex items-center justify-center ${item.tone}`}>
                  <HugeiconsIcon icon={item.icon} size={18} strokeWidth={1.9} />
                </div>
                <div className="min-w-0">
                  <div className="text-[13px] font-bold text-foreground truncate">{item.label}</div>
                  <div className="text-[11px] font-medium text-muted-foreground tabular-nums truncate">
                    {item.meta}
                  </div>
                </div>
              </Link>
            ))}
          </div>

          {/* Row 3: 3 Grouped Multi-Metric Summary Cards (eDash style) */}
          <div className="grid grid-cols-1 lg:grid-cols-3 gap-4">
            <section className="rounded-2xl border border-border bg-card p-4">
              <div className="flex items-center justify-between mb-3">
                <div className="inline-flex items-center gap-2 text-[12.5px] font-bold text-foreground">
                  <HugeiconsIcon icon={BookOpen01Icon} size={15} className="text-[#036D3D] dark:text-[#34D399]" />
                  <span>Curriculum</span>
                </div>
                <span className="text-[11px] font-semibold text-muted-foreground tabular-nums">
                  {data.mockExams.totalPublished} mocks live
                </span>
              </div>
              <div className="grid grid-cols-3 gap-3 divide-x divide-border">
                <div>
                  <div className="text-[11px] text-muted-foreground">Published</div>
                  <div className="mt-0.5 font-display text-[20px] font-extrabold tabular-nums">
                    {data.curriculum.publishedUnits}
                  </div>
                </div>
                <div className="pl-3">
                  <div className="text-[11px] text-muted-foreground">Draft</div>
                  <div className="mt-0.5 font-display text-[20px] font-extrabold tabular-nums text-amber-600 dark:text-amber-400">
                    {data.curriculum.draftUnits}
                  </div>
                </div>
                <div className="pl-3">
                  <div className="text-[11px] text-muted-foreground">Questions</div>
                  <div className="mt-0.5 font-display text-[20px] font-extrabold tabular-nums">
                    {data.curriculum.totalQuestions.toLocaleString()}
                  </div>
                </div>
              </div>
            </section>

            <section className="rounded-2xl border border-border bg-card p-4">
              <div className="flex items-center justify-between mb-3">
                <div className="inline-flex items-center gap-2 text-[12.5px] font-bold text-foreground">
                  <HugeiconsIcon icon={Coins01Icon} size={15} className="text-amber-600 dark:text-amber-400" />
                  <span>Ace Coins Economy</span>
                </div>
                <span className="text-[11px] font-semibold text-muted-foreground tabular-nums">
                  {data.economy.txCountInPeriod.toLocaleString()} tx ({data.periodDays}d)
                </span>
              </div>
              <div className="grid grid-cols-3 gap-3 divide-x divide-border">
                <div>
                  <div className="text-[11px] text-muted-foreground">Issued</div>
                  <div className="mt-0.5 font-display text-[20px] font-extrabold tabular-nums text-[#036D3D] dark:text-[#34D399]">
                    {data.economy.totalIssued.toLocaleString()}
                  </div>
                </div>
                <div className="pl-3">
                  <div className="text-[11px] text-muted-foreground">Spent</div>
                  <div className="mt-0.5 font-display text-[20px] font-extrabold tabular-nums">
                    {data.economy.totalSpent.toLocaleString()}
                  </div>
                </div>
                <div className="pl-3">
                  <div className="text-[11px] text-muted-foreground">Net</div>
                  <div className="mt-0.5 font-display text-[20px] font-extrabold tabular-nums">
                    {data.economy.netCirculation.toLocaleString()}
                  </div>
                </div>
              </div>
            </section>

            <section className="rounded-2xl border border-border bg-card p-4">
              <div className="flex items-center justify-between mb-3">
                <span className="text-[12.5px] font-bold text-foreground">Attention Needed</span>
                <span className="text-[11px] font-semibold text-muted-foreground tabular-nums">
                  {data.challenges.activeCount} active challenges
                </span>
              </div>
              <div className="grid grid-cols-4 gap-2 text-center">
                <Link
                  href="/admin/store"
                  className="rounded-xl border border-border bg-background hover:bg-secondary p-2 transition-colors"
                >
                  <div className="font-display text-[17px] font-extrabold tabular-nums">
                    {data.queues.draftApps}
                  </div>
                  <div className="text-[10.5px] text-muted-foreground truncate">Drafts</div>
                </Link>
                <Link
                  href="/admin/questions"
                  className="rounded-xl border border-border bg-background hover:bg-secondary p-2 transition-colors"
                >
                  <div className="font-display text-[17px] font-extrabold tabular-nums">
                    {data.queues.pendingQuestions}
                  </div>
                  <div className="text-[10.5px] text-muted-foreground truncate">Qs</div>
                </Link>
                <Link
                  href="/admin/notes"
                  className="rounded-xl border border-border bg-background hover:bg-secondary p-2 transition-colors"
                >
                  <div className="font-display text-[17px] font-extrabold tabular-nums">
                    {data.queues.pendingNotes}
                  </div>
                  <div className="text-[10.5px] text-muted-foreground truncate">Notes</div>
                </Link>
                <Link
                  href="/admin/store"
                  className="rounded-xl border border-border bg-background hover:bg-secondary p-2 transition-colors"
                >
                  <div className="font-display text-[17px] font-extrabold tabular-nums">
                    {data.queues.missingPrivacyApps}
                  </div>
                  <div className="text-[10.5px] text-muted-foreground truncate">Privacy</div>
                </Link>
              </div>
            </section>
          </div>

          {/* Row 4: Growth Trend Spline + Distribution Donut */}
          <div className="grid grid-cols-1 xl:grid-cols-12 gap-5">
            <div className="xl:col-span-8">
              <ErpGrowthChart data={data} />
            </div>
            <div className="xl:col-span-4">
              <ErpDistributionDonut data={data} />
            </div>
          </div>

          {/* Row 5: Learning Activity Bar Chart + Subject Performance Bars */}
          <div className="grid grid-cols-1 xl:grid-cols-12 gap-5">
            <div className="xl:col-span-7">
              <ErpActivityBarChart data={data} />
            </div>
            <div className="xl:col-span-5">
              <ErpBreakdownCard
                title="Subject Performance"
                subtitle={`${data.assessments.averageScore}% avg`}
                emptyLabel="No assessment attempts yet"
                items={data.distributions.subjects.map((s) => ({
                  label: `${s.subjectCode} (${s.attempts})`,
                  valueLabel: `${s.passRate}% pass`,
                  pct: s.passRate,
                  barClass:
                    s.passRate >= 70
                      ? 'bg-[#036D3D] dark:bg-[#0A874E]'
                      : s.passRate >= 50
                        ? 'bg-amber-500'
                        : 'bg-rose-500',
                }))}
                footer={
                  <div className="flex items-center justify-between text-[12px]">
                    <span className="text-muted-foreground">Mock exam unlocks</span>
                    <span className="font-bold text-foreground tabular-nums">
                      {data.mockExams.unlockedCount.toLocaleString()}
                    </span>
                  </div>
                }
              />
            </div>
          </div>

          {/* Row 6: Apps & Releases Table (with Completeness Bar) + Activity Timeline */}
          <div className="grid grid-cols-1 xl:grid-cols-12 gap-5">
            <section className="xl:col-span-8 rounded-2xl border border-border bg-card overflow-hidden flex flex-col">
              <div className="px-5 py-4 border-b border-border flex items-center justify-between">
                <h2 className="font-display text-[15.5px] font-bold text-foreground">
                  Apps &amp; Releases
                </h2>
                <Link
                  href="/admin/store"
                  className="text-[12.5px] font-semibold text-[#036D3D] dark:text-[#34D399] hover:underline"
                >
                  View all
                </Link>
              </div>
              <div className="overflow-x-auto flex-1">
                <table className="w-full text-left text-[13px]">
                  <thead className="border-b border-border bg-secondary/40 text-[11px] uppercase tracking-wide text-muted-foreground">
                    <tr>
                      <th className="px-5 py-2.5 font-semibold">App</th>
                      <th className="px-3 py-2.5 font-semibold">Version</th>
                      <th className="px-3 py-2.5 font-semibold">Status</th>
                      <th className="px-3 py-2.5 font-semibold">Listing</th>
                      <th className="px-3 py-2.5 font-semibold text-right">Downloads</th>
                      <th className="px-5 py-2.5 font-semibold text-right">Actions</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-border">
                    {data.apps.length === 0 ? (
                      <tr>
                        <td colSpan={6} className="px-5 py-10 text-center text-muted-foreground">
                          No apps yet —{' '}
                          <Link
                            href="/admin/store/new"
                            className="font-semibold text-[#036D3D] dark:text-[#34D399]"
                          >
                            create your first app
                          </Link>
                        </td>
                      </tr>
                    ) : (
                      data.apps.map((app) => (
                        <tr key={app.id} className="hover:bg-secondary/35 transition-colors">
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
                                <div className="text-[11px] font-mono text-muted-foreground truncate">
                                  {app.packageName}
                                </div>
                              </div>
                            </div>
                          </td>
                          <td className="px-3 py-3 font-mono text-[12px] whitespace-nowrap tabular-nums">
                            {app.latestVersion || '—'}
                          </td>
                          <td className="px-3 py-3">
                            <StatusBadge label={app.status} tone={toneForAppStatus(app.status)} dot />
                          </td>
                          <td className="px-3 py-3 min-w-[110px]">
                            <div className="flex items-center gap-2">
                              <div className="flex-1 h-1.5 rounded-full bg-secondary overflow-hidden">
                                <div
                                  className="h-full rounded-full bg-[#036D3D] dark:bg-[#0A874E]"
                                  style={{ width: `${app.completenessPct}%` }}
                                />
                              </div>
                              <span className="text-[11px] font-bold text-muted-foreground tabular-nums">
                                {app.completenessPct}%
                              </span>
                            </div>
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

            <div className="xl:col-span-4">
              <ErpTimelineCard logs={data.recentAuditLogs} />
            </div>
          </div>

          {/* Row 7: Store Sentiment · Ad Rewards Funnel · System Health */}
          <div className="grid grid-cols-1 lg:grid-cols-3 gap-5">
            <ErpBreakdownCard
              title="Store Reviews"
              subtitle={
                data.reviews.total > 0
                  ? `${data.reviews.averageRating} ★ (${data.reviews.total})`
                  : '0 reviews'
              }
              items={[
                {
                  label: 'Positive (4–5★)',
                  valueLabel:
                    data.reviews.total > 0
                      ? `${Math.round((data.reviews.positive / data.reviews.total) * 100)}%`
                      : '0%',
                  pct:
                    data.reviews.total > 0
                      ? (data.reviews.positive / data.reviews.total) * 100
                      : 0,
                  barClass: 'bg-[#036D3D] dark:bg-[#0A874E]',
                },
                {
                  label: 'Neutral (3★)',
                  valueLabel:
                    data.reviews.total > 0
                      ? `${Math.round((data.reviews.neutral / data.reviews.total) * 100)}%`
                      : '0%',
                  pct:
                    data.reviews.total > 0
                      ? (data.reviews.neutral / data.reviews.total) * 100
                      : 0,
                  barClass: 'bg-amber-500',
                },
                {
                  label: 'Negative (1–2★)',
                  valueLabel:
                    data.reviews.total > 0
                      ? `${Math.round((data.reviews.negative / data.reviews.total) * 100)}%`
                      : '0%',
                  pct:
                    data.reviews.total > 0
                      ? (data.reviews.negative / data.reviews.total) * 100
                      : 0,
                  barClass: 'bg-rose-500',
                },
              ]}
            />

            <ErpBreakdownCard
              title="Ad Reward Breakdown"
              subtitle={`$${data.ads.estimatedEcpmUsd.toFixed(2)} eCPM`}
              items={[
                {
                  label: 'Exam Access',
                  valueLabel: data.ads.byRewardType.examAccess.toLocaleString(),
                  pct:
                    data.ads.totalCompleted > 0
                      ? (data.ads.byRewardType.examAccess / data.ads.totalCompleted) * 100
                      : 0,
                  barClass: 'bg-[#036D3D] dark:bg-[#0A874E]',
                },
                {
                  label: 'Offline Pack',
                  valueLabel: data.ads.byRewardType.offlinePack.toLocaleString(),
                  pct:
                    data.ads.totalCompleted > 0
                      ? (data.ads.byRewardType.offlinePack / data.ads.totalCompleted) * 100
                      : 0,
                  barClass: 'bg-sky-500',
                },
                {
                  label: 'Streak Repair',
                  valueLabel: data.ads.byRewardType.streakRepair.toLocaleString(),
                  pct:
                    data.ads.totalCompleted > 0
                      ? (data.ads.byRewardType.streakRepair / data.ads.totalCompleted) * 100
                      : 0,
                  barClass: 'bg-amber-500',
                },
              ]}
              footer={
                <div className="flex items-center justify-between text-[12px]">
                  <span className="text-muted-foreground">Est. lifetime revenue</span>
                  <span className="font-bold text-foreground tabular-nums">
                    ${data.ads.estimatedTotalRevenueUsd.toFixed(2)}
                  </span>
                </div>
              }
            />

            <section className="rounded-2xl border border-border bg-card p-5 flex flex-col">
              <h2 className="font-display text-[15px] font-bold text-foreground mb-3">
                System Health
              </h2>
              <div className="divide-y divide-border text-[13px] flex-1">
                <div className="py-2.5 flex items-center justify-between">
                  <span className="text-muted-foreground">API Server</span>
                  <StatusBadge label="Online" tone="success" dot />
                </div>
                <div className="py-2.5 flex items-center justify-between">
                  <span className="text-muted-foreground">Database</span>
                  <StatusBadge label="Connected" tone="success" dot />
                </div>
                <div className="py-2.5 flex items-center justify-between">
                  <span className="text-muted-foreground">File Storage</span>
                  <StatusBadge
                    label={data.system.r2Configured ? 'Connected' : 'Pending'}
                    tone={data.system.r2Configured ? 'success' : 'warning'}
                    dot
                  />
                </div>
                <div className="py-2.5 flex items-center justify-between">
                  <span className="text-muted-foreground">Unity Ads</span>
                  <StatusBadge
                    label={data.system.adsEnabled ? 'Active' : 'Paused'}
                    tone={data.system.adsEnabled ? 'success' : 'warning'}
                    dot
                  />
                </div>
                <div className="py-2.5 flex items-center justify-between">
                  <span className="text-muted-foreground">Active Challenges</span>
                  <span className="font-bold tabular-nums text-foreground">
                    {data.challenges.activeCount} / {data.challenges.totalCount}
                  </span>
                </div>
              </div>
            </section>
          </div>
        </>
      ) : null}
    </div>
  );
}
