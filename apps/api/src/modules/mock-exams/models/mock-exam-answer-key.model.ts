import mongoose, { Document, Model, Schema, Types } from 'mongoose';

export interface IMockExamAnswerKey extends Document {
  examId: Types.ObjectId;
  examCode: string;
  externalId: string;
  correctOptionId: 'A' | 'B' | 'C' | 'D';
  explanation: string;
  createdAt: Date;
  updatedAt: Date;
}

const MockExamAnswerKeySchema = new Schema<IMockExamAnswerKey>(
  {
    examId: {
      type: Schema.Types.ObjectId,
      ref: 'MockExam',
      required: true,
      index: true,
    },
    examCode: {
      type: String,
      required: true,
      uppercase: true,
      trim: true,
      index: true,
    },
    externalId: {
      type: String,
      required: true,
      trim: true,
    },
    correctOptionId: {
      type: String,
      enum: ['A', 'B', 'C', 'D'],
      required: true,
    },
    explanation: {
      type: String,
      required: true,
      trim: true,
    },
  },
  {
    collection: 'mock_exam_answer_keys',
    timestamps: true,
  }
);

MockExamAnswerKeySchema.index({ examId: 1, externalId: 1 }, { unique: true });

export const MockExamAnswerKeyModel: Model<IMockExamAnswerKey> =
  mongoose.models.MockExamAnswerKey ||
  mongoose.model<IMockExamAnswerKey>('MockExamAnswerKey', MockExamAnswerKeySchema);
