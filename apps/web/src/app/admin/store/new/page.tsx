'use client';

import React, { useState } from 'react';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { webApi } from '../../../../lib/web-api';
import { fileToDataUrl } from '../../../../lib/format-store';
import { useAdminToast } from '../../../../components/admin/console/AdminToast';
import { HugeiconsIcon } from '@hugeicons/react';
import { ArrowLeft01Icon, Upload01Icon } from '@hugeicons/core-free-icons';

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

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    const cleanSlug = slug.trim().toLowerCase();
    if (!cleanSlug) {
      showToast('Enter a valid URL slug', 'error');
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
        status,
        isFeatured,
        iconUrl,
        iconPublicId,
        bannerUrl,
        bannerPublicId,
      });

      showToast('App created', 'success');
      router.push(`/admin/store/${created.slug}`);
    } catch (err: any) {
      showToast(err?.message || 'Could not create app', 'error');
    } finally {
      setSaving(false);
    }
  };

  return (
    <div className="space-y-6 max-w-4xl">
      <div className="space-y-1">
        <Link
          href="/admin/store"
          className="inline-flex items-center gap-1.5 text-[13px] font-semibold text-muted-foreground hover:text-foreground"
        >
          <HugeiconsIcon icon={ArrowLeft01Icon} size={15} />
          <span>App Store</span>
        </Link>
        <h1 className="font-display text-[28px] font-extrabold tracking-[-0.025em] text-foreground">
          New App
        </h1>
      </div>

      <form onSubmit={handleSubmit} className="space-y-6">
        {/* Graphics */}
        <section className="grid grid-cols-1 md:grid-cols-2 gap-4">
          <div className="rounded-2xl border border-border bg-card p-5 flex items-center gap-4">
            <div className="w-16 h-16 rounded-2xl border border-border bg-secondary overflow-hidden shrink-0">
              {iconPreview && (
                <img src={iconPreview} alt="App icon" className="w-full h-full object-cover" />
              )}
            </div>
            <div className="space-y-2">
              <div className="text-[13.5px] font-semibold">App icon</div>
              <label className="inline-flex items-center gap-1.5 px-3.5 py-1.5 rounded-full border border-border text-[12.5px] font-semibold cursor-pointer hover:bg-secondary">
                <HugeiconsIcon icon={Upload01Icon} size={14} />
                <span>{iconFile ? 'Change' : 'Upload'}</span>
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
            </div>
          </div>

          <div className="rounded-2xl border border-border bg-card p-5 flex items-center gap-4">
            <div className="w-28 h-16 rounded-xl border border-border bg-secondary overflow-hidden shrink-0">
              {bannerPreview && (
                <img src={bannerPreview} alt="Banner" className="w-full h-full object-cover" />
              )}
            </div>
            <div className="space-y-2">
              <div className="text-[13.5px] font-semibold">Feature graphic</div>
              <label className="inline-flex items-center gap-1.5 px-3.5 py-1.5 rounded-full border border-border text-[12.5px] font-semibold cursor-pointer hover:bg-secondary">
                <HugeiconsIcon icon={Upload01Icon} size={14} />
                <span>{bannerFile ? 'Change' : 'Upload'}</span>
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
            </div>
          </div>
        </section>

        {/* Identity */}
        <section className="rounded-2xl border border-border bg-card p-6 space-y-4">
          <h2 className="font-display text-[16px] font-bold">Details</h2>
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <label className="space-y-1">
              <span className="text-[12px] font-semibold">App name</span>
              <input
                required
                value={name}
                onChange={(e) => handleNameChange(e.target.value)}
                placeholder="Acedex Study"
                className="w-full rounded-xl border border-border bg-background px-3.5 py-2.5 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
              />
            </label>
            <label className="space-y-1">
              <span className="text-[12px] font-semibold">URL slug</span>
              <input
                required
                value={slug}
                onChange={(e) => setSlug(e.target.value.toLowerCase().replace(/[^a-z0-9-]/g, ''))}
                placeholder="acedex"
                className="w-full rounded-xl border border-border bg-background px-3.5 py-2.5 text-[13.5px] font-mono focus:outline-none focus:border-[#036D3D]"
              />
            </label>
            <label className="space-y-1">
              <span className="text-[12px] font-semibold">Package name</span>
              <input
                required
                value={packageName}
                onChange={(e) => setPackageName(e.target.value)}
                className="w-full rounded-xl border border-border bg-background px-3.5 py-2.5 text-[13.5px] font-mono focus:outline-none focus:border-[#036D3D]"
              />
            </label>
            <label className="space-y-1">
              <span className="text-[12px] font-semibold">Category</span>
              <input
                required
                value={category}
                onChange={(e) => setCategory(e.target.value)}
                className="w-full rounded-xl border border-border bg-background px-3.5 py-2.5 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
              />
            </label>
            <label className="space-y-1">
              <span className="text-[12px] font-semibold">Publisher</span>
              <input
                required
                value={developerName}
                onChange={(e) => setDeveloperName(e.target.value)}
                className="w-full rounded-xl border border-border bg-background px-3.5 py-2.5 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
              />
            </label>
            <label className="space-y-1">
              <span className="text-[12px] font-semibold">Visibility</span>
              <select
                value={status}
                onChange={(e) => setStatus(e.target.value as any)}
                className="w-full rounded-xl border border-border bg-background px-3.5 py-2.5 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
              >
                <option value="draft">Draft</option>
                <option value="published">Published</option>
                <option value="unlisted">Unlisted</option>
              </select>
            </label>
          </div>

          <label className="block space-y-1">
            <span className="text-[12px] font-semibold">Short description</span>
            <input
              required
              maxLength={160}
              value={shortDescription}
              onChange={(e) => setShortDescription(e.target.value)}
              className="w-full rounded-xl border border-border bg-background px-3.5 py-2.5 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
            />
          </label>

          <label className="block space-y-1">
            <span className="text-[12px] font-semibold">Full description</span>
            <textarea
              required
              rows={6}
              value={fullDescription}
              onChange={(e) => setFullDescription(e.target.value)}
              className="w-full rounded-xl border border-border bg-background px-3.5 py-2.5 text-[13.5px] focus:outline-none focus:border-[#036D3D]"
            />
          </label>
        </section>

        {/* Links & Options */}
        <section className="rounded-2xl border border-border bg-card p-6 space-y-4">
          <h2 className="font-display text-[16px] font-bold">Links &amp; Settings</h2>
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
            <label className="inline-flex items-center gap-2 text-[13px] font-medium cursor-pointer">
              <input
                type="checkbox"
                checked={isFeatured}
                onChange={(e) => setIsFeatured(e.target.checked)}
                className="accent-[#036D3D]"
              />
              <span>Featured app</span>
            </label>
            <label className="inline-flex items-center gap-2 text-[12.5px] text-muted-foreground">
              <span>Min Android SDK</span>
              <input
                type="number"
                value={minAndroidSdk}
                onChange={(e) => setMinAndroidSdk(parseInt(e.target.value, 10) || 24)}
                className="w-20 rounded-lg border border-border bg-background px-2 py-1 text-[13px] text-foreground"
              />
            </label>
          </div>
        </section>

        <div className="flex items-center justify-end gap-3">
          <Link
            href="/admin/store"
            className="px-5 py-2.5 rounded-full border border-border text-[13.5px] font-semibold hover:bg-secondary"
          >
            Cancel
          </Link>
          <button
            type="submit"
            disabled={saving}
            className="px-6 py-2.5 rounded-full bg-[#036D3D] dark:bg-[#0A874E] disabled:opacity-60 text-white text-[13.5px] font-semibold"
          >
            {saving ? 'Creating...' : 'Create App'}
          </button>
        </div>
      </form>
    </div>
  );
}
