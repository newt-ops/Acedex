import { Types } from 'mongoose';
import {
  QuestionBankFileSchema,
  QuestionBankFile,
  PublicationStatus,
  UserRole,
  normalizeUserRoles,
} from '@acedex/contracts';
import { UserModel, IUser } from '../users/user.model';
import { UnitModel, IUnit } from '../curriculum/models/unit.model';
import { SubjectModel } from '../curriculum/models/subject.model';
import { QuestionModel } from '../curriculum/models/question.model';
import { AnswerKeyModel } from '../curriculum/models/answer-key.model';
import { AssessmentAttemptModel } from '../assessments/models/assessment-attempt.model';
import { AuditLogModel } from '../audit/audit-log.model';
import { AuditService } from '../audit/audit.service';
import { AdSessionModel } from '../ads/models/ad-session.model';
import { AdConfigModel } from '../ads/models/ad-config.model';
import { CoinTransactionModel } from '../economy/models/coin-transaction.model';
import { MockExamModel } from '../mock-exams/models/mock-exam.model';
import { MockExamAttemptModel } from '../mock-exams/models/mock-exam-attempt.model';
import { StudyChallengeModel } from '../challenges/models/study-challenge.model';
import { TopicModuleModel } from '../topics/models/topic-module.model';
import { StudentProgressModel } from '../progress/models/student-progress.model';
import { StoreAppModel } from '../store/models/store-app.model';
import { StoreReleaseModel } from '../store/models/store-release.model';
import { StoreDownloadEventModel } from '../store/models/store-download-event.model';
import { StoreReviewModel } from '../store/models/store-review.model';
import { UnitSubmissionModel } from '../collector/models/collector-submission.model';
import { getNoteSubmissionModel } from '../notes-collector/models/note-submission.model';
import { R2StorageService } from '../store/services/r2-storage.service';
import { ContentCacheService } from '../../common/services/cache.service';
import { NotFoundError, BadRequestError } from '../../common/errors/app-error';

export interface DashboardStats {
  students: {
    total: number;
    active: number;
    suspended: number;
    activeToday: number;
  };
  curriculum: {
    totalUnits: number;
    publishedUnits: number;
    draftUnits: number;
    totalQuestions: number;
  };
  assessments: {
    totalTaken: number;
    totalPassed: number;
    passRate: number;
    averageScore: number;
  };
}

export interface StudentFilterOptions {
  search?: string;
  grade?: number;
  stream?: string;
  status?: string;
  role?: string;
  page?: number;
  limit?: number;
}

export interface AuditLogFilterOptions {
  action?: string;
  resource?: string;
  userId?: string;
  page?: number;
  limit?: number;
}

export class AdminService {
  /**
   * Aggregates platform-wide dashboard analytics
   */
  public static async getDashboardStats(): Promise<DashboardStats> {
    const todayStart = new Date();
    todayStart.setUTCHours(0, 0, 0, 0);

    const [
      totalStudents,
      activeStudents,
      suspendedStudents,
      activeStudentsTodayList,
      totalUnits,
      publishedUnits,
      draftUnits,
      totalQuestions,
      totalAssessmentsTaken,
      totalAssessmentsPassed,
      avgScoreResult,
    ] = await Promise.all([
      UserModel.countDocuments({ role: 'student' }),
      UserModel.countDocuments({ role: 'student', status: 'active' }),
      UserModel.countDocuments({ role: 'student', status: 'suspended' }),
      AssessmentAttemptModel.distinct('userId', { completedAt: { $gte: todayStart } }),
      UnitModel.countDocuments({}),
      UnitModel.countDocuments({ isPublished: true }),
      UnitModel.countDocuments({ isPublished: false }),
      QuestionModel.countDocuments({ isPublished: true }),
      AssessmentAttemptModel.countDocuments({}),
      AssessmentAttemptModel.countDocuments({ passed: true }),
      AssessmentAttemptModel.aggregate([
        { $group: { _id: null, avgScore: { $avg: '$percentage' } } },
      ]),
    ]);

    const averageScore =
      avgScoreResult.length > 0
        ? Math.round(avgScoreResult[0].avgScore * 10) / 10
        : 0;

    const passRate =
      totalAssessmentsTaken > 0
        ? Math.round((totalAssessmentsPassed / totalAssessmentsTaken) * 100 * 10) / 10
        : 0;

    return {
      students: {
        total: totalStudents,
        active: activeStudents,
        suspended: suspendedStudents,
        activeToday: activeStudentsTodayList.length,
      },
      curriculum: {
        totalUnits,
        publishedUnits,
        draftUnits,
        totalQuestions,
      },
      assessments: {
        totalTaken: totalAssessmentsTaken,
        totalPassed: totalAssessmentsPassed,
        passRate,
        averageScore,
      },
    };
  }

  /**
   * Validates a question bank file without persisting it to the database
   */
  public static previewQuestionBank(rawJson: unknown) {
    const parsed = QuestionBankFileSchema.safeParse(rawJson);

    if (!parsed.success) {
      return {
        valid: false,
        errors: parsed.error.issues.map((i) => ({
          path: i.path.join('.'),
          message: i.message,
        })),
      };
    }

    const data: QuestionBankFile = parsed.data;
    const diffCount = { easy: 0, medium: 0, challenging: 0 };
    for (const q of data.questions) {
      diffCount[q.difficulty]++;
    }

    return {
      valid: true,
      unit: {
        grade: data.grade,
        subject: data.subject,
        unitNumber: data.unitNumber,
        unitTitle: data.unitTitle,
        questionCount: data.questions.length,
        difficultyDistribution: diffCount,
      },
    };
  }

  /**
   * Persists an approved question bank unit and questions into the database
   */
  public static async importQuestionBank(
    rawJson: unknown,
    adminUserId: string
  ) {
    const parsed = QuestionBankFileSchema.safeParse(rawJson);

    if (!parsed.success) {
      throw new BadRequestError(
        `Invalid question bank payload: ${parsed.error.issues[0]?.message}`
      );
    }

    const data = parsed.data;

    // Resolve subject
    const subject = await SubjectModel.findOne({
      $or: [
        { code: data.subject.toUpperCase() },
        { name: new RegExp(`^${data.subject}$`, 'i') },
      ],
    });

    if (!subject) {
      throw new NotFoundError(`Subject '${data.subject}' not found`);
    }

    const subjectCode = subject.code;
    const unitCode = `${subjectCode}-G${String(data.grade).padStart(2, '0')}-U${String(
      data.unitNumber
    ).padStart(2, '0')}`;

    // Upsert unit
    const unitDoc = await UnitModel.findOneAndUpdate(
      { grade: data.grade, subjectCode, unitNumber: data.unitNumber },
      {
        $set: {
          subjectId: subject._id,
          title: data.unitTitle.trim(),
          code: unitCode,
          status: 'published',
          isPublished: true,
          questionCount: 15,
        },
      },
      { upsert: true, new: true }
    );

    // Upsert questions
    const questionOps = data.questions.map((q) => ({
      updateOne: {
        filter: { externalId: q.id },
        update: {
          $set: {
            unitId: unitDoc._id,
            unitCode,
            type: 'multiple_choice',
            difficulty: q.difficulty,
            question: q.question.trim(),
            options: q.options,
            sourceReference: q.sourceReference,
            isPublished: true,
          },
        },
        upsert: true,
      },
    }));

    await QuestionModel.bulkWrite(questionOps as any);

    // Retrieve saved question IDs
    const savedQuestions = await QuestionModel.find({
      externalId: { $in: data.questions.map((q) => q.id) },
    });
    const qMap = new Map(savedQuestions.map((q) => [q.externalId, q._id]));

    // Upsert isolated answer keys
    const answerKeyOps = data.questions.map((q) => ({
      updateOne: {
        filter: { externalId: q.id },
        update: {
          $set: {
            questionId: qMap.get(q.id),
            correctOptionId: q.correctOptionId,
            explanation: q.explanation.trim(),
          },
        },
        upsert: true,
      },
    }));

    await AnswerKeyModel.bulkWrite(answerKeyOps as any);

    // Invalidate cached unit content so students immediately receive updated question bank
    ContentCacheService.invalidateUnit(unitDoc._id.toString());

    AuditService.record({
      action: 'QUESTION_BANK_IMPORTED',
      resource: 'units',
      resourceId: unitDoc._id.toString(),
      userId: adminUserId,
      details: {
        unitCode,
        questionsCount: data.questions.length,
      },
    });

    return {
      unitId: unitDoc._id.toString(),
      unitCode,
      title: unitDoc.title,
      questionsImported: data.questions.length,
      status: unitDoc.status,
    };
  }

  /**
   * Toggles unit publication status (draft <-> published)
   */
  public static async updateUnitStatus(
    unitId: string,
    status: PublicationStatus,
    adminUserId: string
  ): Promise<IUnit> {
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

    if (status === 'published') {
      const qCount = await QuestionModel.countDocuments({
        unitId: unit._id,
        isPublished: true,
      });

      if (qCount < 15) {
        throw new BadRequestError(
          `Cannot publish unit '${unit.code}': Only ${qCount} questions found (15 required)`
        );
      }
      unit.isPublished = true;
      unit.questionCount = qCount;
    } else {
      unit.isPublished = false;
    }

    unit.status = status;
    await unit.save();

    // Invalidate cached unit content when publication status changes
    ContentCacheService.invalidateUnit(unit._id.toString());

    AuditService.record({
      action: 'UNIT_STATUS_UPDATED',
      resource: 'units',
      resourceId: unit._id.toString(),
      userId: adminUserId,
      details: { unitCode: unit.code, newStatus: status },
    });

    return unit;
  }

  /**
   * Lists students with search, filters, and pagination
   */
  public static async listStudents(options: StudentFilterOptions) {
    const page = options.page && options.page > 0 ? options.page : 1;
    const limit = options.limit && options.limit > 0 ? options.limit : 20;
    const skip = (page - 1) * limit;

    const filter: Record<string, any> = {};
    const andConditions: Record<string, any>[] = [];

    if (options.role && options.role !== 'all') {
      andConditions.push({ $or: [{ role: options.role }, { roles: options.role }] });
    }
    if (options.grade) {
      filter.grade = options.grade;
    }
    if (options.stream) {
      filter.stream = options.stream;
    }
    if (options.status) {
      filter.status = options.status;
    }
    if (options.search) {
      const regex = new RegExp(options.search, 'i');
      andConditions.push({
        $or: [
          { acedexId: regex },
          { phone: regex },
          { displayName: regex },
          { email: regex },
        ],
      });
    }
    if (andConditions.length > 0) {
      filter.$and = andConditions;
    }

    const [students, total] = await Promise.all([
      UserModel.find(filter)
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .select('-pinHash')
        .lean(),
      UserModel.countDocuments(filter),
    ]);

    return {
      items: students.map((s) => {
        const normalized = normalizeUserRoles((s as any).roles, s.role);
        return {
          id: s._id.toString(),
          acedexId: s.acedexId,
          displayName: s.displayName,
          phone: s.phone,
          email: s.email,
          avatarUrl: s.avatarUrl,
          gender: s.gender,
          grade: s.grade,
          stream: s.stream,
          role: normalized.role,
          roles: normalized.roles,
          status: s.status,
          lastLoginAt: s.lastLoginAt ? s.lastLoginAt.toISOString() : null,
          createdAt: s.createdAt.toISOString(),
        };
      }),
      pagination: {
        page,
        limit,
        total,
        totalPages: Math.ceil(total / limit),
      },
    };
  }

  /**
   * Suspends or activates a student account
   */
  public static async updateStudentStatus(
    studentId: string,
    status: 'active' | 'suspended',
    adminUserId: string
  ): Promise<IUser> {
    let student = null;
    if (Types.ObjectId.isValid(studentId)) {
      student = await UserModel.findById(studentId);
    }
    if (!student) {
      student = await UserModel.findOne({ acedexId: studentId.toUpperCase() });
    }

    if (!student) {
      throw new NotFoundError(`Student '${studentId}' not found`);
    }

    student.status = status;
    await student.save();

    AuditService.record({
      action: 'STUDENT_STATUS_UPDATED',
      resource: 'users',
      resourceId: student._id.toString(),
      userId: adminUserId,
      details: { studentAcedexId: student.acedexId, newStatus: status },
    });

    return student;
  }

  public static async updateStudentRole(
    studentId: string,
    roleInput: UserRole | { role?: UserRole; roles?: UserRole[] },
    adminUserId: string
  ): Promise<IUser> {
    let user = null;
    if (Types.ObjectId.isValid(studentId)) {
      user = await UserModel.findById(studentId);
    }
    if (!user) {
      user = await UserModel.findOne({ acedexId: studentId.toUpperCase() });
    }
    if (!user) {
      throw new NotFoundError(`User '${studentId}' not found`);
    }

    const previousRole = user.role;
    const previousRoles = normalizeUserRoles(user.roles, user.role).roles;

    const requestedList =
      typeof roleInput === 'string'
        ? [roleInput]
        : Array.isArray(roleInput.roles) && roleInput.roles.length > 0
        ? roleInput.roles
        : roleInput.role
        ? [roleInput.role]
        : ['student'];

    const normalized = normalizeUserRoles(requestedList);
    user.role = normalized.role;
    user.roles = normalized.roles;
    await user.save();

    AuditService.record({
      action: 'USER_ROLE_UPDATED',
      resource: 'users',
      resourceId: user._id.toString(),
      userId: adminUserId,
      details: {
        acedexId: user.acedexId,
        previousRole,
        previousRoles,
        newRole: normalized.role,
        newRoles: normalized.roles,
      },
    });

    return user;
  }

  /**
   * Lists system audit logs
   */
  public static async listAuditLogs(options: AuditLogFilterOptions) {
    const page = options.page && options.page > 0 ? options.page : 1;
    const limit = options.limit && options.limit > 0 ? options.limit : 20;
    const skip = (page - 1) * limit;

    const filter: Record<string, any> = {};

    if (options.action) {
      filter.action = options.action;
    }
    if (options.resource) {
      filter.resource = options.resource;
    }
    if (options.userId) {
      filter.userId = options.userId;
    }

    const [logs, total] = await Promise.all([
      AuditLogModel.find(filter)
        .sort({ createdAt: -1 })
        .skip(skip)
        .limit(limit)
        .lean(),
      AuditLogModel.countDocuments(filter),
    ]);

    return {
      items: logs.map((l) => ({
        id: l._id.toString(),
        userId: l.userId ? l.userId.toString() : undefined,
        userEmail: l.userEmail,
        action: l.action,
        resource: l.resource,
        resourceId: l.resourceId,
        details: l.details,
        ipAddress: l.ipAddress,
        userAgent: l.userAgent,
        timestamp: (l.createdAt || new Date()).toISOString(),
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
   * Comprehensive live ERP overview aggregation across all Acedex modules.
   */
  public static async getErpOverview(rawDays: number = 30) {
    const days = rawDays === 7 ? 7 : rawDays === 90 ? 90 : 30;
    const now = new Date();
    const EAT_OFFSET_MS = 3 * 3600 * 1000;
    const eatNow = new Date(now.getTime() + EAT_OFFSET_MS);
    const todayUtcStr = eatNow.toISOString().slice(0, 10);
    const periodStart = new Date(
      new Date(`${todayUtcStr}T00:00:00.000Z`).getTime() -
        (days - 1) * 86400000 -
        EAT_OFFSET_MS
    );
    const prevPeriodStart = new Date(periodStart.getTime() - days * 86400000);

    const calcDelta = (curr: number, prev: number): number => {
      if (prev <= 0) return curr > 0 ? 100 : 0;
      return Math.round(((curr - prev) / prev) * 1000) / 10;
    };

    const safeCountPending = async (fn: () => Promise<number>): Promise<number> => {
      try {
        return await fn();
      } catch {
        return 0;
      }
    };

    const [
      totalStudents,
      activeStudents,
      suspendedStudents,
      betaTesters,
      adminCount,
      newUsersCurr,
      newUsersPrev,
      streamAgg,
      gradeAgg,
      storeApps,
      storeReleases,
      dlCurr,
      dlPrev,
      reviewStats,
      totalAssessmentsTaken,
      totalAssessmentsPassed,
      avgScoreAgg,
      assessCurr,
      assessPrev,
      assessBySubjectAgg,
      mockPublished,
      mockAttemptsTotal,
      mockAttemptsPassed,
      mockUnlockedAgg,
      totalUnits,
      publishedUnits,
      draftUnits,
      totalQuestions,
      totalTopicModules,
      adsConfig,
      adsTotalStarted,
      adsTotalCompleted,
      adsCurr,
      adsPrev,
      adsAndroid,
      adsIos,
      adsStreakRepair,
      adsExamAccess,
      adsOfflinePack,
      coinAgg,
      coinTxInPeriod,
      activeChallenges,
      totalChallenges,
      pendingQuestions,
      pendingNotes,
      recentAudit,
      // Daily time-series aggregations in EAT (+03:00)
      dailySignups,
      dailyDownloads,
      dailyAssessments,
      dailyMockAttempts,
      dailyAds,
    ] = await Promise.all([
      UserModel.countDocuments({ role: 'student' }),
      UserModel.countDocuments({ role: 'student', status: 'active' }),
      UserModel.countDocuments({ role: 'student', status: 'suspended' }),
      UserModel.countDocuments({ $or: [{ roles: 'beta_tester' }, { role: 'beta_tester' }] }),
      UserModel.countDocuments({
        $or: [
          { roles: { $in: ['admin', 'super_admin'] } },
          { role: { $in: ['admin', 'super_admin'] } },
        ],
      }),
      UserModel.countDocuments({ createdAt: { $gte: periodStart } }),
      UserModel.countDocuments({ createdAt: { $gte: prevPeriodStart, $lt: periodStart } }),
      UserModel.aggregate([
        { $match: { role: 'student' } },
        { $group: { _id: { $ifNull: ['$stream', 'unassigned'] }, count: { $sum: 1 } } },
      ]),
      UserModel.aggregate([
        { $match: { role: 'student', grade: { $in: [9, 10, 11, 12] } } },
        { $group: { _id: '$grade', count: { $sum: 1 } } },
        { $sort: { _id: 1 } },
      ]),
      StoreAppModel.find({}).sort({ updatedAt: -1 }).lean(),
      StoreReleaseModel.find({}).lean(),
      StoreDownloadEventModel.countDocuments({ createdAt: { $gte: periodStart } }),
      StoreDownloadEventModel.countDocuments({
        createdAt: { $gte: prevPeriodStart, $lt: periodStart },
      }),
      StoreReviewModel.aggregate([
        {
          $group: {
            _id: null,
            total: { $sum: 1 },
            avg: { $avg: '$rating' },
            positive: { $sum: { $cond: [{ $gte: ['$rating', 4] }, 1, 0] } },
            neutral: { $sum: { $cond: [{ $eq: ['$rating', 3] }, 1, 0] } },
            negative: { $sum: { $cond: [{ $lte: ['$rating', 2] }, 1, 0] } },
          },
        },
      ]),
      AssessmentAttemptModel.countDocuments({}),
      AssessmentAttemptModel.countDocuments({ passed: true }),
      AssessmentAttemptModel.aggregate([
        { $group: { _id: null, avg: { $avg: '$percentage' } } },
      ]),
      AssessmentAttemptModel.countDocuments({ completedAt: { $gte: periodStart } }),
      AssessmentAttemptModel.countDocuments({
        completedAt: { $gte: prevPeriodStart, $lt: periodStart },
      }),
      AssessmentAttemptModel.aggregate([
        {
          $group: {
            _id: { $arrayElemAt: [{ $split: ['$unitCode', '-'] }, 0] },
            attempts: { $sum: 1 },
            passed: { $sum: { $cond: ['$passed', 1, 0] } },
            avgScore: { $avg: '$percentage' },
          },
        },
        { $sort: { attempts: -1 } },
        { $limit: 6 },
      ]),
      MockExamModel.countDocuments({ isPublished: true }),
      MockExamAttemptModel.countDocuments({}),
      MockExamAttemptModel.countDocuments({ passed: true }),
      StudentProgressModel.aggregate([
        { $project: { c: { $size: { $ifNull: ['$unlockedMockExamCodes', []] } } } },
        { $group: { _id: null, total: { $sum: '$c' } } },
      ]),
      UnitModel.countDocuments({}),
      UnitModel.countDocuments({ isPublished: true }),
      UnitModel.countDocuments({ isPublished: false }),
      QuestionModel.countDocuments({ isPublished: true }),
      TopicModuleModel.countDocuments({}),
      AdConfigModel.findOne({ singletonId: 'global_ad_config' }).lean(),
      AdSessionModel.countDocuments({}),
      AdSessionModel.countDocuments({ status: 'claimed' }),
      AdSessionModel.countDocuments({ status: 'claimed', claimedAt: { $gte: periodStart } }),
      AdSessionModel.countDocuments({
        status: 'claimed',
        claimedAt: { $gte: prevPeriodStart, $lt: periodStart },
      }),
      AdSessionModel.countDocuments({ status: 'claimed', platform: 'android' }),
      AdSessionModel.countDocuments({ status: 'claimed', platform: 'ios' }),
      AdSessionModel.countDocuments({ status: 'claimed', rewardType: 'streak_repair' }),
      AdSessionModel.countDocuments({ status: 'claimed', rewardType: 'exam_access' }),
      AdSessionModel.countDocuments({ status: 'claimed', rewardType: 'offline_pack' }),
      CoinTransactionModel.aggregate([
        {
          $group: {
            _id: null,
            issued: { $sum: { $cond: [{ $gt: ['$amount', 0] }, '$amount', 0] } },
            spent: { $sum: { $cond: [{ $lt: ['$amount', 0] }, { $abs: '$amount' }, 0] } },
          },
        },
      ]),
      CoinTransactionModel.countDocuments({ createdAt: { $gte: periodStart } }),
      StudyChallengeModel.countDocuments({ status: 'active' }),
      StudyChallengeModel.countDocuments({}),
      safeCountPending(() =>
        UnitSubmissionModel.countDocuments({ status: { $in: ['pending', 'submitted', 'in_review'] } })
      ),
      safeCountPending(() =>
        getNoteSubmissionModel().countDocuments({
          status: { $in: ['pending', 'submitted', 'in_review'] },
        })
      ),
      AuditLogModel.find({}).sort({ createdAt: -1 }).limit(8).lean(),
      UserModel.aggregate([
        { $match: { createdAt: { $gte: periodStart } } },
        {
          $group: {
            _id: { $dateToString: { format: '%Y-%m-%d', date: '$createdAt', timezone: '+03:00' } },
            count: { $sum: 1 },
          },
        },
      ]),
      StoreDownloadEventModel.aggregate([
        { $match: { createdAt: { $gte: periodStart } } },
        {
          $group: {
            _id: { $dateToString: { format: '%Y-%m-%d', date: '$createdAt', timezone: '+03:00' } },
            count: { $sum: 1 },
          },
        },
      ]),
      AssessmentAttemptModel.aggregate([
        { $match: { completedAt: { $gte: periodStart } } },
        {
          $group: {
            _id: {
              $dateToString: { format: '%Y-%m-%d', date: '$completedAt', timezone: '+03:00' },
            },
            count: { $sum: 1 },
          },
        },
      ]),
      MockExamAttemptModel.aggregate([
        { $match: { completedAt: { $gte: periodStart } } },
        {
          $group: {
            _id: {
              $dateToString: { format: '%Y-%m-%d', date: '$completedAt', timezone: '+03:00' },
            },
            count: { $sum: 1 },
          },
        },
      ]),
      AdSessionModel.aggregate([
        { $match: { status: 'claimed', claimedAt: { $gte: periodStart } } },
        {
          $group: {
            _id: { $dateToString: { format: '%Y-%m-%d', date: '$claimedAt', timezone: '+03:00' } },
            count: { $sum: 1 },
          },
        },
      ]),
    ]);

    // Build zero-filled daily time-series map
    const toMap = (rows: Array<{ _id: string; count: number }>) => {
      const m = new Map<string, number>();
      for (const r of rows) m.set(r._id, r.count);
      return m;
    };
    const signupMap = toMap(dailySignups);
    const dlMap = toMap(dailyDownloads);
    const assessMap = toMap(dailyAssessments);
    const mockMap = toMap(dailyMockAttempts);
    const adsMap = toMap(dailyAds);

    const series = [];
    const baseDate = new Date(`${todayUtcStr}T00:00:00.000Z`).getTime();
    for (let i = days - 1; i >= 0; i--) {
      const d = new Date(baseDate - i * 86400000);
      const key = d.toISOString().slice(0, 10);
      const label = d.toLocaleDateString('en-US', {
        month: 'short',
        day: 'numeric',
        timeZone: 'UTC',
      });
      series.push({
        date: key,
        label,
        signups: signupMap.get(key) || 0,
        downloads: dlMap.get(key) || 0,
        assessments: assessMap.get(key) || 0,
        mockAttempts: mockMap.get(key) || 0,
        adsCompleted: adsMap.get(key) || 0,
      });
    }

    // Release lookup by app
    const releasesByApp = new Map<string, { count: number; latestVersion: string | null }>();
    for (const rel of storeReleases) {
      const appKey = rel.appId.toString();
      const prev = releasesByApp.get(appKey) || { count: 0, latestVersion: null };
      prev.count += 1;
      releasesByApp.set(appKey, prev);
    }
    const releaseById = new Map(storeReleases.map((r) => [r._id.toString(), r]));

    const appsSummary = storeApps.map((app: any) => {
      const latest = app.latestReleaseId ? releaseById.get(app.latestReleaseId.toString()) : null;
      const relInfo = releasesByApp.get(app._id.toString()) || { count: 0 };
      const checks = [
        Boolean(app.name),
        Boolean(app.shortDescription),
        Boolean(app.fullDescription && app.fullDescription.length >= 20),
        Boolean(app.iconUrl),
        Boolean(app.privacyUrl),
        Boolean(latest),
      ];
      const completenessPct = Math.round(
        (checks.filter(Boolean).length / checks.length) * 100
      );
      return {
        id: app._id.toString(),
        slug: app.slug,
        name: app.name,
        packageName: app.packageName,
        iconUrl: app.iconUrl || null,
        status: app.status,
        downloadCount: app.downloadCount || 0,
        ratingAverage: Math.round((app.ratingAverage || 0) * 10) / 10,
        ratingCount: app.ratingCount || 0,
        releaseCount: relInfo.count,
        latestVersion: latest
          ? `v${latest.versionName} (${latest.versionCode})`
          : null,
        hasPrivacyUrl: Boolean(app.privacyUrl),
        completenessPct,
        updatedAt: app.updatedAt ? new Date(app.updatedAt).toISOString() : null,
      };
    });

    const totalDownloads = appsSummary.reduce((s, a) => s + a.downloadCount, 0);
    const ecpm =
      typeof adsConfig?.estimatedEcpmUsd === 'number' && adsConfig.estimatedEcpmUsd >= 0
        ? adsConfig.estimatedEcpmUsd
        : 1.5;

    const rev = reviewStats[0] || { total: 0, avg: 0, positive: 0, neutral: 0, negative: 0 };
    const coins = coinAgg[0] || { issued: 0, spent: 0 };
    const avgScore =
      avgScoreAgg.length > 0 ? Math.round((avgScoreAgg[0].avg || 0) * 10) / 10 : 0;

    return {
      periodDays: days,
      generatedAt: now.toISOString(),
      users: {
        total: totalStudents,
        active: activeStudents,
        suspended: suspendedStudents,
        betaTesters,
        admins: adminCount,
        newInPeriod: newUsersCurr,
        prevPeriodNew: newUsersPrev,
        deltaPct: calcDelta(newUsersCurr, newUsersPrev),
      },
      downloads: {
        total: totalDownloads,
        inPeriod: dlCurr,
        prevPeriod: dlPrev,
        deltaPct: calcDelta(dlCurr, dlPrev),
      },
      assessments: {
        totalTaken: totalAssessmentsTaken,
        totalPassed: totalAssessmentsPassed,
        passRate:
          totalAssessmentsTaken > 0
            ? Math.round((totalAssessmentsPassed / totalAssessmentsTaken) * 1000) / 10
            : 0,
        averageScore: avgScore,
        inPeriod: assessCurr,
        prevPeriod: assessPrev,
        deltaPct: calcDelta(assessCurr, assessPrev),
      },
      mockExams: {
        totalPublished: mockPublished,
        totalAttempts: mockAttemptsTotal,
        passRate:
          mockAttemptsTotal > 0
            ? Math.round((mockAttemptsPassed / mockAttemptsTotal) * 1000) / 10
            : 0,
        unlockedCount: mockUnlockedAgg[0]?.total || 0,
      },
      curriculum: {
        totalUnits,
        publishedUnits,
        draftUnits,
        totalQuestions,
        totalTopicModules,
      },
      ads: {
        enabled: Boolean(adsConfig?.isAdsEnabled ?? true),
        totalStarted: adsTotalStarted,
        totalCompleted: adsTotalCompleted,
        completionRate:
          adsTotalStarted > 0
            ? Math.round((adsTotalCompleted / adsTotalStarted) * 1000) / 10
            : 0,
        inPeriod: adsCurr,
        prevPeriod: adsPrev,
        deltaPct: calcDelta(adsCurr, adsPrev),
        estimatedEcpmUsd: ecpm,
        estimatedRevenueInPeriodUsd: Math.round(((adsCurr / 1000) * ecpm) * 10000) / 10000,
        estimatedTotalRevenueUsd:
          Math.round(((adsTotalCompleted / 1000) * ecpm) * 10000) / 10000,
        byPlatform: { android: adsAndroid, ios: adsIos },
        byRewardType: {
          streakRepair: adsStreakRepair,
          examAccess: adsExamAccess,
          offlinePack: adsOfflinePack,
        },
      },
      economy: {
        totalIssued: coins.issued,
        totalSpent: coins.spent,
        netCirculation: coins.issued - coins.spent,
        txCountInPeriod: coinTxInPeriod,
      },
      challenges: {
        activeCount: activeChallenges,
        totalCount: totalChallenges,
      },
      reviews: {
        total: rev.total,
        averageRating: Math.round((rev.avg || 0) * 10) / 10,
        positive: rev.positive,
        neutral: rev.neutral,
        negative: rev.negative,
      },
      queues: {
        draftApps: appsSummary.filter((a) => a.status === 'draft').length,
        draftUnits,
        missingPrivacyApps: appsSummary.filter((a) => !a.hasPrivacyUrl).length,
        pendingQuestions,
        pendingNotes,
      },
      system: {
        api: 'online' as const,
        database: 'connected' as const,
        r2Configured: R2StorageService.isConfigured(),
        adsEnabled: Boolean(adsConfig?.isAdsEnabled ?? true),
      },
      distributions: {
        streams: streamAgg.map((s: any) => ({
          name:
            s._id === 'natural'
              ? 'Natural Science'
              : s._id === 'social'
                ? 'Social Science'
                : 'Unassigned',
          value: s.count,
        })),
        grades: [9, 10, 11, 12].map((g) => {
          const found = gradeAgg.find((x: any) => x._id === g);
          return { name: `Grade ${g}`, value: found ? found.count : 0 };
        }),
        subjects: assessBySubjectAgg
          .filter((s: any) => s._id)
          .map((s: any) => ({
            subjectCode: String(s._id),
            attempts: s.attempts,
            passRate:
              s.attempts > 0 ? Math.round((s.passed / s.attempts) * 1000) / 10 : 0,
            avgScore: Math.round((s.avgScore || 0) * 10) / 10,
          })),
      },
      series,
      apps: appsSummary,
      recentAuditLogs: recentAudit.map((l: any) => ({
        id: l._id.toString(),
        action: l.action,
        resource: l.resource,
        actor: l.userEmail || 'System',
        timestamp: (l.createdAt || new Date()).toISOString(),
      })),
    };
  }
}
