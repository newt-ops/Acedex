import mongoose, { Document, Model, Schema, Types } from 'mongoose';
import { StoreAbi } from '@acedex/contracts';

export type DownloadSource = 'web_store' | 'in_app_update';

export interface IStoreDownloadEvent extends Document {
  appId: Types.ObjectId;
  releaseId: Types.ObjectId;
  appSlug: string;
  versionCode: number;
  versionName: string;
  abi: StoreAbi;
  source: DownloadSource;
  userId?: Types.ObjectId | null;
  ipHash: string;
  userAgent?: string;
  createdAt: Date;
}

const StoreDownloadEventSchema = new Schema<IStoreDownloadEvent>(
  {
    appId: { type: Schema.Types.ObjectId, ref: 'StoreApp', required: true, index: true },
    releaseId: { type: Schema.Types.ObjectId, ref: 'StoreRelease', required: true, index: true },
    appSlug: { type: String, required: true, lowercase: true, trim: true, index: true },
    versionCode: { type: Number, required: true },
    versionName: { type: String, required: true },
    abi: {
      type: String,
      enum: ['arm64-v8a', 'armeabi-v7a', 'x86_64', 'universal'],
      default: 'universal',
    },
    source: {
      type: String,
      enum: ['web_store', 'in_app_update'],
      default: 'web_store',
    },
    userId: { type: Schema.Types.ObjectId, ref: 'User', default: null },
    ipHash: { type: String, required: true, index: true },
    userAgent: { type: String, trim: true, maxlength: 300 },
  },
  { timestamps: { createdAt: true, updatedAt: false } }
);

StoreDownloadEventSchema.index({ appId: 1, createdAt: -1 });
StoreDownloadEventSchema.index({ releaseId: 1, ipHash: 1, createdAt: -1 });

export const StoreDownloadEventModel: Model<IStoreDownloadEvent> =
  mongoose.models.StoreDownloadEvent ||
  mongoose.model<IStoreDownloadEvent>('StoreDownloadEvent', StoreDownloadEventSchema);
