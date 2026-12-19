'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { SiteNavbar } from '../../components/layout/SiteNavbar';
import { SiteFooter } from '../../components/layout/SiteFooter';
import { StoreAppCard } from '../../components/store/StoreAppCard';
import { BrandLogo } from '../../components/ui/BrandLogo';
import { StoreAppItem, webApi } from '../../lib/web-api';
import { formatDownloads, formatFileSize } from '../../lib/format-store';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  Download01Icon,
  StarIcon,
  CheckmarkBadge01Icon,
  SmartPhone01Icon,
  ArrowRight01Icon,
} from '@hugeicons/core-free-icons';

export default function StoreCatalogPage() {
  const [apps, setApps] = useState<StoreAppItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [category, setCategory] = useState<string>('ALL');

  useEffect(() => {
    let mounted = true;
    webApi
      .listStoreApps()
      .then((data) => {
        if (mounted) setApps(data || []);
      })
      .catch((err) => {
        if (mounted) setError(err?.message || 'Unable to load store');
      })
      .finally(() => {
        if (mounted) setLoading(false);
      });
    return () => {
      mounted = false;
    };
  }, []);

  const categories = Array.from(new Set(apps.map((a) => a.category))).filter(Boolean);
  const visibleApps =
    category === 'ALL' ? apps : apps.filter((a) => a.category === category);
  const featured = apps.find((a) => a.isFeatured) || apps[0] || null;
  const featuredArtifact =
    featured?.latestRelease?.artifacts.find((a) => a.abi === 'arm64-v8a') ||
    featured?.latestRelease?.artifacts[0] ||
    null;

  return (
    <div className="min-h-screen flex flex-col bg-background">
      <SiteNavbar />

      <main className="flex-1 max-w-6xl w-full mx-auto px-4 sm:px-6 lg:px-8 py-10 sm:py-14 space-y-10">
        <div className="flex flex-col sm:flex-row sm:items-end justify-between gap-4">
          <h1 className="font-display text-[32px] sm:text-[38px] font-extrabold tracking-[-0.03em] text-foreground leading-none">
            Acedex Store
          </h1>

          {categories.length > 1 && (
            <div className="flex items-center gap-1.5 overflow-x-auto pb-1">
              <button
                type="button"
                onClick={() => setCategory('ALL')}
                className={`px-3.5 py-1.5 rounded-full text-[13px] font-semibold border transition-colors ${
                  category === 'ALL'
                    ? 'bg-[#036D3D] dark:bg-[#0A874E] text-white border-transparent'
                    : 'bg-card text-muted-foreground border-border hover:text-foreground'
                }`}
              >
                All
              </button>
              {categories.map((cat) => (
                <button
                  key={cat}
                  type="button"
                  onClick={() => setCategory(cat)}
                  className={`px-3.5 py-1.5 rounded-full text-[13px] font-semibold border transition-colors whitespace-nowrap ${
                    category === cat
                      ? 'bg-[#036D3D] dark:bg-[#0A874E] text-white border-transparent'
                      : 'bg-card text-muted-foreground border-border hover:text-foreground'
                  }`}
                >
                  {cat}
                </button>
              ))}
            </div>
          )}
        </div>

        {loading && (
          <div className="space-y-6">
            <div className="h-56 rounded-3xl border border-border bg-card animate-pulse" />
            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-5">
              <div className="h-40 rounded-2xl border border-border bg-card animate-pulse" />
              <div className="h-40 rounded-2xl border border-border bg-card animate-pulse" />
            </div>
          </div>
        )}

        {!loading && error && (
          <div className="rounded-2xl border border-border bg-card p-8 text-center space-y-3">
            <p className="text-[14px] text-muted-foreground">{error}</p>
            <button
              type="button"
              onClick={() => window.location.reload()}
              className="px-4 py-2 rounded-full border border-border bg-background text-[13px] font-semibold text-foreground hover:bg-secondary transition-colors"
            >
              Retry
            </button>
          </div>
        )}

        {!loading && !error && apps.length === 0 && (
          <div className="rounded-2xl border border-border bg-card p-12 text-center flex flex-col items-center gap-3">
            <HugeiconsIcon
              icon={SmartPhone01Icon}
              size={28}
              strokeWidth={1.6}
              className="text-muted-foreground"
            />
            <p className="text-[15px] font-semibold text-foreground">No apps published yet</p>
          </div>
        )}

        {!loading && !error && featured && (
          <>
            {/* Featured App Hero */}
            <section className="rounded-3xl border border-border bg-card overflow-hidden">
              <div className="grid grid-cols-1 lg:grid-cols-12">
                <div className="lg:col-span-7 p-6 sm:p-8 lg:p-10 flex flex-col justify-between gap-6">
                  <div className="flex items-start gap-5">
                    <div className="w-20 h-20 sm:w-24 sm:h-24 rounded-[22px] border border-border bg-secondary overflow-hidden shrink-0 flex items-center justify-center">
                      {featured.iconUrl ? (
                        <img
                          src={featured.iconUrl}
                          alt={featured.name}
                          className="w-full h-full object-cover"
                        />
                      ) : (
                        <BrandLogo className="w-14 h-14 rounded-[14px]" />
                      )}
                    </div>
                    <div className="min-w-0">
                      <h2 className="font-display text-[26px] sm:text-[32px] font-extrabold tracking-[-0.025em] text-foreground leading-tight">
                        {featured.name}
                      </h2>
                      <div className="mt-1 inline-flex items-center gap-1.5 text-[13.5px] font-semibold text-[#036D3D] dark:text-[#34D399]">
                        <span>{featured.developerName}</span>
                        <HugeiconsIcon icon={CheckmarkBadge01Icon} size={15} strokeWidth={2} />
                      </div>
                      <p className="mt-2.5 text-[14.5px] text-muted-foreground leading-relaxed max-w-xl">
                        {featured.shortDescription}
                      </p>
                    </div>
                  </div>

                  <div className="flex flex-wrap items-center gap-6 pt-2">
                    <div className="flex items-center gap-5 text-[13px]">
                      <div>
                        <div className="font-bold text-foreground inline-flex items-center gap-1">
                          <span>
                            {featured.ratingCount > 0 ? featured.ratingAverage.toFixed(1) : '—'}
                          </span>
                          <HugeiconsIcon
                            icon={StarIcon}
                            size={13}
                            className="text-amber-500 fill-amber-500"
                          />
                        </div>
                        <div className="text-[11.5px] text-muted-foreground">
                          {featured.ratingCount} reviews
                        </div>
                      </div>
                      <div className="h-7 w-px bg-border" />
                      <div>
                        <div className="font-bold text-foreground">
                          {formatDownloads(featured.downloadCount)}
                        </div>
                        <div className="text-[11.5px] text-muted-foreground">Downloads</div>
                      </div>
                      {featuredArtifact && (
                        <>
                          <div className="h-7 w-px bg-border" />
                          <div>
                            <div className="font-bold text-foreground">
                              {formatFileSize(featuredArtifact.fileSizeBytes)}
                            </div>
                            <div className="text-[11.5px] text-muted-foreground">
                              v{featured.latestRelease?.versionName}
                            </div>
                          </div>
                        </>
                      )}
                    </div>
                  </div>

                  <div className="flex flex-wrap items-center gap-3">
                    {featured.latestRelease && featuredArtifact ? (
                      <a
                        href={webApi.buildDownloadUrl(
                          featured.slug,
                          featured.latestRelease.id,
                          featuredArtifact.abi
                        )}
                        className="inline-flex items-center gap-2 px-6 py-2.5 rounded-full bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] dark:hover:bg-[#0C9C5B] text-white text-[14px] font-semibold transition-colors"
                      >
                        <HugeiconsIcon icon={Download01Icon} size={17} strokeWidth={2.2} />
                        <span>Download APK</span>
                      </a>
                    ) : null}
                    <Link
                      href={`/store/${featured.slug}`}
                      className="inline-flex items-center gap-1.5 px-5 py-2.5 rounded-full border border-border bg-background hover:bg-secondary text-foreground text-[14px] font-semibold transition-colors"
                    >
                      <span>View App</span>
                      <HugeiconsIcon icon={ArrowRight01Icon} size={15} strokeWidth={2} />
                    </Link>
                  </div>
                </div>

                {featured.bannerUrl ? (
                  <div className="lg:col-span-5 bg-secondary border-t lg:border-t-0 lg:border-l border-border">
                    <img
                      src={featured.bannerUrl}
                      alt={featured.name}
                      className="w-full h-56 lg:h-full object-cover"
                    />
                  </div>
                ) : featured.screenshots?.length > 0 ? (
                  <div className="lg:col-span-5 bg-secondary/50 border-t lg:border-t-0 lg:border-l border-border p-6 flex items-center justify-center gap-3 overflow-hidden">
                    {featured.screenshots.slice(0, 2).map((shot, idx) => (
                      <img
                        key={idx}
                        src={shot.url}
                        alt={shot.caption || featured.name}
                        className="h-56 w-auto rounded-2xl border border-border object-cover"
                      />
                    ))}
                  </div>
                ) : (
                  <div className="hidden lg:flex lg:col-span-5 bg-secondary/40 border-l border-border items-center justify-center p-10">
                    <BrandLogo className="w-28 h-28 rounded-[28px] opacity-90" />
                  </div>
                )}
              </div>
            </section>

            {/* All Apps Grid */}
            <section className="space-y-4">
              <div className="flex items-center justify-between">
                <h2 className="font-display text-[20px] font-bold text-foreground">Apps</h2>
                <span className="text-[12.5px] font-medium text-muted-foreground">
                  {visibleApps.length}
                </span>
              </div>
              <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-5">
                {visibleApps.map((app) => (
                  <StoreAppCard key={app.id} app={app} />
                ))}
              </div>
            </section>
          </>
        )}
      </main>

      <SiteFooter />
    </div>
  );
}
