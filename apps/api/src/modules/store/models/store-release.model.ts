import mongoose, { Document, Model, Schema, Types } from 'mongoose';
import {
  StoreArtifact,
  StoreReleaseChannel,
  StoreReleaseStatus,
} from '@acedex/contracts';

export interface IStoreRelease extends Document {
  appId: Types.ObjectId;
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
  publishedAt?: Date | null;
  createdBy?: Types.ObjectId | null;
  createdAt: Date;
  updatedAt: Date;
}

const ArtifactSchema = new Schema<StoreArtifact>(
  {
    abi: {
      type: String,
      enum: ['arm64-v8a', 'armeabi-v7a', 'x86_64', 'universal'],
      required: true,
    },
    downloadUrl: { type: String, required: true, trim: true },
    storageProvider: {
      type: String,
      enum: ['r2', 'external_url'],
      default: 'external_url',
    },
    objectKey: { type: String, trim: true },
    fileSizeBytes: { type: Number, required: true, min: 1 },
    sha256: { type: String, trim: true, default: '' },
  },
  { _id: false }
);

const StoreReleaseSchema = new Schema<IStoreRelease>(
  {
    appId: {
      type: Schema.Types.ObjectId,
      ref: 'StoreApp',
      required: true,
      index: true,
    },
    appSlug: {
      type: String,
      required: true,
      lowercase: true,
      trim: true,
      index: true,
    },
    versionName: { type: String, required: true, trim: true, maxlength: 40 },
    versionCode: { type: Number, required: true, min: 1 },
    channel: {
      type: String,
      enum: ['production', 'beta', 'internal'],
      default: 'production',
      index: true,
    },
    releaseNotes: { type: String, default: '', maxlength: 4000 },
    status: {
      type: String,
      enum: ['draft', 'published', 'halted', 'archived'],
      default: 'draft',
      index: true,
    },
    forceUpdate: { type: Boolean, default: false },
    minSupportedVersionCode: { type: Number, default: null },
    rolloutPercent: { type: Number, default: 100, min: 0, max: 100 },
    artifacts: { type: [ArtifactSchema], default: [] },
    downloadCount: { type: Number, default: 0, min: 0 },
    publishedAt: { type: Date, default: null },
    createdBy: { type: Schema.Types.ObjectId, ref: 'User', default: null },
  },
  { timestamps: true }
);

StoreReleaseSchema.index({ appId: 1, versionCode: 1, channel: 1 }, { unique: true });
StoreReleaseSchema.index({ appSlug: 1, channel: 1, status: 1, versionCode: -1 });

export const StoreReleaseModel: Model<IStoreRelease> =
  mongoose.models.StoreRelease ||
  mongoose.model<IStoreRelease>('StoreRelease', StoreReleaseSchema);
