import { Types } from 'mongoose';
import crypto from 'crypto';
import {
  AssessmentHintRequest,
  AssessmentHintResponse,
  AssessmentSubmission,
  AssessmentResultData,
  GradedAnswerItem,
  normalizeUserRoles,
} from '@acedex/contracts';
import { UnitModel } from '../curriculum/models/unit.model';
import { QuestionModel } from '../curriculum/models/question.model';
import { AnswerKeyModel } from '../curriculum/models/answer-key.model';
import { UserModel } from '../users/user.model';
import { AssessmentAttemptModel } from './models/assessment-attempt.model';
import { ProgressService } from '../progress/progress.service';
import { ACE_COINS_CONFIG, EconomyService } from '../economy/economy.service';
import { LearningService } from '../learning/learning.service';
import { DifficultyBucket } from '../learning/learning-config';
import { ContentCacheService } from '../../common/services/cache.service';
import { NotFoundError, BadRequestError, ForbiddenError } from '../../common/errors/app-error';
import { AuditService } from '../audit/audit.service';
import { env } from '../../config/env';
import { logger } from '../../common/utils/logger';

export class AssessmentService {
  /**
   * Evaluates student answers strictly server-side against answer keys,
   * records the attempt, and updates student progress and streak.
   */
  public static async submitAssessment(
    userId: string,
    submission: AssessmentSubmission
  ): Promise<AssessmentResultData> {
    const userObjectId = new Types.ObjectId(userId);

    // Idempotency guard for offline outbox retries using client-generated attemptId
    if (submission.attemptId) {
      const existing = await AssessmentAttemptModel.findOne({
        userId: userObjectId,
        attemptId: submission.attemptId,
      }).lean();
      if (existing) {
        return {
          attemptId: existing.attemptId,
          unitId: existing.unitId.toString(),
          unitCode: existing.unitCode,
          score: existing.score,
          totalQuestions: existing.totalQuestions,
          percentage: existing.percentage,
          passed: existing.passed,
          durationSeconds: existing.durationSeconds,
          answers: existing.answers.map((a) => ({
            questionId: a.questionId.toString(),
            externalId: a.externalId,
            selectedOptionId: a.selectedOptionId,
            correctOptionId: a.correctOptionId,
            isCorrect: a.isCorrect,
            explanation: a.explanation,
          })),
          completedAt: existing.completedAt.toISOString(),
        };
      }
    }

    // 1. Resolve unit by ObjectId or Unit Code
    let unit = null;
    if (Types.ObjectId.isValid(submission.unitId)) {
      unit = await UnitModel.findById(submission.unitId);
    }
    if (!unit) {
      unit = await UnitModel.findOne({ code: submission.unitId.toUpperCase() });
    }

    if (!unit) {
      throw new NotFoundError(`Unit '${submission.unitId}' not found`);
    }

    // 1.5 Enforce Unit Study Completion (Exam Gating) & 15 AC Entry Fee
    let coinsSpent = 0;
    let latestBalance: number | undefined;
    const user = await UserModel.findById(userObjectId);
    const { roles } = normalizeUserRoles(user?.roles, user?.role);
    const bypassGating = roles.some((r) =>
      ['beta_tester', 'content_manager', 'admin', 'super_admin'].includes(r)
    );
    if (user && !bypassGating) {
      const isUnlocked = await ProgressService.isExamUnlocked(userObjectId, unit._id);
      if (!isUnlocked) {
        throw new ForbiddenError(
          'Exam assessment is locked for this unit. Please mark this unit as finished in your study tracker before taking the exam.',
          'EXAM_LOCKED_STUDY_REQUIRED'
        );
      }

      const entryResult = await EconomyService.consumeUnitAssessmentEntry(
        userObjectId,
        unit.code
      );
      coinsSpent = entryResult.coinsSpent;
      latestBalance = entryResult.newCoinBalance;
    }

    // 2. Resolve cached questions & answer keys or load with .lean() projection from read replicas
    let cachedKeys = ContentCacheService.getUnitAnswerKeys(unit._id.toString());
    let questionMap = ContentCacheService.get<Map<string, { _id: string; externalId: string }>>(
      `unit_qmap:${unit._id.toString()}`
    );
    let totalQuestions = ContentCacheService.get<number>(`unit_qcount:${unit._id.toString()}`);

    if (!cachedKeys || !questionMap || !totalQuestions) {
      const questions = await QuestionModel.find({
        unitId: unit._id,
        isPublished: true,
      })
        .select('_id externalId')
        .read('secondaryPreferred')
        .lean();

      if (questions.length === 0) {
        throw new BadRequestError(`Unit '${unit.code}' has no published questions to assess`);
      }

      const questionIds = questions.map((q) => q._id);
      const answerKeys = await AnswerKeyModel.find({
        questionId: { $in: questionIds },
      })
        .select('questionId externalId correctOptionId explanation')
        .read('secondaryPreferred')
        .lean();

      cachedKeys = new Map();
      for (const k of answerKeys) {
        const item = {
          correctOptionId: k.correctOptionId as 'A' | 'B' | 'C' | 'D',
          explanation: k.explanation,
        };
        cachedKeys.set(k.questionId.toString(), item);
        cachedKeys.set(k.externalId, item);
      }

      questionMap = new Map();
      for (const q of questions) {
        const entry = { _id: q._id.toString(), externalId: q.externalId };
        questionMap.set(q._id.toString(), entry);
        questionMap.set(q.externalId, entry);
      }

      totalQuestions = questions.length;

      // Cache for 1 hour in-memory
      ContentCacheService.setUnitAnswerKeys(unit._id.toString(), cachedKeys);
      ContentCacheService.set(`unit_qmap:${unit._id.toString()}`, questionMap, 3600);
      ContentCacheService.set(`unit_qcount:${unit._id.toString()}`, totalQuestions, 3600);
    }

    // 3. Authoritative Zero-Trust Grading against in-memory key cache
    const gradedAnswers: GradedAnswerItem[] = [];
    let score = 0;

    for (const ans of submission.answers) {
      const qDoc = questionMap.get(ans.questionId);
      if (!qDoc) {
        continue;
      }

      const answerKey =
        cachedKeys.get(qDoc._id) ||
        cachedKeys.get(qDoc.externalId);

      if (!answerKey) {
        logger.error({ questionId: qDoc.externalId }, 'Answer key missing for question');
        continue;
      }

      const isCorrect =
        ans.selectedOptionId !== null &&
        ans.selectedOptionId === answerKey.correctOptionId;

      if (isCorrect) {
        score++;
      }

      gradedAnswers.push({
        questionId: qDoc._id,
        externalId: qDoc.externalId,
        selectedOptionId: ans.selectedOptionId,
        correctOptionId: answerKey.correctOptionId,
        isCorrect,
        explanation: answerKey.explanation,
      });
    }

    const percentage = Math.round((score / totalQuestions) * 100 * 10) / 10;
    const passed = percentage >= 70;
    const attemptId = submission.attemptId || crypto.randomUUID();
    const durationSeconds = submission.durationSeconds || 0;

    // 5. Store Attempt Record
    const attemptDoc = await AssessmentAttemptModel.create({
      userId: userObjectId,
      unitId: unit._id,
      unitCode: unit.code,
      attemptId,
      score,
      totalQuestions,
      percentage,
      passed,
      durationSeconds,
      answers: gradedAnswers.map((g) => ({
        questionId: new Types.ObjectId(g.questionId),
        externalId: g.externalId,
        selectedOptionId: g.selectedOptionId,
        correctOptionId: g.correctOptionId,
        isCorrect: g.isCorrect,
        explanation: g.explanation,
      })),
      status: 'completed',
      completedAt: new Date(),
    });

    // 6. Update Student Progress & Streak
    await ProgressService.recordAttempt({
      userId: userObjectId,
      unit: {
        _id: unit._id,
        code: unit.code,
        subjectCode: unit.subjectCode,
        grade: unit.grade,
      },
      score,
      totalQuestions,
      percentage,
      passed,
      durationSeconds,
    });

    // 6.5 Proof-of-Effort Rewards + AcedexMasteryEngine update
    const qDifficulties = await QuestionModel.find({
      unitId: unit._id,
      isPublished: true,
    })
      .select('externalId difficulty')
      .lean();
    const diffMap = new Map<string, DifficultyBucket>(
      qDifficulties.map((q) => [q.externalId, (q.difficulty as DifficultyBucket) || 'medium'])
    );

    const prevAttempt = await AssessmentAttemptModel.findOne({
      userId: userObjectId,
      unitId: unit._id,
      attemptId: { $ne: attemptId },
    })
      .sort({ completedAt: -1 })
      .select('percentage answers.externalId answers.isCorrect')
      .lean();

    const engineOutcome = await LearningService.recordAttemptOutcome({
      userId: userObjectId,
      unitId: unit._id,
      unitCode: unit.code,
      percentage,
      previousWeightedAccuracy: prevAttempt?.percentage ?? null,
      answers: gradedAnswers.map((g) => ({
        externalId: g.externalId,
        isCorrect: g.isCorrect,
        difficulty: diffMap.get(g.externalId) ?? 'medium',
      })),
    });

    let totalCoinsAwarded = 0;
    let recoveryCoinsAwarded = 0;
    let xpAwarded = 0;
    let newMasteryXp: number | undefined;

    if (user && !bypassGating) {
      if (passed) {
        const assessAward = await EconomyService.awardMilestone({
          userId: userObjectId,
          milestoneKey: `ASSESS:${unit.code}`,
          amount: ACE_COINS_CONFIG.ASSESSMENT_PASS_REWARD,
          reason: `Passed Unit Assessment (${unit.code} · ${percentage}%)`,
          metadata: { unitCode: unit.code, percentage, passed },
        });
        totalCoinsAwarded += assessAward.coinsAwarded;
        latestBalance = assessAward.newCoinBalance;
      }

      // Mistake-recovery bonus: +1 AC for each previously missed question corrected on retry
      if (prevAttempt) {
        const prevWrongIds = new Set(
          prevAttempt.answers.filter((a) => !a.isCorrect).map((a) => a.externalId)
        );
        const correctedIds = gradedAnswers
          .filter((g) => g.isCorrect && prevWrongIds.has(g.externalId))
          .map((g) => g.externalId);
        if (correctedIds.length > 0) {
          const rec = await EconomyService.awardMistakeRecoveryBonus(
            userObjectId,
            unit.code,
            correctedIds
          );
          recoveryCoinsAwarded = rec.coinsAwarded;
          totalCoinsAwarded += rec.coinsAwarded;
          latestBalance = rec.newCoinBalance;
        }
      }

      // Spaced review re-mastery bonus (non-farmable: only when review was overdue & score >= 80%)
      if (engineOutcome.wasOverdueReview && percentage >= 80) {
        const dayKey = EconomyService.getEatTodayKey();
        const revAward = await EconomyService.awardMilestone({
          userId: userObjectId,
          milestoneKey: `REVIEW:${unit.code}:${dayKey}`,
          amount: ACE_COINS_CONFIG.REVIEW_REMASTERY_REWARD,
          reason: `Spaced Review Mastery (${unit.code})`,
          metadata: { unitCode: unit.code, percentage },
        });
        totalCoinsAwarded += revAward.coinsAwarded;
        if (revAward.awarded) latestBalance = revAward.newCoinBalance;
      }

      xpAwarded = engineOutcome.wasOverdueReview && passed
        ? ACE_COINS_CONFIG.REVIEW_REMASTERY_XP
        : passed
          ? ACE_COINS_CONFIG.ASSESSMENT_PASS_XP
          : ACE_COINS_CONFIG.ASSESSMENT_EFFORT_XP;
      const xpRes = await EconomyService.awardMasteryXp(userObjectId, xpAwarded);
      newMasteryXp = xpRes.masteryXp;
    }

    const consecutiveFails = engineOutcome.consecutiveFails;
    const diagnosticBridgeEligible = !passed && consecutiveFails >= 2;

    // 7. Audit log
    AuditService.record({
      action: 'ASSESSMENT_SUBMITTED',
      resource: 'assessments',
      resourceId: attemptDoc._id.toString(),
      userId: userId,
      details: {
        unitCode: unit.code,
        score,
        totalQuestions,
        percentage,
        passed,
        coinsSpent,
        coinsAwarded: totalCoinsAwarded,
      },
    });

    return {
      attemptId,
      unitId: unit._id.toString(),
      unitCode: unit.code,
      score,
      totalQuestions,
      percentage,
      passed,
      durationSeconds,
      answers: gradedAnswers,
      completedAt: attemptDoc.completedAt.toISOString(),
      ...(user && !bypassGating ? { coinsSpent } : {}),
      ...(totalCoinsAwarded > 0 ? { coinsAwarded: totalCoinsAwarded } : {}),
      ...(recoveryCoinsAwarded > 0 ? { recoveryCoinsAwarded } : {}),
      ...(xpAwarded > 0 ? { xpAwarded } : {}),
      ...(newMasteryXp !== undefined ? { newMasteryXp } : {}),
      consecutiveFails,
      diagnosticBridgeEligible,
      ...(latestBalance !== undefined ? { newCoinBalance: latestBalance } : {}),
    };
  }

  /**
   * Provides progressive 2-step scaffolding hints without exposing the correct answer.
   * Step 1 (Free): eliminates 1 wrong option server-side.
   * Step 2 (Free on failed retries, else 2 AC): returns authored hint or concise cue.
   */
  public static async getProgressiveHint(
    userId: string,
    input: AssessmentHintRequest
  ): Promise<AssessmentHintResponse> {
    const userObjectId = new Types.ObjectId(userId);
    const question = Types.ObjectId.isValid(input.questionId)
      ? await QuestionModel.findById(input.questionId).select('_id externalId unitCode options').lean()
      : await QuestionModel.findOne({ externalId: input.questionId }).select('_id externalId unitCode options').lean();

    if (!question) {
      throw new NotFoundError(`Question '${input.questionId}' not found`);
    }

    const answerKey = await AnswerKeyModel.findOne({ questionId: question._id })
      .select('correctOptionId explanation hints')
      .lean();
    if (!answerKey) {
      throw new NotFoundError('Answer key not available for hint');
    }

    if (input.step === 1) {
      const excluded = new Set(input.alreadyEliminated || []);
      const wrongCandidates = (['A', 'B', 'C', 'D'] as const).filter(
        (id) => id !== answerKey.correctOptionId && !excluded.has(id)
      );
      return {
        step: 1,
        eliminatedOptionId: wrongCandidates[0],
        coinsSpent: 0,
      };
    }

    // Step 2 is free if the student has failed this unit before
    const priorFail = await AssessmentAttemptModel.exists({
      userId: userObjectId,
      unitCode: question.unitCode.toUpperCase(),
      passed: false,
    });
    let coinsSpent = 0;
    let newCoinBalance: number | undefined;
    if (!priorFail) {
      const charged = await EconomyService.chargeUtilityCoins(
        userObjectId,
        ACE_COINS_CONFIG.HINT_STEP2_COST,
        `Hint (${question.externalId})`,
        { questionId: question.externalId }
      );
      coinsSpent = charged.coinsSpent;
      newCoinBalance = charged.newCoinBalance;
    }

    const authored = Array.isArray(answerKey.hints) && answerKey.hints.length > 0
      ? answerKey.hints[0]
      : undefined;
    // Derive non-spoiling clue if no authored hint exists yet
    const safeClue =
      authored ||
      (answerKey.explanation || '')
        .split(/(?<=[.!?])\s+/)[0]
        .replace(/\b(Option\s+[ABCD]|answer\s+is\s+[ABCD])\b/gi, 'the key rule')
        .slice(0, 140);

    return {
      step: 2,
      hintText: safeClue || 'Review the core formula for this unit.',
      coinsSpent,
      newCoinBalance,
    };
  }

  /**
   * Free (0 AC) 5-question Recovery / Diagnostic Bridge unlocked after >= 2 failed attempts.
   */
  public static async getRecoveryBridge(userId: string, unitIdOrCode: string) {
    const userObjectId = new Types.ObjectId(userId);
    let unit = Types.ObjectId.isValid(unitIdOrCode)
      ? await UnitModel.findById(unitIdOrCode).lean()
      : null;
    if (!unit) {
      unit = await UnitModel.findOne({ code: unitIdOrCode.toUpperCase() }).lean();
    }
    if (!unit) {
      throw new NotFoundError(`Unit '${unitIdOrCode}' not found`);
    }

    const recent = await AssessmentAttemptModel.find({
      userId: userObjectId,
      unitId: unit._id,
    })
      .sort({ completedAt: -1 })
      .limit(3)
      .lean();

    const missedIds = Array.from(
      new Set(
        recent.flatMap((a) => a.answers.filter((ans) => !ans.isCorrect).map((ans) => ans.externalId))
      )
    ).slice(0, 5);

    const questions = await QuestionModel.find(
      missedIds.length > 0
        ? { unitId: unit._id, externalId: { $in: missedIds }, isPublished: true }
        : { unitId: unit._id, difficulty: 'easy', isPublished: true }
    )
      .limit(5)
      .select('_id externalId unitCode difficulty question options')
      .lean();

    return {
      unitId: unit._id.toString(),
      unitCode: unit.code,
      eligible: recent.length >= 2 && recent.every((a) => !a.passed),
      isFree: true,
      comebackRewardCoins: ACE_COINS_CONFIG.RECOVERY_BRIDGE_PASS_REWARD,
      questions: questions.map((q) => ({
        id: q._id.toString(),
        externalId: q.externalId,
        unitCode: q.unitCode,
        difficulty: q.difficulty,
        question: q.question,
        options: q.options,
      })),
    };
  }

  /**
   * Retrieves previous attempts for the student with pagination
   */
  public static async getAttemptHistory(
    userId: string,
    unitId?: string,
    page: number = 1,
    limit: number = 20
  ) {
    const userObjectId = new Types.ObjectId(userId);
    const filter: Record<string, any> = { userId: userObjectId };

    if (unitId) {
      if (Types.ObjectId.isValid(unitId)) {
        filter.unitId = new Types.ObjectId(unitId);
      } else {
        filter.unitCode = unitId.toUpperCase();
      }
    }

    const skip = (page - 1) * limit;

    const [attempts, total] = await Promise.all([
      AssessmentAttemptModel.find(filter)
        .sort({ completedAt: -1 })
        .skip(skip)
        .limit(limit)
        .select('-answers.explanation -answers.correctOptionId') // sanitize summary
        .lean(),
      AssessmentAttemptModel.countDocuments(filter),
    ]);

    return {
      items: attempts.map((a) => ({
        attemptId: a.attemptId,
        unitId: a.unitId.toString(),
        unitCode: a.unitCode,
        score: a.score,
        totalQuestions: a.totalQuestions,
        percentage: a.percentage,
        passed: a.passed,
        durationSeconds: a.durationSeconds,
        completedAt: a.completedAt.toISOString(),
      })),
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  /**
   * Retrieves full details of a specific past attempt, including questions and explanations
   */
  public static async getAttemptById(
    userId: string,
    attemptId: string
  ): Promise<AssessmentResultData> {
    const userObjectId = new Types.ObjectId(userId);

    const attempt = await AssessmentAttemptModel.findOne({
      userId: userObjectId,
      attemptId,
    }).lean();

    if (!attempt) {
      throw new NotFoundError(`Assessment attempt '${attemptId}' not found`);
    }

    return {
      attemptId: attempt.attemptId,
      unitId: attempt.unitId.toString(),
      unitCode: attempt.unitCode,
      score: attempt.score,
      totalQuestions: attempt.totalQuestions,
      percentage: attempt.percentage,
      passed: attempt.passed,
      durationSeconds: attempt.durationSeconds,
      answers: attempt.answers.map((a) => ({
        questionId: a.questionId.toString(),
        externalId: a.externalId,
        selectedOptionId: a.selectedOptionId as any,
        correctOptionId: a.correctOptionId as any,
        isCorrect: a.isCorrect,
        explanation: a.explanation,
      })),
      completedAt: attempt.completedAt.toISOString(),
    };
  }

  /**
   * Retrieves summary performance for a student on a specific unit
   */
  public static async getUnitSummary(userId: string, unitId: string) {
    const userObjectId = new Types.ObjectId(userId);

    let unit = null;
    if (Types.ObjectId.isValid(unitId)) {
      unit = await UnitModel.findById(unitId);
    }
    if (!unit) {
      unit = await UnitModel.findOne({ code: unitId.toUpperCase() });
    }

    if (!unit) {
      throw new NotFoundError(`Unit '${unitId}' not found`);
    }

    const attempts = await AssessmentAttemptModel.find({
      userId: userObjectId,
      unitId: unit._id,
    })
      .sort({ score: -1 })
      .lean();

    if (attempts.length === 0) {
      return {
        unitId: unit._id.toString(),
        unitCode: unit.code,
        hasAttempted: false,
        bestScore: 0,
        bestPercentage: 0,
        passed: false,
        totalAttempts: 0,
        latestAttemptAt: null,
      };
    }

    const bestAttempt = attempts[0];
    const latestAttempt = [...attempts].sort(
      (a, b) => b.completedAt.getTime() - a.completedAt.getTime()
    )[0];

    return {
      unitId: unit._id.toString(),
      unitCode: unit.code,
      hasAttempted: true,
      bestScore: bestAttempt.score,
      bestPercentage: bestAttempt.percentage,
      passed: attempts.some((a) => a.passed),
      totalAttempts: attempts.length,
      latestAttemptAt: latestAttempt.completedAt.toISOString(),
    };
  }
}
