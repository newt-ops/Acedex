import { z } from 'zod';

// ==========================================
// Assessment & Progress Contracts
// ==========================================

export const QuestionIdentifierRegex = /^([A-Z]{3}-G(09|10|11|12)-U\d{2}-Q\d{3}|[0-9a-fA-F]{24})$/;

export const SubmitAnswerItemSchema = z.object({
  questionId: z
    .string()
    .regex(
      QuestionIdentifierRegex,
      'questionId must be an external question ID or MongoDB ObjectId'
    ),
  selectedOptionId: z.enum(['A', 'B', 'C', 'D']).nullable(),
});
export type SubmitAnswerItem = z.infer<typeof SubmitAnswerItemSchema>;

export const AssessmentSubmissionSchema = z.object({
  unitId: z.string().min(1),
  attemptId: z.string().uuid().optional(),
  answers: z.array(SubmitAnswerItemSchema).min(1),
  startedAt: z.string().datetime().optional(),
  completedAt: z.string().datetime().optional(),
  durationSeconds: z.number().int().nonnegative().optional(),
});
export type AssessmentSubmission = z.infer<typeof AssessmentSubmissionSchema>;

export interface GradedAnswerItem {
  questionId: string;
  externalId: string;
  selectedOptionId: 'A' | 'B' | 'C' | 'D' | null;
  correctOptionId: 'A' | 'B' | 'C' | 'D';
  isCorrect: boolean;
  explanation: string;
}

export interface AssessmentResultData {
  attemptId: string;
  unitId: string;
  unitCode: string;
  score: number;
  totalQuestions: number;
  percentage: number;
  passed: boolean;
  durationSeconds: number;
  answers: GradedAnswerItem[];
  completedAt: string;
  coinsSpent?: number;
  coinsAwarded?: number;
  recoveryCoinsAwarded?: number;
  xpAwarded?: number;
  newMasteryXp?: number;
  consecutiveFails?: number;
  diagnosticBridgeEligible?: boolean;
  newCoinBalance?: number;
}

export const AssessmentHintRequestSchema = z.object({
  unitId: z.string().min(1),
  questionId: z.string().min(1),
  step: z.union([z.literal(1), z.literal(2)]).default(1),
  alreadyEliminated: z.array(z.enum(['A', 'B', 'C', 'D'])).optional(),
});
export type AssessmentHintRequest = z.infer<typeof AssessmentHintRequestSchema>;

export interface AssessmentHintResponse {
  step: 1 | 2;
  eliminatedOptionId?: 'A' | 'B' | 'C' | 'D';
  hintText?: string;
  coinsSpent: number;
  newCoinBalance?: number;
}

export interface StudentStreakData {
  currentStreak: number;
  longestStreak: number;
  lastActivityDate?: string;
}

export interface StudentProgressOverview {
  overallStats: {
    totalAssessmentsTaken: number;
    totalAssessmentsPassed: number;
    averageScore: number;
    totalTimeSpentSeconds: number;
  };
  streak: StudentStreakData;
  studyStats?: {
    totalUnits: number;
    completedUnits: number;
    inProgressUnits: number;
    completionPercentage: number;
  };
  subjectMastery: Array<{
    subjectCode: string;
    subjectName: string;
    unitsCompleted: number;
    totalUnits: number;
    masteryPercentage: number;
  }>;
  recentAttempts: Array<{
    attemptId: string;
    unitCode: string;
    score: number;
    totalQuestions: number;
    percentage: number;
    passed: boolean;
    completedAt: string;
  }>;
}

export type ProgressAnalyticsTimeframe = '7d' | '30d' | 'term';

export interface AnalyticsTrendPoint {
  dateKey: string;
  short: string;
  label: string;
  hours: number;
  minutes: number;
  qs: number;
  acc: number;
}

export interface AnalyticsTimeframeDataset {
  readinessPct: number;
  projectedScore: number;
  percentile: string;
  delta: string;
  subcopy: string;
  coveragePct: number;
  accuracyPct: number;
  consistencyPct: number;
  completedUnits: number;
  totalUnits: number;
  assessmentsCount: number;
  dailyGoalMinutes: number;
  activeDays: number;
  windowDays: number;
  footerHours: string;
  footerAcc: string;
  footerQs: string;
  points: AnalyticsTrendPoint[];
}

export interface HeatmapDayAnalytics {
  dateKey: string;
  date: string;
  weekdayShort: string;
  hours: number;
  minutes: number;
  qs: number;
  acc: number;
  level: number;
}

export interface SimulatorSubjectBaseline {
  id: string;
  code: string;
  name: string;
  score: number;
}

export interface StudentProgressAnalytics {
  stream: 'natural' | 'social';
  dailyGoalMinutes: number;
  streak: {
    currentStreak: number;
    longestStreak: number;
  };
  timeframes: {
    '7d': AnalyticsTimeframeDataset;
    '30d': AnalyticsTimeframeDataset;
    term: AnalyticsTimeframeDataset;
  };
  heatmapDays: HeatmapDayAnalytics[];
  simulatorSubjects: SimulatorSubjectBaseline[];
}
