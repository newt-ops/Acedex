import { BadRequestError, NotFoundError } from '../../common/errors/app-error';
import { R2StorageService } from '../store/services/r2-storage.service';
import {
  AvatarPresetGender,
  AvatarPresetModel,
  IAvatarPreset,
} from './avatar-preset.model';

export interface AvatarPresetInput {
  label: string;
  gender: AvatarPresetGender;
  imageUrl: string;
  imagePublicId?: string | null;
  sortOrder?: number;
  isActive?: boolean;
}

function normalizeGender(raw: unknown): AvatarPresetGender {
  return String(raw || '').trim().toLowerCase() === 'female' ? 'female' : 'male';
}

function serialize(doc: IAvatarPreset | any) {
  return {
    id: String(doc._id),
    label: doc.label,
    gender: (doc.gender === 'female' ? 'female' : 'male') as AvatarPresetGender,
    imageUrl: doc.imageUrl,
    imagePublicId: doc.imagePublicId || null,
    sortOrder: Number(doc.sortOrder || 0),
    isActive: doc.isActive !== false,
    updatedAt: doc.updatedAt ? new Date(doc.updatedAt).toISOString() : null,
  };
}

export class AvatarPresetsService {
  public static async listPublic(gender?: string) {
    const query: Record<string, unknown> = { isActive: true };
    if (gender === 'male' || gender === 'female') {
      query.gender = gender;
    }
    const docs = await AvatarPresetModel.find(query)
      .sort({ sortOrder: 1, createdAt: 1 })
      .lean();
    return docs.map(serialize);
  }

  public static async listAllAdmin(gender?: string) {
    const query: Record<string, unknown> = {};
    if (gender === 'male' || gender === 'female') {
      query.gender = gender;
    }
    const docs = await AvatarPresetModel.find(query)
      .sort({ gender: 1, sortOrder: 1, createdAt: 1 })
      .lean();
    return docs.map(serialize);
  }

  public static async create(input: AvatarPresetInput) {
    const label = (input.label || '').trim();
    const imageUrl = (input.imageUrl || '').trim();
    if (!label) throw new BadRequestError('Label is required.');
    if (!imageUrl) throw new BadRequestError('Preset image is required.');

    const gender = normalizeGender(input.gender);
    const maxDoc = await AvatarPresetModel.findOne({ gender })
      .sort({ sortOrder: -1 })
      .select('sortOrder')
      .lean<{ sortOrder?: number }>();
    const nextOrder =
      typeof input.sortOrder === 'number'
        ? input.sortOrder
        : (maxDoc?.sortOrder ?? -1) + 1;

    const doc = await AvatarPresetModel.create({
      label,
      gender,
      imageUrl,
      imagePublicId: input.imagePublicId || null,
      sortOrder: nextOrder,
      isActive: input.isActive !== false,
    });
    return serialize(doc);
  }

  public static async update(id: string, input: Partial<AvatarPresetInput>) {
    const doc = await AvatarPresetModel.findById(id);
    if (!doc) throw new NotFoundError('Avatar preset not found.');

    if (input.label !== undefined) {
      const label = String(input.label).trim();
      if (!label) throw new BadRequestError('Label cannot be empty.');
      doc.label = label;
    }
    if (input.gender !== undefined) {
      doc.gender = normalizeGender(input.gender);
    }
    if (input.sortOrder !== undefined && Number.isFinite(input.sortOrder)) {
      doc.sortOrder = Number(input.sortOrder);
    }
    if (input.isActive !== undefined) {
      doc.isActive = Boolean(input.isActive);
    }
    if (input.imageUrl !== undefined) {
      const nextUrl = String(input.imageUrl).trim();
      if (!nextUrl) throw new BadRequestError('Preset image cannot be empty.');
      const prevPublicId = doc.imagePublicId;
      doc.imageUrl = nextUrl;
      doc.imagePublicId = input.imagePublicId ?? null;
      if (prevPublicId && prevPublicId !== doc.imagePublicId) {
        await R2StorageService.deleteObject(prevPublicId).catch(() => {});
      }
    }

    await doc.save();
    return serialize(doc);
  }

  public static async remove(id: string) {
    const doc = await AvatarPresetModel.findByIdAndDelete(id);
    if (!doc) throw new NotFoundError('Avatar preset not found.');
    if (doc.imagePublicId) {
      await R2StorageService.deleteObject(doc.imagePublicId).catch(() => {});
    }
    return { deleted: true, id };
  }

  public static async reorder(ids: string[]) {
    if (!Array.isArray(ids) || ids.length === 0) {
      throw new BadRequestError('Provide an ordered ids array.');
    }
    await Promise.all(
      ids.map((id, idx) =>
        AvatarPresetModel.updateOne({ _id: id }, { $set: { sortOrder: idx } })
      )
    );
    return this.listAllAdmin();
  }
}
