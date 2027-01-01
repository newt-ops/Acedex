import mongoose, { Document, Schema } from 'mongoose';

export type AvatarPresetGender = 'male' | 'female';

export interface IAvatarPreset extends Document {
  label: string;
  gender: AvatarPresetGender;
  imageUrl: string;
  imagePublicId: string | null;
  sortOrder: number;
  isActive: boolean;
  createdAt: Date;
  updatedAt: Date;
}

const AvatarPresetSchema = new Schema<IAvatarPreset>(
  {
    label: { type: String, required: true, trim: true, maxlength: 60 },
    gender: {
      type: String,
      enum: ['male', 'female'],
      required: true,
      index: true,
    },
    imageUrl: { type: String, required: true, trim: true },
    imagePublicId: { type: String, default: null },
    sortOrder: { type: Number, default: 0, index: true },
    isActive: { type: Boolean, default: true, index: true },
  },
  {
    timestamps: true,
    collection: 'avatar_presets',
  }
);

AvatarPresetSchema.index({ gender: 1, isActive: 1, sortOrder: 1 });

export const AvatarPresetModel =
  mongoose.models.AvatarPreset ||
  mongoose.model<IAvatarPreset>('AvatarPreset', AvatarPresetSchema);
