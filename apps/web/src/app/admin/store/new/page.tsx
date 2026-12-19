'use client';

import React, { useState } from 'react';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { webApi } from '../../../../lib/web-api';
import { fileToDataUrl } from '../../../../lib/format-store';
import { BrandLogo } from '../../../../components/ui/BrandLogo';
import { useAdminToast } from '../../../../components/admin/console/AdminToast';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  ArrowLeft01Icon,
  CheckmarkCircle02Icon,
  Upload01Icon,
  Cancel01Icon,
} from '@hugeicons/core-free-icons';

export default function NewStoreAppPage() {
  const router = useRouter();
  const { showToast } = useAdminToast();

  const [name, setName] = useState('');
  const [slug, setSlug] = useState('');
  const [packageName, setPackageName] = useState('com.aymen.');
  const [category, setCategory] = useState('Education');
  const [developerName, setDeveloperName] = useState('Acedex');
  const [shortDescription, setShortDescription] = useState('');
  const [fullDescription, setFullDescription] = useState('');
  const [supportEmail, setSupportEmail] = useState('support@acedex.edu.et');
  const [privacyUrl, setPrivacyUrl] = useState('https://acedex.vercel.app/privacy');
  const [termsUrl, setTermsUrl] = useState('https://acedex.vercel.app/terms');
  const [minAndroidSdk, setMinAndroidSdk] = useState(24);
  const [status, setStatus] = useState<'draft' | 'published' | 'unlisted'>('draft');
  const [isFeatured, setIsFeatured] = useState(false);

  const [iconFile, setIconFile] = useState<File | null>(null);
  const [iconPreview, setIconPreview] = useState<string>('');
  const [bannerFile, setBannerFile] = useState<File | null>(null);
  const [bannerPreview, setBannerPreview] = useState<string>('');
  const [saving, setSaving] = useState(false);

  const handleNameChange = (val: string) => {
    setName(val);
    if (!slug) {
      setSlug(
        val
          .toLowerCase()
          .trim()
          .replace(/[^a-z0-9]+/g, '-')
          .replace(/^-+|-+$/g, '')
      );
    }
  };

  const pkgValid = /^[a-z][a-z0-9_]*(\.[a-z0-9_]+){2,}$/.test(packageName.trim());
  const checks = [
    { label: 'App name', ok: name.trim().length >= 2 },
    { label: 'Valid package name', ok: pkgValid },
    { label: 'Short description', ok: shortDescription.trim().length >= 10 },
    { label: 'Full description', ok: fullDescription.trim().length >= 20 },
    { label: 'App icon uploaded', ok: Boolean(iconFile) },
    { label: 'Privacy URL', ok: privacyUrl.trim().startsWith('http') },
    { label: 'Terms URL', ok: termsUrl.trim().startsWith('http') },
  ];
  const readyCount = checks.filter((c) => c.ok).length;

  const submitWithStatus = async (targetStatus: 'draft' | 'published' | 'unlisted') => {
    const cleanSlug = slug.trim().toLowerCase();
    if (!cleanSlug || !name.trim() || !shortDescription.trim() || !fullDescription.trim()) {
      showToast('Fill all required fields', 'error');
      return;
    }

    setSaving(true);
    try {
      let iconUrl = '';
      let iconPublicId: string | undefined;
      let bannerUrl = '';
      let bannerPublicId: string | undefined;

      if (iconFile) {
        const up = await webApi.uploadImage({
          dataUrl: await fileToDataUrl(iconFile),
          scope: 'store_icon',
          contextRef: cleanSlug,
        });
        iconUrl = up.url;
        iconPublicId = up.publicId;
      }
      if (bannerFile) {
        const up = await webApi.uploadImage({
          dataUrl: await fileToDataUrl(bannerFile),
          scope: 'store_banner',
          contextRef: cleanSlug,
        });
        bannerUrl = up.url;
        bannerPublicId = up.publicId;
      }

      const created = await webApi.createAdminApp({
        slug: cleanSlug,
        name: name.trim(),
        packageName: packageName.trim(),
        category: category.trim() || 'Education',
        developerName: developerName.trim() || 'Acedex',
        shortDescription: shortDescription.trim(),
        fullDescription: fullDescription.trim(),
        supportEmail: supportEmail.trim(),
        privacyUrl: privacyUrl.trim(),
        termsUrl: termsUrl.trim(),
        minAndroidSdk: Number(minAndroidSdk) || 24,
        status: targetStatus,
        isFeatured,
        iconUrl,
        iconPublicId,
        bannerUrl,
        bannerPublicId,
      });

      showToast(
        targetStatus === 'published' ? 'App created & published' : 'Draft saved',
        'success'
      );
      router.push(`/admin/store/${created.slug}`);
    } catch (err: any) {
      showToast(err?.message || 'Could not create app', 'error');
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="space-y-6">
      <div className="space-y-1">
        <Link
          href="/admin/store"
          className="inline-flex items-center gap-1.5 text-[13px] font-semibold text-muted-foreground hover:text-foreground"
        >
          <HugeiconsIcon icon={ArrowLeft01Icon} size={15} />
          <span>App Store</span>
        </Link>
        <h1 className="font-display text-[24px] font-extrabold tracking-[-0.025em] text-foreground">
          New App
        </h1>
      </div>

      <form
        onSubmit={(e) => {
          e.preventDefault();
          submitWithStatus(status);
        }}
        className="grid grid-cols-1 xl:grid-cols-12 gap-6 items-start"
      >
        {/* Left: Form Sections */}
        <div className="xl:col-span-8 space-y-5">
          {/* Media */}
          <section className="rounded-2xl border border-border bg-card p-5 space-y-4">
            <h2 className="font-display text-[15px] font-bold">Identity &amp; Media</h2>
            <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
              <div className="rounded-xl border border-dashed border-border bg-background p-4 flex items-center gap-3.5">
                <div className="w-16 h-16 rounded-2xl border border-border bg-secondary overflow-hidden shrink-0 flex items-center justify-center">
                  {iconPreview ? (
                    <img src={iconPreview} alt="App icon" className="w-full h-full object-cover" />
                  ) : (
                    <BrandLogo className="w-9 h-9 opacity-40" />
                  )}
                </div>
                <div className="space-y-1.5 min-w-0">
                  <div className="text-[13px] font-semibold">App icon</div>
                  <div className="text-[11px] text-muted-foreground">512×512 PNG/WebP</div>
                  <div className="flex items-center gap-1.5">
                    <label className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg border border-border bg-card text-[12px] font-semibold cursor-pointer hover:bg-secondary">
                      <HugeiconsIcon icon={Upload01Icon} size={13} />
                      <span>{iconFile ? 'Replace' : 'Upload'}</span>
                      <input
                        type="file"
                        accept="image/png,image/jpeg,image/webp"
                        className="hidden"
                        onChange={(e) => {
                          const f = e.target.files?.[0];
                          if (f) {
                            setIconFile(f);
                            setIconPreview(URL.createObjectURL(f));
                          }
                        }}
                      />
                    </label>
                    {iconFile && (
                      <button
                        type="button"
                        onClick={() => {
                          setIconFile(null);
                          setIconPreview('');
                        }}
                        className="p-1 rounded-lg text-muted-foreground hover:text-rose-600"
                      >
                        <HugeiconsIcon icon={Cancel01Icon} size={14} />
                      </button>
                    )}
                  </div>
                </div>
              </div>

              <div className="rounded-xl border border-dashed border-border bg-background p-4 flex items-center gap-3.5">
                <div className="w-24 h-16 rounded-xl border border-border bg-secondary overflow-hidden shrink-0">
                  {bannerPreview && (
                    <img src={bannerPreview} alt="Banner" className="w-full h-full object-cover" />
                  )}
                </div>
                <div className="space-y-1.5 min-w-0">
                  <div className="text-[13px] font-semibold">Feature graphic</div>
                  <div className="text-[11px] text-muted-foreground">1024×500 PNG/JPG</div>
                  <div className="flex items-center gap-1.5">
                    <label className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg border border-border bg-card text-[12px] font-semibold cursor-pointer hover:bg-secondary">
                      <HugeiconsIcon icon={Upload01Icon} size={13} />
                      <span>{bannerFile ? 'Replace' : 'Upload'}</span>
                      <input
                        type="file"
                        accept="image/png,image/jpeg,image/webp"
                        className="hidden"
                        onChange={(e) => {
                          const f = e.target.files?.[0];
                          if (f) {
                            setBannerFile(f);
                            setBannerPreview(URL.createObjectURL(f));
                          }
                        }}
                      />
                    </label>
                    {bannerFile && (
                      <button
                        type="button"
                        onClick={() => {
                          setBannerFile(null);
                          setBannerPreview('');
                        }}
                        className="p-1 rounded-lg text-muted-foreground hover:text-rose-600"
                      >
                        <HugeiconsIcon icon={Cancel01Icon} size={14} />
                      </button>
                    )}
                  </div>
                </div>
              </div>
            </div>
          </section>

          {/* Store Listing */}
          <section className="rounded-2xl border border-border bg-card p-5 space-y-4">
            <h2 className="font-display text-[15px] font-bold">Store Listing</h2>
            <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
              <label className="space-y-1">
                <span className="text-[12px] font-semibold">
                  App name <span className="text-rose-500">*</span>
                </span>
                <input
                  required
                  value={name}
                  onChange={(e) => handleNameChange(e.target.value)}
                  placeholder="Acedex Study"
                  className="w-full rounded-xl border border-border bg-background px-3.5 py-2 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
                />
              </label>
              <label className="space-y-1">
                <span className="text-[12px] font-semibold">
                  URL slug <span className="text-rose-500">*</span>
                </span>
                <input
                  required
                  value={slug}
                  onChange={(e) =>
                    setSlug(e.target.value.toLowerCase().replace(/[^a-z0-9-]/g, ''))
                  }
                  placeholder="acedex"
                  className="w-full rounded-xl border border-border bg-background px-3.5 py-2 text-[13.5px] font-mono focus:outline-none focus:border-[#036D3D]"
                />
              </label>
              <label className="space-y-1">
                <span className="text-[12px] font-semibold">
                  Package name <span className="text-rose-500">*</span>
                </span>
                <input
                  required
                  value={packageName}
                  onChange={(e) => setPackageName(e.target.value)}
                  className="w-full rounded-xl border border-border bg-background px-3.5 py-2 text-[13.5px] font-mono focus:outline-none focus:border-[#036D3D]"
                />
              </label>
              <label className="space-y-1">
                <span className="text-[12px] font-semibold">Category</span>
                <input
                  required
                  value={category}
                  onChange={(e) => setCategory(e.target.value)}
                  className="w-full rounded-xl border border-border bg-background px-3.5 py-2 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
                />
              </label>
              <label className="space-y-1">
                <span className="text-[12px] font-semibold">Publisher</span>
                <input
                  required
                  value={developerName}
                  onChange={(e) => setDeveloperName(e.target.value)}
                  className="w-full rounded-xl border border-border bg-background px-3.5 py-2 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
                />
              </label>
              <label className="space-y-1">
                <span className="text-[12px] font-semibold">Min Android SDK</span>
                <input
                  type="number"
                  value={minAndroidSdk}
                  onChange={(e) => setMinAndroidSdk(parseInt(e.target.value, 10) || 24)}
                  className="w-full rounded-xl border border-border bg-background px-3.5 py-2 text-[13.5px] tabular-nums focus:outline-none focus:border-[#036D3D]"
                />
              </label>
            </div>

            <label className="block space-y-1">
              <div className="flex justify-between text-[12px]">
                <span className="font-semibold">
                  Short description <span className="text-rose-500">*</span>
                </span>
                <span className="text-muted-foreground tabular-nums">
                  {shortDescription.length}/160
                </span>
              </div>
              <input
                required
                maxLength={160}
                value={shortDescription}
                onChange={(e) => setShortDescription(e.target.value)}
                className="w-full rounded-xl border border-border bg-background px-3.5 py-2 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
              />
            </label>

            <label className="block space-y-1">
              <div className="flex justify-between text-[12px]">
                <span className="font-semibold">
                  Full description <span className="text-rose-500">*</span>
                </span>
                <span className="text-muted-foreground tabular-nums">
                  {fullDescription.length}/5000
                </span>
              </div>
              <textarea
                required
                rows={6}
                maxLength={5000}
                value={fullDescription}
                onChange={(e) => setFullDescription(e.target.value)}
                className="w-full rounded-xl border border-border bg-background px-3.5 py-2.5 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
              />
            </label>
          </section>

          {/* Links & Compliance */}
          <section className="rounded-2xl border border-border bg-card p-5 space-y-4">
            <h2 className="font-display text-[15px] font-bold">Links &amp; Publishing</h2>
            <div className="grid grid-cols-1 sm:grid-cols-3 gap-4">
              <label className="space-y-1">
                <span className="text-[12px] font-semibold">Support email</span>
                <input
                  type="email"
                  value={supportEmail}
                  onChange={(e) => setSupportEmail(e.target.value)}
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px]"
                />
              </label>
              <label className="space-y-1">
                <span className="text-[12px] font-semibold">Privacy URL</span>
                <input
                  value={privacyUrl}
                  onChange={(e) => setPrivacyUrl(e.target.value)}
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px]"
                />
              </label>
              <label className="space-y-1">
                <span className="text-[12px] font-semibold">Terms URL</span>
                <input
                  value={termsUrl}
                  onChange={(e) => setTermsUrl(e.target.value)}
                  className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px]"
                />
              </label>
            </div>

            <div className="flex flex-wrap items-center gap-6 pt-1">
              <label className="inline-flex items-center gap-2 text-[13px] font-semibold">
                <span>Visibility</span>
                <select
                  value={status}
                  onChange={(e) => setStatus(e.target.value as any)}
                  className="rounded-lg border border-border bg-background px-2.5 py-1.5 text-[13px]"
                >
                  <option value="draft">Draft</option>
                  <option value="published">Published</option>
                  <option value="unlisted">Unlisted</option>
                </select>
              </label>
              <label className="inline-flex items-center gap-2 text-[13px] font-medium cursor-pointer">
                <input
                  type="checkbox"
                  checked={isFeatured}
                  onChange={(e) => setIsFeatured(e.target.checked)}
                  className="accent-[#036D3D]"
                />
                <span>Featured in Store</span>
              </label>
            </div>
          </section>

          <div className="flex flex-wrap items-center justify-end gap-2.5 pb-4">
            <Link
              href="/admin/store"
              className="px-4 py-2 rounded-xl border border-border text-[13px] font-semibold hover:bg-secondary"
            >
              Cancel
            </Link>
            <button
              type="button"
              disabled={saving}
              onClick={() => submitWithStatus('draft')}
              className="px-4 py-2 rounded-xl border border-border bg-card hover:bg-secondary text-[13px] font-semibold disabled:opacity-60"
            >
              Save Draft
            </button>
            <button
              type="button"
              disabled={saving}
              onClick={() => submitWithStatus('published')}
              className="px-5 py-2 rounded-xl bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] text-white text-[13px] font-semibold disabled:opacity-60"
            >
              {saving ? 'Saving...' : 'Create & Publish'}
            </button>
          </div>
        </div>

        {/* Right: Sticky Live Preview + Completeness */}
        <aside className="xl:col-span-4 space-y-4 xl:sticky xl:top-20">
          <div className="rounded-2xl border border-border bg-card p-4 space-y-3">
            <h3 className="text-[12px] font-bold uppercase tracking-wide text-muted-foreground">
              Store Preview
            </h3>
            <div className="rounded-xl border border-border bg-background p-4 flex items-start gap-3.5">
              <div className="w-12 h-12 rounded-xl border border-border bg-secondary overflow-hidden shrink-0 flex items-center justify-center">
                {iconPreview ? (
                  <img src={iconPreview} alt="" className="w-full h-full object-cover" />
                ) : (
                  <BrandLogo className="w-8 h-8" />
                )}
              </div>
              <div className="min-w-0">
                <div className="font-bold text-[14.5px] truncate">
                  {name.trim() || 'App Name'}
                </div>
                <div className="text-[11.5px] text-[#036D3D] dark:text-[#34D399] font-semibold">
                  {developerName.trim() || 'Acedex'}
                </div>
                <p className="mt-1 text-[12px] text-muted-foreground line-clamp-2">
                  {shortDescription.trim() || 'Short description appears here.'}
                </p>
              </div>
            </div>
          </div>

          <div className="rounded-2xl border border-border bg-card p-4 space-y-3">
            <div className="flex items-center justify-between">
              <h3 className="text-[12px] font-bold uppercase tracking-wide text-muted-foreground">
                Readiness
              </h3>
              <span className="text-[12px] font-bold tabular-nums text-foreground">
                {readyCount}/{checks.length}
              </span>
            </div>
            <div className="h-1.5 rounded-full bg-secondary overflow-hidden">
              <div
                className="h-full bg-[#036D3D] dark:bg-[#34D399] transition-all"
                style={{ width: `${(readyCount / checks.length) * 100}%` }}
              />
            </div>
            <ul className="space-y-1.5 text-[12.5px]">
              {checks.map((c) => (
                <li key={c.label} className="flex items-center gap-2">
                  <HugeiconsIcon
                    icon={CheckmarkCircle02Icon}
                    size={15}
                    className={
                      c.ok ? 'text-[#036D3D] dark:text-[#34D399]' : 'text-muted-foreground/35'
                    }
                  />
                  <span className={c.ok ? 'text-foreground' : 'text-muted-foreground'}>
                    {c.label}
                  </span>
                </li>
              ))}
            </ul>
          </div>
        </aside>
      </form>
    </div>
  );
}
