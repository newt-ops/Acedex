import mongoose, { Document, Model, Schema } from 'mongoose';
import {
  MockExamDifficultyProfile,
  MockExamQuestionPublic,
  MockExamSection,
  MockExamStreamCategory,
} from '@acedex/contracts';

export interface IMockExam extends Document {
  examCode: string;
  subjectCode: string;
  subjectName: string;
  streamCategory: MockExamStreamCategory;
  title: string;
  versionNumber: number;
  durationMinutes: number;
  totalQuestions: number;
  difficultyProfile: MockExamDifficultyProfile;
  instructions: string[];
  sections: MockExamSection[];
  questions: MockExamQuestionPublic[];
  isPublished: boolean;
  sortOrder: number;
  createdAt: Date;
  updatedAt: Date;
}

const SectionSchema = new Schema<MockExamSection>(
  {
    id: { type: String, required: true, trim: true },
    title: { type: String, required: true, trim: true },
    directions: { type: String, default: '' },
    passage: { type: String, default: null },
  },
  { _id: false }
);

const OptionSchema = new Schema(
  {
    id: { type: String, enum: ['A', 'B', 'C', 'D'], required: true },
    text: { type: String, required: true },
  },
  { _id: false }
);

const QuestionSchema = new Schema<MockExamQuestionPublic>(
  {
    number: { type: Number, required: true },
    externalId: { type: String, required: true, trim: true },
    sectionId: { type: String, default: null },
    unitTopic: { type: String, default: '' },
    difficulty: {
      type: String,
      enum: ['easy', 'medium', 'challenging'],
      required: true,
    },
    question: { type: String, required: true },
    options: { type: [OptionSchema], required: true },
    sourceReference: { type: String, default: '' },
  },
  { _id: false }
);

const MockExamSchema = new Schema<IMockExam>(
  {
    examCode: {
      type: String,
      required: true,
      unique: true,
      uppercase: true,
      trim: true,
      index: true,
    },
    subjectCode: {
      type: String,
      required: true,
      uppercase: true,
      trim: true,
      index: true,
    },
    subjectName: { type: String, required: true, trim: true },
    streamCategory: {
      type: String,
      enum: ['natural', 'social', 'common'],
      required: true,
      index: true,
    },
    title: { type: String, required: true, trim: true },
    versionNumber: { type: Number, required: true, min: 1 },
    durationMinutes: { type: Number, required: true, min: 15, max: 360 },
    totalQuestions: { type: Number, required: true, min: 1 },
    difficultyProfile: {
      easy: { type: Number, default: 0 },
      medium: { type: Number, default: 0 },
      challenging: { type: Number, default: 0 },
    },
    instructions: { type: [String], default: [] },
    sections: { type: [SectionSchema], default: [] },
    questions: { type: [QuestionSchema], default: [] },
    isPublished: { type: Boolean, default: true, index: true },
    sortOrder: { type: Number, default: 0 },
  },
  {
    collection: 'mock_exams',
    timestamps: true,
  }
);

MockExamSchema.index({ subjectCode: 1, versionNumber: 1 });

export const MockExamModel: Model<IMockExam> =
  mongoose.models.MockExam || mongoose.model<IMockExam>('MockExam', MockExamSchema);
