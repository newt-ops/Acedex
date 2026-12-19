'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { useParams, useRouter } from 'next/navigation';
import { StoreAppItem, StoreArtifactItem, webApi } from '../../../../../../lib/web-api';
import { computeFileSha256, formatFileSize } from '../../../../../../lib/format-store';
import { useAdminToast } from '../../../../../../components/admin/console/AdminToast';
import { HugeiconsIcon } from '@hugeicons/react';
import { ArrowLeft01Icon, Cancel01Icon, Upload01Icon } from '@hugeicons/core-free-icons';

export default function NewReleasePage() {
  const params = useParams();
  const router = useRouter();
  const slug = String(params?.slug || '');
  const { showToast } = useAdminToast();

  const [app, setApp] = useState<StoreAppItem | null>(null);
  const [uploadAvailable, setUploadAvailable] = useState(false);

  const [versionName, setVersionName] = useState('');
  const [versionCode, setVersionCode] = useState('');
  const [channel, setChannel] = useState<'production' | 'beta' | 'internal'>('production');
  const [releaseNotes, setReleaseNotes] = useState('');
  const [forceUpdate, setForceUpdate] = useState(false);
  const [minSupported, setMinSupported] = useState('');
  const [publishImmediately, setPublishImmediately] = useState(false);

  const [artifacts, setArtifacts] = useState<StoreArtifactItem[]>([]);
  const [draftAbi, setDraftAbi] = useState<StoreArtifactItem['abi']>('arm64-v8a');
  const [draftUrl, setDraftUrl] = useState('');
  const [draftSizeMb, setDraftSizeMb] = useState('');
  const [draftSha, setDraftSha] = useState('');
  const [uploadPct, setUploadPct] = useState<number | null>(null);
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    if (!slug) return;
    Promise.all([
      webApi.getAdminAppDetail(slug),
      webApi.getStorageStatus().catch(() => ({ r2Configured: false })),
    ])
      .then(([detail, storage]) => {
        setApp(detail.app);
        setUploadAvailable(Boolean(storage?.r2Configured));
      })
      .catch(() => showToast('App not found', 'error'));
  }, [slug, showToast]);

  const handleApkFileUpload = async (file: File) => {
    if (!app) return;
    const vc = parseInt(versionCode, 10);
    if (!vc || vc <= 0) {
      showToast('Enter version code first', 'error');
      return;
    }

    setUploadPct(0);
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
            setUploadPct(Math.round((ev.loaded / ev.total) * 100));
          }
        };
        xhr.onload = () => {
          if (xhr.status >= 200 && xhr.status < 300) resolve();
          else reject(new Error(`Upload failed (${xhr.status})`));
        };
        xhr.onerror = () => reject(new Error('Network error during upload'));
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
      showToast(`${file.name} uploaded`, 'success');
    } catch (err: any) {
      showToast(err?.message || 'Upload failed', 'error');
    } finally {
      setUploadPct(null);
    }
  };

  const handleAddUrlArtifact = () => {
    if (!draftUrl.trim()) {
      showToast('Enter a download URL', 'error');
      return;
    }
    const bytes = Math.round(parseFloat(draftSizeMb || '0') * 1024 * 1024);
    if (!bytes || bytes <= 0) {
      showToast('Enter file size in MB', 'error');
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
    showToast('Package added', 'info');
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!app) return;
    if (artifacts.length === 0) {
      showToast('Attach at least one APK package', 'error');
      return;
    }

    setSaving(true);
    try {
      const created = await webApi.createRelease(app.id, {
        versionName: versionName.trim(),
        versionCode: parseInt(versionCode, 10),
        channel,
        releaseNotes: releaseNotes.trim(),
        forceUpdate,
        minSupportedVersionCode: minSupported ? parseInt(minSupported, 10) : null,
        rolloutPercent: 100,
        artifacts,
      });

      if (publishImmediately) {
        await webApi.publishRelease(app.id, created.id);
        showToast(`v${created.versionName} published`, 'success');
      } else {
        showToast(`v${created.versionName} saved as draft`, 'success');
      }
      router.push(`/admin/store/${app.slug}`);
    } catch (err: any) {
      showToast(err?.message || 'Failed to create release', 'error');
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="space-y-6 max-w-4xl">
      <div className="space-y-1">
        <Link
          href={`/admin/store/${slug}`}
          className="inline-flex items-center gap-1.5 text-[13px] font-semibold text-muted-foreground hover:text-foreground"
        >
          <HugeiconsIcon icon={ArrowLeft01Icon} size={15} />
          <span>{app?.name || 'Back'}</span>
        </Link>
        <h1 className="font-display text-[28px] font-extrabold tracking-[-0.025em] text-foreground">
          New Release
        </h1>
      </div>

      <form onSubmit={handleSubmit} className="space-y-6">
        <section className="rounded-2xl border border-border bg-card p-6 space-y-4">
          <h2 className="font-display text-[16px] font-bold">Version</h2>
          <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
            <label className="space-y-1">
              <span className="text-[12px] font-semibold">Version name</span>
              <input
                required
                placeholder="2.6.0"
                value={versionName}
                onChange={(e) => setVersionName(e.target.value)}
                className="w-full rounded-xl border border-border bg-background px-3.5 py-2.5 text-[13.5px] font-mono focus:outline-none focus:border-[#036D3D]"
              />
            </label>
            <label className="space-y-1">
              <span className="text-[12px] font-semibold">Build code</span>
              <input
                required
                type="number"
                min={1}
                placeholder="24"
                value={versionCode}
                onChange={(e) => setVersionCode(e.target.value)}
                className="w-full rounded-xl border border-border bg-background px-3.5 py-2.5 text-[13.5px] font-mono focus:outline-none focus:border-[#036D3D]"
              />
            </label>
            <label className="space-y-1">
              <span className="text-[12px] font-semibold">Channel</span>
              <select
                value={channel}
                onChange={(e) => setChannel(e.target.value as any)}
                className="w-full rounded-xl border border-border bg-background px-3.5 py-2.5 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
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
              rows={5}
              placeholder="Release notes shown to users..."
              value={releaseNotes}
              onChange={(e) => setReleaseNotes(e.target.value)}
              className="w-full rounded-xl border border-border bg-background px-3.5 py-2.5 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
            />
          </label>
        </section>

        {/* Packages */}
        <section className="rounded-2xl border border-border bg-card p-6 space-y-4">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <h2 className="font-display text-[16px] font-bold">App Packages (APK)</h2>
            <select
              aria-label="Architecture"
              value={draftAbi}
              onChange={(e) => setDraftAbi(e.target.value as any)}
              className="rounded-xl border border-border bg-background px-3 py-1.5 text-[12.5px] font-mono"
            >
              <option value="arm64-v8a">arm64-v8a</option>
              <option value="armeabi-v7a">armeabi-v7a</option>
              <option value="universal">universal</option>
              <option value="x86_64">x86_64</option>
            </select>
          </div>

          {uploadAvailable && (
            <div className="rounded-xl border border-dashed border-border bg-background p-5 flex flex-wrap items-center justify-between gap-3">
              <div className="text-[13px] font-medium text-muted-foreground">
                {uploadPct !== null ? `Uploading... ${uploadPct}%` : 'Upload APK file'}
              </div>
              <label className="inline-flex items-center gap-2 px-4 py-2 rounded-full bg-[#036D3D] dark:bg-[#0A874E] text-white text-[13px] font-semibold cursor-pointer hover:bg-[#02532E]">
                <HugeiconsIcon icon={Upload01Icon} size={15} />
                <span>{uploadPct !== null ? `${uploadPct}%` : 'Choose APK'}</span>
                <input
                  type="file"
                  accept=".apk,application/vnd.android.package-archive"
                  className="hidden"
                  onChange={(e) => {
                    const f = e.target.files?.[0];
                    if (f) handleApkFileUpload(f);
                  }}
                />
              </label>
            </div>
          )}

          {uploadPct !== null && (
            <div className="h-2 rounded-full bg-secondary overflow-hidden">
              <div
                className="h-full bg-[#036D3D] dark:bg-[#34D399] transition-all"
                style={{ width: `${uploadPct}%` }}
              />
            </div>
          )}

          <div className="grid grid-cols-1 sm:grid-cols-12 gap-2.5 pt-1">
            <input
              placeholder="Or paste direct download URL"
              value={draftUrl}
              onChange={(e) => setDraftUrl(e.target.value)}
              className="sm:col-span-6 rounded-xl border border-border bg-background px-3.5 py-2 text-[13px]"
            />
            <input
              placeholder="Size (MB)"
              type="number"
              step="0.1"
              value={draftSizeMb}
              onChange={(e) => setDraftSizeMb(e.target.value)}
              className="sm:col-span-2 rounded-xl border border-border bg-background px-3 py-2 text-[13px]"
            />
            <input
              placeholder="SHA-256 (optional)"
              value={draftSha}
              onChange={(e) => setDraftSha(e.target.value)}
              className="sm:col-span-2 rounded-xl border border-border bg-background px-3 py-2 text-[12px] font-mono"
            />
            <button
              type="button"
              onClick={handleAddUrlArtifact}
              className="sm:col-span-2 rounded-xl border border-border bg-secondary text-[13px] font-semibold hover:bg-border/50"
            >
              Add
            </button>
          </div>

          {artifacts.length > 0 && (
            <div className="space-y-2 pt-2">
              {artifacts.map((art) => (
                <div
                  key={art.abi}
                  className="flex items-center justify-between gap-3 px-4 py-2.5 rounded-xl border border-border bg-background text-[12.5px]"
                >
                  <div className="min-w-0">
                    <div className="font-mono font-semibold text-foreground">
                      {art.abi} · {formatFileSize(art.fileSizeBytes)}
                    </div>
                    <div className="text-[11.5px] font-mono text-muted-foreground truncate">
                      {art.downloadUrl}
                    </div>
                  </div>
                  <button
                    type="button"
                    aria-label="Remove package"
                    onClick={() => setArtifacts((prev) => prev.filter((a) => a.abi !== art.abi))}
                    className="p-1.5 rounded-lg text-muted-foreground hover:text-rose-600"
                  >
                    <HugeiconsIcon icon={Cancel01Icon} size={15} />
                  </button>
                </div>
              ))}
            </div>
          )}
        </section>

        {/* Update Policy */}
        <section className="rounded-2xl border border-border bg-card p-6 space-y-4">
          <h2 className="font-display text-[16px] font-bold">Rollout</h2>
          <div className="flex flex-wrap items-center gap-6">
            <label className="inline-flex items-center gap-2 text-[13.5px] font-medium cursor-pointer">
              <input
                type="checkbox"
                checked={forceUpdate}
                onChange={(e) => setForceUpdate(e.target.checked)}
                className="accent-[#036D3D]"
              />
              <span>Require update</span>
            </label>
            <label className="inline-flex items-center gap-2 text-[13.5px] font-medium cursor-pointer">
              <input
                type="checkbox"
                checked={publishImmediately}
                onChange={(e) => setPublishImmediately(e.target.checked)}
                className="accent-[#036D3D]"
              />
              <span>Publish immediately</span>
            </label>
            <label className="inline-flex items-center gap-2 text-[12.5px] text-muted-foreground">
              <span>Min build code</span>
              <input
                type="number"
                min={1}
                value={minSupported}
                onChange={(e) => setMinSupported(e.target.value)}
                className="w-20 rounded-lg border border-border bg-background px-2 py-1 text-[13px] font-mono text-foreground"
              />
            </label>
          </div>
        </section>

        <div className="flex items-center justify-end gap-3">
          <Link
            href={`/admin/store/${slug}`}
            className="px-5 py-2.5 rounded-full border border-border text-[13.5px] font-semibold hover:bg-secondary"
          >
            Cancel
          </Link>
          <button
            type="submit"
            disabled={saving}
            className="px-6 py-2.5 rounded-full bg-[#036D3D] dark:bg-[#0A874E] disabled:opacity-60 text-white text-[13.5px] font-semibold"
          >
            {saving
              ? 'Saving...'
              : publishImmediately
              ? 'Publish Release'
              : 'Save Draft'}
          </button>
        </div>
      </form>
    </div>
  );
}
