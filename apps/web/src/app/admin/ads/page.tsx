'use client';

import React, { useCallback, useEffect, useState } from 'react';
import { webApi } from '../../../lib/web-api';
import { useAdminToast } from '../../../components/admin/console/AdminToast';
import { AcedexCheckbox } from '../../../components/admin/console/AcedexCheckbox';
import { StatusBadge } from '../../../components/admin/console/StatusBadge';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  Add01Icon,
  CheckmarkCircle02Icon,
  DollarCircleIcon,
  Edit02Icon,
  PercentCircleIcon,
  PlayCircleIcon,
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
  const [sessionsLoading, setSessionsLoading] = useState(false);
  const [saving, setSaving] = useState(false);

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
    }
  }, []);

  const loadSessions = useCallback(async (page: number) => {
    setSessionsLoading(true);
    try {
      const res = await fetch(
        `${webApi.getBaseUrl()}/api/v1/admin/ads/sessions?page=${page}&limit=10`,
        {
          headers: {
            Authorization: `Bearer ${localStorage.getItem('acedex_web_access_token') || ''}`,
          },
        }
      );
      const json = await res.json().catch(() => ({}));
      const list = Array.isArray(json?.data) ? json.data : [];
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
      const mapped = normalizeConfigToForm(updated);
      setForm(mapped);
      setSavedForm(mapped);
      setIsEditing(false);
      await loadConfigAndStats();
      showToast('Ad configuration saved', 'success');
    } catch (err: any) {
      showToast(err?.message || 'Failed to save configuration', 'error');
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

  return (
    <div className="space-y-6">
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
          <HugeiconsIcon icon={Refresh01Icon} size={15} className={loading ? 'animate-spin' : ''} />
          <span>Refresh</span>
        </button>
      </div>

      {/* Icon KPI Grid */}
      <div className="grid grid-cols-2 lg:grid-cols-6 gap-3.5">
        <div className="rounded-xl border border-border bg-card p-4">
          <div className="flex items-center justify-between mb-2">
            <span className="text-[11.5px] font-semibold text-muted-foreground">Started</span>
            <div className="w-7 h-7 rounded-lg bg-secondary text-foreground flex items-center justify-center">
              <HugeiconsIcon icon={PlayCircleIcon} size={15} />
            </div>
          </div>
          <div className="font-display text-[22px] font-extrabold tabular-nums">
            {summary.totalSessionsStarted ?? 0}
          </div>
        </div>

        <div className="rounded-xl border border-border bg-card p-4">
          <div className="flex items-center justify-between mb-2">
            <span className="text-[11.5px] font-semibold text-muted-foreground">Completed</span>
            <div className="w-7 h-7 rounded-lg bg-emerald-50 dark:bg-emerald-950/40 text-[#036D3D] dark:text-[#34D399] flex items-center justify-center">
              <HugeiconsIcon icon={CheckmarkCircle02Icon} size={15} />
            </div>
          </div>
          <div className="font-display text-[22px] font-extrabold tabular-nums">
            {summary.totalAdsCompleted ?? 0}
          </div>
        </div>

        <div className="rounded-xl border border-border bg-card p-4">
          <div className="flex items-center justify-between mb-2">
            <span className="text-[11.5px] font-semibold text-muted-foreground">Completion</span>
            <div className="w-7 h-7 rounded-lg bg-sky-50 dark:bg-sky-950/40 text-sky-600 dark:text-sky-400 flex items-center justify-center">
              <HugeiconsIcon icon={PercentCircleIcon} size={15} />
            </div>
          </div>
          <div className="font-display text-[22px] font-extrabold tabular-nums">
            {summary.completionFunnelRate ?? 0}%
          </div>
        </div>

        <div className="rounded-xl border border-border bg-card p-4">
          <div className="flex items-center justify-between mb-2">
            <span className="text-[11.5px] font-semibold text-muted-foreground">Today</span>
            <div className="w-7 h-7 rounded-lg bg-secondary text-foreground flex items-center justify-center">
              <HugeiconsIcon icon={UserMultipleIcon} size={15} />
            </div>
          </div>
          <div className="font-display text-[22px] font-extrabold tabular-nums">
            {summary.uniqueViewersToday ?? 0}
          </div>
        </div>

        <div className="rounded-xl border border-border bg-card p-4">
          <div className="flex items-center justify-between mb-2">
            <span className="text-[11.5px] font-semibold text-muted-foreground">Est. eCPM</span>
            <div className="w-7 h-7 rounded-lg bg-amber-50 dark:bg-amber-950/40 text-amber-600 dark:text-amber-400 flex items-center justify-center">
              <HugeiconsIcon icon={DollarCircleIcon} size={15} />
            </div>
          </div>
          <div className="font-display text-[22px] font-extrabold tabular-nums">
            {formatUsd(revenue.estimatedEcpmUsd)}
          </div>
        </div>

        <div className="rounded-xl border border-border bg-card p-4">
          <div className="flex items-center justify-between mb-2">
            <span className="text-[11.5px] font-semibold text-muted-foreground">Est. Revenue</span>
            <div className="w-7 h-7 rounded-lg bg-emerald-50 dark:bg-emerald-950/40 text-[#036D3D] dark:text-[#34D399] flex items-center justify-center">
              <HugeiconsIcon icon={DollarCircleIcon} size={15} />
            </div>
          </div>
          <div className="font-display text-[22px] font-extrabold tabular-nums">
            {formatUsd(revenue.estimatedTotalUsd)}
          </div>
        </div>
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
                <AcedexCheckbox
                  id="ads-enabled-check"
                  checked={form.isAdsEnabled}
                  disabled={!isEditing}
                  label={form.isAdsEnabled ? 'Rewarded ads enabled' : 'Rewarded ads paused'}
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
                <button
                  type="submit"
                  disabled={saving}
                  className="w-full py-2.5 rounded-xl bg-[#036D3D] dark:bg-[#0A874E] disabled:opacity-60 text-white text-[13.5px] font-semibold hover:bg-[#02532E] transition-colors"
                >
                  {saving ? 'Saving...' : 'Save Configuration'}
                </button>
              )}
            </>
          ) : (
            <div className="h-56 rounded-xl bg-secondary/50 animate-pulse" />
          )}
        </form>

        {/* Right Analytics */}
        <div className="xl:col-span-6 grid grid-cols-1 sm:grid-cols-2 gap-4">
          <div className="rounded-2xl border border-border bg-card p-5 space-y-3">
            <h2 className="font-display text-[15px] font-bold">Estimated Revenue</h2>
            <div className="space-y-2 text-[13px]">
              <div className="flex justify-between">
                <span className="text-muted-foreground">Today</span>
                <span className="font-bold tabular-nums">{formatUsd(revenue.estimatedTodayUsd)}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-muted-foreground">Last 7 days</span>
                <span className="font-bold tabular-nums">{formatUsd(revenue.estimatedLast7DaysUsd)}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-muted-foreground">Last 30 days</span>
                <span className="font-bold tabular-nums">{formatUsd(revenue.estimatedLast30DaysUsd)}</span>
              </div>
            </div>
          </div>

          <div className="rounded-2xl border border-border bg-card p-5 space-y-3">
            <h2 className="font-display text-[15px] font-bold">Time Window</h2>
            <div className="space-y-2 text-[13px]">
              <div className="flex justify-between">
                <span className="text-muted-foreground">Today</span>
                <span className="font-bold tabular-nums">{series.today ?? 0}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-muted-foreground">Last 7 days</span>
                <span className="font-bold tabular-nums">{series.last7Days ?? 0}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-muted-foreground">Last 30 days</span>
                <span className="font-bold tabular-nums">{series.last30Days ?? 0}</span>
              </div>
            </div>
          </div>

          <div className="rounded-2xl border border-border bg-card p-5 space-y-3">
            <h2 className="font-display text-[15px] font-bold">By Reward</h2>
            <div className="space-y-2 text-[13px]">
              <div className="flex justify-between">
                <span className="text-muted-foreground">Exam access</span>
                <span className="font-bold tabular-nums">{byReward.examAccess ?? 0}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-muted-foreground">Streak repair</span>
                <span className="font-bold tabular-nums">{byReward.streakRepair ?? 0}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-muted-foreground">Offline pack</span>
                <span className="font-bold tabular-nums">{byReward.offlinePack ?? 0}</span>
              </div>
            </div>
          </div>

          <div className="rounded-2xl border border-border bg-card p-5 space-y-3">
            <h2 className="font-display text-[15px] font-bold">Platform Split</h2>
            <div className="space-y-3">
              <div className="space-y-1">
                <div className="flex justify-between text-[12.5px]">
                  <span className="font-semibold">Android</span>
                  <span className="text-muted-foreground tabular-nums">{byPlatform.android ?? 0}</span>
                </div>
                <div className="h-2 rounded-full bg-secondary overflow-hidden">
                  <div
                    className="h-full bg-[#036D3D] dark:bg-[#34D399] rounded-full"
                    style={{ width: `${((byPlatform.android || 0) / totalPlatform) * 100}%` }}
                  />
                </div>
              </div>
              <div className="space-y-1">
                <div className="flex justify-between text-[12.5px]">
                  <span className="font-semibold">iOS</span>
                  <span className="text-muted-foreground tabular-nums">{byPlatform.ios ?? 0}</span>
                </div>
                <div className="h-2 rounded-full bg-secondary overflow-hidden">
                  <div
                    className="h-full bg-foreground/55 rounded-full"
                    style={{ width: `${((byPlatform.ios || 0) / totalPlatform) * 100}%` }}
                  />
                </div>
              </div>
            </div>
          </div>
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
    </div>
  );
}
