import mongoose, { Schema, Document, Types } from 'mongoose';
import { StudyStatus, AiStudyProgram } from '@acedex/contracts';

export interface ITopicModuleProgressSubdoc {
  moduleId: string;
  subjectCode: string;
  moduleNumber: number;
  isCompleted: boolean;
  completedAt?: Date;
}

export interface IProgressUnitSubdoc {
  unitId: Types.ObjectId;
  unitCode: string;
  subjectCode: string;
  grade: number;
  studyStatus: StudyStatus;
  isStudyCompleted: boolean;
  studyCompletedAt?: Date;
  bestScore: number;
  bestPercentage: number;
  totalQuestions: number;
  passed: boolean;
  attemptsCount: number;
  lastAttemptAt: Date;
}

export interface ISubjectMasterySubdoc {
  subjectCode: string;
  unitsCompleted: number;
  totalUnits: number;
  masteryPercentage: number;
}

export interface IUnlockedUnitSubdoc {
  unitId: Types.ObjectId;
  unitCode: string;
  expiresAt: Date;
}

export interface IDailyActivitySubdoc {
  date: string; // YYYY-MM-DD (EAT)
  minutes: number;
  questionsAnswered: number;
  correctAnswers: number;
}

export interface IStudyTaskSubdoc {
  id: string;
  title: string;
  subject: string;
  duration: string;
  completed: boolean;
}

export interface IStudentWalletSubdoc {
  balance: number;
  lifetimeEarned: number;
  lifetimeSpent: number;
  rewardedMilestoneKeys: string[];
  dailyCoinAdsDate?: string;
  dailyCoinAdsCount: number;
  aiPlanPasses: number;
  assessmentPasses: number;
  unlockedAssessmentUnitCodes?: string[];
  unlockedMockExamCodes?: string[];
  unlockedBadges: string[];
}

export interface IStudentProgressDocument extends Document {
  userId: Types.ObjectId;
  overallStats: {
    totalAssessmentsTaken: number;
    totalAssessmentsPassed: number;
    averageScore: number;
    totalTimeSpentSeconds: number;
  };
  streak: {
    currentStreak: number;
    longestStreak: number;
    lastActivityDate?: string; // YYYY-MM-DD
    previousBrokenStreak: number;
    lastRepairedAt?: Date;
  };
  examAccess: {
    ticketsAvailable: number;
    totalAdsWatched: number;
    lastDailyTicketDate?: string; // YYYY-MM-DD
  };
  offlineAccess: {
    unlockedUnits: IUnlockedUnitSubdoc[];
  };
  units: IProgressUnitSubdoc[];
  subjectMastery: ISubjectMasterySubdoc[];
  aiStudyProgram?: AiStudyProgram;
  topicModules: ITopicModuleProgressSubdoc[];
  dailyActivity: IDailyActivitySubdoc[];
  studyTasks: IStudyTaskSubdoc[];
  wallet: IStudentWalletSubdoc;
  createdAt: Date;
  updatedAt: Date;
}

const ProgressUnitSchema = new Schema<IProgressUnitSubdoc>(
  {
    unitId: { type: Schema.Types.ObjectId, ref: 'Unit', required: true },
    unitCode: { type: String, required: true },
    subjectCode: { type: String, required: true },
    grade: { type: Number, required: true },
    studyStatus: {
      type: String,
      enum: ['not_started', 'in_progress', 'completed'],
      default: 'not_started',
    },
    isStudyCompleted: { type: Boolean, default: false },
    studyCompletedAt: { type: Date },
    bestScore: { type: Number, default: 0 },
    bestPercentage: { type: Number, default: 0 },
    totalQuestions: { type: Number, default: 15 },
    passed: { type: Boolean, default: false },
    attemptsCount: { type: Number, default: 0 },
    lastAttemptAt: { type: Date, default: Date.now },
  },
  { _id: false }
);

const SubjectMasterySchema = new Schema<ISubjectMasterySubdoc>(
  {
    subjectCode: { type: String, required: true },
    unitsCompleted: { type: Number, default: 0 },
    totalUnits: { type: Number, default: 0 },
    masteryPercentage: { type: Number, default: 0 },
  },
  { _id: false }
);

const UnlockedUnitSchema = new Schema<IUnlockedUnitSubdoc>(
  {
    unitId: { type: Schema.Types.ObjectId, ref: 'Unit', required: true },
    unitCode: { type: String, required: true },
    expiresAt: { type: Date, required: true },
  },
  { _id: false }
);

const TopicModuleProgressSchema = new Schema<ITopicModuleProgressSubdoc>(
  {
    moduleId: { type: String, required: true },
    subjectCode: { type: String, required: true },
    moduleNumber: { type: Number, required: true },
    isCompleted: { type: Boolean, default: false },
    completedAt: { type: Date },
  },
  { _id: false }
);

const DailyActivitySchema = new Schema<IDailyActivitySubdoc>(
  {
    date: { type: String, required: true },
    minutes: { type: Number, default: 0, min: 0 },
    questionsAnswered: { type: Number, default: 0, min: 0 },
    correctAnswers: { type: Number, default: 0, min: 0 },
  },
  { _id: false }
);

const StudyTaskSchema = new Schema<IStudyTaskSubdoc>(
  {
    id: { type: String, required: true, trim: true },
    title: { type: String, required: true, trim: true },
    subject: { type: String, required: true, trim: true },
    duration: { type: String, required: true, trim: true },
    completed: { type: Boolean, default: false },
  },
  { _id: false }
);

const StudentProgressSchema = new Schema<IStudentProgressDocument>(
  {
    userId: { type: Schema.Types.ObjectId, ref: 'User', required: true, unique: true, index: true },
    overallStats: {
      totalAssessmentsTaken: { type: Number, default: 0 },
      totalAssessmentsPassed: { type: Number, default: 0 },
      averageScore: { type: Number, default: 0 },
      totalTimeSpentSeconds: { type: Number, default: 0 },
    },
    streak: {
      currentStreak: { type: Number, default: 0 },
      longestStreak: { type: Number, default: 0 },
      lastActivityDate: { type: String, default: '' },
      previousBrokenStreak: { type: Number, default: 0 },
      lastRepairedAt: { type: Date },
    },
    examAccess: {
      ticketsAvailable: { type: Number, default: 2 },
      totalAdsWatched: { type: Number, default: 0 },
      lastDailyTicketDate: { type: String, default: '' },
    },
    offlineAccess: {
      unlockedUnits: { type: [UnlockedUnitSchema], default: [] },
    },
    units: { type: [ProgressUnitSchema], default: [] },
    subjectMastery: { type: [SubjectMasterySchema], default: [] },
    aiStudyProgram: { type: Schema.Types.Mixed, default: undefined },
    topicModules: { type: [TopicModuleProgressSchema], default: [] },
    dailyActivity: { type: [DailyActivitySchema], default: [] },
    studyTasks: { type: [StudyTaskSchema], default: [] },
    wallet: {
      balance: { type: Number, default: 25, min: 0 },
      lifetimeEarned: { type: Number, default: 25, min: 0 },
      lifetimeSpent: { type: Number, default: 0, min: 0 },
      rewardedMilestoneKeys: { type: [String], default: ['WELCOME_BONUS'] },
      dailyCoinAdsDate: { type: String, default: '' },
      dailyCoinAdsCount: { type: Number, default: 0 },
      aiPlanPasses: { type: Number, default: 0 },
      assessmentPasses: { type: Number, default: 0 },
      unlockedAssessmentUnitCodes: { type: [String], default: [] },
      unlockedMockExamCodes: { type: [String], default: [] },
      unlockedBadges: { type: [String], default: [] },
    },
  },
  {
    timestamps: true,
    collection: 'student_progress',
  }
);

export const StudentProgressModel = mongoose.model<IStudentProgressDocument>(
  'StudentProgress',
  StudentProgressSchema
);
