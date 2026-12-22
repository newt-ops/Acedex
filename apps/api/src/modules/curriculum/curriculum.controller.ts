import { Response } from 'express';
import { Types } from 'mongoose';
import { CurriculumService } from './curriculum.service';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { StudentProgressModel } from '../progress/models/student-progress.model';
import { UserModel } from '../users/user.model';
import { UnitModel } from './models/unit.model';
import { QuestionModel } from './models/question.model';
import { sendSuccess } from '../../common/utils/response';
import { BadRequestError } from '../../common/errors/app-error';
import { StudentStream, normalizeUserRoles } from '@acedex/contracts';

function isStaffUser(user?: AuthenticatedRequest['user']): boolean {
  if (!user) return false;
  const { roles } = normalizeUserRoles(user.roles, user.role);
  return roles.includes('admin') || roles.includes('super_admin');
}

export class CurriculumController {
  public static getGrades(_req: AuthenticatedRequest, res: Response): Response {
    const grades = CurriculumService.getGrades();
    return sendSuccess(res, grades, 200);
  }

  public static async getSubjects(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const gradeQuery = req.query.grade ? parseInt(req.query.grade as string, 10) : undefined;
    const grade = gradeQuery || req.user?.grade;

    // Stream can come from query param or authenticated user profile
    const streamQuery = req.query.stream as StudentStream | undefined;
    const stream = streamQuery || req.user?.stream || null;

    const subjects = await CurriculumService.getSubjects(grade, stream);
    return sendSuccess(res, subjects, 200);
  }

  public static async getOfflineBundle(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const streamQuery = req.query.stream as StudentStream | undefined;
    const stream = streamQuery || req.user?.stream || null;
    const bundle = await CurriculumService.getOfflineBundle(req.user!.id, stream);
    return sendSuccess(res, bundle, 200);
  }

  public static async getUnits(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const gradeStr = req.query.grade as string;
    const subjectCode = (req.query.subject || req.query.subjectCode) as string;

    if (!gradeStr || !subjectCode) {
      throw new BadRequestError('Query parameters "grade" and "subject" are required');
    }

    const grade = parseInt(gradeStr, 10);
    if (isNaN(grade) || grade < 9 || grade > 12) {
      throw new BadRequestError('Grade must be an integer between 9 and 12');
    }

    // Admins can see all units, students only published units
    const isStaff = isStaffUser(req.user);
    const units = await CurriculumService.getUnits(grade, subjectCode, !isStaff);

    // If authenticated as a student, decorate with study tracking and exam unlock status
    const studentId = req.user?.id;
    if (studentId && !isStaff) {
      const progress = await StudentProgressModel.findOne({ userId: new Types.ObjectId(studentId) });
      const studentUnitMap = new Map((progress?.units || []).map((u) => [u.unitCode, u]));
      const decorated = units.map((u: any) => {
        const record = studentUnitMap.get(u.code);
        const isCompleted = record ? record.isStudyCompleted === true : false;
        const studyStatus = record
          ? record.studyStatus || (isCompleted ? 'completed' : 'not_started')
          : 'not_started';
        return {
          ...u,
          studyStatus,
          isStudyCompleted: isCompleted,
          isExamUnlocked: isCompleted,
          bestScore: record ? record.bestScore : 0,
          bestPercentage: record ? record.bestPercentage : 0,
          passed: record ? record.passed : false,
        };
      });
      return sendSuccess(res, decorated, 200);
    }

    return sendSuccess(res, units, 200);
  }

  public static async getUnitById(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const unitId = req.params.unitId as string;
    const unit = await CurriculumService.getUnitById(unitId);
    return sendSuccess(res, unit, 200);
  }

  public static async getUnitNotes(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const unitId = req.params.unitId as string;
    const notes = await CurriculumService.getUnitNotes(unitId);
    return sendSuccess(res, notes, 200);
  }

  public static async getQuestionsForUnit(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const unitId = req.params.unitId as string;
    const isStaff = isStaffUser(req.user);
    const questions = await CurriculumService.getQuestionsForUnit(unitId, !isStaff);

    return sendSuccess(
      res,
      questions,
      200,
      { total: questions.length }
    );
  }

  public static async getUnitAssessment(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const unitId = req.params.unitId as string;
    const questions = await CurriculumService.getAssessmentQuestionsForUnit(unitId);
    return sendSuccess(
      res,
      questions,
      200,
      { total: questions.length }
    );
  }

  public static async getOfflinePack(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const userId = req.user!.id;
    const unitId = req.params.unitId as string;
    const pack = await CurriculumService.getOfflinePack(userId, unitId);
    return sendSuccess(res, pack, 200);
  }

  public static async bookmarkQuestion(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const userId = req.user!.id;
    const questionId = req.params.questionId as string;
    const notes = req.body?.notes as string | undefined;

    const result = await CurriculumService.bookmarkQuestion(userId, questionId, notes);
    return sendSuccess(res, result, 201);
  }

  public static async removeBookmark(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const userId = req.user!.id;
    const questionId = req.params.questionId as string;

    const removed = await CurriculumService.removeBookmark(userId, questionId);
    return sendSuccess(res, { removed }, 200);
  }

  public static async listBookmarks(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const userId = req.user!.id;
    const subjectCode = req.query.subject as string | undefined;
    const gradeStr = req.query.grade as string | undefined;
    const grade = gradeStr ? parseInt(gradeStr, 10) : undefined;

    const bookmarks = await CurriculumService.listBookmarks(userId, { subjectCode, grade });
    return sendSuccess(res, bookmarks, 200);
  }

  public static async getModelExam(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const subjectCode = req.params.subjectCode as string;
    const gradeStr = req.query.grade as string | undefined;
    const countStr = req.query.count as string | undefined;

    const grade = gradeStr ? parseInt(gradeStr, 10) : 12;
    const count = countStr ? parseInt(countStr, 10) : 50;

    const session = await CurriculumService.generateModelExam(subjectCode, grade, count);
    return sendSuccess(res, session, 200);
  }

  public static async getExamCountdown(
    _req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const now = new Date();
    // June 8 EUEE Examination: automatically targets upcoming June 8 session
    let examYear = now.getUTCFullYear();
    let targetDate = new Date(Date.UTC(examYear, 5, 8, 6, 0, 0)); // June 8 at 09:00 EAT (06:00 UTC)
    if (now.getTime() >= targetDate.getTime()) {
      examYear += 1;
      targetDate = new Date(Date.UTC(examYear, 5, 8, 6, 0, 0));
    }
    const remainingMs = Math.max(0, targetDate.getTime() - now.getTime());
    const totalMinutes = Math.floor(remainingMs / (1000 * 60));
    const days = Math.floor(totalMinutes / (24 * 60));
    const hours = Math.floor((totalMinutes % (24 * 60)) / 60);
    const minutes = totalMinutes % 60;

    return sendSuccess(
      res,
      {
        targetDate: targetDate.toISOString(),
        label: `EUEE ${examYear} Examination`,
        academicYear: examYear,
        serverTime: now.toISOString(),
        totalMinutes,
        days,
        hours,
        minutes,
      },
      200
    );
  }

  public static async getCurriculumPulse(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const studentId = req.user?.id;
    let stream: StudentStream | null = req.user?.stream || null;
    let progress = null;

    if (studentId) {
      const [userDoc, progressDoc] = await Promise.all([
        UserModel.findById(new Types.ObjectId(studentId)).select('stream').lean(),
        StudentProgressModel.findOne({ userId: new Types.ObjectId(studentId) }).lean(),
      ]);
      if (userDoc?.stream === 'natural' || userDoc?.stream === 'social') {
        stream = userDoc.stream;
      }
      progress = progressDoc;
    }

    const curriculumCodes =
      stream === 'social'
        ? ['MAT', 'ECO', 'GEO', 'HIS', 'ENG']
        : stream === 'natural'
          ? ['MAT', 'PHY', 'BIO', 'CHE', 'ENG']
          : null;

    let totalUnits = 0;
    let publishedUnits = 0;
    let totalQuestions = 0;

    if (curriculumCodes) {
      const streamUnits = await UnitModel.find({
        subjectCode: { $in: curriculumCodes },
      })
        .select('_id isPublished')
        .lean();
      totalUnits = streamUnits.length;
      publishedUnits = streamUnits.filter((u) => u.isPublished).length;
      totalQuestions =
        streamUnits.length > 0
          ? await QuestionModel.countDocuments({
              unitId: { $in: streamUnits.map((u) => u._id) },
            })
          : 0;
    } else {
      totalUnits = await UnitModel.countDocuments();
      publishedUnits = await UnitModel.countDocuments({ isPublished: true });
      totalQuestions = await QuestionModel.countDocuments();
    }

    let unitsMastered = 0;
    let accuracy = 0.0;
    let focusMinutes = 45;
    let standingPercentile = 5;
    let standingXp = 2480;

    if (progress) {
      unitsMastered = (progress.units || []).filter((u) => {
        const isDone = u.passed || u.isStudyCompleted;
        if (!isDone) return false;
        if (!curriculumCodes) return true;
        return curriculumCodes.includes((u.subjectCode || '').toUpperCase());
      }).length;
      accuracy = progress.overallStats.averageScore || 0;
      focusMinutes = Math.round(
        (progress.overallStats.totalTimeSpentSeconds || 0) / 60
      );
      standingXp = (progress as any).xp || 2480;
    }

    return sendSuccess(
      res,
      {
        totalUnits,
        publishedUnits,
        totalQuestions,
        unitsMastered,
        accuracy,
        focusMinutes,
        standingPercentile,
        standingXp,
      },
      200
    );
  }
}
