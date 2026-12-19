'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { useParams, useRouter } from 'next/navigation';
import {
  StoreAppItem,
  StoreArtifactItem,
  StoreReleaseItem,
  webApi,
} from '../../../../../../lib/web-api';
import { computeFileSha256, formatFileSize } from '../../../../../../lib/format-store';
import { StatusBadge } from '../../../../../../components/admin/console/StatusBadge';
import { useAdminToast } from '../../../../../../components/admin/console/AdminToast';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  ArrowLeft01Icon,
  Cancel01Icon,
  CheckmarkCircle02Icon,
  Upload01Icon,
} from '@hugeicons/core-free-icons';

export default function NewReleasePage() {
  const params = useParams();
  const router = useRouter();
  const slug = String(params?.slug || '');
  const { showToast } = useAdminToast();

  const [app, setApp] = useState<StoreAppItem | null>(null);
  const [existingReleases, setExistingReleases] = useState<StoreReleaseItem[]>([]);

  const [versionName, setVersionName] = useState('');
  const [versionCode, setVersionCode] = useState('');
  const [channel, setChannel] = useState<'production' | 'beta' | 'internal'>('production');
  const [releaseNotes, setReleaseNotes] = useState('');
  const [forceUpdate, setForceUpdate] = useState(false);
  const [minSupported, setMinSupported] = useState('');
  const [publishImmediately, setPublishImmediately] = useState(true);

  const [artifacts, setArtifacts] = useState<
    Array<StoreArtifactItem & { fileName?: string }>
  >([]);
  const [draftAbi, setDraftAbi] = useState<StoreArtifactItem['abi']>('arm64-v8a');
  const [uploadPct, setUploadPct] = useState<number | null>(null);
  const [uploadingName, setUploadingName] = useState<string>('');
  const [isDragging, setIsDragging] = useState(false);
  const [saving, setSaving] = useState(false);

  useEffect(() => {
    if (!slug) return;
    webApi
      .getAdminAppDetail(slug)
      .then((detail) => {
        setApp(detail.app);
        setExistingReleases(detail.releases || []);
        const maxCode = Math.max(
          0,
          ...(detail.releases || []).map((r) => r.versionCode || 0)
        );
        if (maxCode > 0) setVersionCode(String(maxCode + 1));
      })
      .catch(() => showToast('App not found', 'error'));
  }, [slug, showToast]);

  const maxExistingCode = Math.max(
    0,
    ...existingReleases.filter((r) => r.channel === channel).map((r) => r.versionCode)
  );
  const parsedCode = parseInt(versionCode, 10) || 0;
  const codeConflict = parsedCode > 0 && existingReleases.some((r) => r.channel === channel && r.versionCode === parsedCode);

  const handleApkFileUpload = async (file: File) => {
    if (!app) return;
    if (!file.name.toLowerCase().endsWith('.apk')) {
      showToast('Select a valid .apk file', 'error');
      return;
    }
    if (!parsedCode || parsedCode <= 0) {
      showToast('Enter build code before uploading APK', 'error');
      return;
    }

    setUploadingName(file.name);
    setUploadPct(0);
    try {
      const sha256 = await computeFileSha256(file);
      const presigned = await webApi.presignApkUpload({
        appSlug: app.slug,
        versionCode: parsedCode,
        versionName: versionName.trim() || undefined,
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
          fileName: file.name,
        },
      ]);
      showToast(`${file.name} uploaded`, 'success');
    } catch (err: any) {
      showToast(err?.message || 'APK upload failed', 'error');
    } finally {
      setUploadPct(null);
      setUploadingName('');
    }
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!app) return;
    if (codeConflict) {
      showToast(`Build code ${parsedCode} already exists on ${channel}`, 'error');
      return;
    }
    if (artifacts.length === 0) {
      showToast('Upload at least one APK file', 'error');
      return;
    }

    setSaving(true);
    try {
      const created = await webApi.createRelease(app.id, {
        versionName: versionName.trim(),
        versionCode: parsedCode,
        channel,
        releaseNotes: releaseNotes.trim(),
        forceUpdate,
        minSupportedVersionCode: minSupported ? parseInt(minSupported, 10) : null,
        rolloutPercent: 100,
        artifacts: artifacts.map(({ fileName: _fn, ...rest }) => rest),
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
    <div className="space-y-6">
      <div className="space-y-1">
        <Link
          href={`/admin/store/${slug}`}
          className="inline-flex items-center gap-1.5 text-[13px] font-semibold text-muted-foreground hover:text-foreground"
        >
          <HugeiconsIcon icon={ArrowLeft01Icon} size={15} />
          <span>{app?.name || 'Back'}</span>
        </Link>
        <div className="flex flex-wrap items-center gap-3">
          <h1 className="font-display text-[24px] font-extrabold tracking-[-0.025em] text-foreground">
            New Release
          </h1>
          <StatusBadge label={channel} tone="info" />
        </div>
      </div>

      {/* Pipeline Steps */}
      <div className="flex flex-wrap items-center gap-2 text-[12px] font-semibold">
        <span className="px-2.5 py-1 rounded-lg bg-emerald-50 dark:bg-emerald-950/40 text-[#036D3D] dark:text-[#34D399] border border-emerald-200 dark:border-emerald-800/70">
          1. Version &amp; Notes
        </span>
        <span className="text-muted-foreground">→</span>
        <span
          className={`px-2.5 py-1 rounded-lg border ${
            artifacts.length > 0
              ? 'bg-emerald-50 dark:bg-emerald-950/40 text-[#036D3D] dark:text-[#34D399] border-emerald-200 dark:border-emerald-800/70'
              : 'bg-card text-muted-foreground border-border'
          }`}
        >
          2. APK Upload &amp; SHA-256
        </span>
        <span className="text-muted-foreground">→</span>
        <span className="px-2.5 py-1 rounded-lg border border-border bg-card text-muted-foreground">
          3. Rollout
        </span>
      </div>

      <form onSubmit={handleSubmit} className="grid grid-cols-1 xl:grid-cols-12 gap-6 items-start">
        <div className="xl:col-span-8 space-y-5">
          {/* Version Details */}
          <section className="rounded-2xl border border-border bg-card p-5 space-y-4">
            <h2 className="font-display text-[15px] font-bold">Version &amp; Release Notes</h2>
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
              <label className="space-y-1">
                <span className="text-[12px] font-semibold">
                  Version name <span className="text-rose-500">*</span>
                </span>
                <input
                  required
                  placeholder="2.6.0"
                  value={versionName}
                  onChange={(e) => setVersionName(e.target.value)}
                  className="w-full rounded-xl border border-border bg-background px-3.5 py-2 text-[13.5px] font-mono focus:outline-none focus:border-[#036D3D]"
                />
              </label>
              <label className="space-y-1">
                <span className="text-[12px] font-semibold">
                  Build code <span className="text-rose-500">*</span>
                </span>
                <input
                  required
                  type="number"
                  min={1}
                  placeholder={String(maxExistingCode + 1 || 24)}
                  value={versionCode}
                  onChange={(e) => setVersionCode(e.target.value)}
                  className={`w-full rounded-xl border bg-background px-3.5 py-2 text-[13.5px] font-mono tabular-nums focus:outline-none ${
                    codeConflict
                      ? 'border-rose-500'
                      : 'border-border focus:border-[#036D3D]'
                  }`}
                />
                {codeConflict && (
                  <p className="text-[11px] font-medium text-rose-500">
                    Already used on {channel}
                  </p>
                )}
              </label>
              <label className="space-y-1">
                <span className="text-[12px] font-semibold">Channel</span>
                <select
                  value={channel}
                  onChange={(e) => setChannel(e.target.value as any)}
                  className="w-full rounded-xl border border-border bg-background px-3.5 py-2 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
                >
                  <option value="production">Production</option>
                  <option value="beta">Beta</option>
                  <option value="internal">Internal</option>
                </select>
              </label>
            </div>

            <label className="block space-y-1">
              <div className="flex justify-between text-[12px]">
                <span className="font-semibold">What&apos;s new</span>
                <span className="text-muted-foreground tabular-nums">{releaseNotes.length}/4000</span>
              </div>
              <textarea
                rows={5}
                maxLength={4000}
                placeholder="• Bug fixes and performance improvements"
                value={releaseNotes}
                onChange={(e) => setReleaseNotes(e.target.value)}
                className="w-full rounded-xl border border-border bg-background px-3.5 py-2.5 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
              />
            </label>
          </section>

          {/* Direct APK File Upload Only (No Direct URL Field) */}
          <section className="rounded-2xl border border-border bg-card p-5 space-y-4">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <h2 className="font-display text-[15px] font-bold">App Package (APK)</h2>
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

            <div
              onDragOver={(e) => {
                e.preventDefault();
                setIsDragging(true);
              }}
              onDragLeave={() => setIsDragging(false)}
              onDrop={(e) => {
                e.preventDefault();
                setIsDragging(false);
                const f = e.dataTransfer.files?.[0];
                if (f) handleApkFileUpload(f);
              }}
              className={`rounded-2xl border-2 border-dashed p-8 text-center transition-colors ${
                isDragging
                  ? 'border-[#036D3D] bg-emerald-50/40 dark:bg-emerald-950/20'
                  : 'border-border bg-background'
              }`}
            >
              <div className="flex flex-col items-center gap-3">
                <div className="w-11 h-11 rounded-2xl border border-border bg-card flex items-center justify-center text-[#036D3D] dark:text-[#34D399]">
                  <HugeiconsIcon icon={Upload01Icon} size={20} />
                </div>
                {uploadPct !== null ? (
                  <div className="w-full max-w-xs space-y-2">
                    <div className="text-[13px] font-semibold truncate">{uploadingName}</div>
                    <div className="h-2 rounded-full bg-secondary overflow-hidden">
                      <div
                        className="h-full bg-[#036D3D] dark:bg-[#34D399] transition-all"
                        style={{ width: `${uploadPct}%` }}
                      />
                    </div>
                    <div className="text-[12px] font-mono text-muted-foreground tabular-nums">
                      {uploadPct}%
                    </div>
                  </div>
                ) : (
                  <>
                    <div className="text-[14px] font-semibold text-foreground">
                      Drop signed <span className="font-mono">.apk</span> file here
                    </div>
                    <label className="inline-flex items-center gap-2 px-5 py-2 rounded-xl bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] text-white text-[13px] font-semibold cursor-pointer transition-colors">
                      <span>Choose APK</span>
                      <input
                        type="file"
                        accept=".apk,application/vnd.android.package-archive"
                        className="hidden"
                        onChange={(e) => {
                          const f = e.target.files?.[0];
                          if (f) handleApkFileUpload(f);
                          e.target.value = '';
                        }}
                      />
                    </label>
                    <p className="text-[11.5px] text-muted-foreground">
                      Target: <span className="font-mono">{draftAbi}</span> · SHA-256 computed automatically
                    </p>
                  </>
                )}
              </div>
            </div>

            {artifacts.length > 0 && (
              <div className="space-y-2">
                {artifacts.map((art) => (
                  <div
                    key={art.abi}
                    className="rounded-xl border border-border bg-background px-4 py-3 flex items-center justify-between gap-3"
                  >
                    <div className="min-w-0 space-y-0.5">
                      <div className="flex flex-wrap items-center gap-2">
                        <StatusBadge label={art.abi} tone="info" />
                        <span className="text-[13px] font-semibold truncate">
                          {art.fileName || 'Uploaded APK'}
                        </span>
                        <span className="text-[12px] text-muted-foreground tabular-nums">
                          {formatFileSize(art.fileSizeBytes)}
                        </span>
                      </div>
                      {art.sha256 && (
                        <div className="text-[11px] font-mono text-muted-foreground truncate">
                          SHA-256: {art.sha256}
                        </div>
                      )}
                    </div>
                    <button
                      type="button"
                      aria-label="Remove APK"
                      onClick={() => setArtifacts((prev) => prev.filter((a) => a.abi !== art.abi))}
                      className="p-1.5 rounded-lg text-muted-foreground hover:text-rose-600 hover:bg-secondary shrink-0"
                    >
                      <HugeiconsIcon icon={Cancel01Icon} size={15} />
                    </button>
                  </div>
                ))}
              </div>
            )}
          </section>

          {/* Rollout */}
          <section className="rounded-2xl border border-border bg-card p-5 space-y-4">
            <h2 className="font-display text-[15px] font-bold">Rollout</h2>
            <div className="flex flex-wrap items-center gap-6">
              <label className="inline-flex items-center gap-2 text-[13px] font-medium cursor-pointer">
                <input
                  type="checkbox"
                  checked={publishImmediately}
                  onChange={(e) => setPublishImmediately(e.target.checked)}
                  className="accent-[#036D3D]"
                />
                <span>Publish immediately</span>
              </label>
              <label className="inline-flex items-center gap-2 text-[13px] font-medium cursor-pointer">
                <input
                  type="checkbox"
                  checked={forceUpdate}
                  onChange={(e) => setForceUpdate(e.target.checked)}
                  className="accent-[#036D3D]"
                />
                <span>Require update</span>
              </label>
              <label className="inline-flex items-center gap-2 text-[12.5px] text-muted-foreground">
                <span>Min build code</span>
                <input
                  type="number"
                  min={1}
                  value={minSupported}
                  onChange={(e) => setMinSupported(e.target.value)}
                  className="w-20 rounded-lg border border-border bg-background px-2 py-1 text-[13px] font-mono tabular-nums text-foreground"
                />
              </label>
            </div>
          </section>

          <div className="flex items-center justify-end gap-2.5 pb-4">
            <Link
              href={`/admin/store/${slug}`}
              className="px-4 py-2 rounded-xl border border-border text-[13px] font-semibold hover:bg-secondary"
            >
              Cancel
            </Link>
            <button
              type="submit"
              disabled={saving || uploadPct !== null}
              className="px-5 py-2 rounded-xl bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] disabled:opacity-60 text-white text-[13px] font-semibold"
            >
              {saving
                ? 'Saving...'
                : publishImmediately
                ? 'Publish Release'
                : 'Save Draft'}
            </button>
          </div>
        </div>

        {/* Right Rail: Summary */}
        <aside className="xl:col-span-4 space-y-4 xl:sticky xl:top-20">
          <div className="rounded-2xl border border-border bg-card p-4 space-y-3">
            <h3 className="text-[12px] font-bold uppercase tracking-wide text-muted-foreground">
              Release Summary
            </h3>
            <div className="divide-y divide-border text-[13px]">
              <div className="py-2 flex justify-between">
                <span className="text-muted-foreground">App</span>
                <span className="font-semibold truncate">{app?.name || slug}</span>
              </div>
              <div className="py-2 flex justify-between">
                <span className="text-muted-foreground">Version</span>
                <span className="font-mono font-semibold tabular-nums">
                  {versionName ? `v${versionName}` : '—'}
                  {parsedCode > 0 ? ` (${parsedCode})` : ''}
                </span>
              </div>
              <div className="py-2 flex justify-between">
                <span className="text-muted-foreground">Packages</span>
                <span className="font-bold tabular-nums">{artifacts.length}</span>
              </div>
              <div className="py-2 flex justify-between">
                <span className="text-muted-foreground">Previous build</span>
                <span className="font-mono text-muted-foreground tabular-nums">
                  {maxExistingCode > 0 ? maxExistingCode : 'None'}
                </span>
              </div>
            </div>
          </div>

          <div className="rounded-2xl border border-border bg-card p-4 space-y-2.5 text-[12.5px]">
            <h3 className="text-[12px] font-bold uppercase tracking-wide text-muted-foreground">
              Checks
            </h3>
            {[
              { label: 'Version name set', ok: versionName.trim().length > 0 },
              { label: 'Unique build code', ok: parsedCode > 0 && !codeConflict },
              { label: 'APK uploaded', ok: artifacts.length > 0 },
            ].map((c) => (
              <div key={c.label} className="flex items-center gap-2">
                <HugeiconsIcon
                  icon={CheckmarkCircle02Icon}
                  size={15}
                  className={
                    c.ok ? 'text-[#036D3D] dark:text-[#34D399]' : 'text-muted-foreground/35'
                  }
                />
                <span className={c.ok ? 'text-foreground' : 'text-muted-foreground'}>{c.label}</span>
              </div>
            ))}
          </div>
        </aside>
      </form>
    </div>
  );
}
