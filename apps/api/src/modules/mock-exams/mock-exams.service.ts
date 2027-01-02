import crypto from 'crypto';
import { Types } from 'mongoose';
import {
  MockExamAttemptSummaryDTO,
  MockExamGradedAnswerDTO,
  MockExamPaperDTO,
  MockExamResultDTO,
  MockExamSubjectGroupDTO,
  MockExamSubmission,
  MockExamSummaryDTO,
  UnlockMockExamResponseDTO,
} from '@acedex/contracts';
import { BadRequestError, ForbiddenError, NotFoundError } from '../../common/errors/app-error';
import { ACE_COINS_CONFIG, EconomyService } from '../economy/economy.service';
import { UserModel } from '../users/user.model';
import { StudentProgressModel } from '../progress/models/student-progress.model';
import { MockExamModel } from './models/mock-exam.model';
import { MockExamAnswerKeyModel } from './models/mock-exam-answer-key.model';
import { MockExamAttemptModel } from './models/mock-exam-attempt.model';

const SUBJECT_ORDER: Record<string, number> = {
  MAT: 1,
  PHY: 2,
  CHE: 3,
  BIO: 4,
  ECO: 5,
  GEO: 6,
  HIS: 7,
  ENG: 8,
  SAT: 9,
};

export class MockExamsService {
  private static async resolveExam(examCodeOrId: string) {
    const clean = examCodeOrId.trim();
    let exam = null;
    if (Types.ObjectId.isValid(clean)) {
      exam = await MockExamModel.findById(clean).lean();
    }
    if (!exam) {
      exam = await MockExamModel.findOne({ examCode: clean.toUpperCase() }).lean();
    }
    if (!exam || !exam.isPublished) {
      throw new NotFoundError(`Mock exam '${examCodeOrId}' not found`);
    }
    return exam;
  }

  public static async listForStudent(
    userId: string,
    explicitStream?: string
  ): Promise<MockExamSubjectGroupDTO[]> {
    const userObjectId = new Types.ObjectId(userId);
    const [user, progress] = await Promise.all([
      UserModel.findById(userObjectId).select('stream').lean(),
      EconomyService.ensureWalletInitialized(userObjectId),
    ]);

    const stream = (explicitStream || user?.stream || 'natural').toLowerCase().trim();
    const allowedCategories =
      stream === 'social' ? ['social', 'common'] : ['natural', 'common'];

    const exams = await MockExamModel.find({
      isPublished: true,
      streamCategory: { $in: allowedCategories },
    })
      .select('-questions')
      .sort({ subjectCode: 1, versionNumber: 1 })
      .lean();

    if (exams.length === 0) return [];

    const unlockedSet = new Set(
      (progress.wallet?.unlockedMockExamCodes || []).map((c) => c.toUpperCase().trim())
    );

    // Aggregate best attempt per examCode
    const attemptsAgg = await MockExamAttemptModel.aggregate<{
      _id: string;
      bestScore: number;
      bestPercentage: number;
      attemptsCount: number;
      passed: boolean;
      lastAttemptAt: Date;
    }>([
      { $match: { userId: userObjectId } },
      {
        $group: {
          _id: '$examCode',
          bestScore: { $max: '$score' },
          bestPercentage: { $max: '$percentage' },
          attemptsCount: { $sum: 1 },
          passed: { $max: { $cond: ['$passed', 1, 0] } },
          lastAttemptAt: { $max: '$completedAt' },
        },
      },
    ]);

    const statsByCode = new Map(
      attemptsAgg.map((a) => [a._id.toUpperCase(), a])
    );

    const groupsMap = new Map<string, MockExamSubjectGroupDTO>();
    for (const exam of exams) {
      const code = exam.examCode.toUpperCase();
      const stat = statsByCode.get(code);
      const isUnlocked = unlockedSet.has(code);

      const summary: MockExamSummaryDTO = {
        id: exam._id.toString(),
        examCode: code,
        subjectCode: exam.subjectCode.toUpperCase(),
        subjectName: exam.subjectName,
        streamCategory: exam.streamCategory,
        title: exam.title,
        versionNumber: exam.versionNumber,
        durationMinutes: exam.durationMinutes,
        totalQuestions: exam.totalQuestions,
        difficultyProfile: exam.difficultyProfile || { easy: 0, medium: 0, challenging: 0 },
        unlockCostCoins: ACE_COINS_CONFIG.MOCK_EXAM_COST,
        passRewardCoins: ACE_COINS_CONFIG.MOCK_EXAM_PASS_REWARD,
        isUnlocked,
        bestScore: stat?.bestScore ?? 0,
        bestPercentage: stat?.bestPercentage ?? 0,
        attemptsCount: stat?.attemptsCount ?? 0,
        passed: Boolean(stat?.passed),
        lastAttemptAt: stat?.lastAttemptAt ? stat.lastAttemptAt.toISOString() : null,
      };

      const existing = groupsMap.get(summary.subjectCode);
      if (existing) {
        existing.exams.push(summary);
        existing.versionsCount = existing.exams.length;
        if (isUnlocked) existing.unlockedCount += 1;
      } else {
        groupsMap.set(summary.subjectCode, {
          subjectCode: summary.subjectCode,
          subjectName: summary.subjectName,
          streamCategory: summary.streamCategory,
          versionsCount: 1,
          unlockedCount: isUnlocked ? 1 : 0,
          exams: [summary],
        });
      }
    }

    return Array.from(groupsMap.values()).sort(
      (a, b) =>
        (SUBJECT_ORDER[a.subjectCode] ?? 99) - (SUBJECT_ORDER[b.subjectCode] ?? 99)
    );
  }

  public static async unlockExam(
    userId: string,
    examCodeOrId: string
  ): Promise<UnlockMockExamResponseDTO> {
    const exam = await this.resolveExam(examCodeOrId);
    const res = await EconomyService.unlockMockExam(userId, exam.examCode, exam.title);
    return {
      examCode: exam.examCode,
      alreadyUnlocked: res.alreadyUnlocked,
      coinsSpent: res.coinsSpent,
      newBalance: res.newBalance,
      message: res.alreadyUnlocked
        ? `${exam.title} is already unlocked.`
        : `${exam.title} unlocked (-${res.coinsSpent} AC).`,
    };
  }

  public static async getPaper(
    userId: string,
    examCodeOrId: string
  ): Promise<MockExamPaperDTO> {
    const exam = await this.resolveExam(examCodeOrId);
    const progress = await EconomyService.ensureWalletInitialized(userId);
    const unlockedSet = new Set(
      (progress.wallet?.unlockedMockExamCodes || []).map((c) => c.toUpperCase().trim())
    );
    if (!unlockedSet.has(exam.examCode.toUpperCase())) {
      throw new ForbiddenError(
        `Unlock ${exam.title} for ${ACE_COINS_CONFIG.MOCK_EXAM_COST} AC to open or download the PDF.`,
        'MOCK_EXAM_LOCKED'
      );
    }

    const keys = await MockExamAnswerKeyModel.find({ examId: exam._id }).lean();
    const keyMap = new Map(keys.map((k) => [k.externalId, k]));

    return {
      id: exam._id.toString(),
      examCode: exam.examCode,
      subjectCode: exam.subjectCode,
      subjectName: exam.subjectName,
      streamCategory: exam.streamCategory,
      title: exam.title,
      versionNumber: exam.versionNumber,
      durationMinutes: exam.durationMinutes,
      totalQuestions: exam.totalQuestions,
      difficultyProfile: exam.difficultyProfile || { easy: 0, medium: 0, challenging: 0 },
      instructions: (exam.instructions || []).map((i) => String(i)),
      sections: (exam.sections || []).map((s) => ({
        id: s.id,
        title: s.title,
        directions: s.directions ?? '',
        passage: s.passage ?? null,
      })),
      questions: (exam.questions || []).map((q, idx) => {
        const key = keyMap.get(q.externalId);
        return {
          number: typeof q.number === 'number' && q.number > 0 ? q.number : idx + 1,
          externalId: q.externalId,
          sectionId: q.sectionId ?? null,
          unitTopic: q.unitTopic ?? '',
          difficulty: q.difficulty,
          question: q.question,
          options: (q.options || []).map((o) => ({
            id: o.id,
            text: o.text,
          })),
          sourceReference: q.sourceReference ?? '',
          correctOptionId: key?.correctOptionId ?? 'A',
          explanation: key?.explanation ?? '',
        };
      }),
      isUnlocked: true,
      passRewardCoins: ACE_COINS_CONFIG.MOCK_EXAM_PASS_REWARD,
    };
  }

  public static async submitAttempt(
    userId: string,
    examCodeOrId: string,
    submission: MockExamSubmission
  ): Promise<MockExamResultDTO> {
    const userObjectId = new Types.ObjectId(userId);
    const exam = await this.resolveExam(examCodeOrId);
    const progress = await EconomyService.ensureWalletInitialized(userObjectId);
    const unlockedSet = new Set(
      (progress.wallet?.unlockedMockExamCodes || []).map((c) => c.toUpperCase().trim())
    );
    if (!unlockedSet.has(exam.examCode.toUpperCase())) {
      throw new ForbiddenError(
        `Unlock ${exam.title} for ${ACE_COINS_CONFIG.MOCK_EXAM_COST} AC before submitting.`,
        'MOCK_EXAM_LOCKED'
      );
    }

    // Idempotency guard for offline outbox retries
    if (submission.attemptId) {
      const existing = await MockExamAttemptModel.findOne({
        userId: userObjectId,
        attemptId: submission.attemptId,
      }).lean();
      if (existing) {
        return {
          attemptId: existing.attemptId,
          examCode: existing.examCode,
          score: existing.score,
          totalQuestions: existing.totalQuestions,
          percentage: existing.percentage,
          passed: existing.passed,
          durationSeconds: existing.durationSeconds,
          coinsAwarded: 0,
          answers: existing.answers,
          completedAt: existing.completedAt.toISOString(),
        };
      }
    }

    const keys = await MockExamAnswerKeyModel.find({ examId: exam._id }).lean();
    if (keys.length === 0) {
      throw new BadRequestError(`Mock exam '${exam.examCode}' has no answer keys configured`);
    }
    const keyMap = new Map(keys.map((k) => [k.externalId, k]));
    const selectedMap = new Map(
      submission.answers.map((a) => [a.externalId, a.selectedOptionId ?? null])
    );

    let score = 0;
    const gradedAnswers: MockExamGradedAnswerDTO[] = exam.questions.map((q) => {
      const key = keyMap.get(q.externalId);
      const correctOptionId = key?.correctOptionId ?? 'A';
      const selectedOptionId = selectedMap.get(q.externalId) ?? null;
      const isCorrect = selectedOptionId !== null && selectedOptionId === correctOptionId;
      if (isCorrect) score++;
      return {
        externalId: q.externalId,
        selectedOptionId,
        correctOptionId,
        isCorrect,
        explanation: key?.explanation ?? '',
      };
    });

    const totalQuestions = exam.questions.length;
    const percentage = Math.round((score / totalQuestions) * 1000) / 10;
    const passed = percentage >= 70.0;
    const attemptId =
      submission.attemptId?.trim() ||
      `mock_${Date.now()}_${crypto.randomBytes(4).toString('hex')}`;
    const completedAt = new Date();

    await MockExamAttemptModel.create({
      userId: userObjectId,
      attemptId,
      examId: exam._id,
      examCode: exam.examCode,
      score,
      totalQuestions,
      percentage,
      passed,
      durationSeconds: submission.durationSeconds,
      answers: gradedAnswers,
      completedAt,
    });

    // Record daily study activity cleanly in EAT
    const eatDate = EconomyService.getEatTodayKey(completedAt);
    const addedMinutes = Math.max(1, Math.round(submission.durationSeconds / 60));
    const existingDay = await StudentProgressModel.exists({
      userId: userObjectId,
      'dailyActivity.date': eatDate,
    });
    if (existingDay) {
      await StudentProgressModel.updateOne(
        { userId: userObjectId, 'dailyActivity.date': eatDate },
        {
          $inc: {
            'dailyActivity.$.minutes': addedMinutes,
            'dailyActivity.$.questionsAnswered': totalQuestions,
            'dailyActivity.$.correctAnswers': score,
            'overallStats.totalTimeSpentSeconds': submission.durationSeconds,
          },
        }
      );
    } else {
      await StudentProgressModel.updateOne(
        { userId: userObjectId },
        {
          $push: {
            dailyActivity: {
              date: eatDate,
              minutes: addedMinutes,
              questionsAnswered: totalQuestions,
              correctAnswers: score,
            },
          },
          $inc: {
            'overallStats.totalTimeSpentSeconds': submission.durationSeconds,
          },
        }
      );
    }

    // Award +15 AC once per mock exam version upon scoring >= 70%
    let coinsAwarded = 0;
    let newCoinBalance: number | undefined;
    if (passed) {
      const reward = await EconomyService.awardMilestone({
        userId: userObjectId,
        milestoneKey: `MOCK:${exam.examCode}`,
        amount: ACE_COINS_CONFIG.MOCK_EXAM_PASS_REWARD,
        reason: 'Mock Exam Passed',
        metadata: { examCode: exam.examCode, percentage },
      });
      coinsAwarded = reward.coinsAwarded;
      newCoinBalance = reward.newCoinBalance;
      await EconomyService.awardMasteryXp(
        userObjectId,
        ACE_COINS_CONFIG.MOCK_EXAM_PASS_XP,
        `MOCK_XP:${exam.examCode}`
      );
    }

    return {
      attemptId,
      examCode: exam.examCode,
      score,
      totalQuestions,
      percentage,
      passed,
      durationSeconds: submission.durationSeconds,
      coinsAwarded,
      newCoinBalance,
      answers: gradedAnswers,
      completedAt: completedAt.toISOString(),
    };
  }

  public static async listAttempts(
    userId: string,
    examCodeOrId: string
  ): Promise<MockExamAttemptSummaryDTO[]> {
    const exam = await this.resolveExam(examCodeOrId);
    const rows = await MockExamAttemptModel.find({
      userId: new Types.ObjectId(userId),
      examCode: exam.examCode,
    })
      .sort({ completedAt: -1 })
      .limit(20)
      .select('attemptId examCode score totalQuestions percentage passed durationSeconds completedAt')
      .lean();

    return rows.map((r) => ({
      attemptId: r.attemptId,
      examCode: r.examCode,
      score: r.score,
      totalQuestions: r.totalQuestions,
      percentage: r.percentage,
      passed: r.passed,
      durationSeconds: r.durationSeconds,
      completedAt: r.completedAt.toISOString(),
    }));
  }
}
