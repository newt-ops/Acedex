import { Types } from 'mongoose';
import {
  CoinTxCategory,
  EconomyStoreItem,
  EconomyStoreItemKey,
  SpendCoinsRequest,
  SpendCoinsResponse,
  WalletOverviewResponse,
} from '@acedex/contracts';
import { computeLevelFromXp } from './level.helper';
import {
  IStudentProgressDocument,
  StudentProgressModel,
} from '../progress/models/student-progress.model';
import { UnitModel } from '../curriculum/models/unit.model';
import { AdConfigModel } from '../ads/models/ad-config.model';
import { CoinTransactionModel } from './models/coin-transaction.model';
import {
  AppError,
  BadRequestError,
  ForbiddenError,
  NotFoundError,
  TooManyRequestsError,
} from '../../common/errors/app-error';
import { logger } from '../../common/utils/logger';

export const ACE_COINS_CONFIG = {
  WELCOME_BONUS: 25,
  UNIT_COMPLETE_REWARD: 0,
  ASSESSMENT_PASS_REWARD: 5,
  ASSESSMENT_PERFECT_BONUS: 0,
  MODULE_COMPLETE_REWARD: 0,
  DAILY_STREAK_REWARD: 5,
  SEVEN_DAY_STREAK_BONUS: 50,
  DEFAULT_COINS_PER_AD: 10,
  DEFAULT_DAILY_COIN_ADS_LIMIT: 10,
  DEFAULT_COIN_AD_COOLDOWN_MINUTES: 0,
  STREAK_REPAIR_EXPIRY_DAYS: 3,
  UNIT_ASSESSMENT_COST: 15,
  MOCK_EXAM_COST: 50,
  MOCK_EXAM_PASS_REWARD: 15,
  MISTAKE_RECOVERY_PER_Q: 1,
  MISTAKE_RECOVERY_MAX_PER_ATTEMPT: 5,
  RECOVERY_BRIDGE_PASS_REWARD: 3,
  REVIEW_REMASTERY_REWARD: 2,
  DAILY_STREAK_XP: 10,
  AD_WATCH_XP: 5,
  UNIT_COMPLETE_XP: 10,
  MODULE_COMPLETE_XP: 25,
  ASSESSMENT_PASS_XP: 25,
  ASSESSMENT_EFFORT_XP: 5,
  MOCK_EXAM_PASS_XP: 50,
  RECOVERY_BRIDGE_XP: 15,
  REVIEW_REMASTERY_XP: 15,
  HINT_STEP2_COST: 2,
} as const;

export function getReadinessTierFromXp(xp: number): string {
  return computeLevelFromXp(xp).title;
}

const BASE_STORE_CATALOG: EconomyStoreItem[] = [
  {
    itemKey: 'unit_assessment',
    title: 'Unit 15-Q Assessment Unlock',
    description: 'Pay 15 AC once to permanently unlock this unit assessment and earn +5 AC when you pass (≥70%).',
    cost: 15,
    category: 'access',
    canWatchAdInstead: true,
    adRewardType: 'bonus_coins',
  },
  {
    itemKey: 'offline_pack',
    title: '24h Offline Answer Keys',
    description: 'Caches unit answer keys & explanations offline for 24 hours.',
    cost: 45,
    category: 'access',
    canWatchAdInstead: true,
    adRewardType: 'offline_pack',
  },
  {
    itemKey: 'streak_repair',
    title: 'Streak Repair Shield',
    description: 'Restore a broken daily study streak back to your momentum count.',
    cost: 60,
    category: 'boost',
    canWatchAdInstead: true,
    adRewardType: 'streak_repair',
  },
  {
    itemKey: 'ai_plan_pass',
    title: 'AI Study Program Pass',
    description: 'Generate or recalibrate your ACEDEX AI Topic Study Plan without waiting for an ad.',
    cost: 100,
    category: 'boost',
    canWatchAdInstead: true,
    adRewardType: 'ai_study_plan',
  },
  {
    itemKey: 'badge_euee_gold',
    title: 'EUEE Gold Scholar Badge',
    description: 'Displays a signature gold academic honor seal on your Student Profile.',
    cost: 120,
    category: 'badge',
    canWatchAdInstead: false,
  },
  {
    itemKey: 'badge_stem_master',
    title: 'Honors Stream Master Crest',
    description: 'Exclusive honors distinction for dedicated high-score EUEE candidates.',
    cost: 180,
    category: 'badge',
    canWatchAdInstead: false,
  },
  {
    itemKey: 'badge_midnight_scholar',
    title: 'Night Owl Merit Emblem',
    description: 'Rare badge earned by relentless late-night ACEDEX problem solvers.',
    cost: 250,
    category: 'badge',
    canWatchAdInstead: false,
  },
];

export class EconomyService {
  private static _indexesVerified = false;

  /**
   * Drops legacy compound sparse index on `{ userId, milestoneKey }` if present and
   * ensures the partial unique index (indexing only string milestoneKey values) is active.
   */
  public static async ensureTransactionIndexes(): Promise<void> {
    if (this._indexesVerified) return;
    try {
      const existing = await CoinTransactionModel.collection.indexes();
      const legacy = existing.find(
        (idx) =>
          idx.name === 'userId_1_milestoneKey_1' && !idx.partialFilterExpression
      );
      if (legacy) {
        await CoinTransactionModel.collection.dropIndex('userId_1_milestoneKey_1');
        logger.info('Dropped legacy sparse userId_1_milestoneKey_1 index');
      }
      await CoinTransactionModel.syncIndexes();
      this._indexesVerified = true;
    } catch (err: any) {
      logger.error({ err: err?.message }, 'Failed to verify coin transaction indexes; will retry');
      this._indexesVerified = false;
    }
  }

  /**
   * Current Ethiopia (EAT, UTC+3) calendar day key (YYYY-MM-DD).
   */
  public static getEatTodayKey(now = new Date()): string {
    const eatOffsetMs = 3 * 60 * 60 * 1000;
    return new Date(now.getTime() + eatOffsetMs).toISOString().slice(0, 10);
  }

  /**
   * Ensures a StudentProgress document and its Ace Coins wallet exist cleanly,
   * granting the one-time 25 AC Welcome Bonus to both new and legacy student records.
   */
  public static async ensureWalletInitialized(
    userId: string | Types.ObjectId
  ): Promise<IStudentProgressDocument> {
    await this.ensureTransactionIndexes();
    const userObjectId = new Types.ObjectId(userId);
    let progress = await StudentProgressModel.findOne({ userId: userObjectId });

    if (!progress) {
      progress = await StudentProgressModel.create({
        userId: userObjectId,
        overallStats: {
          totalAssessmentsTaken: 0,
          totalAssessmentsPassed: 0,
          averageScore: 0,
          totalTimeSpentSeconds: 0,
        },
        streak: {
          currentStreak: 0,
          longestStreak: 0,
          lastActivityDate: '',
          previousBrokenStreak: 0,
        },
        examAccess: { ticketsAvailable: 2, totalAdsWatched: 0 },
        offlineAccess: { unlockedUnits: [] },
        units: [],
        subjectMastery: [],
        topicModules: [],
        wallet: {
          balance: ACE_COINS_CONFIG.WELCOME_BONUS,
          lifetimeEarned: ACE_COINS_CONFIG.WELCOME_BONUS,
          lifetimeSpent: 0,
          rewardedMilestoneKeys: ['WELCOME_BONUS'],
          dailyCoinAdsDate: '',
          dailyCoinAdsCount: 0,
          aiPlanPasses: 0,
          assessmentPasses: 0,
          unlockedAssessmentUnitCodes: [],
          unlockedBadges: [],
        },
      });

      await this.recordTransactionSafe({
        userId: userObjectId,
        type: 'earn_welcome',
        amount: ACE_COINS_CONFIG.WELCOME_BONUS,
        balanceAfter: progress.wallet.balance,
        reason: 'Welcome Bonus',
        milestoneKey: 'WELCOME_BONUS',
      });

      return progress;
    }

    const hasWelcome =
      progress.wallet?.rewardedMilestoneKeys?.includes('WELCOME_BONUS') ?? false;
    if (!hasWelcome) {
      const upgraded = await StudentProgressModel.findOneAndUpdate(
        {
          userId: userObjectId,
          'wallet.rewardedMilestoneKeys': { $ne: 'WELCOME_BONUS' },
        },
        {
          $addToSet: { 'wallet.rewardedMilestoneKeys': 'WELCOME_BONUS' },
          $inc: {
            'wallet.balance': ACE_COINS_CONFIG.WELCOME_BONUS,
            'wallet.lifetimeEarned': ACE_COINS_CONFIG.WELCOME_BONUS,
          },
        },
        { new: true }
      );
      if (upgraded) {
        progress = upgraded;
        await this.recordTransactionSafe({
          userId: userObjectId,
          type: 'earn_welcome',
          amount: ACE_COINS_CONFIG.WELCOME_BONUS,
          balanceAfter: progress.wallet.balance,
          reason: 'Welcome Bonus',
          milestoneKey: 'WELCOME_BONUS',
        });
      }
    }

    return progress;
  }

  private static async recordTransactionSafe(params: {
    userId: Types.ObjectId;
    type: 'earn_welcome' | 'earn_milestone' | 'earn_ad' | 'spend';
    amount: number;
    balanceAfter: number;
    reason: string;
    milestoneKey?: string;
    itemKey?: EconomyStoreItem['itemKey'];
    metadata?: Record<string, unknown>;
  }): Promise<void> {
    try {
      await CoinTransactionModel.create(params);
    } catch (err: any) {
      // Ignore duplicate unique milestoneKey race errors only when milestoneKey is set
      if (!(err?.code === 11000 && params.milestoneKey)) {
        logger.warn({ err: err?.message, type: params.type }, 'Failed to write coin transaction audit record');
      }
    }
  }

  /**
   * Resolves live bonus_coins ad policy with safe defaults.
   */
  public static async getBonusCoinsAdPolicy(): Promise<{
    enabled: boolean;
    coinsPerAd: number;
    dailyLimit: number;
    cooldownMinutes: number;
  }> {
    const config = await AdConfigModel.findOne({ singletonId: 'global_ad_config' }).lean();
    const policy = config?.policies?.bonusCoins;
    if (policy?.coinsPerAd === 40) {
      await AdConfigModel.updateOne(
        { singletonId: 'global_ad_config', 'policies.bonusCoins.coinsPerAd': 40 },
        { $set: { 'policies.bonusCoins.coinsPerAd': ACE_COINS_CONFIG.DEFAULT_COINS_PER_AD } }
      );
    }
    const rawDaily = policy?.dailyLimit;
    const rawCooldown = policy?.cooldownMinutes;
    return {
      enabled: policy?.enabled ?? true,
      coinsPerAd:
        policy?.coinsPerAd === 40
          ? ACE_COINS_CONFIG.DEFAULT_COINS_PER_AD
          : (policy?.coinsPerAd ?? ACE_COINS_CONFIG.DEFAULT_COINS_PER_AD),
      dailyLimit:
        typeof rawDaily === 'number' && rawDaily > 0 && rawDaily !== 5
          ? rawDaily
          : ACE_COINS_CONFIG.DEFAULT_DAILY_COIN_ADS_LIMIT,
      cooldownMinutes:
        typeof rawCooldown === 'number' && rawCooldown >= 0 && rawCooldown !== 10
          ? rawCooldown
          : ACE_COINS_CONFIG.DEFAULT_COIN_AD_COOLDOWN_MINUTES,
    };
  }

  /**
   * Grants non-spendable Mastery XP (optionally idempotent via xpMilestoneKey).
   */
  public static async awardMasteryXp(
    userId: string | Types.ObjectId,
    amount: number,
    xpMilestoneKey?: string
  ): Promise<{ awarded: boolean; xpAwarded: number; masteryXp: number; readinessTier: string }> {
    const safeAmount = Math.max(0, Math.round(amount));
    const progress = await this.ensureWalletInitialized(userId);
    const userObjectId = new Types.ObjectId(userId);

    if (safeAmount <= 0) {
      const currentXp = progress.wallet?.masteryXp ?? 0;
      return {
        awarded: false,
        xpAwarded: 0,
        masteryXp: currentXp,
        readinessTier: getReadinessTierFromXp(currentXp),
      };
    }

    const filter: Record<string, unknown> = { userId: userObjectId };
    const update: Record<string, unknown> = { $inc: { 'wallet.masteryXp': safeAmount } };
    if (xpMilestoneKey) {
      filter['wallet.xpMilestoneKeys'] = { $ne: xpMilestoneKey };
      update.$addToSet = { 'wallet.xpMilestoneKeys': xpMilestoneKey };
    }

    const updated = await StudentProgressModel.findOneAndUpdate(filter, update, { new: true });
    if (!updated) {
      const currentXp = progress.wallet?.masteryXp ?? 0;
      return {
        awarded: false,
        xpAwarded: 0,
        masteryXp: currentXp,
        readinessTier: getReadinessTierFromXp(currentXp),
      };
    }

    const newXp = updated.wallet?.masteryXp ?? safeAmount;
    return {
      awarded: true,
      xpAwarded: safeAmount,
      masteryXp: newXp,
      readinessTier: getReadinessTierFromXp(newXp),
    };
  }

  /**
   * Rewards +1 AC per previously missed question answered correctly on retry,
   * once per question lifetime (capped per attempt).
   */
  public static async awardMistakeRecoveryBonus(
    userId: string | Types.ObjectId,
    unitCode: string,
    correctedExternalIds: string[]
  ): Promise<{ coinsAwarded: number; newCoinBalance: number; recoveredCount: number }> {
    const userObjectId = new Types.ObjectId(userId);
    const progress = await this.ensureWalletInitialized(userObjectId);
    const alreadyRecovered = new Set(progress.wallet?.recoveredQuestionIds || []);
    const uniqueFresh = Array.from(new Set(correctedExternalIds))
      .filter((id) => id && !alreadyRecovered.has(id))
      .slice(0, ACE_COINS_CONFIG.MISTAKE_RECOVERY_MAX_PER_ATTEMPT);

    if (uniqueFresh.length === 0) {
      return {
        coinsAwarded: 0,
        newCoinBalance: progress.wallet?.balance ?? 0,
        recoveredCount: 0,
      };
    }

    const reward = uniqueFresh.length * ACE_COINS_CONFIG.MISTAKE_RECOVERY_PER_Q;
    const updated = await StudentProgressModel.findOneAndUpdate(
      { userId: userObjectId },
      {
        $addToSet: { 'wallet.recoveredQuestionIds': { $each: uniqueFresh } },
        $inc: {
          'wallet.balance': reward,
          'wallet.lifetimeEarned': reward,
        },
      },
      { new: true }
    );

    if (!updated) {
      return {
        coinsAwarded: 0,
        newCoinBalance: progress.wallet?.balance ?? 0,
        recoveredCount: 0,
      };
    }

    await this.recordTransactionSafe({
      userId: userObjectId,
      type: 'earn_milestone',
      amount: reward,
      balanceAfter: updated.wallet.balance,
      reason: 'Mistake Recovery',
      metadata: { unitCode, recoveredCount: uniqueFresh.length },
    });

    return {
      coinsAwarded: reward,
      newCoinBalance: updated.wallet.balance,
      recoveredCount: uniqueFresh.length,
    };
  }

  /**
   * Charges a small AC amount (e.g. progressive hint step 2) atomically.
   */
  public static async chargeUtilityCoins(
    userId: string | Types.ObjectId,
    cost: number,
    reason: string,
    metadata?: Record<string, unknown>
  ): Promise<{ coinsSpent: number; newCoinBalance: number }> {
    const userObjectId = new Types.ObjectId(userId);
    const progress = await this.ensureWalletInitialized(userObjectId);
    const charged = await StudentProgressModel.findOneAndUpdate(
      { userId: userObjectId, 'wallet.balance': { $gte: cost } },
      {
        $inc: {
          'wallet.balance': -cost,
          'wallet.lifetimeSpent': cost,
        },
      },
      { new: true }
    );
    if (!charged) {
      throw new ForbiddenError(
        `Requires ${cost} AC (balance: ${progress.wallet?.balance ?? 0} AC).`,
        'INSUFFICIENT_COINS',
        { requiredCoins: cost, currentBalance: progress.wallet?.balance ?? 0 }
      );
    }
    await this.recordTransactionSafe({
      userId: userObjectId,
      type: 'spend',
      amount: -cost,
      balanceAfter: charged.wallet.balance,
      reason,
      metadata,
    });
    return { coinsSpent: cost, newCoinBalance: charged.wallet.balance };
  }

  /**
   * Idempotent server-side milestone award — each unique `milestoneKey` (e.g.
   * `UNIT:PHY-G09-U01`, `MODULE:MAT-M01`, `ASSESS:MAT-G10-U02`) pays out ONCE per student.
   */
  public static async awardMilestone(params: {
    userId: string | Types.ObjectId;
    milestoneKey: string;
    amount: number;
    reason: string;
    metadata?: Record<string, unknown>;
  }): Promise<{ awarded: boolean; coinsAwarded: number; newCoinBalance: number }> {
    const progress = await this.ensureWalletInitialized(params.userId);
    const userObjectId = new Types.ObjectId(params.userId);

    const existingTx = await CoinTransactionModel.exists({
      userId: userObjectId,
      milestoneKey: params.milestoneKey,
    });
    if (existingTx) {
      // Self-heal rewardedMilestoneKeys so wallet state and ledger stay strictly consistent
      await StudentProgressModel.updateOne(
        { userId: userObjectId },
        { $addToSet: { 'wallet.rewardedMilestoneKeys': params.milestoneKey } }
      );
      return {
        awarded: false,
        coinsAwarded: 0,
        newCoinBalance: progress.wallet?.balance ?? 0,
      };
    }

    const updated = await StudentProgressModel.findOneAndUpdate(
      {
        userId: userObjectId,
        'wallet.rewardedMilestoneKeys': { $ne: params.milestoneKey },
      },
      {
        $addToSet: { 'wallet.rewardedMilestoneKeys': params.milestoneKey },
        $inc: {
          'wallet.balance': params.amount,
          'wallet.lifetimeEarned': params.amount,
        },
      },
      { new: true }
    );

    if (!updated) {
      return {
        awarded: false,
        coinsAwarded: 0,
        newCoinBalance: progress.wallet?.balance ?? 0,
      };
    }

    await this.recordTransactionSafe({
      userId: userObjectId,
      type: 'earn_milestone',
      amount: params.amount,
      balanceAfter: updated.wallet.balance,
      reason: params.reason,
      milestoneKey: params.milestoneKey,
      metadata: params.metadata,
    });

    logger.info(
      {
        userId: userObjectId.toString(),
        milestoneKey: params.milestoneKey,
        coinsAwarded: params.amount,
        balance: updated.wallet.balance,
      },
      'Ace Coins milestone awarded'
    );

    return {
      awarded: true,
      coinsAwarded: params.amount,
      newCoinBalance: updated.wallet.balance,
    };
  }

  /**
   * Validates bonus_coins ad daily quota and cooldown before starting an ad session.
   */
  public static async assertCanEarnAdCoins(
    userId: string | Types.ObjectId
  ): Promise<{
    coinsPerAd: number;
    dailyLimit: number;
    remaining: number;
    cooldownSeconds: number;
    nextAvailableAt?: string;
  }> {
    const policy = await this.getBonusCoinsAdPolicy();
    if (!policy.enabled) {
      throw new BadRequestError('Bonus coin ads are currently disabled');
    }

    const progress = await this.ensureWalletInitialized(userId);
    const todayKey = this.getEatTodayKey();
    const countToday =
      progress.wallet?.dailyCoinAdsDate === todayKey
        ? (progress.wallet?.dailyCoinAdsCount ?? 0)
        : 0;
    const remaining = Math.max(0, policy.dailyLimit - countToday);

    if (remaining <= 0) {
      throw new TooManyRequestsError(
        `Daily coin ad limit reached (${policy.dailyLimit}/${policy.dailyLimit}). Resets at 00:00 EAT.`
      );
    }

    if (policy.cooldownMinutes > 0 && progress.wallet?.lastCoinAdAt) {
      const elapsedMs = Date.now() - new Date(progress.wallet.lastCoinAdAt).getTime();
      const cooldownMs = policy.cooldownMinutes * 60 * 1000;
      if (elapsedMs < cooldownMs) {
        const waitSeconds = Math.ceil((cooldownMs - elapsedMs) / 1000);
        const waitMinutes = Math.ceil(waitSeconds / 60);
        throw new TooManyRequestsError(
          `Please wait ${waitMinutes} min before watching another coin ad.`
        );
      }
    }

    return {
      coinsPerAd: policy.coinsPerAd,
      dailyLimit: policy.dailyLimit,
      remaining,
      cooldownSeconds: 0,
    };
  }

  /**
   * Credits bonus Ace Coins after a verified Rewarded Ad (`rewardType: 'bonus_coins'`).
   */
  public static async awardAdCoins(userId: string | Types.ObjectId): Promise<{
    coinsAwarded: number;
    newCoinBalance: number;
    dailyCoinAdsRemaining: number;
  }> {
    const policy = await this.getBonusCoinsAdPolicy();
    await this.assertCanEarnAdCoins(userId);

    const userObjectId = new Types.ObjectId(userId);
    const todayKey = this.getEatTodayKey();
    const now = new Date();

    // Reset daily counter cleanly if calendar day rolled over in EAT
    await StudentProgressModel.updateOne(
      {
        userId: userObjectId,
        'wallet.dailyCoinAdsDate': { $ne: todayKey },
      },
      {
        $set: {
          'wallet.dailyCoinAdsDate': todayKey,
          'wallet.dailyCoinAdsCount': 0,
        },
      }
    );

    const updated = await StudentProgressModel.findOneAndUpdate(
      {
        userId: userObjectId,
        'wallet.dailyCoinAdsCount': { $lt: policy.dailyLimit },
      },
      {
        $set: {
          'wallet.dailyCoinAdsDate': todayKey,
          'wallet.lastCoinAdAt': now,
        },
        $inc: {
          'wallet.dailyCoinAdsCount': 1,
          'wallet.balance': policy.coinsPerAd,
          'wallet.lifetimeEarned': policy.coinsPerAd,
        },
      },
      { new: true }
    );

    if (!updated) {
      throw new TooManyRequestsError(
        `Daily coin ad limit reached (${policy.dailyLimit}/${policy.dailyLimit}). Resets at 00:00 EAT.`
      );
    }

    await this.recordTransactionSafe({
      userId: userObjectId,
      type: 'earn_ad',
      amount: policy.coinsPerAd,
      balanceAfter: updated.wallet.balance,
      reason: 'Rewarded Ad',
      metadata: { category: 'ad' },
    });

    await this.awardMasteryXp(userObjectId, ACE_COINS_CONFIG.AD_WATCH_XP);

    const remaining = Math.max(0, policy.dailyLimit - (updated.wallet.dailyCoinAdsCount ?? 0));

    return {
      coinsAwarded: policy.coinsPerAd,
      newCoinBalance: updated.wallet.balance,
      dailyCoinAdsRemaining: remaining,
    };
  }

  /**
   * Unlocks a specific unit's assessment permanently (pay 10 AC once per unit).
   * Subsequent retakes for an already-unlocked unit cost 0 AC.
   */
  public static async consumeUnitAssessmentEntry(
    userId: string | Types.ObjectId,
    unitCode: string
  ): Promise<{ coinsSpent: number; newCoinBalance: number }> {
    const userObjectId = new Types.ObjectId(userId);
    const normalizedCode = unitCode.toUpperCase().trim();
    const progress = await this.ensureWalletInitialized(userObjectId);

    const unlockedList = (progress.wallet?.unlockedAssessmentUnitCodes || []).map((c) =>
      c.toUpperCase().trim()
    );
    const hasAttemptedBefore = (progress.units || []).some(
      (u) => u.unitCode.toUpperCase().trim() === normalizedCode && u.attemptsCount > 0
    );

    // 1. If already permanently unlocked for this unit, charge 0 AC
    if (unlockedList.includes(normalizedCode) || hasAttemptedBefore) {
      if (!unlockedList.includes(normalizedCode)) {
        await StudentProgressModel.updateOne(
          { userId: userObjectId },
          { $addToSet: { 'wallet.unlockedAssessmentUnitCodes': normalizedCode } }
        );
      }
      return {
        coinsSpent: 0,
        newCoinBalance: progress.wallet?.balance ?? 0,
      };
    }

    // 2. If the student has a legacy assessment pass, consume 1 pass & permanently unlock unit
    const passUsed = await StudentProgressModel.findOneAndUpdate(
      { userId: userObjectId, 'wallet.assessmentPasses': { $gt: 0 } },
      {
        $inc: { 'wallet.assessmentPasses': -1 },
        $addToSet: { 'wallet.unlockedAssessmentUnitCodes': normalizedCode },
      },
      { new: true }
    );
    if (passUsed) {
      return {
        coinsSpent: 0,
        newCoinBalance: passUsed.wallet.balance,
      };
    }

    // 3. Otherwise atomically charge 10 Ace Coins once and permanently unlock this unit
    const cost = ACE_COINS_CONFIG.UNIT_ASSESSMENT_COST;
    const charged = await StudentProgressModel.findOneAndUpdate(
      { userId: userObjectId, 'wallet.balance': { $gte: cost } },
      {
        $inc: {
          'wallet.balance': -cost,
          'wallet.lifetimeSpent': cost,
        },
        $addToSet: { 'wallet.unlockedAssessmentUnitCodes': normalizedCode },
      },
      { new: true }
    );

    if (!charged) {
      const currentBal = progress.wallet?.balance ?? 0;
      throw new ForbiddenError(
        `Unlocking ${normalizedCode} assessment costs ${cost} Ace Coins once (current balance: ${currentBal} AC). Watch 1 rewarded ad (+${ACE_COINS_CONFIG.DEFAULT_COINS_PER_AD} AC) or master units (+${ACE_COINS_CONFIG.UNIT_COMPLETE_REWARD} AC) to continue.`,
        'INSUFFICIENT_COINS',
        { requiredCoins: cost, currentBalance: currentBal }
      );
    }

    await this.recordTransactionSafe({
      userId: userObjectId,
      type: 'spend',
      amount: -cost,
      balanceAfter: charged.wallet.balance,
      reason: 'Assessment Unlocked',
      itemKey: 'unit_assessment',
      metadata: { unitCode: normalizedCode },
    });

    return {
      coinsSpent: cost,
      newCoinBalance: charged.wallet.balance,
    };
  }

  /**
   * Unlocks a Mock Exam version permanently for 50 Ace Coins.
   * Subsequent retakes and print-ready PDF exports for that version cost 0 AC.
   */
  public static async unlockMockExam(
    userId: string | Types.ObjectId,
    examCode: string,
    title?: string
  ): Promise<{ alreadyUnlocked: boolean; coinsSpent: number; newBalance: number }> {
    const userObjectId = new Types.ObjectId(userId);
    const normalizedCode = examCode.toUpperCase().trim();
    const progress = await this.ensureWalletInitialized(userObjectId);

    const unlockedList = (progress.wallet?.unlockedMockExamCodes || []).map((c) =>
      c.toUpperCase().trim()
    );
    if (unlockedList.includes(normalizedCode)) {
      return {
        alreadyUnlocked: true,
        coinsSpent: 0,
        newBalance: progress.wallet?.balance ?? 0,
      };
    }

    const cost = ACE_COINS_CONFIG.MOCK_EXAM_COST;
    const charged = await StudentProgressModel.findOneAndUpdate(
      { userId: userObjectId, 'wallet.balance': { $gte: cost } },
      {
        $inc: {
          'wallet.balance': -cost,
          'wallet.lifetimeSpent': cost,
        },
        $addToSet: { 'wallet.unlockedMockExamCodes': normalizedCode },
      },
      { new: true }
    );

    if (!charged) {
      const currentBal = progress.wallet?.balance ?? 0;
      throw new ForbiddenError(
        `Unlocking ${title || normalizedCode} costs ${cost} Ace Coins once (current balance: ${currentBal} AC).`,
        'INSUFFICIENT_COINS',
        { requiredCoins: cost, currentBalance: currentBal }
      );
    }

    await this.recordTransactionSafe({
      userId: userObjectId,
      type: 'spend',
      amount: -cost,
      balanceAfter: charged.wallet.balance,
      reason: `Unlocked Mock Exam (${normalizedCode})`,
      itemKey: 'mock_exam',
      metadata: { examCode: normalizedCode },
    });

    return {
      alreadyUnlocked: false,
      coinsSpent: cost,
      newBalance: charged.wallet.balance,
    };
  }

  /**
   * Consumes 1 purchased AI Plan Pass when recalibrating/generating via Ace Coins.
   */
  public static async consumeAiPlanPass(
    userId: string | Types.ObjectId
  ): Promise<boolean> {
    const userObjectId = new Types.ObjectId(userId);
    const updated = await StudentProgressModel.findOneAndUpdate(
      { userId: userObjectId, 'wallet.aiPlanPasses': { $gt: 0 } },
      { $inc: { 'wallet.aiPlanPasses': -1 } },
      { new: true }
    );
    return Boolean(updated);
  }

  /**
   * Returns complete Ace Coins wallet overview, catalog, and recent ledger entries.
   */
  public static async getWalletOverview(
    userId: string
  ): Promise<WalletOverviewResponse> {
    const progress = await this.ensureWalletInitialized(userId);
    const policy = await this.getBonusCoinsAdPolicy();

    const unlockedBadges = progress.wallet?.unlockedBadges || [];
    const unlockedSet = new Set<string>(
      (progress.wallet?.unlockedAssessmentUnitCodes || []).map((c) =>
        c.toUpperCase().trim()
      )
    );
    for (const u of progress.units || []) {
      if (u.attemptsCount > 0 && u.unitCode) {
        unlockedSet.add(u.unitCode.toUpperCase().trim());
      }
    }
    const unlockedAssessmentUnits = Array.from(unlockedSet);

    const catalog: EconomyStoreItem[] = BASE_STORE_CATALOG.map((item) => ({
      ...item,
      owned: item.category === 'badge' ? unlockedBadges.includes(item.itemKey) : undefined,
    }));

    const txs = await CoinTransactionModel.find({
      userId: new Types.ObjectId(userId),
    })
      .sort({ createdAt: -1 })
      .limit(30)
      .lean();

    const todayKey = this.getEatTodayKey();
    const countToday =
      progress.wallet?.dailyCoinAdsDate === todayKey
        ? (progress.wallet?.dailyCoinAdsCount ?? 0)
        : 0;
    const dailyCoinAdsRemaining = Math.max(0, policy.dailyLimit - countToday);
    let dailyCoinAdsCooldownSeconds = 0;
    let nextCoinAdAvailableAt: string | undefined;
    if (policy.cooldownMinutes > 0 && progress.wallet?.lastCoinAdAt && dailyCoinAdsRemaining > 0) {
      const nextMs =
        new Date(progress.wallet.lastCoinAdAt).getTime() + policy.cooldownMinutes * 60 * 1000;
      const diffMs = nextMs - Date.now();
      if (diffMs > 0) {
        dailyCoinAdsCooldownSeconds = Math.ceil(diffMs / 1000);
        nextCoinAdAvailableAt = new Date(nextMs).toISOString();
      }
    }
    const masteryXp = progress.wallet?.masteryXp ?? 0;
    const level = computeLevelFromXp(masteryXp);

    const formatLedgerRow = (t: any): {
      reason: string;
      subtitle: string;
      txCategory: CoinTxCategory;
    } => {
      const mk = String(t.milestoneKey || '');
      const meta = (t.metadata || {}) as Record<string, unknown>;
      const rawReason = String(t.reason || '').trim();
      const stripParens = (s: string) => s.replace(/\s*\([^)]*\)\s*/g, ' ').trim();

      if (t.type === 'earn_welcome' || mk === 'WELCOME_BONUS') {
        return {
          reason: 'Welcome Bonus',
          subtitle: 'Starter credit',
          txCategory: 'welcome',
        };
      }
      if (t.type === 'earn_ad' || mk === '') {
        if (t.type === 'earn_ad') {
          return {
            reason: 'Rewarded Ad',
            subtitle: 'Video reward',
            txCategory: 'ad',
          };
        }
      }
      if (mk.startsWith('STREAK:') || mk.startsWith('STREAK_7:') || /streak/i.test(rawReason)) {
        const day = Number(meta.streakDay || 0);
        return {
          reason: 'Daily Streak',
          subtitle: day > 0 ? `Day ${day} streak` : 'Check-in reward',
          txCategory: 'streak',
        };
      }
      if (mk.startsWith('ACH:') || /achievement/i.test(rawReason)) {
        return {
          reason: typeof meta.title === 'string' && meta.title.trim() ? meta.title.trim() : 'Achievement Unlocked',
          subtitle: 'Achievement reward',
          txCategory: 'achievement',
        };
      }
      if (/mistake recovery/i.test(rawReason)) {
        const count = Number(meta.recoveredCount || 0);
        const unit = typeof meta.unitCode === 'string' ? meta.unitCode : '';
        return {
          reason: 'Mistake Recovery',
          subtitle: count > 0 ? `${count} fixed${unit ? ` · ${unit}` : ''}` : (unit || 'Retry bonus'),
          txCategory: 'recovery',
        };
      }
      if (mk.startsWith('MOCK:')) {
        return {
          reason: 'Mock Exam Passed',
          subtitle: typeof meta.examCode === 'string' ? meta.examCode : 'Exam reward',
          txCategory: 'mock',
        };
      }
      if (mk.startsWith('ASSESS:') || mk.startsWith('REVIEW:')) {
        return {
          reason: mk.startsWith('REVIEW:') ? 'Review Mastery' : 'Assessment Passed',
          subtitle: typeof meta.unitCode === 'string' ? meta.unitCode : 'Quiz reward',
          txCategory: 'assessment',
        };
      }
      if (t.type === 'spend') {
        const unit = typeof meta.unitCode === 'string' ? meta.unitCode : (typeof meta.examCode === 'string' ? meta.examCode : '');
        return {
          reason: stripParens(rawReason) || 'Unlocked Item',
          subtitle: unit || 'Wallet spend',
          txCategory: 'spend',
        };
      }
      return {
        reason: stripParens(rawReason) || 'Ace Coins',
        subtitle: '',
        txCategory: t.amount >= 0 ? 'assessment' : 'spend',
      };
    };

    const balance = progress.wallet?.balance ?? ACE_COINS_CONFIG.WELCOME_BONUS;
    const lifetimeEarned = progress.wallet?.lifetimeEarned ?? ACE_COINS_CONFIG.WELCOME_BONUS;
    const lifetimeSpent = progress.wallet?.lifetimeSpent ?? 0;
    if (balance !== lifetimeEarned - lifetimeSpent) {
      logger.warn(
        { userId, balance, lifetimeEarned, lifetimeSpent },
        'Wallet balance invariant mismatch detected'
      );
    }

    return {
      currencyName: 'Ace Coins',
      currencyCode: 'AC',
      balance,
      lifetimeEarned,
      lifetimeSpent,
      dailyCoinAdsRemaining,
      dailyCoinAdsLimit: policy.dailyLimit,
      dailyCoinAdsCooldownSeconds,
      nextCoinAdAvailableAt,
      coinsPerAd: policy.coinsPerAd,
      assessmentCost: ACE_COINS_CONFIG.UNIT_ASSESSMENT_COST,
      masteryXp,
      readinessTier: level.title,
      level,
      aiPlanPasses: progress.wallet?.aiPlanPasses ?? 0,
      assessmentPasses: progress.wallet?.assessmentPasses ?? 0,
      unlockedAssessmentUnits,
      unlockedMockExams: (progress.wallet?.unlockedMockExamCodes || []).map((c) =>
        c.toUpperCase().trim()
      ),
      unlockedBadges,
      storeCatalog: catalog,
      recentTransactions: txs.map((t) => {
        const formatted = formatLedgerRow(t);
        return {
          id: t._id.toString(),
          type: t.type,
          amount: t.amount,
          balanceAfter: t.balanceAfter,
          reason: formatted.reason,
          subtitle: formatted.subtitle,
          txCategory: formatted.txCategory,
          itemKey: t.itemKey,
          milestoneKey: t.milestoneKey,
          createdAt: new Date(t.createdAt).toISOString(),
        };
      }),
    };
  }

  /**
   * Atomically deducts Ace Coins and fulfills the selected study perk or honor badge.
   */
  public static async spendCoins(
    userId: string,
    payload: SpendCoinsRequest
  ): Promise<SpendCoinsResponse> {
    if (payload.itemKey === 'exam_ticket') {
      throw new AppError(
        'Exam tickets have been retired. Unlock unit assessments directly instead.',
        410,
        'ITEM_DEPRECATED'
      );
    }
    const item = BASE_STORE_CATALOG.find((i) => i.itemKey === payload.itemKey);
    if (!item) {
      throw new BadRequestError(`Unknown store item '${payload.itemKey}'`);
    }

    const userObjectId = new Types.ObjectId(userId);
    const progress = await this.ensureWalletInitialized(userObjectId);

    // Pre-validate item preconditions BEFORE deducting coins
    let targetUnitDoc: { _id: Types.ObjectId; code: string } | null = null;
    if (
      item.itemKey === 'offline_pack' ||
      (item.itemKey === 'unit_assessment' && payload.targetUnitId)
    ) {
      if (!payload.targetUnitId) {
        throw new BadRequestError('targetUnitId is required to unlock an offline pack');
      }
      let unit = null;
      if (Types.ObjectId.isValid(payload.targetUnitId)) {
        unit = await UnitModel.findById(payload.targetUnitId).lean();
      }
      if (!unit) {
        unit = await UnitModel.findOne({
          code: payload.targetUnitId.toUpperCase().trim(),
        }).lean();
      }
      if (!unit) {
        throw new NotFoundError(`Unit '${payload.targetUnitId}' not found`);
      }
      targetUnitDoc = { _id: unit._id as Types.ObjectId, code: unit.code };
    }

    if (item.itemKey === 'unit_assessment' && targetUnitDoc) {
      const normalizedTarget = targetUnitDoc.code.toUpperCase().trim();
      const alreadyUnlocked =
        (progress.wallet?.unlockedAssessmentUnitCodes || [])
          .map((c) => c.toUpperCase().trim())
          .includes(normalizedTarget) ||
        (progress.units || []).some(
          (u) => u.unitCode.toUpperCase().trim() === normalizedTarget && u.attemptsCount > 0
        );
      if (alreadyUnlocked) {
        return {
          itemKey: item.itemKey,
          coinsSpent: 0,
          newBalance: progress.wallet?.balance ?? 0,
          unlockedUnitCode: targetUnitDoc.code,
          message: `${targetUnitDoc.code} assessment is already unlocked.`,
        };
      }
    }

    if (item.itemKey === 'streak_repair') {
      if (
        !progress.streak?.previousBrokenStreak ||
        progress.streak.previousBrokenStreak <= 0
      ) {
        throw new BadRequestError('No broken streak available to repair');
      }
      const adCfg = await AdConfigModel.findOne({ singletonId: 'global_ad_config' }).lean();
      const expiryDays =
        adCfg?.policies?.streakRepair?.expiryDays ?? ACE_COINS_CONFIG.STREAK_REPAIR_EXPIRY_DAYS;
      const cooldownHours = adCfg?.policies?.streakRepair?.cooldownHours ?? 24;
      if (progress.streak.brokenAt) {
        const ageHours = (Date.now() - new Date(progress.streak.brokenAt).getTime()) / 3600000;
        if (ageHours > expiryDays * 24) {
          throw new BadRequestError(`Streak repair window (${expiryDays}d) has expired`);
        }
      }
      if (progress.streak.lastRepairedAt) {
        const sinceHours =
          (Date.now() - new Date(progress.streak.lastRepairedAt).getTime()) / 3600000;
        if (sinceHours < cooldownHours) {
          throw new TooManyRequestsError(
            `Streak repair is on cooldown for ${Math.ceil(cooldownHours - sinceHours)}h`
          );
        }
      }
    }

    if (
      item.category === 'badge' &&
      (progress.wallet?.unlockedBadges || []).includes(item.itemKey)
    ) {
      throw new BadRequestError(`You already own '${item.title}'`);
    }

    // Atomic deduction preventing negative balance & race conditions
    const deducted = await StudentProgressModel.findOneAndUpdate(
      { userId: userObjectId, 'wallet.balance': { $gte: item.cost } },
      {
        $inc: {
          'wallet.balance': -item.cost,
          'wallet.lifetimeSpent': item.cost,
        },
      },
      { new: true }
    );

    if (!deducted) {
      throw new AppError(
        `Not enough Ace Coins. Need ${item.cost} AC (balance: ${progress.wallet?.balance ?? 0} AC).`,
        400,
        'INSUFFICIENT_COINS'
      );
    }

    const result: SpendCoinsResponse = {
      itemKey: item.itemKey,
      coinsSpent: item.cost,
      newBalance: deducted.wallet.balance,
      message: `${item.title} unlocked!`,
    };

    if (item.itemKey === 'unit_assessment') {
      if (targetUnitDoc) {
        const normalizedTarget = targetUnitDoc.code.toUpperCase().trim();
        await StudentProgressModel.updateOne(
          { userId: userObjectId },
          { $addToSet: { 'wallet.unlockedAssessmentUnitCodes': normalizedTarget } }
        );
        result.unlockedUnitCode = targetUnitDoc.code;
        result.message = `${targetUnitDoc.code} assessment unlocked (-${item.cost} AC).`;
      } else {
        const updated = await StudentProgressModel.findOneAndUpdate(
          { userId: userObjectId },
          { $inc: { 'wallet.assessmentPasses': 1 } },
          { new: true }
        );
        result.assessmentPasses = updated?.wallet.assessmentPasses ?? 1;
        result.message = `Unit assessment entry unlocked (-${item.cost} AC).`;
      }
    } else if (item.itemKey === 'exam_ticket') {
      const updated = await StudentProgressModel.findOneAndUpdate(
        { userId: userObjectId },
        { $inc: { 'examAccess.ticketsAvailable': 1 } },
        { new: true }
      );
      result.examTicketsAvailable = updated?.examAccess.ticketsAvailable ?? 1;
      result.message = '+1 Exam Access Ticket added.';
    } else if (item.itemKey === 'ai_plan_pass') {
      const updated = await StudentProgressModel.findOneAndUpdate(
        { userId: userObjectId },
        { $inc: { 'wallet.aiPlanPasses': 1 } },
        { new: true }
      );
      result.aiPlanPasses = updated?.wallet.aiPlanPasses ?? 1;
      result.message = '+1 AI Study Program Pass added.';
    } else if (item.itemKey === 'streak_repair') {
      const restoredStreak = (deducted.streak.previousBrokenStreak || 0) + 1;
      deducted.streak.currentStreak = restoredStreak;
      if (restoredStreak > deducted.streak.longestStreak) {
        deducted.streak.longestStreak = restoredStreak;
      }
      deducted.streak.previousBrokenStreak = 0;
      deducted.streak.brokenAt = undefined;
      deducted.streak.lastRepairedAt = new Date();
      deducted.streak.lastActivityDate = this.getEatTodayKey();
      await deducted.save();
      result.repairedStreak = restoredStreak;
      result.message = `Streak restored to ${restoredStreak} days!`;
    } else if (item.itemKey === 'offline_pack' && targetUnitDoc) {
      const expiresAt = new Date(Date.now() + 24 * 3600 * 1000);
      const existingIdx = deducted.offlineAccess.unlockedUnits.findIndex(
        (u) => u.unitId.toString() === targetUnitDoc!._id.toString()
      );
      if (existingIdx >= 0) {
        deducted.offlineAccess.unlockedUnits[existingIdx].expiresAt = expiresAt;
        deducted.offlineAccess.unlockedUnits[existingIdx].unitCode = targetUnitDoc.code;
      } else {
        deducted.offlineAccess.unlockedUnits.push({
          unitId: targetUnitDoc._id,
          unitCode: targetUnitDoc.code,
          expiresAt,
        });
      }
      await deducted.save();
      result.unlockedUnitCode = targetUnitDoc.code;
      result.offlineAccessExpiresAt = expiresAt.toISOString();
      result.message = `24h Offline Pack unlocked for ${targetUnitDoc.code}.`;
    } else if (item.category === 'badge') {
      await StudentProgressModel.updateOne(
        { userId: userObjectId },
        { $addToSet: { 'wallet.unlockedBadges': item.itemKey } }
      );
      result.unlockedBadge = item.itemKey;
      result.message = `Equipped ${item.title}!`;
    }

    await this.recordTransactionSafe({
      userId: userObjectId,
      type: 'spend',
      amount: -item.cost,
      balanceAfter: deducted.wallet.balance,
      reason: targetUnitDoc ? `${item.title} (${targetUnitDoc.code})` : item.title,
      itemKey: item.itemKey,
    });

    return result;
  }
}
