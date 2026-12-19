import { z } from 'zod';

export const StoreAppStatusSchema = z.enum(['draft', 'published', 'unlisted']);
export type StoreAppStatus = z.infer<typeof StoreAppStatusSchema>;

export const StoreReleaseChannelSchema = z.enum(['production', 'beta', 'internal']);
export type StoreReleaseChannel = z.infer<typeof StoreReleaseChannelSchema>;

export const StoreReleaseStatusSchema = z.enum(['draft', 'published', 'halted', 'archived']);
export type StoreReleaseStatus = z.infer<typeof StoreReleaseStatusSchema>;

export const StoreAbiSchema = z.enum(['arm64-v8a', 'armeabi-v7a', 'x86_64', 'universal']);
export type StoreAbi = z.infer<typeof StoreAbiSchema>;

export const StoreStorageProviderSchema = z.enum(['r2', 'external_url']);
export type StoreStorageProvider = z.infer<typeof StoreStorageProviderSchema>;

export const StoreReviewStatusSchema = z.enum(['published', 'hidden']);
export type StoreReviewStatus = z.infer<typeof StoreReviewStatusSchema>;

export const StoreScreenshotSchema = z.object({
  url: z.string().url(),
  publicId: z.string().optional(),
  caption: z.string().max(120).optional(),
  order: z.number().int().min(0).default(0),
});
export type StoreScreenshot = z.infer<typeof StoreScreenshotSchema>;

export const StoreArtifactSchema = z.object({
  abi: StoreAbiSchema,
  downloadUrl: z.string().url(),
  storageProvider: StoreStorageProviderSchema.default('external_url'),
  objectKey: z.string().optional(),
  fileSizeBytes: z.number().int().positive(),
  sha256: z.string().max(128).optional().default(''),
});
export type StoreArtifact = z.infer<typeof StoreArtifactSchema>;

export const StoreRatingDistributionSchema = z.object({
  1: z.number().int().min(0).default(0),
  2: z.number().int().min(0).default(0),
  3: z.number().int().min(0).default(0),
  4: z.number().int().min(0).default(0),
  5: z.number().int().min(0).default(0),
});
export type StoreRatingDistribution = z.infer<typeof StoreRatingDistributionSchema>;

export const CreateStoreAppSchema = z.object({
  slug: z
    .string()
    .trim()
    .toLowerCase()
    .min(2)
    .max(64)
    .regex(/^[a-z0-9-]+$/, 'Slug must contain only lowercase letters, numbers, and hyphens'),
  name: z.string().trim().min(2).max(80),
  shortDescription: z.string().trim().min(2).max(160),
  fullDescription: z.string().trim().min(2).max(5000),
  packageName: z.string().trim().min(3).max(150),
  category: z.string().trim().min(2).max(50).default('Education'),
  developerName: z.string().trim().min(2).max(80).default('Acedex'),
  supportEmail: z.string().trim().email().optional().or(z.literal('')),
  privacyUrl: z.string().trim().url().optional().or(z.literal('')),
  termsUrl: z.string().trim().url().optional().or(z.literal('')),
  websiteUrl: z.string().trim().url().optional().or(z.literal('')),
  iconUrl: z.string().trim().url().optional().or(z.literal('')),
  iconPublicId: z.string().optional(),
  bannerUrl: z.string().trim().url().optional().or(z.literal('')),
  bannerPublicId: z.string().optional(),
  screenshots: z.array(StoreScreenshotSchema).max(12).optional().default([]),
  tags: z.array(z.string().trim().min(1).max(32)).max(12).optional().default([]),
  minAndroidSdk: z.number().int().min(16).max(40).optional().default(24),
  status: StoreAppStatusSchema.optional().default('draft'),
  isFeatured: z.boolean().optional().default(false),
});
export type CreateStoreAppInput = z.infer<typeof CreateStoreAppSchema>;

export const UpdateStoreAppSchema = CreateStoreAppSchema.partial().omit({ slug: true });
export type UpdateStoreAppInput = z.infer<typeof UpdateStoreAppSchema>;

export const CreateStoreReleaseSchema = z.object({
  versionName: z.string().trim().min(1).max(40),
  versionCode: z.number().int().positive(),
  channel: StoreReleaseChannelSchema.optional().default('production'),
  releaseNotes: z.string().trim().max(4000).optional().default(''),
  forceUpdate: z.boolean().optional().default(false),
  minSupportedVersionCode: z.number().int().positive().nullable().optional().default(null),
  rolloutPercent: z.number().int().min(0).max(100).optional().default(100),
  artifacts: z.array(StoreArtifactSchema).min(1, 'At least one APK artifact is required'),
});
export type CreateStoreReleaseInput = z.infer<typeof CreateStoreReleaseSchema>;

export const UpdateStoreReleaseSchema = z.object({
  versionName: z.string().trim().min(1).max(40).optional(),
  releaseNotes: z.string().trim().max(4000).optional(),
  forceUpdate: z.boolean().optional(),
  minSupportedVersionCode: z.number().int().positive().nullable().optional(),
  rolloutPercent: z.number().int().min(0).max(100).optional(),
  artifacts: z.array(StoreArtifactSchema).min(1).optional(),
  status: StoreReleaseStatusSchema.optional(),
});
export type UpdateStoreReleaseInput = z.infer<typeof UpdateStoreReleaseSchema>;

export const CreateStoreReviewSchema = z.object({
  rating: z.number().int().min(1).max(5),
  title: z.string().trim().max(100).optional().default(''),
  comment: z.string().trim().min(2).max(1000),
  appVersionName: z.string().trim().max(40).optional(),
});
export type CreateStoreReviewInput = z.infer<typeof CreateStoreReviewSchema>;

export const ModerateStoreReviewSchema = z.object({
  status: StoreReviewStatusSchema.optional(),
  adminReply: z.string().trim().max(1000).optional(),
});
export type ModerateStoreReviewInput = z.infer<typeof ModerateStoreReviewSchema>;

export const PresignApkUploadSchema = z.object({
  appSlug: z.string().trim().toLowerCase().min(2).max(64),
  versionCode: z.number().int().positive(),
  versionName: z.string().trim().max(40).optional(),
  abi: StoreAbiSchema.default('universal'),
  filename: z.string().trim().min(3).max(160),
  contentType: z
    .string()
    .trim()
    .optional()
    .default('application/vnd.android.package-archive'),
});
export type PresignApkUploadInput = z.infer<typeof PresignApkUploadSchema>;

export interface StoreReleaseDTO {
  id: string;
  appId: string;
  appSlug: string;
  versionName: string;
  versionCode: number;
  channel: StoreReleaseChannel;
  releaseNotes: string;
  status: StoreReleaseStatus;
  forceUpdate: boolean;
  minSupportedVersionCode: number | null;
  rolloutPercent: number;
  artifacts: StoreArtifact[];
  downloadCount: number;
  publishedAt?: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface StoreAppDTO {
  id: string;
  slug: string;
  name: string;
  shortDescription: string;
  fullDescription: string;
  packageName: string;
  category: string;
  developerName: string;
  supportEmail?: string;
  privacyUrl?: string;
  termsUrl?: string;
  websiteUrl?: string;
  iconUrl?: string;
  iconPublicId?: string;
  bannerUrl?: string;
  bannerPublicId?: string;
  screenshots: StoreScreenshot[];
  tags: string[];
  minAndroidSdk: number;
  status: StoreAppStatus;
  isFeatured: boolean;
  downloadCount: number;
  ratingAverage: number;
  ratingCount: number;
  ratingDistribution: StoreRatingDistribution;
  latestReleaseId?: string | null;
  latestRelease?: StoreReleaseDTO | null;
  createdAt: string;
  updatedAt: string;
}

export interface StoreReviewDTO {
  id: string;
  appId: string;
  appSlug: string;
  userId?: string;
  authorName: string;
  rating: number;
  title?: string;
  comment: string;
  appVersionName?: string;
  status: StoreReviewStatus;
  adminReply?: string;
  adminRepliedAt?: string | null;
  createdAt: string;
  updatedAt: string;
}

export interface StoreCheckUpdateResponse {
  updateAvailable: boolean;
  forceUpdate: boolean;
  minSupportedVersionCode: number | null;
  storePageUrl: string;
  latestRelease: StoreReleaseDTO | null;
  recommendedArtifact: StoreArtifact | null;
  notificationTitle: string | null;
  notificationBody: string | null;
}

export interface StoreAnalyticsSummary {
  totalDownloads: number;
  last30DaysDownloads: number;
  last7DaysDownloads: number;
  dailyDownloads: Array<{ date: string; count: number }>;
  abiBreakdown: Array<{ abi: string; count: number }>;
  versionBreakdown: Array<{ versionCode: number; versionName: string; count: number }>;
  sourceBreakdown: Array<{ source: string; count: number }>;
}
