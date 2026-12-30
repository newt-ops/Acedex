'use client';

import React, { useCallback, useEffect, useState } from 'react';
import {
  Bar,
  BarChart,
  CartesianGrid,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import { webApi } from '../../../lib/web-api';
import { useAdminToast } from '../../../components/admin/console/AdminToast';
import { StatusBadge } from '../../../components/admin/console/StatusBadge';
import {
  ButtonToProgress,
  ToggleSquash,
  type ButtonProgressStatus,
} from '../../../components/admin/motion';
import { ErpKpiCard } from '../../../components/admin/erp/ErpKpiCard';
import { ErpBreakdownCard } from '../../../components/admin/erp/ErpBreakdownCard';
import { ErpAdsSkeleton } from '../../../components/admin/erp/ErpAdsSkeleton';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  Add01Icon,
  CheckmarkCircle02Icon,
  DollarCircleIcon,
  Edit02Icon,
  PercentCircleIcon,
  Refresh01Icon,
  UserMultipleIcon,
  Cancel01Icon,
} from '@hugeicons/core-free-icons';

interface EditableAdForm {
  isAdsEnabled: boolean;
  androidGameId: string;
  iosGameId: string;
  androidPlacements: string[];
  iosPlacements: string[];
  estimatedEcpmUsd: string;
}

function normalizeConfigToForm(cfg: any): EditableAdForm {
  const unity = cfg?.unityAds || {};
  const enabled = Boolean(cfg?.enabled ?? cfg?.isAdsEnabled ?? true);
  const rawAndroid: string[] = Array.isArray(unity.androidPlacements) && unity.androidPlacements.length
    ? unity.androidPlacements
    : [unity.androidPlacement ?? cfg?.androidPlacement ?? 'Reward_Android_Acedex'];
  const rawIos: string[] = Array.isArray(unity.iosPlacements) && unity.iosPlacements.length
    ? unity.iosPlacements
    : [unity.iosPlacement ?? cfg?.iosPlacement ?? 'Rewarded_iOS'];

  const aList = rawAndroid.map((s) => String(s || '').trim()).filter(Boolean);
  const iList = rawIos.map((s) => String(s || '').trim()).filter(Boolean);
  const ecpm = cfg?.estimatedEcpmUsd ?? 1.5;

  return {
    isAdsEnabled: enabled,
    androidGameId: String(unity.androidGameId ?? cfg?.androidGameId ?? '6220248'),
    iosGameId: String(unity.iosGameId ?? cfg?.iosGameId ?? '6220249'),
    androidPlacements: aList.length > 0 ? aList : [''],
    iosPlacements: iList.length > 0 ? iList : [''],
    estimatedEcpmUsd: String(ecpm),
  };
}

export default function AdminAdsPage() {
  const { showToast } = useAdminToast();

  const [form, setForm] = useState<EditableAdForm | null>(null);
  const [savedForm, setSavedForm] = useState<EditableAdForm | null>(null);
  const [isEditing, setIsEditing] = useState(false);

  const [analytics, setAnalytics] = useState<any>(null);
  const [sessions, setSessions] = useState<any[]>([]);
  const [sessionPage, setSessionPage] = useState(1);
  const [sessionTotalPages, setSessionTotalPages] = useState(1);
  const [sessionTotal, setSessionTotal] = useState(0);
  const [loading, setLoading] = useState(true);
  const [initialLoaded, setInitialLoaded] = useState(false);
  const [sessionsLoading, setSessionsLoading] = useState(false);
  const [saving, setSaving] = useState(false);
  const [saveStatus, setSaveStatus] = useState<ButtonProgressStatus>('idle');
  const [saveProgress, setSaveProgress] = useState(0);

  const loadConfigAndStats = useCallback(async () => {
    setLoading(true);
    try {
      const [cfg, stats] = await Promise.all([
        webApi.getAdsConfig().catch(() => null),
        webApi.getAdsAnalytics().catch(() => null),
      ]);
      if (cfg) {
        const mapped = normalizeConfigToForm(cfg);
        setForm(mapped);
        setSavedForm(mapped);
      }
      setAnalytics(stats);
    } finally {
      setLoading(false);
      setInitialLoaded(true);
    }
  }, []);

  const loadSessions = useCallback(async (page: number) => {
    setSessionsLoading(true);
    try {
      const json = await webApi.getAdsSessions(page, 10);
      const list = Array.isArray(json?.sessions)
        ? json.sessions
        : Array.isArray(json?.data)
          ? json.data
          : [];
      setSessions(list);
      setSessionTotal(json?.pagination?.total ?? list.length);
      setSessionTotalPages(Math.max(1, json?.pagination?.totalPages ?? 1));
    } catch {
      setSessions([]);
    } finally {
      setSessionsLoading(false);
    }
  }, []);

  useEffect(() => {
    loadConfigAndStats();
  }, [loadConfigAndStats]);

  useEffect(() => {
    loadSessions(sessionPage);
  }, [sessionPage, loadSessions]);

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!form) return;
    setSaving(true);
    setSaveStatus('progress');
    setSaveProgress(18);
    const tick = window.setInterval(() => {
      setSaveProgress((prev) => (prev < 84 ? prev + Math.max(4, Math.round((86 - prev) * 0.25)) : prev));
    }, 120);
    try {
      const androidPlacements = form.androidPlacements.map((s) => s.trim()).filter(Boolean);
      const iosPlacements = form.iosPlacements.map((s) => s.trim()).filter(Boolean);
      const ecpmNum = Math.max(0, parseFloat(form.estimatedEcpmUsd) || 0);

      const updated = await webApi.updateAdsConfig({
        isAdsEnabled: form.isAdsEnabled,
        androidGameId: form.androidGameId.trim(),
        iosGameId: form.iosGameId.trim(),
        androidPlacement: androidPlacements[0] || '',
        iosPlacement: iosPlacements[0] || '',
        androidPlacements,
        iosPlacements,
        estimatedEcpmUsd: ecpmNum,
      });
      window.clearInterval(tick);
      setSaveProgress(100);
      setSaveStatus('done');
      const mapped = normalizeConfigToForm(updated);
      setForm(mapped);
      setSavedForm(mapped);
      await loadConfigAndStats();
      showToast('Ad configuration saved', 'success');
      window.setTimeout(() => {
        setIsEditing(false);
        setSaveStatus('idle');
        setSaveProgress(0);
      }, 900);
    } catch (err: any) {
      window.clearInterval(tick);
      setSaveStatus('error');
      showToast(err?.message || 'Failed to save configuration', 'error');
      window.setTimeout(() => {
        setSaveStatus('idle');
        setSaveProgress(0);
      }, 1600);
    } finally {
      setSaving(false);
    }
  };

  const handleCancelEdit = () => {
    if (savedForm) setForm(savedForm);
    setIsEditing(false);
  };

  const summary = analytics?.summary || {};
  const byReward = analytics?.byRewardType || {};
  const byPlatform = analytics?.byPlatform || {};
  const series = analytics?.timeSeries || {};
  const revenue = analytics?.revenue || {
    estimatedEcpmUsd: parseFloat(savedForm?.estimatedEcpmUsd || '1.5') || 1.5,
    estimatedTotalUsd: 0,
    estimatedTodayUsd: 0,
    estimatedLast7DaysUsd: 0,
    estimatedLast30DaysUsd: 0,
  };
  const totalPlatform = Math.max(1, (byPlatform.android || 0) + (byPlatform.ios || 0));

  const formatUsd = (val: number) => `$${(Number.isFinite(val) ? val : 0).toFixed(2)}`;
  const windowChartData = [
    { window: 'Today', completed: series.today ?? 0, revenue: Number(revenue.estimatedTodayUsd ?? 0) },
    { window: '7 Days', completed: series.last7Days ?? 0, revenue: Number(revenue.estimatedLast7DaysUsd ?? 0) },
    { window: '30 Days', completed: series.last30Days ?? 0, revenue: Number(revenue.estimatedLast30DaysUsd ?? 0) },
  ];

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="font-display text-[24px] font-extrabold tracking-[-0.025em]">Ads</h1>
          <p className="text-[13px] text-muted-foreground">
            Monetization analytics, fallback placements, and estimated revenue
          </p>
        </div>
        <button
          type="button"
          onClick={() => {
            loadConfigAndStats();
            loadSessions(sessionPage);
          }}
          className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl border border-border bg-card hover:bg-secondary text-[13px] font-semibold"
        >
          <HugeiconsIcon icon={Refresh01Icon} size={15} className={loading && initialLoaded ? 'animate-spin' : ''} />
          <span>Refresh</span>
        </button>
      </div>

      {!initialLoaded && loading ? (
        <ErpAdsSkeleton />
      ) : (
        <>
          {/* Row 1: 4 Hero KPI Cards */}
          <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4">
            <ErpKpiCard
              variant="emerald"
              label="Completed Ads"
              value={Number(summary.totalAdsCompleted ?? 0).toLocaleString()}
              meta={`${Number(summary.totalSessionsStarted ?? 0).toLocaleString()} started`}
              icon={CheckmarkCircle02Icon}
            />
            <ErpKpiCard
              variant="obsidian"
              label="Est. Revenue"
              value={formatUsd(revenue.estimatedTotalUsd)}
              meta={`${formatUsd(revenue.estimatedEcpmUsd)} eCPM`}
              icon={DollarCircleIcon}
            />
            <ErpKpiCard
              label="Completion Rate"
              value={`${summary.completionFunnelRate ?? 0}%`}
              meta={`${series.last7Days ?? 0} in last 7d`}
              icon={PercentCircleIcon}
              iconToneClass="bg-sky-50 dark:bg-sky-950/40 text-sky-600 dark:text-sky-400"
            />
            <ErpKpiCard
              label="Viewers Today"
              value={Number(summary.uniqueViewersToday ?? 0).toLocaleString()}
              meta={`${formatUsd(revenue.estimatedTodayUsd)} est. today`}
              icon={UserMultipleIcon}
              iconToneClass="bg-amber-50 dark:bg-amber-950/40 text-amber-600 dark:text-amber-400"
            />
          </div>

          {/* Main Grid */}
      <div className="grid grid-cols-1 xl:grid-cols-12 gap-5 items-start">
        {/* Placements & IDs (Locked until Edit clicked) */}
        <form
          onSubmit={handleSave}
          className="xl:col-span-6 rounded-2xl border border-border bg-card p-5 space-y-4"
        >
          <div className="flex items-center justify-between gap-2 pb-3 border-b border-border">
            <div className="flex items-center gap-2.5">
              <h2 className="font-display text-[16px] font-bold">Placements &amp; IDs</h2>
              {form && (
                <StatusBadge
                  label={form.isAdsEnabled ? 'Active' : 'Paused'}
                  tone={form.isAdsEnabled ? 'success' : 'warning'}
                  dot
                />
              )}
            </div>
            {!isEditing ? (
              <button
                type="button"
                disabled={!form}
                onClick={() => setIsEditing(true)}
                className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg border border-border bg-background hover:bg-secondary text-[12px] font-semibold transition-colors"
              >
                <HugeiconsIcon icon={Edit02Icon} size={14} />
                <span>Edit</span>
              </button>
            ) : (
              <button
                type="button"
                onClick={handleCancelEdit}
                className="inline-flex items-center gap-1 px-3 py-1.5 rounded-lg border border-border text-[12px] font-semibold text-muted-foreground hover:text-foreground"
              >
                <HugeiconsIcon icon={Cancel01Icon} size={14} />
                <span>Cancel</span>
              </button>
            )}
          </div>

          {form ? (
            <>
              <div className="flex flex-wrap items-center justify-between gap-4">
                <ToggleSquash
                  id="ads-enabled-switch"
                  size="sm"
                  checked={form.isAdsEnabled}
                  disabled={!isEditing}
                  label={form.isAdsEnabled ? 'Rewarded ads active' : 'Rewarded ads paused'}
                  onChange={(checked) => setForm({ ...form, isAdsEnabled: checked })}
                />
                <label className="inline-flex items-center gap-2 text-[12px] font-semibold text-muted-foreground">
                  <span>Est. eCPM (USD)</span>
                  <input
                    type="number"
                    step="0.01"
                    min="0"
                    disabled={!isEditing}
                    value={form.estimatedEcpmUsd}
                    onChange={(e) => setForm({ ...form, estimatedEcpmUsd: e.target.value })}
                    className="w-20 rounded-lg border border-border bg-background disabled:opacity-65 px-2.5 py-1 text-[12.5px] font-mono tabular-nums text-foreground"
                  />
                </label>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3.5">
                <label className="space-y-1">
                  <span className="text-[12px] font-semibold">Android Game ID</span>
                  <input
                    disabled={!isEditing}
                    value={form.androidGameId}
                    onChange={(e) => setForm({ ...form, androidGameId: e.target.value })}
                    className="w-full rounded-xl border border-border bg-background disabled:opacity-70 px-3 py-2 text-[13px] font-mono focus:outline-none focus:border-[#036D3D]"
                  />
                </label>
                <label className="space-y-1">
                  <span className="text-[12px] font-semibold">iOS Game ID</span>
                  <input
                    disabled={!isEditing}
                    value={form.iosGameId}
                    onChange={(e) => setForm({ ...form, iosGameId: e.target.value })}
                    className="w-full rounded-xl border border-border bg-background disabled:opacity-70 px-3 py-2 text-[13px] font-mono focus:outline-none focus:border-[#036D3D]"
                  />
                </label>
              </div>

              <div className="space-y-2">
                <div className="flex items-center justify-between gap-2">
                  <span className="text-[12px] font-semibold text-foreground">
                    Android Placements
                  </span>
                  {isEditing && (
                    <button
                      type="button"
                      onClick={() =>
                        setForm({
                          ...form,
                          androidPlacements: [...form.androidPlacements, ''],
                        })
                      }
                      className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg border border-border bg-background hover:bg-secondary text-[11.5px] font-semibold text-foreground transition-colors"
                    >
                      <HugeiconsIcon icon={Add01Icon} size={13} />
                      <span>Add</span>
                    </button>
                  )}
                </div>
                {form.androidPlacements.map((val, idx) => (
                  <div key={`a-${idx}`} className="flex items-center gap-2">
                    <input
                      disabled={!isEditing}
                      placeholder={idx === 0 ? 'Primary placement ID' : `Fallback ${idx + 1}`}
                      value={val}
                      onChange={(e) => {
                        const next = [...form.androidPlacements];
                        next[idx] = e.target.value;
                        setForm({ ...form, androidPlacements: next });
                      }}
                      className="flex-1 rounded-xl border border-border bg-background disabled:opacity-70 px-3 py-2 text-[13px] font-mono focus:outline-none focus:border-[#036D3D]"
                    />
                    {isEditing && form.androidPlacements.length > 1 && (
                      <button
                        type="button"
                        aria-label={`Remove Android placement ${idx + 1}`}
                        title="Remove"
                        onClick={() =>
                          setForm({
                            ...form,
                            androidPlacements: form.androidPlacements.filter((_, i) => i !== idx),
                          })
                        }
                        className="p-2 rounded-xl border border-border bg-background hover:bg-secondary text-muted-foreground hover:text-rose-600 transition-colors shrink-0"
                      >
                        <HugeiconsIcon icon={Cancel01Icon} size={14} />
                      </button>
                    )}
                  </div>
                ))}
              </div>

              <div className="space-y-2">
                <div className="flex items-center justify-between gap-2">
                  <span className="text-[12px] font-semibold text-foreground">
                    iOS Placements
                  </span>
                  {isEditing && (
                    <button
                      type="button"
                      onClick={() =>
                        setForm({
                          ...form,
                          iosPlacements: [...form.iosPlacements, ''],
                        })
                      }
                      className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg border border-border bg-background hover:bg-secondary text-[11.5px] font-semibold text-foreground transition-colors"
                    >
                      <HugeiconsIcon icon={Add01Icon} size={13} />
                      <span>Add</span>
                    </button>
                  )}
                </div>
                {form.iosPlacements.map((val, idx) => (
                  <div key={`i-${idx}`} className="flex items-center gap-2">
                    <input
                      disabled={!isEditing}
                      placeholder={idx === 0 ? 'Primary placement ID' : `Fallback ${idx + 1}`}
                      value={val}
                      onChange={(e) => {
                        const next = [...form.iosPlacements];
                        next[idx] = e.target.value;
                        setForm({ ...form, iosPlacements: next });
                      }}
                      className="flex-1 rounded-xl border border-border bg-background disabled:opacity-70 px-3 py-2 text-[13px] font-mono focus:outline-none focus:border-[#036D3D]"
                    />
                    {isEditing && form.iosPlacements.length > 1 && (
                      <button
                        type="button"
                        aria-label={`Remove iOS placement ${idx + 1}`}
                        title="Remove"
                        onClick={() =>
                          setForm({
                            ...form,
                            iosPlacements: form.iosPlacements.filter((_, i) => i !== idx),
                          })
                        }
                        className="p-2 rounded-xl border border-border bg-background hover:bg-secondary text-muted-foreground hover:text-rose-600 transition-colors shrink-0"
                      >
                        <HugeiconsIcon icon={Cancel01Icon} size={14} />
                      </button>
                    )}
                  </div>
                ))}
              </div>

              {isEditing && (
                <div className="pt-1 flex justify-end">
                  <ButtonToProgress
                    type="submit"
                    label="Save Configuration"
                    doneLabel="Saved"
                    errorLabel="Retry"
                    status={saveStatus}
                    progress={saveProgress}
                    disabled={saving}
                  />
                </div>
              )}
            </>
          ) : (
            <div className="h-56 rounded-xl bg-secondary/50 animate-pulse" />
          )}
        </form>

        {/* Right Analytics */}
        <div className="xl:col-span-6 grid grid-cols-1 sm:grid-cols-2 gap-4">
          <div className="sm:col-span-2 rounded-2xl border border-border bg-card p-5 space-y-3">
            <div className="flex items-center justify-between">
              <h2 className="font-display text-[15px] font-bold">Completions by Window</h2>
              <span className="text-[12px] font-semibold text-muted-foreground tabular-nums">
                {formatUsd(revenue.estimatedLast30DaysUsd)} (30d est.)
              </span>
            </div>
            <div className="h-[180px] w-full">
              <ResponsiveContainer width="100%" height="100%">
                <BarChart data={windowChartData} margin={{ top: 8, right: 8, left: -18, bottom: 0 }}>
                  <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="var(--border)" />
                  <XAxis
                    dataKey="window"
                    tickLine={false}
                    axisLine={false}
                    tick={{ fill: 'var(--muted-foreground)', fontSize: 11.5 }}
                  />
                  <YAxis
                    allowDecimals={false}
                    tickLine={false}
                    axisLine={false}
                    tick={{ fill: 'var(--muted-foreground)', fontSize: 11 }}
                  />
                  <Tooltip
                    contentStyle={{
                      backgroundColor: '#18181B',
                      border: '1px solid #2E2B28',
                      borderRadius: '10px',
                      color: '#fff',
                      fontSize: '12px',
                    }}
                    cursor={{ fill: 'var(--secondary)', opacity: 0.45 }}
                  />
                  <Bar
                    dataKey="completed"
                    name="Completed"
                    fill="#036D3D"
                    radius={[6, 6, 0, 0]}
                    maxBarSize={44}
                  />
                </BarChart>
              </ResponsiveContainer>
            </div>
          </div>

          <ErpBreakdownCard
            title="By Reward"
            subtitle={`${Number(summary.totalAdsCompleted ?? 0).toLocaleString()} total`}
            items={[
              {
                label: 'Exam access',
                valueLabel: `${byReward.examAccess ?? 0}`,
                pct: ((byReward.examAccess || 0) / Math.max(1, summary.totalAdsCompleted || 0)) * 100,
                barClass: 'bg-[#036D3D] dark:bg-[#0A874E]',
              },
              {
                label: 'Offline pack',
                valueLabel: `${byReward.offlinePack ?? 0}`,
                pct: ((byReward.offlinePack || 0) / Math.max(1, summary.totalAdsCompleted || 0)) * 100,
                barClass: 'bg-sky-500',
              },
              {
                label: 'Streak repair',
                valueLabel: `${byReward.streakRepair ?? 0}`,
                pct: ((byReward.streakRepair || 0) / Math.max(1, summary.totalAdsCompleted || 0)) * 100,
                barClass: 'bg-amber-500',
              },
            ]}
          />

          <ErpBreakdownCard
            title="Platform Split"
            items={[
              {
                label: 'Android',
                valueLabel: `${byPlatform.android ?? 0}`,
                pct: ((byPlatform.android || 0) / totalPlatform) * 100,
                barClass: 'bg-[#036D3D] dark:bg-[#0A874E]',
              },
              {
                label: 'iOS',
                valueLabel: `${byPlatform.ios ?? 0}`,
                pct: ((byPlatform.ios || 0) / totalPlatform) * 100,
                barClass: 'bg-sky-500',
              },
            ]}
          />
        </div>
      </div>

      {/* Paginated Recent Sessions */}
      <div className="rounded-2xl border border-border bg-card overflow-hidden">
        <div className="px-5 py-3.5 border-b border-border flex items-center justify-between">
          <h2 className="font-display text-[15px] font-bold">Recent Sessions</h2>
          <span className="text-[12px] text-muted-foreground tabular-nums">{sessionTotal} total</span>
        </div>
        <div className="overflow-x-auto">
          <table className="w-full text-left text-[13px]">
            <thead className="border-b border-border bg-secondary/40 text-[11px] uppercase tracking-wide text-muted-foreground">
              <tr>
                <th className="px-5 py-2.5 font-semibold">User</th>
                <th className="px-3 py-2.5 font-semibold">Reward</th>
                <th className="px-3 py-2.5 font-semibold">Platform</th>
                <th className="px-3 py-2.5 font-semibold">Status</th>
                <th className="px-5 py-2.5 font-semibold text-right">Time</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-border">
              {sessionsLoading ? (
                <tr>
                  <td colSpan={5} className="px-5 py-8 text-center text-muted-foreground">
                    Loading...
                  </td>
                </tr>
              ) : sessions.length === 0 ? (
                <tr>
                  <td colSpan={5} className="px-5 py-8 text-center text-muted-foreground">
                    No ad sessions yet
                  </td>
                </tr>
              ) : (
                sessions.map((s, idx) => (
                  <tr key={s._id || s.id || idx} className="hover:bg-secondary/35">
                    <td className="px-5 py-3 font-semibold whitespace-nowrap">
                      {s.userId?.displayName || s.userId?.phone || '—'}
                    </td>
                    <td className="px-3 py-3 text-muted-foreground capitalize whitespace-nowrap">
                      {String(s.rewardType || '—').replace('_', ' ')}
                    </td>
                    <td className="px-3 py-3 text-muted-foreground uppercase text-[11.5px] whitespace-nowrap">
                      {s.platform || '—'}
                    </td>
                    <td className="px-3 py-3 whitespace-nowrap">
                      <StatusBadge
                        label={s.status || 'pending'}
                        tone={
                          s.status === 'claimed'
                            ? 'success'
                            : s.status === 'expired'
                            ? 'danger'
                            : 'warning'
                        }
                      />
                    </td>
                    <td className="px-5 py-3 text-right text-muted-foreground whitespace-nowrap tabular-nums">
                      {s.createdAt ? new Date(s.createdAt).toLocaleString() : '—'}
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>
        {sessionTotalPages > 1 && (
          <div className="px-5 py-3 border-t border-border bg-secondary/20 flex items-center justify-between text-[12.5px]">
            <span className="text-muted-foreground tabular-nums">
              Page {sessionPage} of {sessionTotalPages}
            </span>
            <div className="flex items-center gap-2">
              <button
                type="button"
                disabled={sessionPage <= 1 || sessionsLoading}
                onClick={() => setSessionPage((p) => Math.max(1, p - 1))}
                className="px-3 py-1 rounded-lg border border-border bg-card disabled:opacity-40 hover:bg-secondary font-semibold"
              >
                Previous
              </button>
              <button
                type="button"
                disabled={sessionPage >= sessionTotalPages || sessionsLoading}
                onClick={() => setSessionPage((p) => Math.min(sessionTotalPages, p + 1))}
                className="px-3 py-1 rounded-lg border border-border bg-card disabled:opacity-40 hover:bg-secondary font-semibold"
              >
                Next
              </button>
            </div>
          </div>
        )}
      </div>
        </>
      )}
    </div>
  );
}
