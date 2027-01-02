import { Types } from 'mongoose';
import {
  AchievementCategory,
  AchievementItem,
  AchievementsResponse,
  ClaimAchievementResponse,
} from '@acedex/contracts';
import { StudentProgressModel } from '../progress/models/student-progress.model';
import { AdSessionModel } from '../ads/models/ad-session.model';
import { BadRequestError, NotFoundError } from '../../common/errors/app-error';
import { EconomyService } from './economy.service';
import { computeLevelFromXp } from './level.helper';

export interface AchievementDefinition {
  key: string;
  category: AchievementCategory;
  title: string;
  target: number;
  coinReward: number;
  xpReward: number;
}

export const ACHIEVEMENTS_CATALOG: readonly AchievementDefinition[] = [
  // Time Spent (in minutes)
  { key: 'time_60m', category: 'time', title: 'First Hour', target: 60, coinReward: 10, xpReward: 15 },
  { key: 'time_300m', category: 'time', title: 'Dedicated', target: 300, coinReward: 25, xpReward: 35 },
  { key: 'time_1200m', category: 'time', title: 'Grinder', target: 1200, coinReward: 50, xpReward: 75 },

  // Units Mastered
  { key: 'units_1', category: 'units', title: 'First Step', target: 1, coinReward: 10, xpReward: 15 },
  { key: 'units_10', category: 'units', title: 'Scholar', target: 10, coinReward: 30, xpReward: 40 },
  { key: 'units_25', category: 'units', title: 'Mastermind', target: 25, coinReward: 60, xpReward: 80 },

  // Streaks (longest streak in days)
  { key: 'streak_7', category: 'streak', title: 'Week Warrior', target: 7, coinReward: 25, xpReward: 30 },
  { key: 'streak_14', category: 'streak', title: 'Two Weeks', target: 14, coinReward: 40, xpReward: 50 },
  { key: 'streak_30', category: 'streak', title: 'Unstoppable', target: 30, coinReward: 100, xpReward: 120 },

  // Rewarded Ads Watched
  { key: 'ads_5', category: 'ads', title: 'Supporter', target: 5, coinReward: 10, xpReward: 15 },
  { key: 'ads_25', category: 'ads', title: 'Patron', target: 25, coinReward: 25, xpReward: 35 },
  { key: 'ads_100', category: 'ads', title: 'Champion', target: 100, coinReward: 60, xpReward: 80 },
] as const;

export class AchievementsService {
  private static async computeMetrics(userId: string) {
    const userObjectId = new Types.ObjectId(userId);
    const [progress, claimedAdSessions] = await Promise.all([
      EconomyService.ensureWalletInitialized(userObjectId),
      AdSessionModel.countDocuments({ userId: userObjectId, status: 'claimed' }),
    ]);

    const activityMinutes = (progress.dailyActivity || []).reduce(
      (sum, d) => sum + (Number.isFinite(d.minutes) ? Math.max(0, d.minutes) : 0),
      0
    );
    const assessmentMinutes = Math.round(
      (progress.overallStats?.totalTimeSpentSeconds ?? 0) / 60
    );
    const totalMinutes = Math.max(activityMinutes, assessmentMinutes);

    const unitsMastered = (progress.units || []).filter(
      (u) => u.isStudyCompleted || u.passed
    ).length;

    const longestStreak = Math.max(
      progress.streak?.longestStreak ?? 0,
      progress.streak?.currentStreak ?? 0
    );

    const adsWatched = Math.max(
      progress.examAccess?.totalAdsWatched ?? 0,
      claimedAdSessions
    );

    const claimedKeys = new Set(progress.wallet?.rewardedMilestoneKeys || []);
    const masteryXp = progress.wallet?.masteryXp ?? 0;

    return {
      progress,
      totalMinutes,
      unitsMastered,
      longestStreak,
      adsWatched,
      claimedKeys,
      masteryXp,
    };
  }

  public static valueForCategory(
    category: AchievementCategory,
    metrics: {
      totalMinutes: number;
      unitsMastered: number;
      longestStreak: number;
      adsWatched: number;
    }
  ): number {
    switch (category) {
      case 'time':
        return metrics.totalMinutes;
      case 'units':
        return metrics.unitsMastered;
      case 'streak':
        return metrics.longestStreak;
      case 'ads':
        return metrics.adsWatched;
    }
  }

  public static async getAchievements(userId: string): Promise<AchievementsResponse> {
    const metrics = await this.computeMetrics(userId);

    const items: AchievementItem[] = ACHIEVEMENTS_CATALOG.map((def) => {
      const current = this.valueForCategory(def.category, metrics);
      const clampedCurrent = Math.min(current, def.target);
      const progressPct = Math.min(
        100,
        Math.max(0, Math.round((clampedCurrent / def.target) * 100))
      );
      const unlocked = current >= def.target;
      const claimed = metrics.claimedKeys.has(`ACH:${def.key}`);
      return {
        key: def.key,
        category: def.category,
        title: def.title,
        target: def.target,
        current: clampedCurrent,
        progressPct,
        coinReward: def.coinReward,
        xpReward: def.xpReward,
        unlocked,
        claimed,
      };
    });

    const claimableCount = items.filter((i) => i.unlocked && !i.claimed).length;

    return {
      level: computeLevelFromXp(metrics.masteryXp),
      items,
      claimableCount,
    };
  }

  public static async claimAchievement(
    userId: string,
    key: string
  ): Promise<ClaimAchievementResponse> {
    const def = ACHIEVEMENTS_CATALOG.find((a) => a.key === key);
    if (!def) {
      throw new NotFoundError(`Achievement '${key}' not found`);
    }

    const metrics = await this.computeMetrics(userId);
    const current = this.valueForCategory(def.category, metrics);
    if (current < def.target) {
      throw new BadRequestError(`Achievement '${def.title}' is not yet unlocked`);
    }

    const milestoneKey = `ACH:${def.key}`;
    const coinRes = await EconomyService.awardMilestone({
      userId,
      milestoneKey,
      amount: def.coinReward,
      reason: 'Achievement Unlocked',
      metadata: {
        achievementKey: def.key,
        title: def.title,
        category: def.category,
      },
    });

    if (!coinRes.awarded) {
      throw new BadRequestError(`Achievement '${def.title}' already claimed`);
    }

    const xpRes = await EconomyService.awardMasteryXp(
      userId,
      def.xpReward,
      `ACH_XP:${def.key}`
    );

    return {
      key: def.key,
      title: def.title,
      coinsAwarded: coinRes.coinsAwarded,
      xpAwarded: xpRes.xpAwarded,
      newCoinBalance: coinRes.newCoinBalance,
      level: computeLevelFromXp(xpRes.masteryXp),
    };
  }
}
