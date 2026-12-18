import { Types } from 'mongoose';
import crypto from 'crypto';
import {
  AssessmentSubmission,
  AssessmentResultData,
  GradedAnswerItem,
} from '@acedex/contracts';
import { UnitModel } from '../curriculum/models/unit.model';
import { QuestionModel } from '../curriculum/models/question.model';
import { AnswerKeyModel } from '../curriculum/models/answer-key.model';
import { UserModel } from '../users/user.model';
import { AssessmentAttemptModel } from './models/assessment-attempt.model';
import { ProgressService } from '../progress/progress.service';
import { ACE_COINS_CONFIG, EconomyService } from '../economy/economy.service';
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

    // 0. Enforce exam ticket if enabled
    if (env.REQUIRE_EXAM_TICKET) {
      const consumed = await ProgressService.consumeExamTicket(userObjectId);
      if (!consumed) {
        throw new ForbiddenError(
          'Exam attempt requires an active exam ticket. Watch a rewarded ad to get one.'
        );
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

    // 1.5 Enforce Unit Study Completion (Exam Gating) & 10 AC Entry Fee
    let coinsSpent = 0;
    let latestBalance: number | undefined;
    const user = await UserModel.findById(userObjectId);
    if (user && user.role === 'student') {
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

    // 6.5 Award 5 Ace Coins once per unit assessment taken
    let totalCoinsAwarded = 0;
    if (user && user.role === 'student') {
      const assessAward = await EconomyService.awardMilestone({
        userId: userObjectId,
        milestoneKey: `ASSESS:${unit.code}`,
        amount: ACE_COINS_CONFIG.ASSESSMENT_PASS_REWARD,
        reason: `Completed Unit Assessment (${unit.code})`,
        metadata: { unitCode: unit.code, percentage, passed },
      });
      totalCoinsAwarded += assessAward.coinsAwarded;
      latestBalance = assessAward.newCoinBalance;
    }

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
      ...(user && user.role === 'student' ? { coinsSpent } : {}),
      ...(totalCoinsAwarded > 0 ? { coinsAwarded: totalCoinsAwarded } : {}),
      ...(latestBalance !== undefined ? { newCoinBalance: latestBalance } : {}),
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
