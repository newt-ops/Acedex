'use client';

import React, { useCallback, useEffect, useState } from 'react';
import Link from 'next/link';
import { useParams } from 'next/navigation';
import { SiteNavbar } from '../../../components/layout/SiteNavbar';
import { SiteFooter } from '../../../components/layout/SiteFooter';
import { BrandLogo } from '../../../components/ui/BrandLogo';
import { StoreStars } from '../../../components/store/StoreStars';
import { useWebAuth } from '../../../context/WebAuthContext';
import {
  StoreAppItem,
  StoreReleaseItem,
  StoreReviewItem,
  webApi,
} from '../../../lib/web-api';
import {
  ABI_LABELS,
  formatAndroidVersion,
  formatDownloads,
  formatFileSize,
} from '../../../lib/format-store';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  ArrowLeft01Icon,
  Cancel01Icon,
  CheckmarkBadge01Icon,
  Copy01Icon,
  Download01Icon,
  QrCodeIcon,
  ShieldCheckIcon,
  StarIcon,
  ArrowDown01Icon,
  ArrowUp01Icon,
} from '@hugeicons/core-free-icons';

export default function StoreAppDetailPage() {
  const params = useParams();
  const slug = String(params?.slug || '');
  const { user, isAuthenticated } = useWebAuth();

  const [app, setApp] = useState<StoreAppItem | null>(null);
  const [releases, setReleases] = useState<StoreReleaseItem[]>([]);
  const [reviews, setReviews] = useState<StoreReviewItem[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);

  const [selectedAbi, setSelectedAbi] = useState<string>('');
  const [activeShot, setActiveShot] = useState<string | null>(null);
  const [showQr, setShowQr] = useState(false);
  const [showHistory, setShowHistory] = useState(false);
  const [copiedHash, setCopiedHash] = useState(false);

  // Review form
  const [rating, setRating] = useState(5);
  const [reviewTitle, setReviewTitle] = useState('');
  const [reviewComment, setReviewComment] = useState('');
  const [submittingReview, setSubmittingReview] = useState(false);
  const [reviewError, setReviewError] = useState<string | null>(null);
  const [reviewSaved, setReviewSaved] = useState(false);

  const loadData = useCallback(async () => {
    if (!slug) return;
    setLoading(true);
    setError(null);
    try {
      const [detail, reviewData] = await Promise.all([
        webApi.getStoreApp(slug),
        webApi.listStoreReviews(slug),
      ]);
      setApp(detail.app);
      setReleases(detail.releases || []);
      setReviews(reviewData.reviews || []);
      const latest = detail.releases?.[0];
      if (latest?.artifacts?.length) {
        const preferred =
          latest.artifacts.find((a) => a.abi === 'arm64-v8a') ||
          latest.artifacts.find((a) => a.abi === 'universal') ||
          latest.artifacts[0];
        setSelectedAbi(preferred.abi);
      }
    } catch (err: any) {
      setError(err?.message || 'App not found');
    } finally {
      setLoading(false);
    }
  }, [slug]);

  useEffect(() => {
    loadData();
  }, [loadData]);

  const latestRelease = releases[0] || app?.latestRelease || null;
  const historyReleases = releases.slice(1, 5);
  const selectedArtifact =
    latestRelease?.artifacts.find((a) => a.abi === selectedAbi) ||
    latestRelease?.artifacts[0] ||
    null;

  const pageUrl =
    typeof window !== 'undefined' ? window.location.href : `https://acedex.vercel.app/store/${slug}`;

  const handleCopySha = async () => {
    if (!selectedArtifact?.sha256) return;
    await navigator.clipboard.writeText(selectedArtifact.sha256).catch(() => {});
    setCopiedHash(true);
    setTimeout(() => setCopiedHash(false), 1800);
  };

  const handleReviewSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!reviewComment.trim()) {
      setReviewError('Write a brief review.');
      return;
    }
    setSubmittingReview(true);
    setReviewError(null);
    setReviewSaved(false);
    try {
      await webApi.submitStoreReview(slug, {
        rating,
        title: reviewTitle.trim(),
        comment: reviewComment.trim(),
        appVersionName: latestRelease?.versionName,
      });
      setReviewTitle('');
      setReviewComment('');
      setReviewSaved(true);
      await loadData();
    } catch (err: any) {
      setReviewError(err?.message || 'Could not submit review');
    } finally {
      setSubmittingReview(false);
    }
  };

  return (
    <div className="min-h-screen flex flex-col bg-background">
      <SiteNavbar />

      <main className="flex-1 max-w-5xl w-full mx-auto px-4 sm:px-6 lg:px-8 py-8 sm:py-12 space-y-10">
        <Link
          href="/store"
          className="inline-flex items-center gap-1.5 text-[13.5px] font-semibold text-muted-foreground hover:text-foreground transition-colors"
        >
          <HugeiconsIcon icon={ArrowLeft01Icon} size={16} strokeWidth={2} />
          <span>Store</span>
        </Link>

        {loading && (
          <div className="space-y-6">
            <div className="h-36 rounded-2xl border border-border bg-card animate-pulse" />
            <div className="h-64 rounded-2xl border border-border bg-card animate-pulse" />
          </div>
        )}

        {!loading && (error || !app) && (
          <div className="rounded-2xl border border-border bg-card p-10 text-center space-y-3">
            <p className="text-[15px] font-semibold text-foreground">{error || 'App not found'}</p>
            <Link
              href="/store"
              className="inline-flex px-4 py-2 rounded-full border border-border text-[13px] font-semibold hover:bg-secondary"
            >
              Back to Store
            </Link>
          </div>
        )}

        {!loading && app && (
          <>
            {/* App Header (Play Store Style) */}
            <section className="space-y-6">
              <div className="flex flex-col sm:flex-row sm:items-center gap-5 sm:gap-7">
                <div className="w-24 h-24 sm:w-28 sm:h-28 rounded-[26px] border border-border bg-secondary overflow-hidden shrink-0 flex items-center justify-center">
                  {app.iconUrl ? (
                    <img src={app.iconUrl} alt={app.name} className="w-full h-full object-cover" />
                  ) : (
                    <BrandLogo className="w-16 h-16 rounded-[16px]" />
                  )}
                </div>

                <div className="flex-1 min-w-0 space-y-1.5">
                  <h1 className="font-display text-[28px] sm:text-[36px] font-extrabold tracking-[-0.03em] text-foreground leading-tight">
                    {app.name}
                  </h1>
                  <div className="flex flex-wrap items-center gap-x-3 gap-y-1 text-[13.5px]">
                    <span className="inline-flex items-center gap-1 font-semibold text-[#036D3D] dark:text-[#34D399]">
                      {app.developerName}
                      <HugeiconsIcon icon={CheckmarkBadge01Icon} size={15} strokeWidth={2} />
                    </span>
                    <span className="text-muted-foreground">·</span>
                    <span className="text-muted-foreground font-medium">{app.category}</span>
                  </div>
                  <p className="text-[14.5px] text-muted-foreground max-w-2xl">
                    {app.shortDescription}
                  </p>
                </div>
              </div>

              {/* Metrics Strip */}
              <div className="grid grid-cols-2 sm:grid-cols-4 gap-3 rounded-2xl border border-border bg-card p-4">
                <div className="text-center">
                  <div className="text-[16px] font-bold text-foreground inline-flex items-center gap-1">
                    {app.ratingCount > 0 ? app.ratingAverage.toFixed(1) : '—'}
                    <HugeiconsIcon icon={StarIcon} size={14} className="text-amber-500 fill-amber-500" />
                  </div>
                  <div className="text-[12px] text-muted-foreground">{app.ratingCount} reviews</div>
                </div>
                <div className="text-center sm:border-l border-border">
                  <div className="text-[16px] font-bold text-foreground">
                    {formatFileSize(selectedArtifact?.fileSizeBytes)}
                  </div>
                  <div className="text-[12px] text-muted-foreground">
                    {latestRelease ? `v${latestRelease.versionName}` : '—'}
                  </div>
                </div>
                <div className="text-center sm:border-l border-border">
                  <div className="text-[16px] font-bold text-foreground">
                    {formatDownloads(app.downloadCount)}
                  </div>
                  <div className="text-[12px] text-muted-foreground">Downloads</div>
                </div>
                <div className="text-center sm:border-l border-border">
                  <div className="text-[16px] font-bold text-foreground">
                    {formatAndroidVersion(app.minAndroidSdk)}
                  </div>
                  <div className="text-[12px] text-muted-foreground">Android</div>
                </div>
              </div>

              {/* Download Actions */}
              <div className="flex flex-wrap items-center gap-3">
                {latestRelease && selectedArtifact ? (
                  <a
                    href={webApi.buildDownloadUrl(app.slug, latestRelease.id, selectedArtifact.abi)}
                    className="inline-flex items-center justify-center gap-2 px-7 py-3 rounded-full bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] dark:hover:bg-[#0C9C5B] text-white text-[14.5px] font-semibold transition-colors"
                  >
                    <HugeiconsIcon icon={Download01Icon} size={18} strokeWidth={2.2} />
                    <span>
                      Download · {formatFileSize(selectedArtifact.fileSizeBytes)}
                    </span>
                  </a>
                ) : (
                  <span className="inline-flex items-center px-6 py-3 rounded-full border border-border bg-secondary text-[14px] font-semibold text-muted-foreground">
                    Coming soon
                  </span>
                )}

                {latestRelease && latestRelease.artifacts.length > 1 && (
                  <select
                    aria-label="Select device architecture"
                    value={selectedAbi}
                    onChange={(e) => setSelectedAbi(e.target.value)}
                    className="px-4 py-3 rounded-full border border-border bg-card text-[13px] font-semibold text-foreground focus:outline-none focus:border-[#036D3D]"
                  >
                    {latestRelease.artifacts.map((art) => (
                      <option key={art.abi} value={art.abi}>
                        {ABI_LABELS[art.abi] || art.abi} ({formatFileSize(art.fileSizeBytes)})
                      </option>
                    ))}
                  </select>
                )}

                <button
                  type="button"
                  onClick={() => setShowQr(true)}
                  aria-label="Open phone download QR code"
                  className="inline-flex items-center gap-2 px-4 py-3 rounded-full border border-border bg-card hover:bg-secondary text-[13.5px] font-semibold text-foreground transition-colors"
                >
                  <HugeiconsIcon icon={QrCodeIcon} size={17} strokeWidth={2} />
                  <span>QR</span>
                </button>

                {selectedArtifact?.sha256 && (
                  <button
                    type="button"
                    onClick={handleCopySha}
                    title={`SHA-256: ${selectedArtifact.sha256}`}
                    className="inline-flex items-center gap-1.5 px-3.5 py-2.5 rounded-full border border-border bg-card hover:bg-secondary text-[12px] font-mono text-muted-foreground hover:text-foreground transition-colors"
                  >
                    <HugeiconsIcon icon={copiedHash ? ShieldCheckIcon : Copy01Icon} size={14} />
                    <span>{copiedHash ? 'Copied' : 'SHA-256'}</span>
                  </button>
                )}
              </div>
            </section>

            {/* Screenshots Carousel */}
            {app.screenshots && app.screenshots.length > 0 && (
              <section className="space-y-3">
                <h2 className="font-display text-[19px] font-bold text-foreground">Preview</h2>
                <div className="flex gap-3.5 overflow-x-auto pb-2 snap-x">
                  {app.screenshots.map((shot, idx) => (
                    <button
                      key={idx}
                      type="button"
                      onClick={() => setActiveShot(shot.url)}
                      className="shrink-0 snap-start rounded-2xl overflow-hidden border border-border bg-card hover:opacity-95 transition-opacity"
                    >
                      <img
                        src={shot.url}
                        alt={shot.caption || `${app.name} screenshot ${idx + 1}`}
                        className="h-72 sm:h-80 w-auto object-cover"
                      />
                    </button>
                  ))}
                </div>
              </section>
            )}

            {/* What's New */}
            {latestRelease && (
              <section className="rounded-2xl border border-border bg-card p-6 space-y-2.5">
                <div className="flex items-center justify-between gap-3">
                  <h2 className="font-display text-[18px] font-bold text-foreground">
                    What&apos;s new
                  </h2>
                  <span className="font-mono text-[12px] font-semibold text-muted-foreground">
                    v{latestRelease.versionName} ({latestRelease.versionCode})
                  </span>
                </div>
                <p className="text-[14px] leading-relaxed text-muted-foreground whitespace-pre-line">
                  {latestRelease.releaseNotes || 'Performance improvements and bug fixes.'}
                </p>
              </section>
            )}

            {/* About */}
            <section className="space-y-3">
              <h2 className="font-display text-[19px] font-bold text-foreground">About</h2>
              <p className="text-[14.5px] leading-relaxed text-muted-foreground whitespace-pre-line max-w-3xl">
                {app.fullDescription}
              </p>
              <div className="flex flex-wrap gap-2 pt-1 text-[12px] text-muted-foreground">
                <span className="font-mono">{app.packageName}</span>
                {app.privacyUrl && (
                  <>
                    <span>·</span>
                    <a href={app.privacyUrl} className="hover:text-foreground">
                      Privacy
                    </a>
                  </>
                )}
                {app.termsUrl && (
                  <>
                    <span>·</span>
                    <a href={app.termsUrl} className="hover:text-foreground">
                      Terms
                    </a>
                  </>
                )}
              </div>
            </section>

            {/* Version History (latest 4 previous versions; main release shown above) */}
            {historyReleases.length > 0 && (
              <section className="rounded-2xl border border-border bg-card overflow-hidden">
                <button
                  type="button"
                  onClick={() => setShowHistory((s) => !s)}
                  className="w-full px-6 py-4 flex items-center justify-between text-left hover:bg-secondary/40 transition-colors"
                >
                  <span className="font-display text-[16px] font-bold text-foreground">
                    Version history ({historyReleases.length})
                  </span>
                  <HugeiconsIcon
                    icon={showHistory ? ArrowUp01Icon : ArrowDown01Icon}
                    size={18}
                    className="text-muted-foreground"
                  />
                </button>
                {showHistory && (
                  <div className="border-t border-border divide-y divide-border">
                    {historyReleases.map((rel) => {
                      const art = rel.artifacts[0];
                      return (
                        <div
                          key={rel.id}
                          className="px-6 py-3.5 flex flex-wrap items-center justify-between gap-3"
                        >
                          <div className="min-w-0">
                            <div className="text-[14px] font-semibold text-foreground">
                              v{rel.versionName}{' '}
                              <span className="font-mono text-[12px] font-normal text-muted-foreground">
                                ({rel.versionCode})
                              </span>
                            </div>
                            <div className="text-[12.5px] text-muted-foreground">
                              {rel.publishedAt
                                ? new Date(rel.publishedAt).toLocaleDateString()
                                : '—'}
                              {art ? ` · ${formatFileSize(art.fileSizeBytes)}` : ''}
                            </div>
                          </div>
                          {art && (
                            <a
                              href={webApi.buildDownloadUrl(app.slug, rel.id, art.abi)}
                              className="px-3.5 py-1.5 rounded-full border border-border text-[12.5px] font-semibold text-foreground hover:bg-secondary transition-colors"
                            >
                              Download
                            </a>
                          )}
                        </div>
                      );
                    })}
                  </div>
                )}
              </section>
            )}

            {/* Ratings & Reviews */}
            <section className="space-y-6 pt-2 border-t border-border">
              <div className="flex flex-col md:flex-row md:items-center justify-between gap-6">
                <div className="flex items-center gap-6">
                  <div>
                    <div className="font-display text-[44px] font-extrabold leading-none text-foreground">
                      {app.ratingCount > 0 ? app.ratingAverage.toFixed(1) : '—'}
                    </div>
                    <div className="mt-1.5">
                      <StoreStars value={app.ratingAverage} size={14} />
                    </div>
                    <div className="mt-1 text-[12px] text-muted-foreground">
                      {app.ratingCount} reviews
                    </div>
                  </div>
                  <div className="w-44 sm:w-56 space-y-1.5">
                    {[5, 4, 3, 2, 1].map((star) => {
                      const count = Number(app.ratingDistribution?.[String(star)] || 0);
                      const pct = app.ratingCount > 0 ? (count / app.ratingCount) * 100 : 0;
                      return (
                        <div key={star} className="flex items-center gap-2 text-[11.5px] text-muted-foreground">
                          <span className="w-3 text-right">{star}</span>
                          <div className="flex-1 h-2 rounded-full bg-secondary overflow-hidden">
                            <div
                              className="h-full rounded-full bg-[#036D3D] dark:bg-[#34D399]"
                              style={{ width: `${pct}%` }}
                            />
                          </div>
                        </div>
                      );
                    })}
                  </div>
                </div>
              </div>

              {/* Write a review (Phone + PIN authenticated students) */}
              <div className="rounded-2xl border border-border bg-card p-5">
                {!isAuthenticated ? (
                  <div className="flex flex-wrap items-center justify-between gap-3">
                    <span className="text-[13.5px] text-muted-foreground">
                      Sign in with your phone &amp; PIN to rate
                    </span>
                    <Link
                      href={`/login?next=${encodeURIComponent(`/store/${app.slug}`)}`}
                      className="px-4 py-2 rounded-full bg-[#036D3D] dark:bg-[#0A874E] text-white text-[13px] font-semibold hover:bg-[#02532E] transition-colors"
                    >
                      Sign in
                    </Link>
                  </div>
                ) : (
                  <form onSubmit={handleReviewSubmit} className="space-y-3">
                    <div className="flex items-center justify-between gap-3">
                      <span className="text-[13.5px] font-semibold text-foreground">
                        {user?.displayName}
                      </span>
                      <StoreStars value={rating} size={20} interactive onChange={setRating} />
                    </div>
                    <input
                      type="text"
                      placeholder="Title (optional)"
                      maxLength={100}
                      value={reviewTitle}
                      onChange={(e) => setReviewTitle(e.target.value)}
                      className="w-full rounded-xl border border-border bg-background px-3.5 py-2 text-[13.5px] text-foreground focus:outline-none focus:border-[#036D3D]"
                    />
                    <textarea
                      rows={3}
                      placeholder="Share your experience"
                      maxLength={1000}
                      value={reviewComment}
                      onChange={(e) => setReviewComment(e.target.value)}
                      className="w-full rounded-xl border border-border bg-background px-3.5 py-2 text-[13.5px] text-foreground focus:outline-none focus:border-[#036D3D]"
                    />
                    {reviewError && (
                      <p className="text-[12.5px] text-rose-600 dark:text-rose-400">{reviewError}</p>
                    )}
                    {reviewSaved && (
                      <p className="text-[12.5px] text-[#036D3D] dark:text-[#34D399]">Review saved</p>
                    )}
                    <button
                      type="submit"
                      disabled={submittingReview}
                      className="px-5 py-2 rounded-full bg-[#036D3D] dark:bg-[#0A874E] disabled:opacity-60 text-white text-[13px] font-semibold"
                    >
                      {submittingReview ? 'Saving...' : 'Submit'}
                    </button>
                  </form>
                )}
              </div>

              {/* Reviews List */}
              {reviews.length === 0 ? (
                <p className="text-[13.5px] text-muted-foreground">No reviews yet</p>
              ) : (
                <div className="space-y-4">
                  {reviews.map((rev) => (
                    <article key={rev.id} className="rounded-2xl border border-border bg-card p-5 space-y-2">
                      <div className="flex items-center justify-between gap-2">
                        <span className="text-[14px] font-semibold text-foreground">
                          {rev.authorName}
                        </span>
                        <span className="text-[12px] text-muted-foreground">
                          {new Date(rev.createdAt).toLocaleDateString()}
                        </span>
                      </div>
                      <StoreStars value={rev.rating} size={13} />
                      {rev.title && (
                        <h3 className="text-[14px] font-semibold text-foreground">{rev.title}</h3>
                      )}
                      <p className="text-[13.5px] text-muted-foreground leading-relaxed">
                        {rev.comment}
                      </p>
                      {rev.adminReply && (
                        <div className="mt-2 pt-2.5 pl-3 border-l-2 border-[#036D3D] dark:border-[#34D399] space-y-1">
                          <div className="text-[12px] font-semibold text-[#036D3D] dark:text-[#34D399]">
                            {app.developerName}
                          </div>
                          <p className="text-[13px] text-muted-foreground">{rev.adminReply}</p>
                        </div>
                      )}
                    </article>
                  ))}
                </div>
              )}
            </section>
          </>
        )}
      </main>

      {/* Screenshot Lightbox */}
      {activeShot && (
        <div
          className="fixed inset-0 z-50 bg-black/80 flex items-center justify-center p-4"
          onClick={() => setActiveShot(null)}
        >
          <button
            type="button"
            aria-label="Close preview"
            onClick={() => setActiveShot(null)}
            className="absolute top-4 right-4 w-10 h-10 rounded-full bg-white/15 text-white flex items-center justify-center"
          >
            <HugeiconsIcon icon={Cancel01Icon} size={20} />
          </button>
          <img
            src={activeShot}
            alt="Screenshot preview"
            className="max-h-[90vh] max-w-[92vw] rounded-2xl object-contain"
            onClick={(e) => e.stopPropagation()}
          />
        </div>
      )}

      {/* QR Download Modal */}
      {showQr && app && (
        <div
          className="fixed inset-0 z-50 bg-black/60 flex items-center justify-center p-4"
          onClick={() => setShowQr(false)}
        >
          <div
            className="w-full max-w-xs rounded-2xl border border-border bg-card p-6 text-center space-y-4"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between">
              <h3 className="font-display text-[17px] font-bold text-foreground">
                {app.name}
              </h3>
              <button
                type="button"
                aria-label="Close QR modal"
                onClick={() => setShowQr(false)}
                className="w-8 h-8 rounded-full hover:bg-secondary flex items-center justify-center text-muted-foreground"
              >
                <HugeiconsIcon icon={Cancel01Icon} size={17} />
              </button>
            </div>
            <div className="inline-flex p-3 rounded-2xl bg-white border border-border">
              <img
                src={`https://api.qrserver.com/v1/create-qr-code/?size=200x200&data=${encodeURIComponent(pageUrl)}`}
                alt="Download QR code"
                className="w-44 h-44"
              />
            </div>
            <button
              type="button"
              onClick={() => navigator.clipboard.writeText(pageUrl).catch(() => {})}
              className="w-full py-2.5 rounded-full border border-border text-[13px] font-semibold text-foreground hover:bg-secondary transition-colors"
            >
              Copy link
            </button>
          </div>
        </div>
      )}

      <SiteFooter />
    </div>
  );
}
