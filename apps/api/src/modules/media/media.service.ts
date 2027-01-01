import crypto from 'crypto';
import { BadRequestError } from '../../common/errors/app-error';
import { R2StorageService } from '../store/services/r2-storage.service';

export type MediaScope =
  | 'avatar'
  | 'note_image'
  | 'question_image'
  | 'credential'
  | 'store_icon'
  | 'store_banner'
  | 'store_screenshot'
  | 'credit_avatar'
  | 'profile_preset'
  | 'general';

export interface UploadMediaInput {
  userId: string;
  dataUrl: string;
  scope?: MediaScope;
  contextRef?: string;
}

export interface UploadMediaResult {
  url: string;
  publicId: string;
  folder: string;
  width?: number;
  height?: number;
  format?: string;
  bytes?: number;
}

const MIME_TO_EXT: Record<string, { mime: string; ext: string }> = {
  'image/jpeg': { mime: 'image/jpeg', ext: 'jpg' },
  'image/jpg': { mime: 'image/jpeg', ext: 'jpg' },
  'image/png': { mime: 'image/png', ext: 'png' },
  'image/webp': { mime: 'image/webp', ext: 'webp' },
};

export class MediaService {
  /**
   * Builds hierarchical Cloudflare R2 asset paths cleanly by domain:
   * - avatar           -> `<root>/users/<userId>/avatar/profile.<ext>`
   * - credential       -> `<root>/users/<userId>/credentials/<ts>-<rand>.<ext>`
   * - note_image       -> `<root>/curriculum/notes/<contextRef|shared>/<ts>-<rand>.<ext>`
   * - question_image   -> `<root>/curriculum/assessments/<contextRef|shared>/<ts>-<rand>.<ext>`
   * - store_icon       -> `<root>/store/<slug>/icon/icon.<ext>`
   * - store_banner     -> `<root>/store/<slug>/banner/banner.<ext>`
   * - store_screenshot -> `<root>/store/<slug>/screenshots/<ts>-<rand>.<ext>`
   * - general          -> `<root>/general/<userId>/<ts>-<rand>.<ext>`
   */
  public static resolveHierarchy(
    scope: MediaScope,
    userId: string,
    contextRef?: string
  ): { folder: string; fileStem?: string; overwrite: boolean } {
    const root = R2StorageService.getRootPrefix();
    const cleanUser = userId.replace(/[^a-zA-Z0-9_-]/g, '') || 'anonymous';
    const cleanRef = (contextRef || 'shared')
      .toLowerCase()
      .replace(/[^a-z0-9/_-]/g, '')
      .replace(/^\/+|\/+$/g, '');

    switch (scope) {
      case 'avatar':
        return {
          folder: `${root}/users/${cleanUser}/avatar`,
          fileStem: 'profile',
          overwrite: true,
        };
      case 'credential':
        return {
          folder: `${root}/users/${cleanUser}/credentials`,
          overwrite: false,
        };
      case 'note_image':
        return {
          folder: `${root}/curriculum/notes/${cleanRef || 'shared'}`,
          overwrite: false,
        };
      case 'question_image':
        return {
          folder: `${root}/curriculum/assessments/${cleanRef || 'shared'}`,
          overwrite: false,
        };
      case 'store_icon':
        return {
          folder: `${root}/store/${cleanRef || 'shared'}/icon`,
          fileStem: 'icon',
          overwrite: true,
        };
      case 'store_banner':
        return {
          folder: `${root}/store/${cleanRef || 'shared'}/banner`,
          fileStem: 'banner',
          overwrite: true,
        };
      case 'store_screenshot':
        return {
          folder: `${root}/store/${cleanRef || 'shared'}/screenshots`,
          overwrite: false,
        };
      case 'credit_avatar':
        return {
          folder: `${root}/credits/${cleanRef || 'member'}`,
          fileStem: 'avatar',
          overwrite: true,
        };
      case 'profile_preset':
        return {
          folder: `${root}/presets/avatars/${cleanRef === 'female' ? 'female' : 'male'}`,
          overwrite: false,
        };
      case 'general':
      default:
        return {
          folder: `${root}/general/${cleanUser}`,
          overwrite: false,
        };
    }
  }

  public static async uploadImage(input: UploadMediaInput): Promise<UploadMediaResult> {
    const scope: MediaScope = input.scope || 'general';
    const rawData = (input.dataUrl || '').trim();
    if (!rawData) {
      throw new BadRequestError('Image payload is required.');
    }

    const dataUri = rawData.startsWith('data:')
      ? rawData
      : `data:image/jpeg;base64,${rawData}`;

    const mimeMatch = /^data:(image\/(?:jpeg|jpg|png|webp));base64,([A-Za-z0-9+/=\s]+)$/i.exec(
      dataUri
    );
    if (!mimeMatch) {
      throw new BadRequestError('Unsupported image format. Use JPEG, PNG, or WebP.');
    }

    const formatInfo = MIME_TO_EXT[mimeMatch[1].toLowerCase()];
    const buffer = Buffer.from(mimeMatch[2].replace(/\s+/g, ''), 'base64');

    if (buffer.length > 5 * 1024 * 1024) {
      throw new BadRequestError('Image exceeds 5 MB upload limit.');
    }

    const { folder, fileStem, overwrite } = this.resolveHierarchy(
      scope,
      input.userId,
      input.contextRef
    );

    const name = fileStem
      ? `${fileStem}.${formatInfo.ext}`
      : `${Date.now()}-${crypto.randomBytes(4).toString('hex')}.${formatInfo.ext}`;
    const objectKey = `${folder}/${name}`;

    const uploaded = await R2StorageService.putObject({
      objectKey,
      body: buffer,
      contentType: formatInfo.mime,
      cacheControl: overwrite
        ? 'public, max-age=3600'
        : 'public, max-age=31536000, immutable',
    });

    const publicUrl = overwrite ? `${uploaded.url}?v=${Date.now()}` : uploaded.url;

    return {
      url: publicUrl,
      publicId: uploaded.objectKey,
      folder,
      format: formatInfo.ext,
      bytes: buffer.length,
    };
  }

  public static async deleteByPublicId(publicId: string): Promise<boolean> {
    const cleanId = publicId.trim();
    if (!cleanId) {
      throw new BadRequestError('publicId is required.');
    }
    return R2StorageService.deleteObject(cleanId);
  }
}
