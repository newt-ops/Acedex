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
  Cancel01Icon,
  StarIcon,
  Download01Icon,
} from '@hugeicons/core-free-icons';

export default function AdminStoreListPage() {
  const [apps, setApps] = useState<StoreAppItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [showCreate, setShowCreate] = useState(false);

  const [slug, setSlug] = useState('');
  const [name, setName] = useState('');
  const [packageName, setPackageName] = useState('com.aymen.');
  const [category, setCategory] = useState('Education');
  const [shortDescription, setShortDescription] = useState('');
  const [fullDescription, setFullDescription] = useState('');
  const [creating, setCreating] = useState(false);
  const [createError, setCreateError] = useState<string | null>(null);

  const loadApps = async () => {
    setLoading(true);
    try {
      const data = await webApi.listAdminApps();
      setApps(data || []);
    } finally {
      setLoading(false);
    }
  };

  useEffect(() => {
    loadApps();
  }, []);

  const handleCreate = async (e: React.FormEvent) => {
    e.preventDefault();
    setCreating(true);
    setCreateError(null);
    try {
      const created = await webApi.createAdminApp({
        slug: slug.trim().toLowerCase(),
        name: name.trim(),
        packageName: packageName.trim(),
        category: category.trim() || 'Education',
        shortDescription: shortDescription.trim(),
        fullDescription: fullDescription.trim(),
        status: 'draft',
      });
      setShowCreate(false);
      setSlug('');
      setName('');
      setPackageName('com.aymen.');
      setShortDescription('');
      setFullDescription('');
      setApps((prev) => [created, ...prev]);
    } catch (err: any) {
      setCreateError(err?.message || 'Failed to create app');
    } finally {
      setCreating(false);
    }
  };

  return (
    <div className="space-y-6">
      <div className="flex items-center justify-between gap-4">
        <h1 className="font-display text-[26px] font-extrabold tracking-[-0.025em] text-foreground">
          App Store
        </h1>
        <button
          type="button"
          onClick={() => setShowCreate(true)}
          className="inline-flex items-center gap-1.5 px-4 py-2 rounded-full bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] text-white text-[13px] font-semibold transition-colors"
        >
          <HugeiconsIcon icon={Add01Icon} size={16} strokeWidth={2.2} />
          <span>New App</span>
        </button>
      </div>

      {loading ? (
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
          <div className="h-36 rounded-2xl border border-border bg-card animate-pulse" />
          <div className="h-36 rounded-2xl border border-border bg-card animate-pulse" />
        </div>
      ) : apps.length === 0 ? (
        <div className="rounded-2xl border border-border bg-card p-12 text-center space-y-3">
          <p className="text-[15px] font-semibold text-foreground">No apps yet</p>
          <button
            type="button"
            onClick={() => setShowCreate(true)}
            className="px-5 py-2 rounded-full bg-[#036D3D] dark:bg-[#0A874E] text-white text-[13px] font-semibold"
          >
            Create app
          </button>
        </div>
      ) : (
        <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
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
                    <span className="text-[11.5px] font-semibold uppercase tracking-wide text-muted-foreground">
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

      {/* Create App Modal */}
      {showCreate && (
        <div
          className="fixed inset-0 z-50 bg-black/60 flex items-center justify-center p-4"
          onClick={() => setShowCreate(false)}
        >
          <div
            className="w-full max-w-lg rounded-2xl border border-border bg-card p-6 space-y-4 max-h-[90vh] overflow-y-auto"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between">
              <h2 className="font-display text-[19px] font-bold text-foreground">New App</h2>
              <button
                type="button"
                aria-label="Close modal"
                onClick={() => setShowCreate(false)}
                className="w-8 h-8 rounded-full hover:bg-secondary flex items-center justify-center text-muted-foreground"
              >
                <HugeiconsIcon icon={Cancel01Icon} size={18} />
              </button>
            </div>

            <form onSubmit={handleCreate} className="space-y-3.5">
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <label className="space-y-1">
                  <span className="text-[12px] font-semibold text-foreground">Name</span>
                  <input
                    required
                    value={name}
                    onChange={(e) => setName(e.target.value)}
                    placeholder="Acedex Study"
                    className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
                  />
                </label>
                <label className="space-y-1">
                  <span className="text-[12px] font-semibold text-foreground">Slug</span>
                  <input
                    required
                    value={slug}
                    onChange={(e) =>
                      setSlug(e.target.value.toLowerCase().replace(/[^a-z0-9-]/g, ''))
                    }
                    placeholder="acedex"
                    className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13.5px] font-mono focus:outline-none focus:border-[#036D3D]"
                  />
                </label>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <label className="space-y-1">
                  <span className="text-[12px] font-semibold text-foreground">Package</span>
                  <input
                    required
                    value={packageName}
                    onChange={(e) => setPackageName(e.target.value)}
                    placeholder="com.aymen.acedex"
                    className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13.5px] font-mono focus:outline-none focus:border-[#036D3D]"
                  />
                </label>
                <label className="space-y-1">
                  <span className="text-[12px] font-semibold text-foreground">Category</span>
                  <input
                    required
                    value={category}
                    onChange={(e) => setCategory(e.target.value)}
                    placeholder="Education"
                    className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
                  />
                </label>
              </div>

              <label className="block space-y-1">
                <span className="text-[12px] font-semibold text-foreground">Short description</span>
                <input
                  required
                  maxLength={160}
                  value={shortDescription}
                  onChange={(e) => setShortDescription(e.target.value)}
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
                />
              </label>

              <label className="block space-y-1">
                <span className="text-[12px] font-semibold text-foreground">Full description</span>
                <textarea
                  required
                  rows={4}
                  value={fullDescription}
                  onChange={(e) => setFullDescription(e.target.value)}
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
                />
              </label>

              {createError && (
                <p className="text-[12.5px] text-rose-600 dark:text-rose-400">{createError}</p>
              )}

              <div className="flex justify-end gap-2 pt-2">
                <button
                  type="button"
                  onClick={() => setShowCreate(false)}
                  className="px-4 py-2 rounded-full border border-border text-[13px] font-semibold"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={creating}
                  className="px-5 py-2 rounded-full bg-[#036D3D] dark:bg-[#0A874E] disabled:opacity-60 text-white text-[13px] font-semibold"
                >
                  {creating ? 'Creating...' : 'Create'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
