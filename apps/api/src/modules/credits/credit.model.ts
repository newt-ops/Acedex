import mongoose, { Document, Schema } from 'mongoose';

export type CreditCategory = 'team' | 'beta_tester';

export interface ICreditEntry extends Document {
  name: string;
  initials: string;
  role: string;
  scope: string;
  tags: string[];
  category: CreditCategory;
  avatarUrl: string | null;
  avatarPublicId: string | null;
  isFounder: boolean;
  isBetaTester: boolean;
  sortOrder: number;
  isActive: boolean;
  createdAt: Date;
  updatedAt: Date;
}

const CreditEntrySchema = new Schema<ICreditEntry>(
  {
    name: { type: String, required: true, trim: true, maxlength: 80 },
    initials: { type: String, required: true, trim: true, maxlength: 4 },
    role: { type: String, required: true, trim: true, maxlength: 100 },
    scope: { type: String, default: '', trim: true, maxlength: 400 },
    tags: { type: [String], default: [] },
    category: {
      type: String,
      enum: ['team', 'beta_tester'],
      default: 'team',
    },
    avatarUrl: { type: String, default: null },
    avatarPublicId: { type: String, default: null },
    isFounder: { type: Boolean, default: false },
    isBetaTester: { type: Boolean, default: false },
    sortOrder: { type: Number, default: 0, index: true },
    isActive: { type: Boolean, default: true, index: true },
  },
  {
    timestamps: true,
    collection: 'credit_entries',
  }
);

export const CreditEntryModel =
  mongoose.models.CreditEntry ||
  mongoose.model<ICreditEntry>('CreditEntry', CreditEntrySchema);
