import { AdminAdAnalyticsData, AdConfigData } from '@acedex/contracts';
import { AdSessionModel } from './models/ad-session.model';
import { AdConfigModel } from './models/ad-config.model';
import { AdsService } from './ads.service';
import { AuditService } from '../audit/audit.service';
import { logger } from '../../common/utils/logger';

export class AdminAdsService {
  /**
   * Aggregates ad viewing metrics, completion funnel rates, and revenue proxies
   */
  public static async getAdAnalytics(): Promise<AdminAdAnalyticsData> {
    const now = new Date();
    const startOfToday = new Date(now);
    startOfToday.setUTCHours(0, 0, 0, 0);

    const sevenDaysAgo = new Date(now.getTime() - 7 * 24 * 3600 * 1000);
    const thirtyDaysAgo = new Date(now.getTime() - 30 * 24 * 3600 * 1000);

    const [
      totalSessionsStarted,
      totalAdsCompleted,
      uniqueViewersTodayList,
      streakRepairCount,
      examAccessCount,
      offlinePackCount,
      androidCount,
      iosCount,
      todayCompletedCount,
      last7DaysCompletedCount,
      last30DaysCompletedCount,
    ] = await Promise.all([
      AdSessionModel.countDocuments({}),
      AdSessionModel.countDocuments({ status: 'claimed' }),
      AdSessionModel.distinct('userId', {
        status: 'claimed',
        claimedAt: { $gte: startOfToday },
      }),
      AdSessionModel.countDocuments({ status: 'claimed', rewardType: 'streak_repair' }),
      AdSessionModel.countDocuments({ status: 'claimed', rewardType: 'exam_access' }),
      AdSessionModel.countDocuments({ status: 'claimed', rewardType: 'offline_pack' }),
      AdSessionModel.countDocuments({ status: 'claimed', platform: 'android' }),
      AdSessionModel.countDocuments({ status: 'claimed', platform: 'ios' }),
      AdSessionModel.countDocuments({ status: 'claimed', claimedAt: { $gte: startOfToday } }),
      AdSessionModel.countDocuments({ status: 'claimed', claimedAt: { $gte: sevenDaysAgo } }),
      AdSessionModel.countDocuments({ status: 'claimed', claimedAt: { $gte: thirtyDaysAgo } }),
    ]);

    const completionFunnelRate =
      totalSessionsStarted > 0
        ? Math.round((totalAdsCompleted / totalSessionsStarted) * 1000) / 10
        : 0;

    const cfg = await AdConfigModel.findOne({ singletonId: 'global_ad_config' }).lean();
    const ecpm =
      typeof cfg?.estimatedEcpmUsd === 'number' && cfg.estimatedEcpmUsd >= 0
        ? cfg.estimatedEcpmUsd
        : 1.5;
    const est = (count: number) => Math.round(((count / 1000) * ecpm) * 10000) / 10000;

    return {
      summary: {
        totalAdsCompleted,
        totalSessionsStarted,
        completionFunnelRate,
        uniqueViewersToday: uniqueViewersTodayList.length,
      },
      byRewardType: {
        streakRepair: streakRepairCount,
        examAccess: examAccessCount,
        offlinePack: offlinePackCount,
      },
      byPlatform: {
        android: androidCount,
        ios: iosCount,
      },
      timeSeries: {
        today: todayCompletedCount,
        last7Days: last7DaysCompletedCount,
        last30Days: last30DaysCompletedCount,
      },
      revenue: {
        estimatedEcpmUsd: ecpm,
        estimatedTotalUsd: est(totalAdsCompleted),
        estimatedTodayUsd: est(todayCompletedCount),
        estimatedLast7DaysUsd: est(last7DaysCompletedCount),
        estimatedLast30DaysUsd: est(last30DaysCompletedCount),
        isLiveReporting: false,
      },
    };
  }

  /**
   * Retrieves paginated ad sessions for auditing
   */
  public static async getAdSessions(page = 1, limit = 20) {
    const skip = (page - 1) * limit;

    const [total, sessions] = await Promise.all([
      AdSessionModel.countDocuments({}),
      AdSessionModel.find({})
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .populate('userId', 'displayName email phone acedexId role')
        .lean(),
    ]);

    return {
      sessions,
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  /**
   * Updates remote Unity Ad configurations and policies with audit logging
   */
  public static async updateConfig(
    updates: Partial<{
      isAdsEnabled: boolean;
      enabled: boolean;
      androidGameId: string;
      iosGameId: string;
      androidPlacement: string;
      iosPlacement: string;
      androidPlacements: string[];
      iosPlacements: string[];
      estimatedEcpmUsd: number;
      policies: {
        streakRepair?: { enabled?: boolean; cooldownHours?: number; expiryDays?: number };
        examAccess?: { enabled?: boolean; ticketsPerAd?: number; starterTickets?: number };
        offlinePack?: { enabled?: boolean; durationHours?: number };
        bonusCoins?: {
          enabled?: boolean;
          coinsPerAd?: number;
          dailyLimit?: number;
          cooldownMinutes?: number;
        };
      };
    }>,
    adminContext?: { userId?: string; email?: string }
  ): Promise<AdConfigData> {
    let config = await AdConfigModel.findOne({ singletonId: 'global_ad_config' });

    if (!config) {
      config = new AdConfigModel({ singletonId: 'global_ad_config' });
    }

    if (typeof updates.isAdsEnabled === 'boolean') {
      config.isAdsEnabled = updates.isAdsEnabled;
    } else if (typeof updates.enabled === 'boolean') {
      config.isAdsEnabled = updates.enabled;
    }
    if (updates.androidGameId !== undefined) config.androidGameId = updates.androidGameId.trim();
    if (updates.iosGameId !== undefined) config.iosGameId = updates.iosGameId.trim();
    if (Array.isArray(updates.androidPlacements)) {
      const cleaned = Array.from(
        new Set(updates.androidPlacements.map((p) => String(p || '').trim()).filter(Boolean))
      );
      config.androidPlacements = cleaned;
      if (cleaned[0]) config.androidPlacement = cleaned[0];
    } else if (updates.androidPlacement !== undefined) {
      config.androidPlacement = updates.androidPlacement.trim();
    }
    if (Array.isArray(updates.iosPlacements)) {
      const cleaned = Array.from(
        new Set(updates.iosPlacements.map((p) => String(p || '').trim()).filter(Boolean))
      );
      config.iosPlacements = cleaned;
      if (cleaned[0]) config.iosPlacement = cleaned[0];
    } else if (updates.iosPlacement !== undefined) {
      config.iosPlacement = updates.iosPlacement.trim();
    }
    if (typeof updates.estimatedEcpmUsd === 'number' && Number.isFinite(updates.estimatedEcpmUsd) && updates.estimatedEcpmUsd >= 0) {
      config.estimatedEcpmUsd = updates.estimatedEcpmUsd;
    }

    if (updates.policies) {
      if (updates.policies.streakRepair) {
        if (typeof updates.policies.streakRepair.enabled === 'boolean') {
          config.policies.streakRepair.enabled = updates.policies.streakRepair.enabled;
        }
        if (typeof updates.policies.streakRepair.cooldownHours === 'number') {
          config.policies.streakRepair.cooldownHours = Math.max(0, updates.policies.streakRepair.cooldownHours);
        }
        if (typeof updates.policies.streakRepair.expiryDays === 'number') {
          config.policies.streakRepair.expiryDays = Math.max(1, updates.policies.streakRepair.expiryDays);
        }
      }
      if (updates.policies.examAccess) {
        if (typeof updates.policies.examAccess.enabled === 'boolean') {
          config.policies.examAccess.enabled = updates.policies.examAccess.enabled;
        }
        if (typeof updates.policies.examAccess.ticketsPerAd === 'number') {
          config.policies.examAccess.ticketsPerAd = updates.policies.examAccess.ticketsPerAd;
        }
        if (typeof updates.policies.examAccess.starterTickets === 'number') {
          config.policies.examAccess.starterTickets = updates.policies.examAccess.starterTickets;
        }
      }
      if (updates.policies.offlinePack) {
        if (typeof updates.policies.offlinePack.enabled === 'boolean') {
          config.policies.offlinePack.enabled = updates.policies.offlinePack.enabled;
        }
        if (typeof updates.policies.offlinePack.durationHours === 'number') {
          config.policies.offlinePack.durationHours = updates.policies.offlinePack.durationHours;
        }
      }
      if (updates.policies.bonusCoins) {
        if (!config.policies.bonusCoins) {
          config.policies.bonusCoins = {
            enabled: true,
            coinsPerAd: 10,
            dailyLimit: 5,
            cooldownMinutes: 10,
          };
        }
        if (typeof updates.policies.bonusCoins.enabled === 'boolean') {
          config.policies.bonusCoins.enabled = updates.policies.bonusCoins.enabled;
        }
        if (typeof updates.policies.bonusCoins.coinsPerAd === 'number') {
          config.policies.bonusCoins.coinsPerAd = Math.max(1, updates.policies.bonusCoins.coinsPerAd);
        }
        if (typeof updates.policies.bonusCoins.dailyLimit === 'number') {
          config.policies.bonusCoins.dailyLimit = Math.max(1, Math.round(updates.policies.bonusCoins.dailyLimit));
        }
        if (typeof updates.policies.bonusCoins.cooldownMinutes === 'number') {
          config.policies.bonusCoins.cooldownMinutes = Math.max(0, Math.round(updates.policies.bonusCoins.cooldownMinutes));
        }
        config.markModified('policies');
      }
    }

    await config.save();

    await AuditService.record({
      userId: adminContext?.userId,
      userEmail: adminContext?.email,
      action: 'UPDATE_AD_CONFIG',
      resource: 'ad_config',
      resourceId: config._id.toString(),
      details: updates,
    });

    logger.info({ adminContext, updates }, 'Ad configuration updated by admin');
    return AdsService.getConfig();
  }
}
