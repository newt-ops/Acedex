import { z } from 'zod';

// ==========================================
// XP Levels & Achievements Contracts
// ==========================================

export const AchievementCategorySchema = z.enum([
  'time',
  'units',
  'streak',
  'ads',
]);
export type AchievementCategory = z.infer<typeof AchievementCategorySchema>;

export interface LevelProgressData {
  level: number;
  title: string;
  totalXp: number;
  xpIntoLevel: number;
  xpForNextLevel: number;
  progressPct: number; // 0..100
}

export interface AchievementItem {
  key: string;
  category: AchievementCategory;
  title: string;
  target: number;
  current: number;
  progressPct: number; // 0..100
  coinReward: number;
  xpReward: number;
  unlocked: boolean;
  claimed: boolean;
}

export interface AchievementsResponse {
  level: LevelProgressData;
  items: AchievementItem[];
  claimableCount: number;
}

export const ClaimAchievementRequestSchema = z.object({
  key: z.string().min(1),
});
export type ClaimAchievementRequest = z.infer<typeof ClaimAchievementRequestSchema>;

export interface ClaimAchievementResponse {
  key: string;
  title: string;
  coinsAwarded: number;
  xpAwarded: number;
  newCoinBalance: number;
  level: LevelProgressData;
}
