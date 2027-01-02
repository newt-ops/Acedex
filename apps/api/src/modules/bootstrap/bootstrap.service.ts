import { Types } from 'mongoose';
import { StudentStream } from '@acedex/contracts';
import { UserModel } from '../users/user.model';
import { UnitModel } from '../curriculum/models/unit.model';
import { StudentProgressModel } from '../progress/models/student-progress.model';
import { EconomyService } from '../economy/economy.service';
import { ProgressService } from '../progress/progress.service';
import { ChallengeService } from '../challenges/challenge.service';
import { computeLevelFromXp } from '../economy/level.helper';

/**
 * Single-round-trip startup payload for Home cold start.
 * Runs all sub-reads concurrently with Promise.allSettled so one transient
 * sub-failure never blocks or fails the whole Home paint.
 */
export class BootstrapService {
  public static computeExamCountdown(now: Date = new Date()) {
    let examYear = now.getUTCFullYear();
    let targetDate = new Date(Date.UTC(examYear, 5, 8, 6, 0, 0)); // June 8 09:00 EAT
    if (now.getTime() >= targetDate.getTime()) {
      examYear += 1;
      targetDate = new Date(Date.UTC(examYear, 5, 8, 6, 0, 0));
    }
    const remainingMs = Math.max(0, targetDate.getTime() - now.getTime());
    const totalMinutes = Math.floor(remainingMs / 60000);
    return {
      targetDate: targetDate.toISOString(),
      label: `EUEE ${examYear} Examination`,
      academicYear: examYear,
      serverTime: now.toISOString(),
      totalMinutes,
      days: Math.floor(totalMinutes / 1440),
      hours: Math.floor((totalMinutes % 1440) / 60),
      minutes: totalMinutes % 60,
    };
  }

  public static async getBootstrap(userId: string) {
    const startedMs = Date.now();
    const userObjectId = new Types.ObjectId(userId);
    const now = new Date();

    const [userRes, progressRes, walletRes, tasksRes, challengesRes] =
      await Promise.allSettled([
        UserModel.findById(userObjectId)
          .select('acedexId displayName phone gender grade stream role roles avatarUrl status')
          .lean(),
        StudentProgressModel.findOne({ userId: userObjectId }).lean(),
        EconomyService.getWalletOverview(userId),
        ProgressService.getStudyTasks(userId),
        ChallengeService.listChallenges(userId),
      ]);

    const user = userRes.status === 'fulfilled' ? userRes.value : null;
    const progress = progressRes.status === 'fulfilled' ? progressRes.value : null;
    const wallet = walletRes.status === 'fulfilled' ? walletRes.value : null;
    const tasks = tasksRes.status === 'fulfilled' ? tasksRes.value : [];
    const challenges = challengesRes.status === 'fulfilled' ? challengesRes.value : [];

    const stream: StudentStream | null =
      user?.stream === 'social' || user?.stream === 'natural' ? user.stream : null;
    const curriculumCodes =
      stream === 'social'
        ? ['MAT', 'ECO', 'GEO', 'HIS', 'ENG']
        : stream === 'natural'
          ? ['MAT', 'PHY', 'BIO', 'CHE', 'ENG']
          : null;

    const totalUnits = curriculumCodes
      ? await UnitModel.countDocuments({ subjectCode: { $in: curriculumCodes } })
      : await UnitModel.countDocuments();

    const unitsMastered = progress
      ? (progress.units || []).filter((u) => {
          const isDone = u.passed || u.isStudyCompleted;
          if (!isDone) return false;
          if (!curriculumCodes) return true;
          return curriculumCodes.includes((u.subjectCode || '').toUpperCase());
        }).length
      : 0;

    const accuracy = progress?.overallStats?.averageScore || 0;
    const masteryXp = progress?.wallet?.masteryXp ?? wallet?.masteryXp ?? 0;

    return {
      user: user
        ? {
            id: user._id.toString(),
            acedexId: user.acedexId,
            displayName: user.displayName,
            phone: user.phone,
            gender: user.gender,
            grade: user.grade,
            stream: user.stream,
            role: user.role,
            roles: user.roles,
            avatarUrl: user.avatarUrl,
            status: user.status,
          }
        : null,
      pulse: {
        unitsMastered,
        totalUnits,
        accuracy,
        masteryXp,
      },
      examCountdown: this.computeExamCountdown(now),
      wallet: wallet
        ? {
            balance: wallet.balance,
            lifetimeEarned: wallet.lifetimeEarned,
            lifetimeSpent: wallet.lifetimeSpent,
            dailyCoinAdsRemaining: wallet.dailyCoinAdsRemaining,
            dailyCoinAdsLimit: wallet.dailyCoinAdsLimit,
            dailyCoinAdsCooldownSeconds: wallet.dailyCoinAdsCooldownSeconds ?? 0,
            coinsPerAd: wallet.coinsPerAd,
            assessmentCost: wallet.assessmentCost,
            masteryXp: wallet.masteryXp ?? masteryXp,
            readinessTier: wallet.readinessTier ?? computeLevelFromXp(masteryXp).title,
            level: wallet.level ?? computeLevelFromXp(masteryXp),
            aiPlanPasses: wallet.aiPlanPasses,
            unlockedAssessmentUnits: wallet.unlockedAssessmentUnits,
            unlockedMockExams: wallet.unlockedMockExams,
            unlockedBadges: wallet.unlockedBadges,
            recentTransactions: wallet.recentTransactions.slice(0, 15),
          }
        : null,
      tasks,
      challenges,
      streak: {
        currentStreak: progress?.streak?.currentStreak ?? 0,
        longestStreak: progress?.streak?.longestStreak ?? 0,
        lastActivityDate: progress?.streak?.lastActivityDate ?? '',
      },
      serverTime: now.toISOString(),
      bootstrapMs: Date.now() - startedMs,
    };
  }
}
