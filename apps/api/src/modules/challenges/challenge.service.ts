import { Types } from 'mongoose';
import {
  CreateChallengeRequest,
  StudyChallengeDTO,
  UpdateChallengeRequest,
  UpsertChallengeDayRequest,
} from '@acedex/contracts';
import {
  IStudyChallengeDocument,
  StudyChallengeModel,
} from './models/study-challenge.model';
import { BadRequestError, NotFoundError } from '../../common/errors/app-error';

function computeDateKey(startDateKey: string, dayNumber: number): string {
  const base = new Date(`${startDateKey}T00:00:00Z`);
  if (Number.isNaN(base.getTime())) return startDateKey;
  const dt = new Date(base.getTime() + (dayNumber - 1) * 86400000);
  return dt.toISOString().split('T')[0];
}

function toDTO(doc: IStudyChallengeDocument): StudyChallengeDTO {
  return {
    id: doc._id.toString(),
    clientId: doc.clientId,
    title: doc.title,
    totalDays: doc.totalDays,
    startDateKey: doc.startDateKey,
    reminderEnabled: doc.reminderEnabled,
    reminderHour: doc.reminderHour,
    reminderMinute: doc.reminderMinute,
    silentBypassEnabled: doc.silentBypassEnabled,
    dailyTasks: (doc.dailyTasks || []).map((t) => ({
      id: t.id,
      title: t.title,
      ...(t.subject ? { subject: t.subject } : {}),
    })),
    days: (doc.days || [])
      .map((d) => ({
        dayNumber: d.dayNumber,
        dateKey: d.dateKey,
        completed: Boolean(d.completed),
        completedTaskIds: Array.isArray(d.completedTaskIds) ? d.completedTaskIds : [],
        ...(d.note ? { note: d.note } : {}),
        ...(d.mood ? { mood: d.mood } : {}),
        ...(d.updatedAt ? { updatedAt: d.updatedAt } : {}),
      }))
      .sort((a, b) => a.dayNumber - b.dayNumber),
    status: doc.status,
    createdAt: doc.createdAt.toISOString(),
    updatedAt: doc.updatedAt.toISOString(),
  };
}

export class ChallengeService {
  private static async findOwnedChallenge(
    userId: string,
    idOrClientId: string
  ): Promise<IStudyChallengeDocument | null> {
    const userObjectId = new Types.ObjectId(userId);
    if (Types.ObjectId.isValid(idOrClientId)) {
      const byId = await StudyChallengeModel.findOne({
        _id: new Types.ObjectId(idOrClientId),
        userId: userObjectId,
      });
      if (byId) return byId;
    }
    return StudyChallengeModel.findOne({
      userId: userObjectId,
      clientId: idOrClientId,
    });
  }

  public static async listChallenges(userId: string): Promise<StudyChallengeDTO[]> {
    const userObjectId = new Types.ObjectId(userId);
    const docs = await StudyChallengeModel.find({ userId: userObjectId }).sort({
      status: 1,
      updatedAt: -1,
    });
    return docs.map(toDTO);
  }

  public static async createChallenge(
    userId: string,
    input: CreateChallengeRequest
  ): Promise<StudyChallengeDTO> {
    const userObjectId = new Types.ObjectId(userId);

    // Idempotent upsert if client re-sends offline-created challenge
    if (input.clientId) {
      const existing = await StudyChallengeModel.findOne({
        userId: userObjectId,
        clientId: input.clientId,
      });
      if (existing) {
        return toDTO(existing);
      }
    }

    // Keep single primary active challenge by archiving any prior active challenge
    await StudyChallengeModel.updateMany(
      { userId: userObjectId, status: 'active' },
      { $set: { status: 'archived' } }
    );

    const created = await StudyChallengeModel.create({
      userId: userObjectId,
      clientId: input.clientId,
      title: input.title.trim(),
      totalDays: input.totalDays,
      startDateKey: input.startDateKey,
      reminderEnabled: input.reminderEnabled,
      reminderHour: input.reminderHour,
      reminderMinute: input.reminderMinute,
      silentBypassEnabled: input.silentBypassEnabled,
      dailyTasks: input.dailyTasks.map((t) => ({
        id: t.id.trim(),
        title: t.title.trim(),
        ...(t.subject?.trim() ? { subject: t.subject.trim() } : {}),
      })),
      days: [],
      status: 'active',
    });

    return toDTO(created);
  }

  public static async updateChallenge(
    userId: string,
    challengeId: string,
    updates: UpdateChallengeRequest
  ): Promise<StudyChallengeDTO> {
    const doc = await this.findOwnedChallenge(userId, challengeId);
    if (!doc) {
      throw new NotFoundError('Challenge not found');
    }

    if (updates.title !== undefined) doc.title = updates.title.trim();
    if (updates.totalDays !== undefined) doc.totalDays = updates.totalDays;
    if (updates.reminderEnabled !== undefined) doc.reminderEnabled = updates.reminderEnabled;
    if (updates.reminderHour !== undefined) doc.reminderHour = updates.reminderHour;
    if (updates.reminderMinute !== undefined) doc.reminderMinute = updates.reminderMinute;
    if (updates.silentBypassEnabled !== undefined) {
      doc.silentBypassEnabled = updates.silentBypassEnabled;
    }
    if (updates.dailyTasks !== undefined) {
      doc.dailyTasks = updates.dailyTasks.map((t) => ({
        id: t.id.trim(),
        title: t.title.trim(),
        ...(t.subject?.trim() ? { subject: t.subject.trim() } : {}),
      }));
    }
    if (updates.status !== undefined) {
      if (updates.status === 'active') {
        await StudyChallengeModel.updateMany(
          { userId: doc.userId, status: 'active', _id: { $ne: doc._id } },
          { $set: { status: 'archived' } }
        );
      }
      doc.status = updates.status;
    }

    await doc.save();
    return toDTO(doc);
  }

  public static async upsertDayEntry(
    userId: string,
    challengeId: string,
    dayNumber: number,
    payload: UpsertChallengeDayRequest
  ): Promise<StudyChallengeDTO> {
    if (!Number.isInteger(dayNumber) || dayNumber < 1) {
      throw new BadRequestError('Invalid dayNumber');
    }
    const doc = await this.findOwnedChallenge(userId, challengeId);
    if (!doc) {
      throw new NotFoundError('Challenge not found');
    }
    if (dayNumber > doc.totalDays) {
      throw new BadRequestError(`Day ${dayNumber} exceeds challenge length (${doc.totalDays})`);
    }

    const nowIso = new Date().toISOString();
    const resolvedDateKey = payload.dateKey || computeDateKey(doc.startDateKey, dayNumber);
    const existingIdx = doc.days.findIndex((d) => d.dayNumber === dayNumber);

    if (existingIdx === -1) {
      doc.days.push({
        dayNumber,
        dateKey: resolvedDateKey,
        completed: Boolean(payload.completed),
        completedTaskIds: Array.isArray(payload.completedTaskIds)
          ? Array.from(new Set(payload.completedTaskIds))
          : [],
        ...(payload.note !== undefined && payload.note.trim() ? { note: payload.note.trim() } : {}),
        ...(payload.mood ? { mood: payload.mood } : {}),
        updatedAt: nowIso,
      });
    } else {
      const target = doc.days[existingIdx];
      target.dateKey = resolvedDateKey;
      if (payload.completed !== undefined) target.completed = payload.completed;
      if (payload.completedTaskIds !== undefined) {
        target.completedTaskIds = Array.from(new Set(payload.completedTaskIds));
      }
      if (payload.note !== undefined) {
        target.note = payload.note.trim() || undefined;
      }
      if (payload.mood !== undefined) {
        target.mood = payload.mood ?? undefined;
      }
      target.updatedAt = nowIso;
    }

    doc.markModified('days');

    // Auto-complete challenge when every day is checked off
    const completedCount = doc.days.filter((d) => d.completed).length;
    if (doc.status === 'active' && completedCount >= doc.totalDays) {
      doc.status = 'completed';
    } else if (doc.status === 'completed' && completedCount < doc.totalDays) {
      doc.status = 'active';
    }

    await doc.save();
    return toDTO(doc);
  }

  public static async deleteChallenge(userId: string, challengeId: string): Promise<void> {
    const doc = await this.findOwnedChallenge(userId, challengeId);
    if (!doc) {
      throw new NotFoundError('Challenge not found');
    }
    await StudyChallengeModel.deleteOne({ _id: doc._id });
  }
}
