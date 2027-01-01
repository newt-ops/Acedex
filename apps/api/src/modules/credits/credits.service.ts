import { BadRequestError, NotFoundError } from '../../common/errors/app-error';
import { R2StorageService } from '../store/services/r2-storage.service';
import { CreditCategory, CreditEntryModel, ICreditEntry } from './credit.model';

export interface CreditEntryInput {
  name: string;
  initials?: string;
  role: string;
  scope?: string;
  tags?: string[];
  category?: CreditCategory;
  avatarUrl?: string | null;
  avatarPublicId?: string | null;
  isFounder?: boolean;
  isBetaTester?: boolean;
  sortOrder?: number;
  isActive?: boolean;
}

const DEFAULT_CREDITS: CreditEntryInput[] = [
  {
    name: 'Aymen M.',
    initials: 'AM',
    role: 'Founder, CEO & Lead Developer',
    scope:
      'Platform architecture across mobile, backend API, and web, alongside Economics, Biology, History, and Mathematics content.',
    tags: ['Mobile, API & Web', 'Economics', 'Biology & History', 'Mathematics'],
    category: 'team',
    avatarUrl: '/images/team/aymen.png',
    isFounder: true,
    isBetaTester: false,
    sortOrder: 0,
    isActive: true,
  },
  {
    name: 'Dagim S.',
    initials: 'DS',
    role: 'Curriculum Contributor & Beta Tester',
    scope:
      'Authored Physics and English quick notes, unit summaries, and EUEE practice question banks, and leads early beta testing.',
    tags: ['Physics', 'English', 'Quick Notes', 'Beta Tester'],
    category: 'team',
    avatarUrl: '/images/team/dagim.png',
    isFounder: false,
    isBetaTester: true,
    sortOrder: 1,
    isActive: true,
  },
  {
    name: 'Nebiyu E.',
    initials: 'NE',
    role: 'Curriculum Contributor',
    scope:
      'Authored Chemistry unit notes, core equations, and assessment question sets.',
    tags: ['Chemistry', 'Core Equations', 'Unit Notes', 'Assessments'],
    category: 'team',
    avatarUrl: '/images/team/nebiyu.png',
    isFounder: false,
    isBetaTester: false,
    sortOrder: 2,
    isActive: true,
  },
  {
    name: 'Abel A.',
    initials: 'AA',
    role: 'Curriculum Contributor',
    scope:
      'Authored Geography unit summaries, key concepts, and EUEE practice questions.',
    tags: ['Geography', 'Unit Summaries', 'Key Concepts', 'EUEE Practice'],
    category: 'team',
    avatarUrl: '/images/team/abel.png',
    isFounder: false,
    isBetaTester: false,
    sortOrder: 3,
    isActive: true,
  },
];

function deriveInitials(name: string, provided?: string): string {
  const clean = (provided || '').trim().toUpperCase();
  if (clean) return clean.slice(0, 3);
  const parts = name
    .trim()
    .split(/\s+/)
    .filter(Boolean);
  if (parts.length >= 2) {
    return `${parts[0][0]}${parts[1][0]}`.toUpperCase();
  }
  return (parts[0] || 'A').slice(0, 2).toUpperCase();
}

function serialize(doc: ICreditEntry | any) {
  return {
    id: String(doc._id),
    name: doc.name,
    initials: doc.initials,
    role: doc.role,
    scope: doc.scope || '',
    tags: Array.isArray(doc.tags) ? doc.tags : [],
    category: (doc.category === 'beta_tester' ? 'beta_tester' : 'team') as CreditCategory,
    avatarUrl: doc.avatarUrl || null,
    avatarPublicId: doc.avatarPublicId || null,
    isFounder: Boolean(doc.isFounder),
    isBetaTester: Boolean(doc.isBetaTester || doc.category === 'beta_tester'),
    sortOrder: Number(doc.sortOrder || 0),
    isActive: doc.isActive !== false,
    updatedAt: doc.updatedAt ? new Date(doc.updatedAt).toISOString() : null,
  };
}

export class CreditsService {
  private static async ensureSeeded(): Promise<void> {
    const count = await CreditEntryModel.countDocuments();
    if (count > 0) return;
    await CreditEntryModel.insertMany(DEFAULT_CREDITS);
  }

  public static async listPublic() {
    await this.ensureSeeded();
    const docs = await CreditEntryModel.find({ isActive: true })
      .sort({ sortOrder: 1, createdAt: 1 })
      .lean();
    return docs.map(serialize);
  }

  public static async listAllAdmin() {
    await this.ensureSeeded();
    const docs = await CreditEntryModel.find()
      .sort({ sortOrder: 1, createdAt: 1 })
      .lean();
    return docs.map(serialize);
  }

  public static async create(input: CreditEntryInput) {
    const name = (input.name || '').trim();
    const role = (input.role || '').trim();
    if (!name || !role) {
      throw new BadRequestError('Name and role are required.');
    }
    const maxDoc = await CreditEntryModel.findOne()
      .sort({ sortOrder: -1 })
      .select('sortOrder')
      .lean<{ sortOrder?: number }>();
    const nextOrder =
      typeof input.sortOrder === 'number'
        ? input.sortOrder
        : (maxDoc?.sortOrder ?? -1) + 1;

    const category: CreditCategory =
      input.category === 'beta_tester' ? 'beta_tester' : 'team';

    const doc = await CreditEntryModel.create({
      name,
      initials: deriveInitials(name, input.initials),
      role,
      scope: (input.scope || '').trim(),
      tags: Array.isArray(input.tags)
        ? input.tags.map((t) => String(t).trim()).filter(Boolean).slice(0, 8)
        : [],
      category,
      avatarUrl: input.avatarUrl || null,
      avatarPublicId: input.avatarPublicId || null,
      isFounder: Boolean(input.isFounder),
      isBetaTester: Boolean(input.isBetaTester || category === 'beta_tester'),
      sortOrder: nextOrder,
      isActive: input.isActive !== false,
    });
    return serialize(doc);
  }

  public static async update(id: string, input: Partial<CreditEntryInput>) {
    const doc = await CreditEntryModel.findById(id);
    if (!doc) {
      throw new NotFoundError('Credit entry not found.');
    }

    if (input.name !== undefined) {
      const name = String(input.name).trim();
      if (!name) throw new BadRequestError('Name cannot be empty.');
      doc.name = name;
      doc.initials = deriveInitials(name, input.initials ?? doc.initials);
    } else if (input.initials !== undefined) {
      doc.initials = deriveInitials(doc.name, input.initials);
    }

    if (input.role !== undefined) {
      const role = String(input.role).trim();
      if (!role) throw new BadRequestError('Role cannot be empty.');
      doc.role = role;
    }
    if (input.scope !== undefined) doc.scope = String(input.scope).trim();
    if (input.tags !== undefined) {
      doc.tags = Array.isArray(input.tags)
        ? input.tags.map((t) => String(t).trim()).filter(Boolean).slice(0, 8)
        : [];
    }
    if (input.category !== undefined) {
      doc.category = input.category === 'beta_tester' ? 'beta_tester' : 'team';
    }
    if (input.isFounder !== undefined) doc.isFounder = Boolean(input.isFounder);
    if (input.isBetaTester !== undefined) {
      doc.isBetaTester = Boolean(input.isBetaTester);
    }
    if (input.sortOrder !== undefined && Number.isFinite(input.sortOrder)) {
      doc.sortOrder = Number(input.sortOrder);
    }
    if (input.isActive !== undefined) doc.isActive = Boolean(input.isActive);

    // Replace avatar cleanly; remove previous R2 asset if superseded
    if (input.avatarUrl !== undefined) {
      const prevPublicId = doc.avatarPublicId;
      doc.avatarUrl = input.avatarUrl || null;
      doc.avatarPublicId = input.avatarPublicId ?? null;
      if (
        prevPublicId &&
        prevPublicId !== doc.avatarPublicId
      ) {
        await R2StorageService.deleteObject(prevPublicId).catch(() => {});
      }
    }

    await doc.save();
    return serialize(doc);
  }

  public static async remove(id: string) {
    const doc = await CreditEntryModel.findByIdAndDelete(id);
    if (!doc) {
      throw new NotFoundError('Credit entry not found.');
    }
    if (doc.avatarPublicId) {
      await R2StorageService.deleteObject(doc.avatarPublicId).catch(() => {});
    }
    return { deleted: true, id };
  }

  public static async reorder(ids: string[]) {
    if (!Array.isArray(ids) || ids.length === 0) {
      throw new BadRequestError('Provide an ordered ids array.');
    }
    await Promise.all(
      ids.map((id, idx) =>
        CreditEntryModel.updateOne({ _id: id }, { $set: { sortOrder: idx } })
      )
    );
    return this.listAllAdmin();
  }
}
