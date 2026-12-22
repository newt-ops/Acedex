import { z } from 'zod';

// ==========================================
// Study Challenge Calendar Contracts
// ==========================================

export const ChallengeStatusSchema = z.enum(['active', 'completed', 'archived']);
export type ChallengeStatus = z.infer<typeof ChallengeStatusSchema>;

export const ChallengeMoodSchema = z.enum(['low', 'good', 'sharp']);
export type ChallengeMood = z.infer<typeof ChallengeMoodSchema>;

export const ChallengeTaskTemplateSchema = z.object({
  id: z.string().min(1).max(80),
  title: z.string().min(1).max(160),
  subject: z.string().max(48).optional(),
});
export type ChallengeTaskTemplate = z.infer<typeof ChallengeTaskTemplateSchema>;

export const ChallengeDayEntrySchema = z.object({
  dayNumber: z.number().int().min(1).max(365),
  dateKey: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  completed: z.boolean().default(false),
  completedTaskIds: z.array(z.string()).default([]),
  note: z.string().max(500).optional(),
  mood: ChallengeMoodSchema.optional(),
  updatedAt: z.string().optional(),
});
export type ChallengeDayEntry = z.infer<typeof ChallengeDayEntrySchema>;

export const CreateChallengeRequestSchema = z.object({
  clientId: z.string().max(80).optional(),
  title: z.string().min(1).max(80),
  totalDays: z.number().int().min(1).max(365),
  startDateKey: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  reminderEnabled: z.boolean().default(true),
  reminderHour: z.number().int().min(0).max(23).default(19),
  reminderMinute: z.number().int().min(0).max(59).default(30),
  silentBypassEnabled: z.boolean().default(false),
  dailyTasks: z.array(ChallengeTaskTemplateSchema).max(20).default([]),
});
export type CreateChallengeRequest = z.infer<typeof CreateChallengeRequestSchema>;

export const UpdateChallengeRequestSchema = z.object({
  title: z.string().min(1).max(80).optional(),
  totalDays: z.number().int().min(1).max(365).optional(),
  reminderEnabled: z.boolean().optional(),
  reminderHour: z.number().int().min(0).max(23).optional(),
  reminderMinute: z.number().int().min(0).max(59).optional(),
  silentBypassEnabled: z.boolean().optional(),
  dailyTasks: z.array(ChallengeTaskTemplateSchema).max(20).optional(),
  status: ChallengeStatusSchema.optional(),
});
export type UpdateChallengeRequest = z.infer<typeof UpdateChallengeRequestSchema>;

export const UpsertChallengeDayRequestSchema = z.object({
  dateKey: z.string().regex(/^\d{4}-\d{2}-\d{2}$/).optional(),
  completed: z.boolean().optional(),
  completedTaskIds: z.array(z.string()).max(40).optional(),
  note: z.string().max(500).optional(),
  mood: ChallengeMoodSchema.nullable().optional(),
});
export type UpsertChallengeDayRequest = z.infer<typeof UpsertChallengeDayRequestSchema>;

export interface StudyChallengeDTO {
  id: string;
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
  createdAt: string;
  updatedAt: string;
}
