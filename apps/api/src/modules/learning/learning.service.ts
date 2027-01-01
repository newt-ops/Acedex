import { Types } from 'mongoose';
import {
  LearningActionKind,
  MistakeQueueSummaryItem,
  NextActionsResponse,
  NextBestActionItem,
  ReviewQueueResponse,
  UnitMasterySnapshot,
} from '@acedex/contracts';
import {
  IMistakeQueueItemSubdoc,
  IProgressUnitSubdoc,
  StudentProgressModel,
} from '../progress/models/student-progress.model';
import { UnitModel } from '../curriculum/models/unit.model';
import { QuestionModel } from '../curriculum/models/question.model';
import { UserModel } from '../users/user.model';
import { getReadinessTierFromXp } from '../economy/economy.service';
import { DifficultyBucket, LEARNING_CONFIG } from './learning-config';

export interface GradedQuestionOutcome {
  externalId: string;
  isCorrect: boolean;
  difficulty: DifficultyBucket;
}

export interface RankableUnitInput {
  unitId: string;
  unitCode: string;
  subjectCode: string;
  grade: number;
  title: string;
  masteryScore: number;
  attemptsCount: number;
  consecutiveFails: number;
  nextReviewAt?: Date;
  dueMistakeCount: number;
  examWeight?: number; // 0..1
  unitNumber?: number;
}

export interface QuestionPoolItem {
  id: string;
  externalId: string;
  unitCode: string;
  difficulty: DifficultyBucket;
  question: string;
  options: Array<{ id: 'A' | 'B' | 'C' | 'D'; text: string }>;
}

/**
 * Pure deterministic adaptive learning engine for Acedex.
 * Computes retention-decayed unit mastery, spaced review scheduling,
 * Next-Best-Action priorities, and adaptive question selection.
 */
export class LearningService {
  /**
   * Computes difficulty-weighted accuracy (0..100) for one attempt.
   */
  public static computeWeightedAccuracy(answers: GradedQuestionOutcome[]): number {
    if (answers.length === 0) return 0;
    let totalWeight = 0;
    let correctWeight = 0;
    for (const a of answers) {
      const w = LEARNING_CONFIG.DIFFICULTY_WEIGHTS[a.difficulty] ?? 1.0;
      totalWeight += w;
      if (a.isCorrect) correctWeight += w;
    }
    return totalWeight > 0 ? Math.round((correctWeight / totalWeight) * 1000) / 10 : 0;
  }

  /**
   * Computes retention-decayed effective unit mastery (0..100).
   */
  public static computeDecayedMastery(params: {
    latestWeightedAccuracy: number;
    previousWeightedAccuracy?: number | null;
    daysSinceLastAttempt: number;
    stabilityDays: number;
  }): number {
    const hasPrev =
      typeof params.previousWeightedAccuracy === 'number' &&
      Number.isFinite(params.previousWeightedAccuracy);
    const baseAccuracy = hasPrev
      ? params.latestWeightedAccuracy * LEARNING_CONFIG.LATEST_ATTEMPT_WEIGHT +
        (params.previousWeightedAccuracy as number) * LEARNING_CONFIG.PREVIOUS_ATTEMPT_WEIGHT
      : params.latestWeightedAccuracy;

    const safeDays = Math.max(0, params.daysSinceLastAttempt);
    const safeStability = Math.max(1, params.stabilityDays);
    const retention = Math.exp(-safeDays / safeStability);
    const multiplier =
      LEARNING_CONFIG.DECAY_FLOOR + LEARNING_CONFIG.DECAY_VARIABLE_WEIGHT * retention;

    return Math.round(Math.max(0, Math.min(100, baseAccuracy * multiplier)));
  }

  /**
   * Advances SM-2/Leitner box, stability days, consecutive fails, and next review timestamp.
   */
  public static computeNextReviewSchedule(params: {
    percentage: number;
    previousBox: number;
    previousConsecutiveFails: number;
    previousStabilityDays: number;
    now?: Date;
  }): {
    reviewBox: number;
    stabilityDays: number;
    consecutiveFails: number;
    nextReviewAt: Date;
    isStrongPass: boolean;
  } {
    const now = params.now ?? new Date();
    const passed = params.percentage >= LEARNING_CONFIG.PASS_THRESHOLD_PCT;
    const isStrongPass = params.percentage >= LEARNING_CONFIG.STRONG_PASS_THRESHOLD_PCT;

    if (!passed) {
      return {
        reviewBox: 0,
        stabilityDays: LEARNING_CONFIG.STABILITY_BY_PASS_TIER.neverPassed,
        consecutiveFails: params.previousConsecutiveFails + 1,
        nextReviewAt: new Date(now.getTime() + 24 * 3600 * 1000), // +1 day
        isStrongPass: false,
      };
    }

    const nextBox = Math.min(4, Math.max(0, params.previousBox) + 1);
    const intervalTable = isStrongPass
      ? LEARNING_CONFIG.STRONG_PASS_BOX_INTERVALS_DAYS
      : LEARNING_CONFIG.PASS_BOX_INTERVALS_DAYS;
    const intervalDays = intervalTable[nextBox] ?? 7;

    let stabilityDays: number = LEARNING_CONFIG.STABILITY_BY_PASS_TIER.passedOnce;
    if (nextBox >= 3) {
      stabilityDays = LEARNING_CONFIG.STABILITY_BY_PASS_TIER.passedThreePlus;
    } else if (nextBox === 2) {
      stabilityDays = LEARNING_CONFIG.STABILITY_BY_PASS_TIER.passedTwice;
    } else {
      stabilityDays = Math.max(
        params.previousStabilityDays,
        LEARNING_CONFIG.STABILITY_BY_PASS_TIER.passedOnce
      );
    }

    return {
      reviewBox: nextBox,
      stabilityDays,
      consecutiveFails: 0,
      nextReviewAt: new Date(now.getTime() + intervalDays * 24 * 3600 * 1000),
      isStrongPass,
    };
  }

  /**
   * Updates the per-question spaced repetition mistakeQueue after a graded attempt.
   */
  public static applyMistakeQueueUpdates(
    existing: IMistakeQueueItemSubdoc[] | undefined,
    unitCode: string,
    answers: Array<{ externalId: string; isCorrect: boolean }>,
    now: Date = new Date()
  ): IMistakeQueueItemSubdoc[] {
    const normalizedUnit = unitCode.toUpperCase().trim();
    const map = new Map<string, IMistakeQueueItemSubdoc>();
    for (const item of existing || []) {
      map.set(item.externalId, {
        externalId: item.externalId,
        unitCode: item.unitCode,
        box: item.box,
        misses: item.misses,
        dueAt: new Date(item.dueAt),
        lastMissedAt: new Date(item.lastMissedAt),
      });
    }

    for (const a of answers) {
      const current = map.get(a.externalId);
      if (!a.isCorrect) {
        map.set(a.externalId, {
          externalId: a.externalId,
          unitCode: normalizedUnit,
          box: 0,
          misses: (current?.misses ?? 0) + 1,
          dueAt: new Date(now.getTime() + LEARNING_CONFIG.MISTAKE_BOX_INTERVALS_DAYS[0] * 86400000),
          lastMissedAt: now,
        });
      } else if (current) {
        const nextBox = current.box + 1;
        if (nextBox >= LEARNING_CONFIG.MISTAKE_GRADUATE_BOX) {
          map.delete(a.externalId);
        } else {
          const days = LEARNING_CONFIG.MISTAKE_BOX_INTERVALS_DAYS[nextBox] ?? 7;
          map.set(a.externalId, {
            ...current,
            box: nextBox,
            dueAt: new Date(now.getTime() + days * 86400000),
          });
        }
      }
    }

    let items = Array.from(map.values());
    if (items.length > LEARNING_CONFIG.MISTAKE_QUEUE_MAX_ITEMS) {
      // Keep highest-miss and most recent entries first
      items.sort((a, b) => {
        if (b.misses !== a.misses) return b.misses - a.misses;
        return new Date(b.lastMissedAt).getTime() - new Date(a.lastMissedAt).getTime();
      });
      items = items.slice(0, LEARNING_CONFIG.MISTAKE_QUEUE_MAX_ITEMS);
    }
    return items;
  }

  /**
   * Ranks candidate units using the exact Acedex priority formula and returns
   * up to `limit` diverse daily recommendations.
   */
  public static rankNextBestActions(
    candidates: RankableUnitInput[],
    limit: number = 3,
    now: Date = new Date()
  ): NextBestActionItem[] {
    if (candidates.length === 0 || limit <= 0) return [];

    const hasAnyAttempt = candidates.some((c) => c.attemptsCount > 0);
    if (!hasAnyAttempt) {
      // Cold-start: return foundational first units across distinct subjects
      const ordered = [...candidates].sort((a, b) => (a.unitNumber ?? 99) - (b.unitNumber ?? 99));
      const picked: NextBestActionItem[] = [];
      const seenSubjects = new Set<string>();
      for (const c of ordered) {
        if (picked.length >= limit) break;
        if (seenSubjects.has(c.subjectCode) && ordered.length > limit) continue;
        seenSubjects.add(c.subjectCode);
        picked.push({
          kind: 'new',
          unitId: c.unitId,
          unitCode: c.unitCode,
          subjectCode: c.subjectCode,
          grade: c.grade,
          title: c.title,
          masteryScore: 0,
          priorityScore: 0.5,
          dueMistakeCount: 0,
          isOverdue: false,
        });
      }
      if (picked.length < limit) {
        for (const c of ordered) {
          if (picked.length >= limit) break;
          if (picked.some((p) => p.unitCode === c.unitCode)) continue;
          picked.push({
            kind: 'new',
            unitId: c.unitId,
            unitCode: c.unitCode,
            subjectCode: c.subjectCode,
            grade: c.grade,
            title: c.title,
            masteryScore: 0,
            priorityScore: 0.45,
            dueMistakeCount: 0,
            isOverdue: false,
          });
        }
      }
      return picked;
    }

    const w = LEARNING_CONFIG.PRIORITY_WEIGHTS;
    const scored = candidates.map((c) => {
      const daysPastDue = c.nextReviewAt
        ? (now.getTime() - new Date(c.nextReviewAt).getTime()) / 86400000
        : 0;
      const isOverdue = c.attemptsCount > 0 && daysPastDue > 0;
      const overdueFactor = Math.min(1, Math.max(0, daysPastDue / 7));
      const examWeight = Math.max(0, Math.min(1, c.examWeight ?? 0.5));
      const struggleBoost =
        c.consecutiveFails >= LEARNING_CONFIG.BRIDGE_CONSECUTIVE_FAILS
          ? 1.0
          : c.consecutiveFails === 1
            ? 0.5
            : 0;
      const noveltyBoost = c.attemptsCount === 0 ? 1.0 : 0;
      const weaknessFactor = c.attemptsCount === 0 ? 0.4 : 1 - Math.max(0, Math.min(100, c.masteryScore)) / 100;

      const priorityScore =
        Math.round(
          (w.weakness * weaknessFactor +
            w.overdue * overdueFactor +
            w.examWeight * examWeight +
            w.struggle * struggleBoost +
            w.novelty * noveltyBoost) *
            1000
        ) / 1000;

      let kind: LearningActionKind = 'new';
      if (c.consecutiveFails >= LEARNING_CONFIG.BRIDGE_CONSECUTIVE_FAILS) {
        kind = 'recovery';
      } else if (isOverdue || c.dueMistakeCount > 0) {
        kind = 'review';
      } else if (c.attemptsCount > 0 && c.masteryScore < 75) {
        kind = 'weak';
      } else if (c.attemptsCount > 0) {
        kind = 'review';
      }

      return {
        kind,
        unitId: c.unitId,
        unitCode: c.unitCode,
        subjectCode: c.subjectCode,
        grade: c.grade,
        title: c.title,
        masteryScore: Math.round(c.masteryScore),
        priorityScore,
        dueMistakeCount: c.dueMistakeCount,
        isOverdue,
      };
    });

    scored.sort((a, b) => b.priorityScore - a.priorityScore);

    // Diversity guard: at most MAX_SAME_SUBJECT_IN_TOP from the same subject
    const selected: NextBestActionItem[] = [];
    const subjectCounts = new Map<string, number>();
    for (const item of scored) {
      if (selected.length >= limit) break;
      const count = subjectCounts.get(item.subjectCode) ?? 0;
      if (count >= LEARNING_CONFIG.MAX_SAME_SUBJECT_IN_TOP) continue;
      selected.push(item);
      subjectCounts.set(item.subjectCode, count + 1);
    }

    // Backfill if diversity guard left fewer than `limit` items
    if (selected.length < limit) {
      for (const item of scored) {
        if (selected.length >= limit) break;
        if (selected.some((s) => s.unitCode === item.unitCode)) continue;
        selected.push(item);
      }
    }

    return selected;
  }

  /**
   * Selects an adaptive drill question set prioritizing due mistakeQueue entries
   * and matching difficulty mix to current mastery tier.
   */
  public static selectAdaptiveQuestions(params: {
    pool: QuestionPoolItem[];
    dueMistakeExternalIds: string[];
    masteryScore: number;
    count: number;
  }): QuestionPoolItem[] {
    const target = Math.min(params.count, params.pool.length);
    if (target <= 0) return [];

    const dueSet = new Set(params.dueMistakeExternalIds);
    const chosen: QuestionPoolItem[] = [];
    const chosenIds = new Set<string>();

    // 1. Prioritize up to 40% due mistakes
    const maxMistakes = Math.ceil(target * LEARNING_CONFIG.MAX_MISTAKE_SHARE_IN_DRILL);
    for (const q of params.pool) {
      if (chosen.length >= maxMistakes) break;
      if (dueSet.has(q.externalId) && !chosenIds.has(q.externalId)) {
        chosen.push(q);
        chosenIds.add(q.externalId);
      }
    }

    const remaining = target - chosen.length;
    if (remaining <= 0) return chosen;

    // 2. Determine difficulty mix for remaining slots
    const mix =
      params.masteryScore < 50
        ? LEARNING_CONFIG.DIFFICULTY_MIX.struggling
        : params.masteryScore < 75
          ? LEARNING_CONFIG.DIFFICULTY_MIX.developing
          : LEARNING_CONFIG.DIFFICULTY_MIX.proficient;

    const buckets: Record<DifficultyBucket, QuestionPoolItem[]> = {
      easy: [],
      medium: [],
      challenging: [],
    };
    for (const q of params.pool) {
      if (!chosenIds.has(q.externalId)) {
        const b = buckets[q.difficulty] ? q.difficulty : 'medium';
        buckets[b].push(q);
      }
    }

    const quotas: Array<[DifficultyBucket, number]> = [
      ['easy', Math.round(remaining * mix.easy)],
      ['medium', Math.round(remaining * mix.medium)],
      ['challenging', Math.max(0, remaining - Math.round(remaining * mix.easy) - Math.round(remaining * mix.medium))],
    ];

    for (const [bucket, quota] of quotas) {
      let taken = 0;
      for (const q of buckets[bucket]) {
        if (taken >= quota || chosen.length >= target) break;
        if (!chosenIds.has(q.externalId)) {
          chosen.push(q);
          chosenIds.add(q.externalId);
          taken++;
        }
      }
    }

    // 3. Backfill smoothly if any bucket lacked enough questions
    if (chosen.length < target) {
      for (const q of params.pool) {
        if (chosen.length >= target) break;
        if (!chosenIds.has(q.externalId)) {
          chosen.push(q);
          chosenIds.add(q.externalId);
        }
      }
    }

    return chosen;
  }

  /**
   * Updates unit mastery, stability, spaced review interval, and mistakeQueue
   * after an assessment attempt is graded.
   */
  public static async recordAttemptOutcome(params: {
    userId: string | Types.ObjectId;
    unitId: Types.ObjectId;
    unitCode: string;
    percentage: number;
    previousWeightedAccuracy?: number | null;
    answers: GradedQuestionOutcome[];
    now?: Date;
  }): Promise<{
    masteryScore: number;
    stabilityDays: number;
    consecutiveFails: number;
    reviewBox: number;
    nextReviewAt: Date;
    wasOverdueReview: boolean;
  }> {
    const userObjectId = new Types.ObjectId(params.userId);
    const now = params.now ?? new Date();
    const progress = await StudentProgressModel.findOne({ userId: userObjectId });

    const weightedAcc = this.computeWeightedAccuracy(params.answers);
    const unitEntry = progress?.units.find(
      (u) =>
        u.unitId.toString() === params.unitId.toString() ||
        u.unitCode.toUpperCase() === params.unitCode.toUpperCase()
    );

    const wasOverdueReview = Boolean(
      unitEntry?.nextReviewAt && now.getTime() >= new Date(unitEntry.nextReviewAt).getTime()
    );

    const schedule = this.computeNextReviewSchedule({
      percentage: params.percentage,
      previousBox: unitEntry?.reviewBox ?? 0,
      previousConsecutiveFails: unitEntry?.consecutiveFails ?? 0,
      previousStabilityDays: unitEntry?.stabilityDays ?? LEARNING_CONFIG.STABILITY_BY_PASS_TIER.neverPassed,
      now,
    });

    const masteryScore = this.computeDecayedMastery({
      latestWeightedAccuracy: weightedAcc,
      previousWeightedAccuracy: params.previousWeightedAccuracy,
      daysSinceLastAttempt: 0,
      stabilityDays: schedule.stabilityDays,
    });

    if (progress) {
      if (unitEntry) {
        unitEntry.masteryScore = masteryScore;
        unitEntry.stabilityDays = schedule.stabilityDays;
        unitEntry.consecutiveFails = schedule.consecutiveFails;
        unitEntry.reviewBox = schedule.reviewBox;
        unitEntry.nextReviewAt = schedule.nextReviewAt;
        progress.markModified('units');
      }

      progress.mistakeQueue = this.applyMistakeQueueUpdates(
        progress.mistakeQueue,
        params.unitCode,
        params.answers.map((a) => ({ externalId: a.externalId, isCorrect: a.isCorrect })),
        now
      );
      progress.markModified('mistakeQueue');
      await progress.save();
    }

    return {
      masteryScore,
      stabilityDays: schedule.stabilityDays,
      consecutiveFails: schedule.consecutiveFails,
      reviewBox: schedule.reviewBox,
      nextReviewAt: schedule.nextReviewAt,
      wasOverdueReview,
    };
  }

  /**
   * Returns top 3 personalized Next-Best-Action targets + due review counters.
   */
  public static async getRecommendations(
    userId: string,
    limit: number = 3
  ): Promise<NextActionsResponse> {
    const userObjectId = new Types.ObjectId(userId);
    const [user, progress] = await Promise.all([
      UserModel.findById(userObjectId).lean(),
      StudentProgressModel.findOne({ userId: userObjectId }).lean(),
    ]);

    const grade = user?.grade || 12;
    const stream = user?.stream === 'social' ? 'social' : 'natural';
    const subjectCodes =
      stream === 'social'
        ? ['MAT', 'ECO', 'GEO', 'HIS', 'ENG']
        : ['MAT', 'PHY', 'BIO', 'CHE', 'ENG'];

    const units = await UnitModel.find({
      grade,
      subjectCode: { $in: subjectCodes },
      isPublished: true,
    })
      .select('_id code subjectCode grade unitNumber title')
      .lean();

    const now = new Date();
    const progressByCode = new Map<string, IProgressUnitSubdoc>();
    for (const u of progress?.units || []) {
      progressByCode.set(u.unitCode.toUpperCase(), u);
    }

    const dueMistakeByUnit = new Map<string, number>();
    let totalDueMistakes = 0;
    for (const m of progress?.mistakeQueue || []) {
      if (new Date(m.dueAt).getTime() <= now.getTime()) {
        totalDueMistakes++;
        const code = m.unitCode.toUpperCase();
        dueMistakeByUnit.set(code, (dueMistakeByUnit.get(code) ?? 0) + 1);
      }
    }

    let dueReviewCount = 0;
    const candidates: RankableUnitInput[] = units.map((unit) => {
      const rec = progressByCode.get(unit.code.toUpperCase());
      const attempts = rec?.attemptsCount ?? 0;
      const daysSince = rec?.lastAttemptAt
        ? (now.getTime() - new Date(rec.lastAttemptAt).getTime()) / 86400000
        : 0;
      const stability =
        rec?.stabilityDays ?? (rec?.passed ? 10 : LEARNING_CONFIG.STABILITY_BY_PASS_TIER.neverPassed);
      const basePct =
        typeof rec?.masteryScore === 'number' && rec.masteryScore > 0
          ? rec.masteryScore
          : (rec?.bestPercentage ?? 0);
      const liveMastery =
        attempts > 0
          ? this.computeDecayedMastery({
              latestWeightedAccuracy: basePct,
              daysSinceLastAttempt: daysSince,
              stabilityDays: stability,
            })
          : 0;
      const isOverdue = Boolean(
        rec?.nextReviewAt && new Date(rec.nextReviewAt).getTime() <= now.getTime()
      );
      if (isOverdue) dueReviewCount++;

      return {
        unitId: unit._id.toString(),
        unitCode: unit.code,
        subjectCode: unit.subjectCode,
        grade: unit.grade,
        title: unit.title,
        masteryScore: liveMastery,
        attemptsCount: attempts,
        consecutiveFails: rec?.consecutiveFails ?? 0,
        nextReviewAt: rec?.nextReviewAt,
        dueMistakeCount: dueMistakeByUnit.get(unit.code.toUpperCase()) ?? 0,
        unitNumber: unit.unitNumber,
      };
    });

    const masteryXp = progress?.wallet?.masteryXp ?? 0;
    return {
      actions: this.rankNextBestActions(candidates, limit, now),
      dueReviewCount,
      dueMistakeCount: totalDueMistakes,
      masteryXp,
      readinessTier: getReadinessTierFromXp(masteryXp),
      computedAt: now.toISOString(),
    };
  }

  /**
   * Returns overdue units & spaced repetition mistakeQueue summary.
   */
  public static async getDueReviews(userId: string): Promise<ReviewQueueResponse> {
    const userObjectId = new Types.ObjectId(userId);
    const progress = await StudentProgressModel.findOne({ userId: userObjectId }).lean();
    const now = new Date();

    const overdueUnits: UnitMasterySnapshot[] = [];
    for (const u of progress?.units || []) {
      if ((u.attemptsCount || 0) <= 0) continue;
      const nextAt = u.nextReviewAt ? new Date(u.nextReviewAt) : undefined;
      const daysPastDue = nextAt ? (now.getTime() - nextAt.getTime()) / 86400000 : 0;
      const isOverdue = Boolean(nextAt && daysPastDue >= 0);
      if (!isOverdue) continue;

      overdueUnits.push({
        unitId: u.unitId.toString(),
        unitCode: u.unitCode,
        subjectCode: u.subjectCode,
        grade: u.grade,
        masteryScore: u.masteryScore ?? Math.round(u.bestPercentage ?? 0),
        stabilityDays: u.stabilityDays ?? 10,
        consecutiveFails: u.consecutiveFails ?? 0,
        reviewBox: u.reviewBox ?? 0,
        nextReviewAt: nextAt?.toISOString(),
        isOverdue: true,
        daysPastDue: Math.max(0, Math.round(daysPastDue)),
      });
    }
    overdueUnits.sort((a, b) => b.daysPastDue - a.daysPastDue);

    const mistakes: MistakeQueueSummaryItem[] = (progress?.mistakeQueue || []).map((m) => ({
      externalId: m.externalId,
      unitCode: m.unitCode,
      box: m.box,
      misses: m.misses,
      dueAt: new Date(m.dueAt).toISOString(),
      isDue: new Date(m.dueAt).getTime() <= now.getTime(),
    }));
    mistakes.sort((a, b) => Number(b.isDue) - Number(a.isDue) || b.misses - a.misses);

    return {
      overdueUnits,
      mistakeQueueCount: mistakes.length,
      dueMistakeCount: mistakes.filter((m) => m.isDue).length,
      mistakes: mistakes.slice(0, 50),
    };
  }

  /**
   * Builds a difficulty-adapted practice drill for a unit (mistakeQueue first).
   */
  public static async buildAdaptiveDrill(
    userId: string,
    unitCode: string,
    count: number = 10
  ): Promise<{ unitCode: string; masteryScore: number; questions: QuestionPoolItem[] }> {
    const cleanCode = unitCode.toUpperCase().trim();
    const userObjectId = new Types.ObjectId(userId);
    const [progress, questions] = await Promise.all([
      StudentProgressModel.findOne({ userId: userObjectId }).lean(),
      QuestionModel.find({ unitCode: cleanCode, isPublished: true })
        .select('_id externalId unitCode difficulty question options')
        .lean(),
    ]);

    const unitRec = progress?.units.find((u) => u.unitCode.toUpperCase() === cleanCode);
    const masteryScore =
      typeof unitRec?.masteryScore === 'number' && unitRec.masteryScore > 0
        ? unitRec.masteryScore
        : (unitRec?.bestPercentage ?? 0);

    const now = Date.now();
    const dueMistakeIds = (progress?.mistakeQueue || [])
      .filter((m) => m.unitCode.toUpperCase() === cleanCode && new Date(m.dueAt).getTime() <= now)
      .map((m) => m.externalId);

    const pool: QuestionPoolItem[] = questions.map((q) => ({
      id: q._id.toString(),
      externalId: q.externalId,
      unitCode: q.unitCode,
      difficulty: (q.difficulty as DifficultyBucket) || 'medium',
      question: q.question,
      options: q.options.map((o) => ({ id: o.id as 'A' | 'B' | 'C' | 'D', text: o.text })),
    }));

    return {
      unitCode: cleanCode,
      masteryScore: Math.round(masteryScore),
      questions: this.selectAdaptiveQuestions({
        pool,
        dueMistakeExternalIds: dueMistakeIds,
        masteryScore,
        count,
      }),
    };
  }
}
