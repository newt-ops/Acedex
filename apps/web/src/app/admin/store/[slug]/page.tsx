'use client';

import React, { useCallback, useEffect, useState } from 'react';
import Link from 'next/link';
import { useParams, useRouter } from 'next/navigation';
import {
  StoreAnalyticsData,
  StoreAppItem,
  StoreArtifactItem,
  StoreReleaseItem,
  StoreReviewItem,
  webApi,
} from '../../../../lib/web-api';
import {
  computeFileSha256,
  fileToDataUrl,
  formatDownloads,
  formatFileSize,
} from '../../../../lib/format-store';
import { StoreStars } from '../../../../components/store/StoreStars';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  Add01Icon,
  ArrowLeft01Icon,
  Cancel01Icon,
  Delete02Icon,
  Upload01Icon,
  CheckmarkCircle02Icon,
  PauseIcon,
} from '@hugeicons/core-free-icons';

type TabKey = 'listing' | 'releases' | 'reviews' | 'stats';

export default function AdminStoreAppWorkspace() {
  const params = useParams();
  const router = useRouter();
  const slug = String(params?.slug || '');

  const [tab, setTab] = useState<TabKey>('listing');
  const [app, setApp] = useState<StoreAppItem | null>(null);
  const [releases, setReleases] = useState<StoreReleaseItem[]>([]);
  const [reviews, setReviews] = useState<StoreReviewItem[]>([]);
  const [analytics, setAnalytics] = useState<StoreAnalyticsData | null>(null);
  const [r2Configured, setR2Configured] = useState(false);
  const [loading, setLoading] = useState(true);
  const [notice, setNotice] = useState<string | null>(null);
  const [error, setError] = useState<string | null>(null);

  // Listing editable state
  const [form, setForm] = useState<Partial<StoreAppItem>>({});
  const [savingListing, setSavingListing] = useState(false);
  const [uploadingAsset, setUploadingAsset] = useState<string | null>(null);

  // New Release modal
  const [showReleaseModal, setShowReleaseModal] = useState(false);
  const [relVersionName, setRelVersionName] = useState('');
  const [relVersionCode, setRelVersionCode] = useState('');
  const [relChannel, setRelChannel] = useState<'production' | 'beta' | 'internal'>('production');
  const [relNotes, setRelNotes] = useState('');
  const [relForceUpdate, setRelForceUpdate] = useState(false);
  const [relMinSupported, setRelMinSupported] = useState('');
  const [artifacts, setArtifacts] = useState<StoreArtifactItem[]>([]);
  const [draftAbi, setDraftAbi] = useState<StoreArtifactItem['abi']>('arm64-v8a');
  const [draftUrl, setDraftUrl] = useState('');
  const [draftSizeMb, setDraftSizeMb] = useState('');
  const [draftSha, setDraftSha] = useState('');
  const [apkUploadPct, setApkUploadPct] = useState<number | null>(null);
  const [creatingRelease, setCreatingRelease] = useState(false);

  // Review reply state
  const [replyDrafts, setReplyDrafts] = useState<Record<string, string>>({});

  const flash = (msg: string) => {
    setNotice(msg);
    setError(null);
    setTimeout(() => setNotice(null), 3000);
  };

  const loadAll = useCallback(async () => {
    if (!slug) return;
    setLoading(true);
    setError(null);
    try {
      const [detail, storage, revList, stats] = await Promise.all([
        webApi.getAdminAppDetail(slug),
        webApi.getStorageStatus().catch(() => ({ r2Configured: false })),
        webApi.listAdminReviews(slug).catch(() => []),
        webApi.getAppAnalytics(slug).catch(() => null),
      ]);
      setApp(detail.app);
      setForm(detail.app);
      setReleases(detail.releases || []);
      setR2Configured(Boolean(storage?.r2Configured));
      setReviews(revList || []);
      setAnalytics(stats);
    } catch (err: any) {
      setError(err?.message || 'Failed to load app workspace');
    } finally {
      setLoading(false);
    }
  }, [slug]);

  useEffect(() => {
    loadAll();
  }, [loadAll]);

  // ── Listing handlers ───────────────────────────────────────────────────────
  const handleSaveListing = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!app) return;
    setSavingListing(true);
    setError(null);
    try {
      const updated = await webApi.updateAdminApp(app.id, {
        name: form.name,
        shortDescription: form.shortDescription,
        fullDescription: form.fullDescription,
        packageName: form.packageName,
        category: form.category,
        developerName: form.developerName,
        supportEmail: form.supportEmail || '',
        privacyUrl: form.privacyUrl || '',
        termsUrl: form.termsUrl || '',
        websiteUrl: form.websiteUrl || '',
        iconUrl: form.iconUrl || '',
        iconPublicId: form.iconPublicId,
        bannerUrl: form.bannerUrl || '',
        bannerPublicId: form.bannerPublicId,
        screenshots: form.screenshots || [],
        minAndroidSdk: Number(form.minAndroidSdk || 24),
        status: form.status,
        isFeatured: Boolean(form.isFeatured),
      });
      setApp(updated);
      setForm(updated);
      flash('Listing saved');
    } catch (err: any) {
      setError(err?.message || 'Failed to save listing');
    } finally {
      setSavingListing(false);
    }
  };

  const handleImageUpload = async (
    file: File,
    scope: 'store_icon' | 'store_banner' | 'store_screenshot'
  ) => {
    if (!app) return;
    setUploadingAsset(scope);
    setError(null);
    try {
      const dataUrl = await fileToDataUrl(file);
      const uploaded = await webApi.uploadImage({
        dataUrl,
        scope,
        contextRef: app.slug,
      });
      if (scope === 'store_icon') {
        setForm((prev) => ({
          ...prev,
          iconUrl: uploaded.url,
          iconPublicId: uploaded.publicId,
        }));
      } else if (scope === 'store_banner') {
        setForm((prev) => ({
          ...prev,
          bannerUrl: uploaded.url,
          bannerPublicId: uploaded.publicId,
        }));
      } else {
        setForm((prev) => ({
          ...prev,
          screenshots: [
            ...(prev.screenshots || []),
            {
              url: uploaded.url,
              publicId: uploaded.publicId,
              order: (prev.screenshots || []).length,
            },
          ],
        }));
      }
      flash('Image uploaded — click Save');
    } catch (err: any) {
      setError(err?.message || 'Image upload failed');
    } finally {
      setUploadingAsset(null);
    }
  };

  const handleDeleteApp = async () => {
    if (!app) return;
    if (!window.confirm(`Delete "${app.name}" and all its releases and reviews?`)) return;
    try {
      await webApi.deleteAdminApp(app.id);
      router.replace('/admin/store');
    } catch (err: any) {
      setError(err?.message || 'Failed to delete app');
    }
  };

  // ── Release handlers ───────────────────────────────────────────────────────
  const handleAddExternalArtifact = () => {
    if (!draftUrl.trim()) {
      setError('Enter an APK download URL.');
      return;
    }
    const bytes = Math.round(parseFloat(draftSizeMb || '0') * 1024 * 1024);
    if (!bytes || bytes <= 0) {
      setError('Enter APK size in MB.');
      return;
    }
    setArtifacts((prev) => [
      ...prev.filter((a) => a.abi !== draftAbi),
      {
        abi: draftAbi,
        downloadUrl: draftUrl.trim(),
        storageProvider: 'external_url',
        fileSizeBytes: bytes,
        sha256: draftSha.trim(),
      },
    ]);
    setDraftUrl('');
    setDraftSizeMb('');
    setDraftSha('');
    setError(null);
  };

  const handleR2ApkUpload = async (file: File) => {
    if (!app) return;
    const vc = parseInt(relVersionCode, 10);
    if (!vc || vc <= 0) {
      setError('Enter Version Code before uploading APK.');
      return;
    }
    setApkUploadPct(0);
    setError(null);
    try {
      const sha256 = await computeFileSha256(file);
      const presigned = await webApi.presignApkUpload({
        appSlug: app.slug,
        versionCode: vc,
        abi: draftAbi,
        filename: file.name,
        contentType: 'application/vnd.android.package-archive',
      });

      await new Promise<void>((resolve, reject) => {
        const xhr = new XMLHttpRequest();
        xhr.open('PUT', presigned.uploadUrl, true);
        xhr.setRequestHeader('Content-Type', 'application/vnd.android.package-archive');
        xhr.upload.onprogress = (ev) => {
          if (ev.lengthComputable) {
            setApkUploadPct(Math.round((ev.loaded / ev.total) * 100));
          }
        };
        xhr.onload = () => {
          if (xhr.status >= 200 && xhr.status < 300) resolve();
          else reject(new Error(`R2 upload failed (${xhr.status})`));
        };
        xhr.onerror = () => reject(new Error('Network error uploading APK to R2'));
        xhr.send(file);
      });

      setArtifacts((prev) => [
        ...prev.filter((a) => a.abi !== draftAbi),
        {
          abi: draftAbi,
          downloadUrl: presigned.publicUrl,
          storageProvider: 'r2',
          objectKey: presigned.objectKey,
          fileSizeBytes: file.size,
          sha256,
        },
      ]);
      flash(`Uploaded ${file.name}`);
    } catch (err: any) {
      setError(err?.message || 'APK upload failed');
    } finally {
      setApkUploadPct(null);
    }
  };

  const handleCreateRelease = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!app) return;
    if (artifacts.length === 0) {
      setError('Add at least one APK artifact.');
      return;
    }
    setCreatingRelease(true);
    setError(null);
    try {
      await webApi.createRelease(app.id, {
        versionName: relVersionName.trim(),
        versionCode: parseInt(relVersionCode, 10),
        channel: relChannel,
        releaseNotes: relNotes.trim(),
        forceUpdate: relForceUpdate,
        minSupportedVersionCode: relMinSupported ? parseInt(relMinSupported, 10) : null,
        rolloutPercent: 100,
        artifacts,
      });
      setShowReleaseModal(false);
      setRelVersionName('');
      setRelVersionCode('');
      setRelNotes('');
      setRelForceUpdate(false);
      setRelMinSupported('');
      setArtifacts([]);
      flash('Release draft created');
      await loadAll();
    } catch (err: any) {
      setError(err?.message || 'Failed to create release');
    } finally {
      setCreatingRelease(false);
    }
  };

  const handlePublishRelease = async (releaseId: string) => {
    if (!app) return;
    try {
      await webApi.publishRelease(app.id, releaseId);
      flash('Release published');
      await loadAll();
    } catch (err: any) {
      setError(err?.message || 'Failed to publish release');
    }
  };

  const handleHaltRelease = async (releaseId: string) => {
    if (!app) return;
    try {
      await webApi.haltRelease(app.id, releaseId);
      flash('Release halted');
      await loadAll();
    } catch (err: any) {
      setError(err?.message || 'Failed to halt release');
    }
  };

  const handleDeleteRelease = async (releaseId: string) => {
    if (!app || !window.confirm('Delete this release?')) return;
    try {
      await webApi.deleteRelease(app.id, releaseId);
      flash('Release deleted');
      await loadAll();
    } catch (err: any) {
      setError(err?.message || 'Failed to delete release');
    }
  };

  // ── Review moderation ──────────────────────────────────────────────────────
  const handleToggleReviewVisibility = async (rev: StoreReviewItem) => {
    try {
      await webApi.moderateReview(rev.id, {
        status: rev.status === 'published' ? 'hidden' : 'published',
      });
      flash('Review updated');
      await loadAll();
    } catch (err: any) {
      setError(err?.message || 'Failed to moderate review');
    }
  };

  const handleReplyReview = async (rev: StoreReviewItem) => {
    try {
      await webApi.moderateReview(rev.id, {
        adminReply: (replyDrafts[rev.id] ?? rev.adminReply ?? '').trim(),
      });
      flash('Reply saved');
      await loadAll();
    } catch (err: any) {
      setError(err?.message || 'Failed to save reply');
    }
  };

  if (loading) {
    return (
      <div className="space-y-4">
        <div className="h-10 w-48 rounded-xl bg-card border border-border animate-pulse" />
        <div className="h-64 rounded-2xl bg-card border border-border animate-pulse" />
      </div>
    );
  }

  if (!app) {
    return (
      <div className="rounded-2xl border border-border bg-card p-10 text-center space-y-3">
        <p className="text-[14px] text-muted-foreground">{error || 'App not found'}</p>
        <Link href="/admin/store" className="text-[13px] font-semibold text-[#036D3D] dark:text-[#34D399]">
          ← App Store
        </Link>
      </div>
    );
  }

  const maxDaily = Math.max(1, ...(analytics?.dailyDownloads.map((d) => d.count) || [1]));

  return (
    <div className="space-y-6">
      {/* Header */}
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div className="space-y-1 min-w-0">
          <Link
            href="/admin/store"
            className="inline-flex items-center gap-1 text-[12.5px] font-semibold text-muted-foreground hover:text-foreground"
          >
            <HugeiconsIcon icon={ArrowLeft01Icon} size={14} />
            <span>App Store</span>
          </Link>
          <div className="flex items-center gap-3">
            <h1 className="font-display text-[26px] font-extrabold tracking-[-0.025em] text-foreground truncate">
              {app.name}
            </h1>
            <span className="text-[12px] font-semibold uppercase text-muted-foreground">
              {app.status}
            </span>
          </div>
        </div>

        <Link
          href={`/store/${app.slug}`}
          target="_blank"
          className="px-4 py-2 rounded-full border border-border bg-card hover:bg-secondary text-[13px] font-semibold text-foreground transition-colors"
        >
          View live ↗
        </Link>
      </div>

      {notice && (
        <div className="px-4 py-2.5 rounded-xl border border-[#036D3D]/30 bg-secondary text-[13px] font-semibold text-[#036D3D] dark:text-[#34D399]">
          {notice}
        </div>
      )}
      {error && (
        <div className="px-4 py-2.5 rounded-xl border border-rose-500/30 bg-rose-50 dark:bg-rose-950/30 text-[13px] font-medium text-rose-700 dark:text-rose-300">
          {error}
        </div>
      )}

      {/* Tabs */}
      <div className="flex items-center gap-1 border-b border-border overflow-x-auto">
        {(
          [
            ['listing', 'Listing'],
            ['releases', `Releases (${releases.length})`],
            ['reviews', `Reviews (${reviews.length})`],
            ['stats', 'Statistics'],
          ] as Array<[TabKey, string]>
        ).map(([key, label]) => (
          <button
            key={key}
            type="button"
            onClick={() => setTab(key)}
            className={`px-4 py-2.5 text-[13.5px] font-semibold border-b-2 transition-colors whitespace-nowrap ${
              tab === key
                ? 'border-[#036D3D] dark:border-[#34D399] text-[#036D3D] dark:text-[#34D399]'
                : 'border-transparent text-muted-foreground hover:text-foreground'
            }`}
          >
            {label}
          </button>
        ))}
      </div>

      {/* ── Tab 1: Store Listing ───────────────────────────────────────────── */}
      {tab === 'listing' && (
        <form onSubmit={handleSaveListing} className="space-y-6">
          <div className="grid grid-cols-1 lg:grid-cols-2 gap-4">
            {/* Icon Upload */}
            <div className="rounded-2xl border border-border bg-card p-5 flex items-center gap-4">
              <div className="w-16 h-16 rounded-2xl border border-border bg-secondary overflow-hidden shrink-0">
                {form.iconUrl ? (
                  <img src={form.iconUrl} alt="Icon" className="w-full h-full object-cover" />
                ) : null}
              </div>
              <div className="space-y-1.5 min-w-0">
                <div className="text-[13.5px] font-semibold text-foreground">App icon</div>
                <label className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-full border border-border text-[12.5px] font-semibold cursor-pointer hover:bg-secondary">
                  <HugeiconsIcon icon={Upload01Icon} size={14} />
                  <span>{uploadingAsset === 'store_icon' ? 'Uploading...' : 'Upload'}</span>
                  <input
                    type="file"
                    accept="image/png,image/jpeg,image/webp"
                    className="hidden"
                    onChange={(e) => {
                      const f = e.target.files?.[0];
                      if (f) handleImageUpload(f, 'store_icon');
                    }}
                  />
                </label>
              </div>
            </div>

            {/* Banner Upload */}
            <div className="rounded-2xl border border-border bg-card p-5 flex items-center gap-4">
              <div className="w-28 h-16 rounded-xl border border-border bg-secondary overflow-hidden shrink-0">
                {form.bannerUrl ? (
                  <img src={form.bannerUrl} alt="Banner" className="w-full h-full object-cover" />
                ) : null}
              </div>
              <div className="space-y-1.5 min-w-0">
                <div className="text-[13.5px] font-semibold text-foreground">Feature graphic</div>
                <label className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-full border border-border text-[12.5px] font-semibold cursor-pointer hover:bg-secondary">
                  <HugeiconsIcon icon={Upload01Icon} size={14} />
                  <span>{uploadingAsset === 'store_banner' ? 'Uploading...' : 'Upload'}</span>
                  <input
                    type="file"
                    accept="image/png,image/jpeg,image/webp"
                    className="hidden"
                    onChange={(e) => {
                      const f = e.target.files?.[0];
                      if (f) handleImageUpload(f, 'store_banner');
                    }}
                  />
                </label>
              </div>
            </div>
          </div>

          {/* Screenshots */}
          <div className="rounded-2xl border border-border bg-card p-5 space-y-3">
            <div className="flex items-center justify-between">
              <span className="text-[13.5px] font-semibold text-foreground">Screenshots</span>
              <label className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-full border border-border text-[12.5px] font-semibold cursor-pointer hover:bg-secondary">
                <HugeiconsIcon icon={Add01Icon} size={14} />
                <span>{uploadingAsset === 'store_screenshot' ? 'Uploading...' : 'Add'}</span>
                <input
                  type="file"
                  accept="image/png,image/jpeg,image/webp"
                  className="hidden"
                  onChange={(e) => {
                    const f = e.target.files?.[0];
                    if (f) handleImageUpload(f, 'store_screenshot');
                  }}
                />
              </label>
            </div>
            {(form.screenshots || []).length > 0 && (
              <div className="flex gap-3 overflow-x-auto pb-1">
                {(form.screenshots || []).map((shot, idx) => (
                  <div key={idx} className="relative shrink-0">
                    <img
                      src={shot.url}
                      alt=""
                      className="h-40 w-auto rounded-xl border border-border object-cover"
                    />
                    <button
                      type="button"
                      aria-label="Remove screenshot"
                      onClick={() =>
                        setForm((prev) => ({
                          ...prev,
                          screenshots: (prev.screenshots || []).filter((_, i) => i !== idx),
                        }))
                      }
                      className="absolute top-1.5 right-1.5 w-6 h-6 rounded-full bg-black/70 text-white flex items-center justify-center"
                    >
                      <HugeiconsIcon icon={Cancel01Icon} size={12} />
                    </button>
                  </div>
                ))}
              </div>
            )}
          </div>

          {/* Text Metadata */}
          <div className="rounded-2xl border border-border bg-card p-5 space-y-4">
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <label className="space-y-1">
                <span className="text-[12px] font-semibold text-foreground">App name</span>
                <input
                  value={form.name || ''}
                  onChange={(e) => setForm({ ...form, name: e.target.value })}
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13.5px]"
                />
              </label>
              <label className="space-y-1">
                <span className="text-[12px] font-semibold text-foreground">Package name</span>
                <input
                  value={form.packageName || ''}
                  onChange={(e) => setForm({ ...form, packageName: e.target.value })}
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13.5px] font-mono"
                />
              </label>
              <label className="space-y-1">
                <span className="text-[12px] font-semibold text-foreground">Developer</span>
                <input
                  value={form.developerName || ''}
                  onChange={(e) => setForm({ ...form, developerName: e.target.value })}
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13.5px]"
                />
              </label>
              <label className="space-y-1">
                <span className="text-[12px] font-semibold text-foreground">Category</span>
                <input
                  value={form.category || ''}
                  onChange={(e) => setForm({ ...form, category: e.target.value })}
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13.5px]"
                />
              </label>
              <label className="space-y-1">
                <span className="text-[12px] font-semibold text-foreground">Visibility</span>
                <select
                  value={form.status || 'draft'}
                  onChange={(e) =>
                    setForm({ ...form, status: e.target.value as StoreAppItem['status'] })
                  }
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13.5px]"
                >
                  <option value="draft">Draft</option>
                  <option value="published">Published</option>
                  <option value="unlisted">Unlisted</option>
                </select>
              </label>
              <label className="space-y-1">
                <span className="text-[12px] font-semibold text-foreground">Min Android SDK</span>
                <input
                  type="number"
                  value={form.minAndroidSdk || 24}
                  onChange={(e) =>
                    setForm({ ...form, minAndroidSdk: parseInt(e.target.value, 10) || 24 })
                  }
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13.5px]"
                />
              </label>
            </div>

            <label className="block space-y-1">
              <span className="text-[12px] font-semibold text-foreground">Short description</span>
              <input
                maxLength={160}
                value={form.shortDescription || ''}
                onChange={(e) => setForm({ ...form, shortDescription: e.target.value })}
                className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13.5px]"
              />
            </label>

            <label className="block space-y-1">
              <span className="text-[12px] font-semibold text-foreground">Full description</span>
              <textarea
                rows={5}
                value={form.fullDescription || ''}
                onChange={(e) => setForm({ ...form, fullDescription: e.target.value })}
                className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13.5px]"
              />
            </label>

            <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
              <label className="space-y-1">
                <span className="text-[12px] font-semibold text-foreground">Support email</span>
                <input
                  value={form.supportEmail || ''}
                  onChange={(e) => setForm({ ...form, supportEmail: e.target.value })}
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px]"
                />
              </label>
              <label className="space-y-1">
                <span className="text-[12px] font-semibold text-foreground">Privacy URL</span>
                <input
                  value={form.privacyUrl || ''}
                  onChange={(e) => setForm({ ...form, privacyUrl: e.target.value })}
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px]"
                />
              </label>
              <label className="space-y-1">
                <span className="text-[12px] font-semibold text-foreground">Terms URL</span>
                <input
                  value={form.termsUrl || ''}
                  onChange={(e) => setForm({ ...form, termsUrl: e.target.value })}
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px]"
                />
              </label>
            </div>

            <label className="inline-flex items-center gap-2 text-[13.5px] font-medium text-foreground cursor-pointer">
              <input
                type="checkbox"
                checked={Boolean(form.isFeatured)}
                onChange={(e) => setForm({ ...form, isFeatured: e.target.checked })}
                className="rounded border-border accent-[#036D3D]"
              />
              <span>Featured in Store</span>
            </label>
          </div>

          <div className="flex items-center justify-between gap-4">
            <button
              type="button"
              onClick={handleDeleteApp}
              className="inline-flex items-center gap-1.5 px-4 py-2 rounded-full border border-border text-[13px] font-semibold text-rose-600 dark:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/30"
            >
              <HugeiconsIcon icon={Delete02Icon} size={15} />
              <span>Delete App</span>
            </button>
            <button
              type="submit"
              disabled={savingListing}
              className="px-6 py-2.5 rounded-full bg-[#036D3D] dark:bg-[#0A874E] disabled:opacity-60 text-white text-[13.5px] font-semibold"
            >
              {savingListing ? 'Saving...' : 'Save Listing'}
            </button>
          </div>
        </form>
      )}

      {/* ── Tab 2: Releases ────────────────────────────────────────────────── */}
      {tab === 'releases' && (
        <div className="space-y-4">
          <div className="flex items-center justify-between gap-4">
            <span className="text-[13px] text-muted-foreground">
              {r2Configured ? 'Cloudflare R2 connected' : 'External URL mode'}
            </span>
            <button
              type="button"
              onClick={() => setShowReleaseModal(true)}
              className="inline-flex items-center gap-1.5 px-4 py-2 rounded-full bg-[#036D3D] dark:bg-[#0A874E] text-white text-[13px] font-semibold"
            >
              <HugeiconsIcon icon={Add01Icon} size={15} />
              <span>New Release</span>
            </button>
          </div>

          {releases.length === 0 ? (
            <div className="rounded-2xl border border-border bg-card p-10 text-center text-[14px] text-muted-foreground">
              No releases yet
            </div>
          ) : (
            <div className="space-y-3">
              {releases.map((rel) => (
                <div
                  key={rel.id}
                  className="rounded-2xl border border-border bg-card p-5 space-y-3"
                >
                  <div className="flex flex-wrap items-start justify-between gap-3">
                    <div>
                      <div className="flex items-center gap-2.5">
                        <span className="font-display text-[17px] font-bold text-foreground">
                          v{rel.versionName}
                        </span>
                        <span className="font-mono text-[12px] text-muted-foreground">
                          ({rel.versionCode})
                        </span>
                        <span className="text-[11.5px] font-semibold uppercase text-muted-foreground">
                          {rel.status}
                        </span>
                        {rel.forceUpdate && (
                          <span className="text-[11.5px] font-semibold text-amber-600 dark:text-amber-400">
                            Required
                          </span>
                        )}
                      </div>
                      <div className="mt-0.5 text-[12.5px] text-muted-foreground">
                        {formatDownloads(rel.downloadCount)} downloads · {rel.channel}
                      </div>
                    </div>

                    <div className="flex items-center gap-2">
                      {rel.status !== 'published' ? (
                        <button
                          type="button"
                          onClick={() => handlePublishRelease(rel.id)}
                          className="inline-flex items-center gap-1 px-3.5 py-1.5 rounded-full bg-[#036D3D] dark:bg-[#0A874E] text-white text-[12.5px] font-semibold"
                        >
                          <HugeiconsIcon icon={CheckmarkCircle02Icon} size={14} />
                          <span>Publish</span>
                        </button>
                      ) : (
                        <button
                          type="button"
                          onClick={() => handleHaltRelease(rel.id)}
                          className="inline-flex items-center gap-1 px-3.5 py-1.5 rounded-full border border-border text-[12.5px] font-semibold hover:bg-secondary"
                        >
                          <HugeiconsIcon icon={PauseIcon} size={14} />
                          <span>Halt</span>
                        </button>
                      )}
                      <button
                        type="button"
                        aria-label="Delete release"
                        onClick={() => handleDeleteRelease(rel.id)}
                        className="p-2 rounded-full border border-border text-muted-foreground hover:text-rose-600 hover:bg-secondary"
                      >
                        <HugeiconsIcon icon={Delete02Icon} size={14} />
                      </button>
                    </div>
                  </div>

                  {rel.releaseNotes && (
                    <p className="text-[13.5px] text-muted-foreground whitespace-pre-line">
                      {rel.releaseNotes}
                    </p>
                  )}

                  <div className="flex flex-wrap gap-2 pt-1">
                    {rel.artifacts.map((art) => (
                      <div
                        key={art.abi}
                        className="px-3 py-1 rounded-full border border-border bg-background text-[12px] font-mono text-foreground"
                      >
                        {art.abi} · {formatFileSize(art.fileSizeBytes)}
                      </div>
                    ))}
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      )}

      {/* ── Tab 3: Reviews ─────────────────────────────────────────────────── */}
      {tab === 'reviews' && (
        <div className="space-y-3">
          {reviews.length === 0 ? (
            <div className="rounded-2xl border border-border bg-card p-10 text-center text-[14px] text-muted-foreground">
              No reviews yet
            </div>
          ) : (
            reviews.map((rev) => (
              <div key={rev.id} className="rounded-2xl border border-border bg-card p-5 space-y-3">
                <div className="flex flex-wrap items-center justify-between gap-2">
                  <div className="flex items-center gap-2.5">
                    <span className="font-semibold text-[14px] text-foreground">
                      {rev.authorName}
                    </span>
                    <StoreStars value={rev.rating} size={13} />
                    <span className="text-[11.5px] uppercase font-semibold text-muted-foreground">
                      {rev.status}
                    </span>
                  </div>
                  <button
                    type="button"
                    onClick={() => handleToggleReviewVisibility(rev)}
                    className="px-3 py-1 rounded-full border border-border text-[12px] font-semibold hover:bg-secondary"
                  >
                    {rev.status === 'published' ? 'Hide' : 'Restore'}
                  </button>
                </div>
                {rev.title && <div className="text-[13.5px] font-semibold">{rev.title}</div>}
                <p className="text-[13.5px] text-muted-foreground">{rev.comment}</p>
                <div className="flex items-center gap-2 pt-1">
                  <input
                    placeholder="Reply..."
                    value={replyDrafts[rev.id] ?? rev.adminReply ?? ''}
                    onChange={(e) =>
                      setReplyDrafts((prev) => ({ ...prev, [rev.id]: e.target.value }))
                    }
                    className="flex-1 rounded-xl border border-border bg-background px-3 py-1.5 text-[13px]"
                  />
                  <button
                    type="button"
                    onClick={() => handleReplyReview(rev)}
                    className="px-4 py-1.5 rounded-full bg-[#036D3D] dark:bg-[#0A874E] text-white text-[12.5px] font-semibold"
                  >
                    Reply
                  </button>
                </div>
              </div>
            ))
          )}
        </div>
      )}

      {/* ── Tab 4: Statistics ──────────────────────────────────────────────── */}
      {tab === 'stats' && (
        <div className="space-y-6">
          <div className="grid grid-cols-3 gap-4">
            <div className="rounded-2xl border border-border bg-card p-5">
              <div className="text-[12px] font-semibold text-muted-foreground">Total</div>
              <div className="mt-1 font-display text-[26px] font-extrabold">
                {formatDownloads(analytics?.totalDownloads)}
              </div>
            </div>
            <div className="rounded-2xl border border-border bg-card p-5">
              <div className="text-[12px] font-semibold text-muted-foreground">30 days</div>
              <div className="mt-1 font-display text-[26px] font-extrabold">
                {formatDownloads(analytics?.last30DaysDownloads)}
              </div>
            </div>
            <div className="rounded-2xl border border-border bg-card p-5">
              <div className="text-[12px] font-semibold text-muted-foreground">7 days</div>
              <div className="mt-1 font-display text-[26px] font-extrabold">
                {formatDownloads(analytics?.last7DaysDownloads)}
              </div>
            </div>
          </div>

          <div className="rounded-2xl border border-border bg-card p-5 space-y-4">
            <h3 className="font-display text-[15px] font-bold">Daily downloads</h3>
            {analytics && analytics.dailyDownloads.length > 0 ? (
              <div className="flex items-end gap-1.5 h-36">
                {analytics.dailyDownloads.map((d) => (
                  <div
                    key={d.date}
                    title={`${d.date}: ${d.count}`}
                    className="flex-1 bg-[#036D3D] dark:bg-[#34D399] rounded-t-md min-h-[4px]"
                    style={{ height: `${Math.max(4, (d.count / maxDaily) * 100)}%` }}
                  />
                ))}
              </div>
            ) : (
              <p className="text-[13px] text-muted-foreground">No downloads yet</p>
            )}
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
            <div className="rounded-2xl border border-border bg-card p-5 space-y-2.5">
              <h3 className="font-display text-[15px] font-bold">Architecture</h3>
              {(analytics?.abiBreakdown || []).length === 0 ? (
                <p className="text-[13px] text-muted-foreground">—</p>
              ) : (
                analytics?.abiBreakdown.map((item) => (
                  <div key={item.abi} className="flex justify-between text-[13px]">
                    <span className="font-mono text-muted-foreground">{item.abi}</span>
                    <span className="font-semibold">{item.count}</span>
                  </div>
                ))
              )}
            </div>
            <div className="rounded-2xl border border-border bg-card p-5 space-y-2.5">
              <h3 className="font-display text-[15px] font-bold">Versions</h3>
              {(analytics?.versionBreakdown || []).length === 0 ? (
                <p className="text-[13px] text-muted-foreground">—</p>
              ) : (
                analytics?.versionBreakdown.map((item) => (
                  <div key={item.versionCode} className="flex justify-between text-[13px]">
                    <span className="font-mono text-muted-foreground">
                      v{item.versionName} ({item.versionCode})
                    </span>
                    <span className="font-semibold">{item.count}</span>
                  </div>
                ))
              )}
            </div>
          </div>
        </div>
      )}

      {/* New Release Modal */}
      {showReleaseModal && (
        <div
          className="fixed inset-0 z-50 bg-black/60 flex items-center justify-center p-4"
          onClick={() => setShowReleaseModal(false)}
        >
          <div
            className="w-full max-w-xl rounded-2xl border border-border bg-card p-6 space-y-4 max-h-[92vh] overflow-y-auto"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between">
              <h2 className="font-display text-[19px] font-bold">New Release</h2>
              <button
                type="button"
                aria-label="Close modal"
                onClick={() => setShowReleaseModal(false)}
                className="w-8 h-8 rounded-full hover:bg-secondary flex items-center justify-center"
              >
                <HugeiconsIcon icon={Cancel01Icon} size={18} />
              </button>
            </div>

            <form onSubmit={handleCreateRelease} className="space-y-4">
              <div className="grid grid-cols-3 gap-3">
                <label className="space-y-1">
                  <span className="text-[12px] font-semibold">Version name</span>
                  <input
                    required
                    placeholder="2.5.0"
                    value={relVersionName}
                    onChange={(e) => setRelVersionName(e.target.value)}
                    className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px] font-mono"
                  />
                </label>
                <label className="space-y-1">
                  <span className="text-[12px] font-semibold">Code</span>
                  <input
                    required
                    type="number"
                    min={1}
                    placeholder="23"
                    value={relVersionCode}
                    onChange={(e) => setRelVersionCode(e.target.value)}
                    className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px] font-mono"
                  />
                </label>
                <label className="space-y-1">
                  <span className="text-[12px] font-semibold">Channel</span>
                  <select
                    value={relChannel}
                    onChange={(e) => setRelChannel(e.target.value as any)}
                    className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px]"
                  >
                    <option value="production">Production</option>
                    <option value="beta">Beta</option>
                    <option value="internal">Internal</option>
                  </select>
                </label>
              </div>

              <label className="block space-y-1">
                <span className="text-[12px] font-semibold">What&apos;s new</span>
                <textarea
                  rows={3}
                  value={relNotes}
                  onChange={(e) => setRelNotes(e.target.value)}
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px]"
                />
              </label>

              <div className="flex flex-wrap items-center gap-4">
                <label className="inline-flex items-center gap-2 text-[13px] font-medium cursor-pointer">
                  <input
                    type="checkbox"
                    checked={relForceUpdate}
                    onChange={(e) => setRelForceUpdate(e.target.checked)}
                    className="accent-[#036D3D]"
                  />
                  <span>Force update</span>
                </label>
                <label className="inline-flex items-center gap-2 text-[12.5px] text-muted-foreground">
                  <span>Min supported code</span>
                  <input
                    type="number"
                    min={1}
                    value={relMinSupported}
                    onChange={(e) => setRelMinSupported(e.target.value)}
                    className="w-20 rounded-lg border border-border bg-background px-2 py-1 text-[12.5px] font-mono text-foreground"
                  />
                </label>
              </div>

              {/* APK Artifacts Builder */}
              <div className="rounded-xl border border-border bg-background p-4 space-y-3">
                <div className="flex items-center justify-between gap-2">
                  <span className="text-[13px] font-semibold">APK Artifacts</span>
                  <select
                    aria-label="ABI"
                    value={draftAbi}
                    onChange={(e) => setDraftAbi(e.target.value as any)}
                    className="rounded-lg border border-border bg-card px-2.5 py-1 text-[12px] font-mono"
                  >
                    <option value="arm64-v8a">arm64-v8a</option>
                    <option value="armeabi-v7a">armeabi-v7a</option>
                    <option value="universal">universal</option>
                    <option value="x86_64">x86_64</option>
                  </select>
                </div>

                {r2Configured && (
                  <label className="inline-flex items-center gap-2 px-3.5 py-2 rounded-xl border border-border bg-card text-[12.5px] font-semibold cursor-pointer hover:bg-secondary">
                    <HugeiconsIcon icon={Upload01Icon} size={14} />
                    <span>
                      {apkUploadPct !== null ? `Uploading ${apkUploadPct}%` : 'Upload APK to R2'}
                    </span>
                    <input
                      type="file"
                      accept=".apk,application/vnd.android.package-archive"
                      className="hidden"
                      onChange={(e) => {
                        const f = e.target.files?.[0];
                        if (f) handleR2ApkUpload(f);
                      }}
                    />
                  </label>
                )}

                <div className="grid grid-cols-1 sm:grid-cols-12 gap-2">
                  <input
                    placeholder="Direct APK URL (GitHub Release / CDN)"
                    value={draftUrl}
                    onChange={(e) => setDraftUrl(e.target.value)}
                    className="sm:col-span-6 rounded-xl border border-border bg-card px-3 py-2 text-[12.5px]"
                  />
                  <input
                    placeholder="MB"
                    type="number"
                    step="0.1"
                    value={draftSizeMb}
                    onChange={(e) => setDraftSizeMb(e.target.value)}
                    className="sm:col-span-2 rounded-xl border border-border bg-card px-3 py-2 text-[12.5px]"
                  />
                  <input
                    placeholder="SHA-256"
                    value={draftSha}
                    onChange={(e) => setDraftSha(e.target.value)}
                    className="sm:col-span-2 rounded-xl border border-border bg-card px-3 py-2 text-[12px] font-mono"
                  />
                  <button
                    type="button"
                    onClick={handleAddExternalArtifact}
                    className="sm:col-span-2 rounded-xl border border-border bg-secondary text-[12.5px] font-semibold hover:bg-border/50"
                  >
                    Add
                  </button>
                </div>

                {artifacts.length > 0 && (
                  <div className="space-y-1.5 pt-1">
                    {artifacts.map((art) => (
                      <div
                        key={art.abi}
                        className="flex items-center justify-between gap-2 px-3 py-1.5 rounded-lg border border-border bg-card text-[12px]"
                      >
                        <span className="font-mono truncate">
                          {art.abi} · {formatFileSize(art.fileSizeBytes)} · {art.storageProvider}
                        </span>
                        <button
                          type="button"
                          onClick={() =>
                            setArtifacts((prev) => prev.filter((a) => a.abi !== art.abi))
                          }
                          className="text-muted-foreground hover:text-rose-600"
                        >
                          <HugeiconsIcon icon={Cancel01Icon} size={13} />
                        </button>
                      </div>
                    ))}
                  </div>
                )}
              </div>

              <div className="flex justify-end gap-2">
                <button
                  type="button"
                  onClick={() => setShowReleaseModal(false)}
                  className="px-4 py-2 rounded-full border border-border text-[13px] font-semibold"
                >
                  Cancel
                </button>
                <button
                  type="submit"
                  disabled={creatingRelease}
                  className="px-5 py-2 rounded-full bg-[#036D3D] dark:bg-[#0A874E] disabled:opacity-60 text-white text-[13px] font-semibold"
                >
                  {creatingRelease ? 'Creating...' : 'Save Draft'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
