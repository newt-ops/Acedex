import mongoose, { Schema, Document, Types } from 'mongoose';
import {
  ChallengeDayEntry,
  ChallengeStatus,
  ChallengeTaskTemplate,
} from '@acedex/contracts';

export interface IStudyChallengeDocument extends Document {
  userId: Types.ObjectId;
  clientId?: string;
  title: string;
  totalDays: number;
  startDateKey: string;
  reminderEnabled: boolean;
  reminderHour: number;
  reminderMinute: number;
  silentBypassEnabled: boolean;
  dailyTasks: ChallengeTaskTemplate[];
  days: ChallengeDayEntry[];
  status: ChallengeStatus;
  createdAt: Date;
  updatedAt: Date;
}

const ChallengeTaskTemplateSchema = new Schema<ChallengeTaskTemplate>(
  {
    id: { type: String, required: true, trim: true },
    title: { type: String, required: true, trim: true },
    subject: { type: String, trim: true },
  },
  { _id: false }
);

const ChallengeDayEntrySchema = new Schema<ChallengeDayEntry>(
  {
    dayNumber: { type: Number, required: true, min: 1, max: 365 },
    dateKey: { type: String, required: true, trim: true },
    completed: { type: Boolean, default: false },
    completedTaskIds: { type: [String], default: [] },
    note: { type: String, trim: true, maxlength: 500 },
    mood: { type: String, enum: ['low', 'good', 'sharp'] },
    updatedAt: { type: String },
  },
  { _id: false }
);

const StudyChallengeSchema = new Schema<IStudyChallengeDocument>(
  {
    userId: { type: Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    clientId: { type: String, trim: true, sparse: true },
    title: { type: String, required: true, trim: true, maxlength: 80 },
    totalDays: { type: Number, required: true, min: 1, max: 365 },
    startDateKey: { type: String, required: true, trim: true },
    reminderEnabled: { type: Boolean, default: true },
    reminderHour: { type: Number, default: 19, min: 0, max: 23 },
    reminderMinute: { type: Number, default: 30, min: 0, max: 59 },
    silentBypassEnabled: { type: Boolean, default: false },
    dailyTasks: { type: [ChallengeTaskTemplateSchema], default: [] },
    days: { type: [ChallengeDayEntrySchema], default: [] },
    status: {
      type: String,
      enum: ['active', 'completed', 'archived'],
      default: 'active',
      index: true,
    },
  },
  {
    timestamps: true,
    collection: 'study_challenges',
  }
);

StudyChallengeSchema.index({ userId: 1, status: 1, updatedAt: -1 });
StudyChallengeSchema.index({ userId: 1, clientId: 1 }, { sparse: true });

export const StudyChallengeModel = mongoose.model<IStudyChallengeDocument>(
  'StudyChallenge',
  StudyChallengeSchema
);
