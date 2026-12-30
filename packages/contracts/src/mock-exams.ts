import { z } from 'zod';
import { QuestionDifficultySchema, QuestionOptionSchema } from './curriculum';

// ==========================================
// Mock Exams & Print-Ready Booklet Contracts
// ==========================================

export const MockExamStreamCategorySchema = z.enum(['natural', 'social', 'common']);
export type MockExamStreamCategory = z.infer<typeof MockExamStreamCategorySchema>;

export const MockExamSectionSchema = z.object({
  id: z.string().min(1),
  title: z.string().min(1),
  directions: z.string().optional().default(''),
  passage: z.string().nullable().optional().default(null),
});
export type MockExamSection = z.infer<typeof MockExamSectionSchema>;

export const MockExamQuestionPublicSchema = z.object({
  number: z.number().int().positive(),
  externalId: z.string().min(1),
  sectionId: z.string().nullable().optional().default(null),
  unitTopic: z.string().optional().default(''),
  difficulty: QuestionDifficultySchema,
  question: z.string().min(1),
  options: z.array(QuestionOptionSchema).length(4),
  sourceReference: z.string().optional().default(''),
});
export type MockExamQuestionPublic = z.infer<typeof MockExamQuestionPublicSchema>;

export const MockExamQuestionFullSchema = MockExamQuestionPublicSchema.extend({
  correctOptionId: z.enum(['A', 'B', 'C', 'D']),
  explanation: z.string().min(1),
});
export type MockExamQuestionFull = z.infer<typeof MockExamQuestionFullSchema>;

export const MockExamDifficultyProfileSchema = z.object({
  easy: z.number().int().min(0),
  medium: z.number().int().min(0),
  challenging: z.number().int().min(0),
});
export type MockExamDifficultyProfile = z.infer<typeof MockExamDifficultyProfileSchema>;

/** Strict Zod schema validating NotebookLM-generated mock exam JSON files. */
export const MockExamSeedFileSchema = z
  .object({
    examCode: z.string().min(3).max(40).regex(/^[A-Z0-9-]+$/i),
    subjectCode: z.string().min(2).max(10),
    subjectName: z.string().min(2).max(60),
    streamCategory: MockExamStreamCategorySchema,
    title: z.string().min(3).max(120),
    versionNumber: z.number().int().positive(),
    durationMinutes: z.number().int().min(15).max(360),
    totalQuestions: z.number().int().positive(),
    difficultyProfile: MockExamDifficultyProfileSchema.optional(),
    instructions: z.array(z.string().min(1)).optional().default([]),
    sections: z.array(MockExamSectionSchema).optional().default([]),
    questions: z.array(MockExamQuestionFullSchema).min(1),
  })
  .superRefine((data, ctx) => {
    if (data.questions.length !== data.totalQuestions) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        message: `totalQuestions (${data.totalQuestions}) does not match questions.length (${data.questions.length})`,
        path: ['totalQuestions'],
      });
    }
    const seenIds = new Set<string>();
    const sectionIds = new Set(data.sections.map((s) => s.id));
    for (let i = 0; i < data.questions.length; i++) {
      const q = data.questions[i];
      if (seenIds.has(q.externalId)) {
        ctx.addIssue({
          code: z.ZodIssueCode.custom,
          message: `Duplicate question externalId: ${q.externalId}`,
          path: ['questions', i, 'externalId'],
        });
      }
      seenIds.add(q.externalId);
      const optIds = new Set(q.options.map((o) => o.id));
      for (const expected of ['A', 'B', 'C', 'D'] as const) {
        if (!optIds.has(expected)) {
          ctx.addIssue({
            code: z.ZodIssueCode.custom,
            message: `Question ${q.externalId} missing option ${expected}`,
            path: ['questions', i, 'options'],
          });
        }
      }
      if (q.sectionId && !sectionIds.has(q.sectionId)) {
        ctx.addIssue({
          code: z.ZodIssueCode.custom,
          message: `Question ${q.externalId} references unknown sectionId '${q.sectionId}'`,
          path: ['questions', i, 'sectionId'],
        });
      }
    }
  });
export type MockExamSeedFile = z.infer<typeof MockExamSeedFileSchema>;

export interface MockExamSummaryDTO {
  id: string;
  examCode: string;
  subjectCode: string;
  subjectName: string;
  streamCategory: MockExamStreamCategory;
  title: string;
  versionNumber: number;
  durationMinutes: number;
  totalQuestions: number;
  difficultyProfile: MockExamDifficultyProfile;
  unlockCostCoins: number;
  passRewardCoins: number;
  isUnlocked: boolean;
  bestScore: number;
  bestPercentage: number;
  attemptsCount: number;
  passed: boolean;
  lastAttemptAt: string | null;
}

export interface MockExamSubjectGroupDTO {
  subjectCode: string;
  subjectName: string;
  streamCategory: MockExamStreamCategory;
  versionsCount: number;
  unlockedCount: number;
  exams: MockExamSummaryDTO[];
}

export interface MockExamPaperDTO {
  id: string;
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
  questions: MockExamQuestionFull[];
  isUnlocked: boolean;
  passRewardCoins: number;
}

export const MockExamAnswerInputSchema = z.object({
  externalId: z.string().min(1),
  selectedOptionId: z.enum(['A', 'B', 'C', 'D']).nullable().optional(),
});

export const MockExamSubmissionSchema = z.object({
  attemptId: z.string().min(1).optional(),
  durationSeconds: z.number().int().min(0).max(86400),
  answers: z.array(MockExamAnswerInputSchema),
});
export type MockExamSubmission = z.infer<typeof MockExamSubmissionSchema>;

export interface MockExamGradedAnswerDTO {
  externalId: string;
  selectedOptionId: 'A' | 'B' | 'C' | 'D' | null;
  correctOptionId: 'A' | 'B' | 'C' | 'D';
  isCorrect: boolean;
  explanation: string;
}

export interface MockExamResultDTO {
  attemptId: string;
  examCode: string;
  score: number;
  totalQuestions: number;
  percentage: number;
  passed: boolean;
  durationSeconds: number;
  coinsAwarded: number;
  newCoinBalance?: number;
  answers: MockExamGradedAnswerDTO[];
  completedAt: string;
}

export interface MockExamAttemptSummaryDTO {
  attemptId: string;
  examCode: string;
  score: number;
  totalQuestions: number;
  percentage: number;
  passed: boolean;
  durationSeconds: number;
  completedAt: string;
}

export interface UnlockMockExamResponseDTO {
  examCode: string;
  alreadyUnlocked: boolean;
  coinsSpent: number;
  newBalance: number;
  message: string;
}
