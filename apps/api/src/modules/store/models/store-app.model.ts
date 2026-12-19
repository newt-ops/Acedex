import mongoose, { Document, Model, Schema, Types } from 'mongoose';
import { StoreAppStatus, StoreScreenshot, StoreRatingDistribution } from '@acedex/contracts';

export interface IStoreApp extends Document {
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
  latestReleaseId?: Types.ObjectId | null;
  createdBy?: Types.ObjectId | null;
  createdAt: Date;
  updatedAt: Date;
}

const ScreenshotSchema = new Schema<StoreScreenshot>(
  {
    url: { type: String, required: true, trim: true },
    publicId: { type: String, trim: true },
    caption: { type: String, trim: true, maxlength: 120 },
    order: { type: Number, default: 0 },
  },
  { _id: false }
);

const StoreAppSchema = new Schema<IStoreApp>(
  {
    slug: {
      type: String,
      required: true,
      unique: true,
      lowercase: true,
      trim: true,
      index: true,
    },
    name: { type: String, required: true, trim: true, maxlength: 80 },
    shortDescription: { type: String, required: true, trim: true, maxlength: 160 },
    fullDescription: { type: String, required: true, trim: true, maxlength: 5000 },
    packageName: { type: String, required: true, trim: true, maxlength: 150 },
    category: { type: String, required: true, trim: true, default: 'Education' },
    developerName: { type: String, required: true, trim: true, default: 'Acedex' },
    supportEmail: { type: String, trim: true },
    privacyUrl: { type: String, trim: true },
    termsUrl: { type: String, trim: true },
    websiteUrl: { type: String, trim: true },
    iconUrl: { type: String, trim: true },
    iconPublicId: { type: String, trim: true },
    bannerUrl: { type: String, trim: true },
    bannerPublicId: { type: String, trim: true },
    screenshots: { type: [ScreenshotSchema], default: [] },
    tags: { type: [String], default: [] },
    minAndroidSdk: { type: Number, default: 24 },
    status: {
      type: String,
      enum: ['draft', 'published', 'unlisted'],
      default: 'draft',
      index: true,
    },
    isFeatured: { type: Boolean, default: false, index: true },
    downloadCount: { type: Number, default: 0, min: 0 },
    ratingAverage: { type: Number, default: 0, min: 0, max: 5 },
    ratingCount: { type: Number, default: 0, min: 0 },
    ratingDistribution: {
      type: {
        1: { type: Number, default: 0 },
        2: { type: Number, default: 0 },
        3: { type: Number, default: 0 },
        4: { type: Number, default: 0 },
        5: { type: Number, default: 0 },
      },
      default: () => ({ 1: 0, 2: 0, 3: 0, 4: 0, 5: 0 }),
      _id: false,
    },
    latestReleaseId: {
      type: Schema.Types.ObjectId,
      ref: 'StoreRelease',
      default: null,
    },
    createdBy: {
      type: Schema.Types.ObjectId,
      ref: 'User',
      default: null,
    },
  },
  { timestamps: true }
);

export const StoreAppModel: Model<IStoreApp> =
  mongoose.models.StoreApp || mongoose.model<IStoreApp>('StoreApp', StoreAppSchema);
