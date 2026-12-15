import { UserModel } from '../users/user.model';
import { StudentProgressModel } from '../progress/models/student-progress.model';
import { SubjectModel } from '../curriculum/models/subject.model';
import { UnitModel } from '../curriculum/models/unit.model';
import { BadRequestError, NotFoundError } from '../../common/errors/app-error';

export interface PublicCandidateVerification {
  acedexId: string;
  displayName: string;
  grade: number | null;
  stream: 'natural' | 'social' | null;
  gender: 'male' | 'female' | null;
  status: string;
  verified: boolean;
  memberSince: string;
  verifiedAt: string;
  progress: {
    completedUnits: number;
    totalUnits: number;
    totalStudyMinutes: number;
    assessmentsPassed: number;
    averageScore: number;
    currentStreak: number;
  };
}

export class VerifyService {
  /**
   * Resolves a public-safe verified student credential card by Acedex Candidate ID.
   * Strictly omits private fields (`phone`, `email`, `pinHash`, `_id`, wallet logs).
   */
  public static async verifyByAcedexId(
    rawId: string
  ): Promise<PublicCandidateVerification> {
    const normalizedId = rawId.trim().toUpperCase();
    if (!normalizedId || normalizedId.length < 4 || normalizedId.length > 40) {
      throw new BadRequestError('Invalid Acedex Candidate ID format');
    }

    const user = await UserModel.findOne({ acedexId: normalizedId })
      .select('acedexId displayName grade stream gender status createdAt')
      .lean();

    if (!user) {
      throw new NotFoundError(`No candidate found matching ID "${normalizedId}"`);
    }

    const progressDoc = await StudentProgressModel.findOne({ userId: user._id })
      .select('overallStats streak units')
      .lean();

    let totalUnits = 0;
    if (user.grade) {
      const subjectFilter: Record<string, unknown> = {
        isActive: true,
        grades: user.grade,
      };
      if (user.stream) {
        subjectFilter.streamCategory = { $in: [user.stream, 'common'] };
      }
      const subjects = await SubjectModel.find(subjectFilter).select('code').lean();
      const subjectCodes = subjects.map((s) => s.code);
      if (subjectCodes.length > 0) {
        totalUnits = await UnitModel.countDocuments({
          isPublished: true,
          grade: user.grade,
          subjectCode: { $in: subjectCodes },
        });
      }
    } else {
      totalUnits = await UnitModel.countDocuments({ isPublished: true });
    }

    const completedUnits = progressDoc
      ? progressDoc.units.filter((u) => u.isStudyCompleted).length
      : 0;

    const totalStudyMinutes = progressDoc?.overallStats?.totalTimeSpentSeconds
      ? Math.round(progressDoc.overallStats.totalTimeSpentSeconds / 60)
      : 0;

    return {
      acedexId: user.acedexId,
      displayName: user.displayName,
      grade: user.grade ?? null,
      stream: (user.stream as 'natural' | 'social' | undefined) ?? null,
      gender: (user.gender as 'male' | 'female' | undefined) ?? null,
      status: user.status,
      verified: user.status === 'active',
      memberSince: new Date(user.createdAt).toISOString(),
      verifiedAt: new Date().toISOString(),
      progress: {
        completedUnits,
        totalUnits,
        totalStudyMinutes,
        assessmentsPassed: progressDoc?.overallStats?.totalAssessmentsPassed ?? 0,
        averageScore: Math.round(progressDoc?.overallStats?.averageScore ?? 0),
        currentStreak: progressDoc?.streak?.currentStreak ?? 0,
      },
    };
  }
}
