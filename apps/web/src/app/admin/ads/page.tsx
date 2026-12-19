'use client';

import React, { useEffect, useState } from 'react';
import { webApi } from '../../../lib/web-api';

export default function AdminAdsPage() {
  const [config, setConfig] = useState<any>(null);
  const [analytics, setAnalytics] = useState<any>(null);
  const [saving, setSaving] = useState(false);
  const [saved, setSaved] = useState(false);

  useEffect(() => {
    Promise.all([
      webApi.getAdsConfig().catch(() => null),
      webApi.getAdsAnalytics().catch(() => null),
    ]).then(([cfg, stats]) => {
      setConfig(cfg);
      setAnalytics(stats);
    });
  }, []);

  const handleSave = async () => {
    if (!config) return;
    setSaving(true);
    setSaved(false);
    try {
      const updated = await webApi.updateAdsConfig({
        enabled: config.enabled,
        androidPlacement: config.androidPlacement,
        iosPlacement: config.iosPlacement,
      });
      setConfig(updated);
      setSaved(true);
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="space-y-6">
      <h1 className="font-display text-[26px] font-extrabold tracking-[-0.025em]">Ads</h1>

      <div className="grid grid-cols-2 lg:grid-cols-4 gap-4">
        <div className="rounded-2xl border border-border bg-card p-5">
          <div className="text-[12px] font-semibold text-muted-foreground">Sessions</div>
          <div className="mt-1 font-display text-[24px] font-extrabold">
            {analytics?.totalSessions ?? '—'}
          </div>
        </div>
        <div className="rounded-2xl border border-border bg-card p-5">
          <div className="text-[12px] font-semibold text-muted-foreground">Completed</div>
          <div className="mt-1 font-display text-[24px] font-extrabold">
            {analytics?.completedSessions ?? '—'}
          </div>
        </div>
        <div className="rounded-2xl border border-border bg-card p-5">
          <div className="text-[12px] font-semibold text-muted-foreground">Android</div>
          <div className="mt-1 font-mono text-[13px] font-semibold truncate">
            {config?.androidPlacement || '—'}
          </div>
        </div>
        <div className="rounded-2xl border border-border bg-card p-5">
          <div className="text-[12px] font-semibold text-muted-foreground">iOS</div>
          <div className="mt-1 font-mono text-[13px] font-semibold truncate">
            {config?.iosPlacement || '—'}
          </div>
        </div>
      </div>

      {config && (
        <div className="rounded-2xl border border-border bg-card p-6 space-y-4 max-w-xl">
          <label className="inline-flex items-center gap-2 text-[14px] font-semibold cursor-pointer">
            <input
              type="checkbox"
              checked={Boolean(config.enabled)}
              onChange={(e) => setConfig({ ...config, enabled: e.target.checked })}
              className="accent-[#036D3D]"
            />
            <span>Ads enabled</span>
          </label>

          <label className="block space-y-1">
            <span className="text-[12px] font-semibold">Android Placement</span>
            <input
              value={config.androidPlacement || ''}
              onChange={(e) => setConfig({ ...config, androidPlacement: e.target.value })}
              className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px] font-mono"
            />
          </label>

          <label className="block space-y-1">
            <span className="text-[12px] font-semibold">iOS Placement</span>
            <input
              value={config.iosPlacement || ''}
              onChange={(e) => setConfig({ ...config, iosPlacement: e.target.value })}
              className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px] font-mono"
            />
          </label>

          <div className="flex items-center gap-3">
            <button
              type="button"
              disabled={saving}
              onClick={handleSave}
              className="px-5 py-2 rounded-full bg-[#036D3D] dark:bg-[#0A874E] text-white text-[13px] font-semibold"
            >
              {saving ? 'Saving...' : 'Save'}
            </button>
            {saved && (
              <span className="text-[12.5px] font-semibold text-[#036D3D] dark:text-[#34D399]">
                Saved
              </span>
            )}
          </div>
        </div>
      )}
    </div>
  );
}
