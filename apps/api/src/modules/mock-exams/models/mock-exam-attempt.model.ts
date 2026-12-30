import mongoose, { Document, Model, Schema, Types } from 'mongoose';

export interface IMockExamGradedAnswer {
  externalId: string;
  selectedOptionId: 'A' | 'B' | 'C' | 'D' | null;
  correctOptionId: 'A' | 'B' | 'C' | 'D';
  isCorrect: boolean;
  explanation: string;
}

export interface IMockExamAttempt extends Document {
  userId: Types.ObjectId;
  attemptId: string;
  examId: Types.ObjectId;
  examCode: string;
  score: number;
  totalQuestions: number;
  percentage: number;
  passed: boolean;
  durationSeconds: number;
  answers: IMockExamGradedAnswer[];
  completedAt: Date;
  createdAt: Date;
  updatedAt: Date;
}

const GradedAnswerSchema = new Schema<IMockExamGradedAnswer>(
  {
    externalId: { type: String, required: true },
    selectedOptionId: {
      type: String,
      enum: ['A', 'B', 'C', 'D', null],
      default: null,
    },
    correctOptionId: {
      type: String,
      enum: ['A', 'B', 'C', 'D'],
      required: true,
    },
    isCorrect: { type: Boolean, required: true },
    explanation: { type: String, required: true },
  },
  { _id: false }
);

const MockExamAttemptSchema = new Schema<IMockExamAttempt>(
  {
    userId: { type: Schema.Types.ObjectId, ref: 'User', required: true, index: true },
    attemptId: { type: String, required: true, trim: true },
    examId: { type: Schema.Types.ObjectId, ref: 'MockExam', required: true, index: true },
    examCode: { type: String, required: true, uppercase: true, trim: true, index: true },
    score: { type: Number, required: true, min: 0 },
    totalQuestions: { type: Number, required: true, min: 1 },
    percentage: { type: Number, required: true, min: 0, max: 100 },
    passed: { type: Boolean, required: true },
    durationSeconds: { type: Number, required: true, min: 0 },
    answers: { type: [GradedAnswerSchema], default: [] },
    completedAt: { type: Date, default: Date.now },
  },
  {
    collection: 'mock_exam_attempts',
    timestamps: true,
  }
);

MockExamAttemptSchema.index({ userId: 1, attemptId: 1 }, { unique: true });
MockExamAttemptSchema.index({ userId: 1, examCode: 1, completedAt: -1 });

export const MockExamAttemptModel: Model<IMockExamAttempt> =
  mongoose.models.MockExamAttempt ||
  mongoose.model<IMockExamAttempt>('MockExamAttempt', MockExamAttemptSchema);
