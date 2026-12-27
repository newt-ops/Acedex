import crypto from 'crypto';
import mongoose, { Types } from 'mongoose';
import {
  CreateStoreAppInput,
  CreateStoreReleaseInput,
  CreateStoreReviewInput,
  ModerateStoreReviewInput,
  StoreAbi,
  StoreAnalyticsSummary,
  StoreAppDTO,
  StoreArtifact,
  StoreCheckUpdateResponse,
  StoreReleaseChannel,
  StoreReleaseDTO,
  StoreReviewDTO,
  UpdateStoreAppInput,
  UpdateStoreReleaseInput,
} from '@acedex/contracts';
import { env } from '../../config/env';
import { BadRequestError, ConflictError, NotFoundError } from '../../common/errors/app-error';
import { AuditService } from '../audit/audit.service';
import { IStoreApp, StoreAppModel } from './models/store-app.model';
import { IStoreRelease, StoreReleaseModel } from './models/store-release.model';
import { IStoreReview, StoreReviewModel } from './models/store-review.model';
import { DownloadSource, StoreDownloadEventModel } from './models/store-download-event.model';
import { R2StorageService } from './services/r2-storage.service';

export const MAX_RETAINED_RELEASES_PER_APP = 5;

export function formatBytesCompact(bytes: number): string {
  if (!Number.isFinite(bytes) || bytes <= 0) return '0 B';
  if (bytes >= 1024 * 1024) return `${(bytes / (1024 * 1024)).toFixed(1)} MB`;
  if (bytes >= 1024) return `${Math.round(bytes / 1024)} KB`;
  return `${bytes} B`;
}

export function selectRecommendedArtifact(
  artifacts: StoreArtifact[],
  requestedAbi?: string | null
): StoreArtifact | null {
  if (!artifacts || artifacts.length === 0) return null;
  if (requestedAbi) {
    const exact = artifacts.find((a) => a.abi === requestedAbi);
    if (exact) return exact;
  }
  const preference: StoreAbi[] = ['arm64-v8a', 'universal', 'armeabi-v7a', 'x86_64'];
  for (const abi of preference) {
    const match = artifacts.find((a) => a.abi === abi);
    if (match) return match;
  }
  return artifacts[0];
}

export function evaluateForceUpdate(
  currentVersionCode: number,
  latestRelease: Pick<IStoreRelease, 'versionCode' | 'forceUpdate' | 'minSupportedVersionCode'>
): boolean {
  if (latestRelease.versionCode <= currentVersionCode) return false;
  if (latestRelease.forceUpdate) return true;
  if (
    typeof latestRelease.minSupportedVersionCode === 'number' &&
    currentVersionCode < latestRelease.minSupportedVersionCode
  ) {
    return true;
  }
  return false;
}

function mapRelease(doc: IStoreRelease): StoreReleaseDTO {
  return {
    id: doc._id.toString(),
    appId: doc.appId.toString(),
    appSlug: doc.appSlug,
    versionName: doc.versionName,
    versionCode: doc.versionCode,
    channel: doc.channel,
    releaseNotes: doc.releaseNotes || '',
    status: doc.status,
    forceUpdate: Boolean(doc.forceUpdate),
    minSupportedVersionCode: doc.minSupportedVersionCode ?? null,
    rolloutPercent: doc.rolloutPercent ?? 100,
    artifacts: (doc.artifacts || []).map((a) => ({
      abi: a.abi,
      downloadUrl: a.downloadUrl,
      storageProvider: a.storageProvider || 'external_url',
      objectKey: a.objectKey,
      fileSizeBytes: a.fileSizeBytes,
      sha256: a.sha256 || '',
    })),
    downloadCount: doc.downloadCount || 0,
    publishedAt: doc.publishedAt ? doc.publishedAt.toISOString() : null,
    createdAt: doc.createdAt.toISOString(),
    updatedAt: doc.updatedAt.toISOString(),
  };
}

function mapApp(doc: IStoreApp, latestRelease?: IStoreRelease | null): StoreAppDTO {
  return {
    id: doc._id.toString(),
    slug: doc.slug,
    name: doc.name,
    shortDescription: doc.shortDescription,
    fullDescription: doc.fullDescription,
    packageName: doc.packageName,
    category: doc.category,
    developerName: doc.developerName,
    supportEmail: doc.supportEmail,
    privacyUrl: doc.privacyUrl,
    termsUrl: doc.termsUrl,
    websiteUrl: doc.websiteUrl,
    iconUrl: doc.iconUrl,
    iconPublicId: doc.iconPublicId,
    bannerUrl: doc.bannerUrl,
    bannerPublicId: doc.bannerPublicId,
    screenshots: (doc.screenshots || []).sort((a, b) => (a.order ?? 0) - (b.order ?? 0)),
    tags: doc.tags || [],
    minAndroidSdk: doc.minAndroidSdk || 24,
    status: doc.status,
    isFeatured: Boolean(doc.isFeatured),
    downloadCount: doc.downloadCount || 0,
    ratingAverage: Number((doc.ratingAverage || 0).toFixed(2)),
    ratingCount: doc.ratingCount || 0,
    ratingDistribution: {
      1: doc.ratingDistribution?.[1] || 0,
      2: doc.ratingDistribution?.[2] || 0,
      3: doc.ratingDistribution?.[3] || 0,
      4: doc.ratingDistribution?.[4] || 0,
      5: doc.ratingDistribution?.[5] || 0,
    },
    latestReleaseId: doc.latestReleaseId ? doc.latestReleaseId.toString() : null,
    latestRelease: latestRelease ? mapRelease(latestRelease) : null,
    createdAt: doc.createdAt.toISOString(),
    updatedAt: doc.updatedAt.toISOString(),
  };
}

function mapReview(doc: IStoreReview): StoreReviewDTO {
  return {
    id: doc._id.toString(),
    appId: doc.appId.toString(),
    appSlug: doc.appSlug,
    userId: doc.userId?.toString(),
    authorName: doc.authorName,
    rating: doc.rating,
    title: doc.title || '',
    comment: doc.comment,
    appVersionName: doc.appVersionName,
    status: doc.status,
    adminReply: doc.adminReply,
    adminRepliedAt: doc.adminRepliedAt ? doc.adminRepliedAt.toISOString() : null,
    createdAt: doc.createdAt.toISOString(),
    updatedAt: doc.updatedAt.toISOString(),
  };
}

function buildStorePageUrl(slug: string): string {
  const base = (env.PUBLIC_WEB_URL || 'https://acedex.vercel.app').replace(/\/+$/, '');
  return `${base}/store/${slug}`;
}

export class StoreService {
  // ─── Internal Helpers ──────────────────────────────────────────────────────

  private static async syncLatestRelease(appId: Types.ObjectId | string): Promise<void> {
    const latest = await StoreReleaseModel.findOne({
      appId,
      channel: 'production',
      status: 'published',
    }).sort({ versionCode: -1 });

    await StoreAppModel.findByIdAndUpdate(appId, {
      latestReleaseId: latest ? latest._id : null,
    });
  }

  private static async deleteReleaseArtifactsFromR2(artifacts: StoreArtifact[] = []): Promise<string[]> {
    if (!R2StorageService.isConfigured()) return [];
    const deletedKeys: string[] = [];
    for (const art of artifacts) {
      if (art.storageProvider === 'r2' && art.objectKey) {
        try {
          const ok = await R2StorageService.deleteObject(art.objectKey);
          if (ok) deletedKeys.push(art.objectKey);
        } catch (err) {
          console.warn(`[StoreService] Failed to delete R2 object ${art.objectKey}:`, err);
        }
      }
    }
    return deletedKeys;
  }

  /**
   * Keeps only the latest [keepCount] releases per app (across all channels:
   * production, beta, alpha), deleting older APK binaries from Cloudflare R2
   * and removing their release records from MongoDB to minimize storage usage.
   */
  public static async pruneOldReleases(
    appId: Types.ObjectId | string,
    keepCount = MAX_RETAINED_RELEASES_PER_APP,
    adminUserId?: string
  ): Promise<{ prunedCount: number; deletedObjectKeys: string[] }> {
    const safeKeep = Math.max(1, keepCount);
    const app = await StoreAppModel.findById(appId);
    if (!app) return { prunedCount: 0, deletedObjectKeys: [] };

    const allReleases = await StoreReleaseModel.find({ appId: app._id }).sort({
      versionCode: -1,
      createdAt: -1,
    });

    if (allReleases.length <= safeKeep) {
      return { prunedCount: 0, deletedObjectKeys: [] };
    }

    const latestIdStr = app.latestReleaseId ? app.latestReleaseId.toString() : null;
    const toPrune = allReleases
      .slice(safeKeep)
      .filter((rel) => rel._id.toString() !== latestIdStr);

    const deletedObjectKeys: string[] = [];
    let prunedCount = 0;

    for (const rel of toPrune) {
      const removedKeys = await this.deleteReleaseArtifactsFromR2(rel.artifacts || []);
      deletedObjectKeys.push(...removedKeys);
      await StoreReleaseModel.deleteOne({ _id: rel._id });
      prunedCount += 1;

      if (adminUserId) {
        await AuditService.record({
          userId: adminUserId,
          action: 'STORE_RELEASE_PRUNED',
          resource: 'store_releases',
          resourceId: rel._id.toString(),
          details: {
            appSlug: app.slug,
            versionName: rel.versionName,
            versionCode: rel.versionCode,
            channel: rel.channel,
            deletedObjectKeys: removedKeys,
          },
        });
      }
    }

    return { prunedCount, deletedObjectKeys };
  }

  private static async recomputeRatings(appId: Types.ObjectId | string): Promise<void> {
    const objectId = typeof appId === 'string' ? new Types.ObjectId(appId) : appId;
    const rows = await StoreReviewModel.aggregate<{ _id: number; count: number }>([
      { $match: { appId: objectId, status: 'published' } },
      { $group: { _id: '$rating', count: { $sum: 1 } } },
    ]);

    const dist = { 1: 0, 2: 0, 3: 0, 4: 0, 5: 0 };
    let total = 0;
    let weighted = 0;

    for (const row of rows) {
      const star = row._id as 1 | 2 | 3 | 4 | 5;
      if (star >= 1 && star <= 5) {
        dist[star] = row.count;
        total += row.count;
        weighted += star * row.count;
      }
    }

    const avg = total > 0 ? Math.round((weighted / total) * 100) / 100 : 0;
    await StoreAppModel.findByIdAndUpdate(objectId, {
      ratingAverage: avg,
      ratingCount: total,
      ratingDistribution: dist,
    });
  }

  private static async findAppByIdOrSlug(idOrSlug: string): Promise<IStoreApp> {
    const app = mongoose.isValidObjectId(idOrSlug)
      ? await StoreAppModel.findById(idOrSlug)
      : await StoreAppModel.findOne({ slug: idOrSlug.toLowerCase().trim() });
    if (!app) {
      throw new NotFoundError(`Store app '${idOrSlug}' not found`);
    }
    return app;
  }

  // ─── Public Store Queries ──────────────────────────────────────────────────

  public static async listPublicApps(category?: string): Promise<StoreAppDTO[]> {
    const query: Record<string, unknown> = { status: 'published' };
    if (category && category !== 'ALL') {
      query.category = category;
    }
    const apps = await StoreAppModel.find(query).sort({ isFeatured: -1, downloadCount: -1, createdAt: 1 });
    const releaseIds = apps
      .map((a) => a.latestReleaseId)
      .filter((id): id is Types.ObjectId => Boolean(id));

    const releases =
      releaseIds.length > 0
        ? await StoreReleaseModel.find({ _id: { $in: releaseIds }, status: 'published' })
        : [];
    const releaseMap = new Map(releases.map((r) => [r._id.toString(), r]));

    return apps.map((app) =>
      mapApp(app, app.latestReleaseId ? releaseMap.get(app.latestReleaseId.toString()) : null)
    );
  }

  public static async getPublicAppBySlug(slug: string): Promise<{
    app: StoreAppDTO;
    releases: StoreReleaseDTO[];
  }> {
    const app = await StoreAppModel.findOne({
      slug: slug.toLowerCase().trim(),
      status: { $in: ['published', 'unlisted'] },
    });
    if (!app) {
      throw new NotFoundError(`App '${slug}' not found`);
    }

    const releases = await StoreReleaseModel.find({
      appId: app._id,
      channel: 'production',
      status: 'published',
    })
      .sort({ versionCode: -1 })
      .limit(MAX_RETAINED_RELEASES_PER_APP);

    const latest = releases[0] || null;
    return {
      app: mapApp(app, latest),
      releases: releases.map(mapRelease),
    };
  }

  public static async checkForUpdate(params: {
    slug: string;
    versionCode: number;
    abi?: string;
    channel?: StoreReleaseChannel;
  }): Promise<StoreCheckUpdateResponse> {
    const slug = params.slug.toLowerCase().trim();
    const channel: StoreReleaseChannel = params.channel || 'production';
    const storePageUrl = buildStorePageUrl(slug);

    const app = await StoreAppModel.findOne({
      slug,
      status: { $in: ['published', 'unlisted'] },
    });

    if (!app) {
      return {
        updateAvailable: false,
        forceUpdate: false,
        minSupportedVersionCode: null,
        storePageUrl,
        latestRelease: null,
        recommendedArtifact: null,
        notificationTitle: null,
        notificationBody: null,
      };
    }

    const latest = await StoreReleaseModel.findOne({
      appId: app._id,
      channel,
      status: 'published',
    }).sort({ versionCode: -1 });

    if (!latest) {
      return {
        updateAvailable: false,
        forceUpdate: false,
        minSupportedVersionCode: null,
        storePageUrl,
        latestRelease: null,
        recommendedArtifact: null,
        notificationTitle: null,
        notificationBody: null,
      };
    }

    const updateAvailable = latest.versionCode > params.versionCode;
    const forceUpdate = evaluateForceUpdate(params.versionCode, latest);
    const recommendedArtifact = selectRecommendedArtifact(latest.artifacts, params.abi);
    const sizeLabel = recommendedArtifact ? formatBytesCompact(recommendedArtifact.fileSizeBytes) : '';

    return {
      updateAvailable,
      forceUpdate,
      minSupportedVersionCode: latest.minSupportedVersionCode ?? null,
      storePageUrl,
      latestRelease: mapRelease(latest),
      recommendedArtifact,
      notificationTitle: updateAvailable
        ? `${app.name} v${latest.versionName} available`
        : null,
      notificationBody: updateAvailable
        ? sizeLabel
          ? `Tap to download the latest update (${sizeLabel}) from Acedex Store.`
          : `Tap to download the latest update from Acedex Store.`
        : null,
    };
  }

  public static async recordDownloadAndResolveUrl(params: {
    slug: string;
    releaseId: string;
    abi?: string;
    source?: DownloadSource;
    userId?: string | null;
    ip?: string;
    userAgent?: string;
  }): Promise<{ downloadUrl: string; artifact: StoreArtifact; release: StoreReleaseDTO }> {
    const app = await StoreAppModel.findOne({
      slug: params.slug.toLowerCase().trim(),
      status: { $in: ['published', 'unlisted'] },
    });
    if (!app) {
      throw new NotFoundError(`App '${params.slug}' not found`);
    }

    if (!mongoose.isValidObjectId(params.releaseId)) {
      throw new BadRequestError('Invalid releaseId');
    }

    const release = await StoreReleaseModel.findOne({
      _id: params.releaseId,
      appId: app._id,
      status: 'published',
    });
    if (!release) {
      throw new NotFoundError('Published release not found');
    }

    const artifact = selectRecommendedArtifact(release.artifacts, params.abi);
    if (!artifact) {
      throw new NotFoundError('No downloadable artifact found for this release');
    }

    const ipHash = crypto
      .createHash('sha256')
      .update(params.ip || 'unknown')
      .digest('hex')
      .slice(0, 24);

    // Deduplicate rapid repeat clicks from same IP within 10 minutes
    const tenMinAgo = new Date(Date.now() - 10 * 60 * 1000);
    const recent = await StoreDownloadEventModel.exists({
      releaseId: release._id,
      ipHash,
      createdAt: { $gte: tenMinAgo },
    });

    if (!recent) {
      await Promise.all([
        StoreDownloadEventModel.create({
          appId: app._id,
          releaseId: release._id,
          appSlug: app.slug,
          versionCode: release.versionCode,
          versionName: release.versionName,
          abi: artifact.abi,
          source: params.source || 'web_store',
          userId: params.userId && mongoose.isValidObjectId(params.userId)
            ? new Types.ObjectId(params.userId)
            : null,
          ipHash,
          userAgent: params.userAgent?.slice(0, 300),
        }),
        StoreAppModel.findByIdAndUpdate(app._id, { $inc: { downloadCount: 1 } }),
        StoreReleaseModel.findByIdAndUpdate(release._id, { $inc: { downloadCount: 1 } }),
      ]);
    }

    return {
      downloadUrl: artifact.downloadUrl,
      artifact,
      release: mapRelease(release),
    };
  }

  public static async listPublicReviews(
    slug: string,
    page = 1,
    limit = 20
  ): Promise<{ reviews: StoreReviewDTO[]; total: number; page: number; totalPages: number }> {
    const app = await StoreAppModel.findOne({ slug: slug.toLowerCase().trim() });
    if (!app) {
      throw new NotFoundError(`App '${slug}' not found`);
    }

    const safePage = Math.max(1, page);
    const safeLimit = Math.min(50, Math.max(1, limit));
    const filter = { appId: app._id, status: 'published' };

    const [reviews, total] = await Promise.all([
      StoreReviewModel.find(filter)
        .sort({ createdAt: -1 })
        .skip((safePage - 1) * safeLimit)
        .limit(safeLimit),
      StoreReviewModel.countDocuments(filter),
    ]);

    return {
      reviews: reviews.map(mapReview),
      total,
      page: safePage,
      totalPages: Math.max(1, Math.ceil(total / safeLimit)),
    };
  }

  public static async submitReview(params: {
    slug: string;
    userId: string;
    authorName: string;
    input: CreateStoreReviewInput;
  }): Promise<StoreReviewDTO> {
    const app = await StoreAppModel.findOne({
      slug: params.slug.toLowerCase().trim(),
      status: { $in: ['published', 'unlisted'] },
    });
    if (!app) {
      throw new NotFoundError(`App '${params.slug}' not found`);
    }

    const existing = await StoreReviewModel.findOne({
      appId: app._id,
      userId: params.userId,
    });

    let review: IStoreReview;
    if (existing) {
      existing.rating = params.input.rating;
      existing.title = params.input.title || '';
      existing.comment = params.input.comment;
      existing.authorName = params.authorName;
      if (params.input.appVersionName) existing.appVersionName = params.input.appVersionName;
      existing.status = 'published';
      review = await existing.save();
    } else {
      review = await StoreReviewModel.create({
        appId: app._id,
        appSlug: app.slug,
        userId: params.userId,
        authorName: params.authorName,
        rating: params.input.rating,
        title: params.input.title || '',
        comment: params.input.comment,
        appVersionName: params.input.appVersionName,
        status: 'published',
      });
    }

    await this.recomputeRatings(app._id);
    return mapReview(review);
  }

  // ─── Admin Console Management ──────────────────────────────────────────────

  public static async listAdminApps(): Promise<StoreAppDTO[]> {
    const apps = await StoreAppModel.find().sort({ isFeatured: -1, createdAt: -1 });
    const releaseIds = apps
      .map((a) => a.latestReleaseId)
      .filter((id): id is Types.ObjectId => Boolean(id));
    const releases =
      releaseIds.length > 0 ? await StoreReleaseModel.find({ _id: { $in: releaseIds } }) : [];
    const releaseMap = new Map(releases.map((r) => [r._id.toString(), r]));

    return apps.map((app) =>
      mapApp(app, app.latestReleaseId ? releaseMap.get(app.latestReleaseId.toString()) : null)
    );
  }

  public static async getAdminAppDetail(idOrSlug: string): Promise<{
    app: StoreAppDTO;
    releases: StoreReleaseDTO[];
  }> {
    const app = await this.findAppByIdOrSlug(idOrSlug);
    const releases = await StoreReleaseModel.find({ appId: app._id }).sort({ versionCode: -1 });
    const latest =
      releases.find((r) => r.channel === 'production' && r.status === 'published') || null;
    return {
      app: mapApp(app, latest),
      releases: releases.map(mapRelease),
    };
  }

  public static async createApp(
    input: CreateStoreAppInput,
    adminUserId: string
  ): Promise<StoreAppDTO> {
    const exists = await StoreAppModel.exists({ slug: input.slug });
    if (exists) {
      throw new ConflictError(`An app with slug '${input.slug}' already exists.`);
    }

    const app = await StoreAppModel.create({
      ...input,
      createdBy: mongoose.isValidObjectId(adminUserId) ? new Types.ObjectId(adminUserId) : null,
    });

    await AuditService.record({
      userId: adminUserId,
      action: 'STORE_APP_CREATED',
      resource: 'store_apps',
      resourceId: app._id.toString(),
      details: { slug: app.slug, name: app.name },
    });

    return mapApp(app, null);
  }

  public static async updateApp(
    idOrSlug: string,
    input: UpdateStoreAppInput,
    adminUserId: string
  ): Promise<StoreAppDTO> {
    const app = await this.findAppByIdOrSlug(idOrSlug);
    Object.assign(app, input);
    await app.save();

    await AuditService.record({
      userId: adminUserId,
      action: 'STORE_APP_UPDATED',
      resource: 'store_apps',
      resourceId: app._id.toString(),
      details: { slug: app.slug, fields: Object.keys(input) },
    });

    const latest = app.latestReleaseId
      ? await StoreReleaseModel.findById(app.latestReleaseId)
      : null;
    return mapApp(app, latest);
  }

  public static async deleteApp(idOrSlug: string, adminUserId: string): Promise<void> {
    const app = await this.findAppByIdOrSlug(idOrSlug);
    const appReleases = await StoreReleaseModel.find({ appId: app._id });
    for (const rel of appReleases) {
      await this.deleteReleaseArtifactsFromR2(rel.artifacts || []);
    }
    await Promise.all([
      StoreReleaseModel.deleteMany({ appId: app._id }),
      StoreReviewModel.deleteMany({ appId: app._id }),
      StoreDownloadEventModel.deleteMany({ appId: app._id }),
      StoreAppModel.deleteOne({ _id: app._id }),
    ]);

    await AuditService.record({
      userId: adminUserId,
      action: 'STORE_APP_DELETED',
      resource: 'store_apps',
      resourceId: app._id.toString(),
      details: { slug: app.slug, name: app.name },
    });
  }

  public static async createRelease(
    idOrSlug: string,
    input: CreateStoreReleaseInput,
    adminUserId: string
  ): Promise<StoreReleaseDTO> {
    const app = await this.findAppByIdOrSlug(idOrSlug);
    const dup = await StoreReleaseModel.exists({
      appId: app._id,
      versionCode: input.versionCode,
      channel: input.channel || 'production',
    });
    if (dup) {
      throw new ConflictError(
        `Release with versionCode ${input.versionCode} already exists on channel '${input.channel || 'production'}'.`
      );
    }

    const release = await StoreReleaseModel.create({
      appId: app._id,
      appSlug: app.slug,
      versionName: input.versionName,
      versionCode: input.versionCode,
      channel: input.channel || 'production',
      releaseNotes: input.releaseNotes || '',
      forceUpdate: Boolean(input.forceUpdate),
      minSupportedVersionCode: input.minSupportedVersionCode ?? null,
      rolloutPercent: input.rolloutPercent ?? 100,
      artifacts: input.artifacts,
      status: 'draft',
      createdBy: mongoose.isValidObjectId(adminUserId) ? new Types.ObjectId(adminUserId) : null,
    });

    await AuditService.record({
      userId: adminUserId,
      action: 'STORE_RELEASE_CREATED',
      resource: 'store_releases',
      resourceId: release._id.toString(),
      details: { appSlug: app.slug, versionName: release.versionName, versionCode: release.versionCode },
    });

    return mapRelease(release);
  }

  public static async updateRelease(
    idOrSlug: string,
    releaseId: string,
    input: UpdateStoreReleaseInput,
    adminUserId: string
  ): Promise<StoreReleaseDTO> {
    const app = await this.findAppByIdOrSlug(idOrSlug);
    const release = await StoreReleaseModel.findOne({ _id: releaseId, appId: app._id });
    if (!release) {
      throw new NotFoundError('Release not found');
    }

    Object.assign(release, input);
    if (input.status === 'published' && !release.publishedAt) {
      release.publishedAt = new Date();
    }
    await release.save();
    await this.syncLatestRelease(app._id);
    if (release.status === 'published') {
      await this.pruneOldReleases(app._id, MAX_RETAINED_RELEASES_PER_APP, adminUserId);
    }

    await AuditService.record({
      userId: adminUserId,
      action: 'STORE_RELEASE_UPDATED',
      resource: 'store_releases',
      resourceId: release._id.toString(),
      details: { appSlug: app.slug, versionCode: release.versionCode, fields: Object.keys(input) },
    });

    return mapRelease(release);
  }

  public static async publishRelease(
    idOrSlug: string,
    releaseId: string,
    adminUserId: string
  ): Promise<StoreReleaseDTO> {
    const app = await this.findAppByIdOrSlug(idOrSlug);
    const release = await StoreReleaseModel.findOne({ _id: releaseId, appId: app._id });
    if (!release) {
      throw new NotFoundError('Release not found');
    }
    if (!release.artifacts || release.artifacts.length === 0) {
      throw new BadRequestError('Cannot publish a release without at least one APK artifact.');
    }

    release.status = 'published';
    release.publishedAt = release.publishedAt || new Date();
    await release.save();
    await this.syncLatestRelease(app._id);
    await this.pruneOldReleases(app._id, MAX_RETAINED_RELEASES_PER_APP, adminUserId);

    await AuditService.record({
      userId: adminUserId,
      action: 'STORE_RELEASE_PUBLISHED',
      resource: 'store_releases',
      resourceId: release._id.toString(),
      details: { appSlug: app.slug, versionName: release.versionName, versionCode: release.versionCode },
    });

    return mapRelease(release);
  }

  public static async haltRelease(
    idOrSlug: string,
    releaseId: string,
    adminUserId: string
  ): Promise<StoreReleaseDTO> {
    const app = await this.findAppByIdOrSlug(idOrSlug);
    const release = await StoreReleaseModel.findOne({ _id: releaseId, appId: app._id });
    if (!release) {
      throw new NotFoundError('Release not found');
    }

    release.status = 'halted';
    await release.save();
    await this.syncLatestRelease(app._id);

    await AuditService.record({
      userId: adminUserId,
      action: 'STORE_RELEASE_HALTED',
      resource: 'store_releases',
      resourceId: release._id.toString(),
      details: { appSlug: app.slug, versionName: release.versionName, versionCode: release.versionCode },
    });

    return mapRelease(release);
  }

  public static async deleteRelease(
    idOrSlug: string,
    releaseId: string,
    adminUserId: string
  ): Promise<void> {
    const app = await this.findAppByIdOrSlug(idOrSlug);
    const release = await StoreReleaseModel.findOneAndDelete({ _id: releaseId, appId: app._id });
    if (!release) {
      throw new NotFoundError('Release not found');
    }
    await this.deleteReleaseArtifactsFromR2(release.artifacts || []);
    await this.syncLatestRelease(app._id);

    await AuditService.record({
      userId: adminUserId,
      action: 'STORE_RELEASE_DELETED',
      resource: 'store_releases',
      resourceId: releaseId,
      details: { appSlug: app.slug, versionCode: release.versionCode },
    });
  }

  public static async listAdminReviews(idOrSlug: string): Promise<StoreReviewDTO[]> {
    const app = await this.findAppByIdOrSlug(idOrSlug);
    const reviews = await StoreReviewModel.find({ appId: app._id }).sort({ createdAt: -1 }).limit(200);
    return reviews.map(mapReview);
  }

  public static async moderateReview(
    reviewId: string,
    input: ModerateStoreReviewInput,
    adminUserId: string
  ): Promise<StoreReviewDTO> {
    const review = await StoreReviewModel.findById(reviewId);
    if (!review) {
      throw new NotFoundError('Review not found');
    }

    if (input.status) review.status = input.status;
    if (input.adminReply !== undefined) {
      review.adminReply = input.adminReply;
      review.adminRepliedAt = input.adminReply.trim() ? new Date() : null;
    }
    await review.save();
    await this.recomputeRatings(review.appId);

    await AuditService.record({
      userId: adminUserId,
      action: 'STORE_REVIEW_MODERATED',
      resource: 'store_reviews',
      resourceId: reviewId,
      details: { status: review.status, hasReply: Boolean(review.adminReply) },
    });

    return mapReview(review);
  }

  public static async deleteReview(reviewId: string, adminUserId: string): Promise<void> {
    const review = await StoreReviewModel.findByIdAndDelete(reviewId);
    if (!review) {
      throw new NotFoundError('Review not found');
    }
    await this.recomputeRatings(review.appId);

    await AuditService.record({
      userId: adminUserId,
      action: 'STORE_REVIEW_DELETED',
      resource: 'store_reviews',
      resourceId: reviewId,
      details: { appSlug: review.appSlug },
    });
  }

  public static async getAppAnalytics(idOrSlug: string): Promise<StoreAnalyticsSummary> {
    const app = await this.findAppByIdOrSlug(idOrSlug);
    const now = new Date();
    const thirtyDaysAgo = new Date(now.getTime() - 30 * 24 * 60 * 60 * 1000);
    const sevenDaysAgo = new Date(now.getTime() - 7 * 24 * 60 * 60 * 1000);

    const [dailyRows, abiRows, versionRows, sourceRows, last30, last7] = await Promise.all([
      StoreDownloadEventModel.aggregate<{ _id: string; count: number }>([
        { $match: { appId: app._id, createdAt: { $gte: thirtyDaysAgo } } },
        {
          $group: {
            _id: { $dateToString: { format: '%Y-%m-%d', date: '$createdAt' } },
            count: { $sum: 1 },
          },
        },
        { $sort: { _id: 1 } },
      ]),
      StoreDownloadEventModel.aggregate<{ _id: string; count: number }>([
        { $match: { appId: app._id } },
        { $group: { _id: '$abi', count: { $sum: 1 } } },
        { $sort: { count: -1 } },
      ]),
      StoreDownloadEventModel.aggregate<{
        _id: { versionCode: number; versionName: string };
        count: number;
      }>([
        { $match: { appId: app._id } },
        {
          $group: {
            _id: { versionCode: '$versionCode', versionName: '$versionName' },
            count: { $sum: 1 },
          },
        },
        { $sort: { '_id.versionCode': -1 } },
      ]),
      StoreDownloadEventModel.aggregate<{ _id: string; count: number }>([
        { $match: { appId: app._id } },
        { $group: { _id: '$source', count: { $sum: 1 } } },
      ]),
      StoreDownloadEventModel.countDocuments({
        appId: app._id,
        createdAt: { $gte: thirtyDaysAgo },
      }),
      StoreDownloadEventModel.countDocuments({
        appId: app._id,
        createdAt: { $gte: sevenDaysAgo },
      }),
    ]);

    return {
      totalDownloads: app.downloadCount || 0,
      last30DaysDownloads: last30,
      last7DaysDownloads: last7,
      dailyDownloads: dailyRows.map((d) => ({ date: d._id, count: d.count })),
      abiBreakdown: abiRows.map((a) => ({ abi: a._id, count: a.count })),
      versionBreakdown: versionRows.map((v) => ({
        versionCode: v._id.versionCode,
        versionName: v._id.versionName,
        count: v.count,
      })),
      sourceBreakdown: sourceRows.map((s) => ({ source: s._id, count: s.count })),
    };
  }
}
