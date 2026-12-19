import mongoose, { Document, Model, Schema, Types } from 'mongoose';
import { StoreReviewStatus } from '@acedex/contracts';

export interface IStoreReview extends Document {
  appId: Types.ObjectId;
  appSlug: string;
  userId: Types.ObjectId;
  authorName: string;
  rating: number;
  title?: string;
  comment: string;
  appVersionName?: string;
  status: StoreReviewStatus;
  adminReply?: string;
  adminRepliedAt?: Date | null;
  createdAt: Date;
  updatedAt: Date;
}

const StoreReviewSchema = new Schema<IStoreReview>(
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
    userId: {
      type: Schema.Types.ObjectId,
      ref: 'User',
      required: true,
      index: true,
    },
    authorName: { type: String, required: true, trim: true, maxlength: 80 },
    rating: { type: Number, required: true, min: 1, max: 5 },
    title: { type: String, trim: true, maxlength: 100, default: '' },
    comment: { type: String, required: true, trim: true, maxlength: 1000 },
    appVersionName: { type: String, trim: true, maxlength: 40 },
    status: {
      type: String,
      enum: ['published', 'hidden'],
      default: 'published',
      index: true,
    },
    adminReply: { type: String, trim: true, maxlength: 1000 },
    adminRepliedAt: { type: Date, default: null },
  },
  { timestamps: true }
);

// One active review per user per app (submitting again updates their review)
StoreReviewSchema.index({ appId: 1, userId: 1 }, { unique: true });

export const StoreReviewModel: Model<IStoreReview> =
  mongoose.models.StoreReview ||
  mongoose.model<IStoreReview>('StoreReview', StoreReviewSchema);
