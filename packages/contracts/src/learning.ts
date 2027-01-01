import { z } from 'zod';

// ==========================================
// Acedex Core Learning Algorithm Contracts
// ==========================================

export const LearningActionKindSchema = z.enum([
  'recovery',
  'review',
  'weak',
  'new',
]);
export type LearningActionKind = z.infer<typeof LearningActionKindSchema>;

export interface UnitMasterySnapshot {
  unitId: string;
  unitCode: string;
  subjectCode: string;
  grade: number;
  title?: string;
  masteryScore: number; // 0..100 decayed effective mastery
  stabilityDays: number;
  consecutiveFails: number;
  reviewBox: number; // 0..4
  nextReviewAt?: string;
  isOverdue: boolean;
  daysPastDue: number;
}

export interface NextBestActionItem {
  kind: LearningActionKind;
  unitId: string;
  unitCode: string;
  subjectCode: string;
  grade: number;
  title: string;
  masteryScore: number;
  priorityScore: number; // 0..1
  dueMistakeCount: number;
  isOverdue: boolean;
}

export interface NextActionsResponse {
  actions: NextBestActionItem[];
  dueReviewCount: number;
  dueMistakeCount: number;
  masteryXp: number;
  readinessTier: string;
  computedAt: string;
}

export interface MistakeQueueSummaryItem {
  externalId: string;
  unitCode: string;
  box: number;
  misses: number;
  dueAt: string;
  isDue: boolean;
}

export interface ReviewQueueResponse {
  overdueUnits: UnitMasterySnapshot[];
  mistakeQueueCount: number;
  dueMistakeCount: number;
  mistakes: MistakeQueueSummaryItem[];
}

export const AdaptiveDrillRequestSchema = z.object({
  unitCode: z.string().min(1),
  count: z.number().int().min(3).max(20).optional().default(10),
});
export type AdaptiveDrillRequest = z.infer<typeof AdaptiveDrillRequestSchema>;
