'use client';

import React, { useCallback, useEffect, useState } from 'react';
import { webApi } from '../../../lib/web-api';
import { useAdminToast } from '../../../components/admin/console/AdminToast';
import { HugeiconsIcon } from '@hugeicons/react';
import { Refresh01Icon } from '@hugeicons/core-free-icons';

export default function AdminAdsPage() {
  const { showToast } = useAdminToast();

  const [config, setConfig] = useState<any>(null);
  const [analytics, setAnalytics] = useState<any>(null);
  const [sessions, setSessions] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);
  const [saving, setSaving] = useState(false);

  const loadAll = useCallback(async () => {
    setLoading(true);
    try {
      const [cfg, stats, sess] = await Promise.all([
        webApi.getAdsConfig().catch(() => null),
        webApi.getAdsAnalytics().catch(() => null),
        webApi.getAdsSessions(1, 20).catch(() => []),
      ]);
      setConfig(cfg);
      setAnalytics(stats);
      setSessions(Array.isArray(sess) ? sess : sess?.sessions || []);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    loadAll();
  }, [loadAll]);

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!config) return;
    setSaving(true);
    try {
      const updated = await webApi.updateAdsConfig({
        isAdsEnabled: Boolean(config.isAdsEnabled),
        androidGameId: String(config.androidGameId || '').trim(),
        iosGameId: String(config.iosGameId || '').trim(),
        androidPlacement: String(config.androidPlacement || '').trim(),
        iosPlacement: String(config.iosPlacement || '').trim(),
      });
      setConfig(updated);
      showToast('Ad configuration saved', 'success');
    } catch (err: any) {
      showToast(err?.message || 'Failed to save configuration', 'error');
    } finally {
      setSaving(false);
    }
  };

  const summary = analytics?.summary || {};
  const byReward = analytics?.byRewardType || {};
  const byPlatform = analytics?.byPlatform || {};
  const series = analytics?.timeSeries || {};
  const totalPlatform = Math.max(1, (byPlatform.android || 0) + (byPlatform.ios || 0));

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between gap-4">
        <h1 className="font-display text-[26px] font-extrabold tracking-[-0.025em]">Ads</h1>
        <button
          type="button"
          onClick={loadAll}
          className="inline-flex items-center gap-1.5 px-4 py-2 rounded-full border border-border bg-card hover:bg-secondary text-[13px] font-semibold"
        >
          <HugeiconsIcon icon={Refresh01Icon} size={15} className={loading ? 'animate-spin' : ''} />
          <span>Refresh</span>
        </button>
      </div>

      {/* Top KPI Grid */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        <div className="rounded-2xl border border-border bg-card p-5">
          <div className="text-[12px] font-semibold text-muted-foreground">Sessions started</div>
          <div className="mt-1 font-display text-[28px] font-extrabold">
            {summary.totalSessionsStarted ?? 0}
          </div>
        </div>
        <div className="rounded-2xl border border-border bg-card p-5">
          <div className="text-[12px] font-semibold text-muted-foreground">Completed</div>
          <div className="mt-1 font-display text-[28px] font-extrabold">
            {summary.totalAdsCompleted ?? 0}
          </div>
        </div>
        <div className="rounded-2xl border border-border bg-card p-5">
          <div className="text-[12px] font-semibold text-muted-foreground">Completion rate</div>
          <div className="mt-1 font-display text-[28px] font-extrabold">
            {summary.completionFunnelRate ?? 0}%
          </div>
        </div>
        <div className="rounded-2xl border border-border bg-card p-5">
          <div className="text-[12px] font-semibold text-muted-foreground">Viewers today</div>
          <div className="mt-1 font-display text-[28px] font-extrabold">
            {summary.uniqueViewersToday ?? 0}
          </div>
        </div>
      </div>

      {/* Breakdown & Remote Config */}
      <div className="grid grid-cols-1 xl:grid-cols-12 gap-6">
        {/* Remote Placement Config */}
        <form
          onSubmit={handleSave}
          className="xl:col-span-5 rounded-2xl border border-border bg-card p-6 space-y-4"
        >
          <div className="flex items-center justify-between gap-2">
            <h2 className="font-display text-[17px] font-bold">Placements &amp; IDs</h2>
            {config && (
              <label className="inline-flex items-center gap-2 text-[13px] font-semibold cursor-pointer">
                <input
                  type="checkbox"
                  checked={Boolean(config.isAdsEnabled)}
                  onChange={(e) => setConfig({ ...config, isAdsEnabled: e.target.checked })}
                  className="accent-[#036D3D]"
                />
                <span>{config.isAdsEnabled ? 'Active' : 'Paused'}</span>
              </label>
            )}
          </div>

          {config ? (
            <>
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3.5">
                <label className="space-y-1">
                  <span className="text-[12px] font-semibold text-foreground">Android Game ID</span>
                  <input
                    value={config.androidGameId || ''}
                    onChange={(e) => setConfig({ ...config, androidGameId: e.target.value })}
                    className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px] font-mono focus:outline-none focus:border-[#036D3D]"
                  />
                </label>
                <label className="space-y-1">
                  <span className="text-[12px] font-semibold text-foreground">iOS Game ID</span>
                  <input
                    value={config.iosGameId || ''}
                    onChange={(e) => setConfig({ ...config, iosGameId: e.target.value })}
                    className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px] font-mono focus:outline-none focus:border-[#036D3D]"
                  />
                </label>
              </div>

              <label className="block space-y-1">
                <span className="text-[12px] font-semibold text-foreground">Android Placement ID</span>
                <input
                  value={config.androidPlacement || ''}
                  onChange={(e) => setConfig({ ...config, androidPlacement: e.target.value })}
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px] font-mono focus:outline-none focus:border-[#036D3D]"
                />
              </label>

              <label className="block space-y-1">
                <span className="text-[12px] font-semibold text-foreground">iOS Placement ID</span>
                <input
                  value={config.iosPlacement || ''}
                  onChange={(e) => setConfig({ ...config, iosPlacement: e.target.value })}
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px] font-mono focus:outline-none focus:border-[#036D3D]"
                />
              </label>

              <button
                type="submit"
                disabled={saving}
                className="w-full py-2.5 rounded-full bg-[#036D3D] dark:bg-[#0A874E] disabled:opacity-60 text-white text-[13.5px] font-semibold hover:bg-[#02532E] transition-colors"
              >
                {saving ? 'Saving...' : 'Save Configuration'}
              </button>
            </>
          ) : (
            <div className="h-44 rounded-xl bg-secondary/50 animate-pulse" />
          )}
        </form>

        {/* Detailed Analytics */}
        <div className="xl:col-span-7 grid grid-cols-1 md:grid-cols-2 gap-4">
          <div className="rounded-2xl border border-border bg-card p-6 space-y-3">
            <h2 className="font-display text-[16px] font-bold">Time Window</h2>
            <div className="space-y-2.5 text-[13.5px]">
              <div className="flex justify-between">
                <span className="text-muted-foreground">Today</span>
                <span className="font-bold">{series.today ?? 0}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-muted-foreground">Last 7 days</span>
                <span className="font-bold">{series.last7Days ?? 0}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-muted-foreground">Last 30 days</span>
                <span className="font-bold">{series.last30Days ?? 0}</span>
              </div>
            </div>
          </div>

          <div className="rounded-2xl border border-border bg-card p-6 space-y-3">
            <h2 className="font-display text-[16px] font-bold">By Reward</h2>
            <div className="space-y-2.5 text-[13.5px]">
              <div className="flex justify-between">
                <span className="text-muted-foreground">Exam access</span>
                <span className="font-bold">{byReward.examAccess ?? 0}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-muted-foreground">Streak repair</span>
                <span className="font-bold">{byReward.streakRepair ?? 0}</span>
              </div>
              <div className="flex justify-between">
                <span className="text-muted-foreground">Offline pack</span>
                <span className="font-bold">{byReward.offlinePack ?? 0}</span>
              </div>
            </div>
          </div>

          <div className="md:col-span-2 rounded-2xl border border-border bg-card p-6 space-y-3">
            <h2 className="font-display text-[16px] font-bold">Platform Split</h2>
            <div className="space-y-3">
              <div className="space-y-1">
                <div className="flex justify-between text-[13px]">
                  <span className="font-semibold">Android</span>
                  <span className="text-muted-foreground">{byPlatform.android ?? 0}</span>
                </div>
                <div className="h-2.5 rounded-full bg-secondary overflow-hidden">
                  <div
                    className="h-full bg-[#036D3D] dark:bg-[#34D399] rounded-full"
                    style={{ width: `${((byPlatform.android || 0) / totalPlatform) * 100}%` }}
                  />
                </div>
              </div>
              <div className="space-y-1">
                <div className="flex justify-between text-[13px]">
                  <span className="font-semibold">iOS</span>
                  <span className="text-muted-foreground">{byPlatform.ios ?? 0}</span>
                </div>
                <div className="h-2.5 rounded-full bg-secondary overflow-hidden">
                  <div
                    className="h-full bg-foreground/60 rounded-full"
                    style={{ width: `${((byPlatform.ios || 0) / totalPlatform) * 100}%` }}
                  />
                </div>
              </div>
            </div>
          </div>
        </div>
      </div>

      {/* Recent Sessions */}
      <div className="rounded-2xl border border-border bg-card overflow-x-auto">
        <div className="px-5 py-4 border-b border-border">
          <h2 className="font-display text-[16px] font-bold">Recent Sessions</h2>
        </div>
        <table className="w-full text-left text-[13px]">
          <thead className="border-b border-border text-muted-foreground">
            <tr>
              <th className="px-5 py-3 font-semibold">User</th>
              <th className="px-5 py-3 font-semibold">Reward</th>
              <th className="px-5 py-3 font-semibold">Platform</th>
              <th className="px-5 py-3 font-semibold">Status</th>
              <th className="px-5 py-3 font-semibold text-right">Time</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-border">
            {sessions.length === 0 ? (
              <tr>
                <td colSpan={5} className="px-5 py-8 text-center text-muted-foreground">
                  No ad sessions yet
                </td>
              </tr>
            ) : (
              sessions.map((s, idx) => (
                <tr key={s._id || s.id || idx}>
                  <td className="px-5 py-3 font-semibold">
                    {s.userId?.displayName || s.userId?.phone || '—'}
                  </td>
                  <td className="px-5 py-3 text-muted-foreground capitalize">
                    {String(s.rewardType || '—').replace('_', ' ')}
                  </td>
                  <td className="px-5 py-3 text-muted-foreground uppercase text-[11.5px]">
                    {s.platform || '—'}
                  </td>
                  <td className="px-5 py-3 text-[11.5px] font-semibold uppercase">
                    {s.status || '—'}
                  </td>
                  <td className="px-5 py-3 text-right text-muted-foreground whitespace-nowrap">
                    {s.createdAt ? new Date(s.createdAt).toLocaleString() : '—'}
                  </td>
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
}
