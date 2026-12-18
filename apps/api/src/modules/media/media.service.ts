import { v2 as cloudinary, UploadApiOptions } from 'cloudinary';
import { env } from '../../config/env';
import { BadRequestError, AppError } from '../../common/errors/app-error';

export type MediaScope =
  | 'avatar'
  | 'note_image'
  | 'question_image'
  | 'credential'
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

export class MediaService {
  private static configured = false;

  private static ensureConfigured(): void {
    if (
      !env.CLOUDINARY_CLOUD_NAME ||
      !env.CLOUDINARY_API_KEY ||
      !env.CLOUDINARY_API_SECRET
    ) {
      throw new AppError(
        'Cloudinary storage is not configured on the server.',
        503,
        'MEDIA_STORAGE_UNAVAILABLE'
      );
    }

    if (!this.configured) {
      cloudinary.config({
        cloud_name: env.CLOUDINARY_CLOUD_NAME,
        api_key: env.CLOUDINARY_API_KEY,
        api_secret: env.CLOUDINARY_API_SECRET,
        secure: true,
      });
      this.configured = true;
    }
  }

  /**
   * Builds hierarchical Cloudinary asset folders cleanly by domain:
   * - avatar         -> `<root>/users/<userId>/avatar`
   * - credential     -> `<root>/users/<userId>/credentials`
   * - note_image     -> `<root>/curriculum/notes/<contextRef|shared>`
   * - question_image -> `<root>/curriculum/assessments/<contextRef|shared>`
   * - general        -> `<root>/general/<userId>`
   */
  public static resolveHierarchy(
    scope: MediaScope,
    userId: string,
    contextRef?: string
  ): { folder: string; publicId?: string; overwrite: boolean } {
    const root = (env.CLOUDINARY_FOLDER || 'acedex')
      .replace(/^\/+|\/+$/g, '')
      .trim() || 'acedex';
    const cleanUser = userId.replace(/[^a-zA-Z0-9_-]/g, '') || 'anonymous';
    const cleanRef = (contextRef || 'shared')
      .toLowerCase()
      .replace(/[^a-z0-9/_-]/g, '')
      .replace(/^\/+|\/+$/g, '');

    switch (scope) {
      case 'avatar':
        return {
          folder: `${root}/users/${cleanUser}/avatar`,
          publicId: 'profile',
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
      case 'general':
      default:
        return {
          folder: `${root}/general/${cleanUser}`,
          overwrite: false,
        };
    }
  }

  public static async uploadImage(input: UploadMediaInput): Promise<UploadMediaResult> {
    this.ensureConfigured();

    const scope: MediaScope = input.scope || 'general';
    const rawData = (input.dataUrl || '').trim();
    if (!rawData) {
      throw new BadRequestError('Image payload is required.');
    }

    // Normalize raw base64 into image data URI if caller sent base64 only
    const dataUri = rawData.startsWith('data:')
      ? rawData
      : `data:image/jpeg;base64,${rawData}`;

    const mimeMatch = /^data:(image\/(?:jpeg|jpg|png|webp));base64,([A-Za-z0-9+/=\s]+)$/i.exec(
      dataUri
    );
    if (!mimeMatch) {
      throw new BadRequestError('Unsupported image format. Use JPEG, PNG, or WebP.');
    }

    // Enforce max ~5 MB decoded size
    const base64Body = mimeMatch[2].replace(/\s+/g, '');
    const estimatedBytes = Math.floor((base64Body.length * 3) / 4);
    if (estimatedBytes > 5 * 1024 * 1024) {
      throw new BadRequestError('Image exceeds 5 MB upload limit.');
    }

    const { folder, publicId, overwrite } = this.resolveHierarchy(
      scope,
      input.userId,
      input.contextRef
    );

    const options: UploadApiOptions = {
      folder,
      resource_type: 'image',
      overwrite,
      invalidate: overwrite,
      ...(publicId ? { public_id: publicId } : {}),
      ...(scope === 'avatar'
        ? {
            transformation: [
              { width: 512, height: 512, crop: 'fill', gravity: 'face' },
              { quality: 'auto:good', fetch_format: 'auto' },
            ],
          }
        : {
            transformation: [{ quality: 'auto:good', fetch_format: 'auto' }],
          }),
    };

    const uploaded = await cloudinary.uploader.upload(dataUri, options);

    return {
      url: uploaded.secure_url,
      publicId: uploaded.public_id,
      folder,
      width: uploaded.width,
      height: uploaded.height,
      format: uploaded.format,
      bytes: uploaded.bytes,
    };
  }

  public static async deleteByPublicId(publicId: string): Promise<boolean> {
    this.ensureConfigured();
    const cleanId = publicId.trim();
    if (!cleanId) {
      throw new BadRequestError('publicId is required.');
    }
    const result = await cloudinary.uploader.destroy(cleanId, {
      invalidate: true,
      resource_type: 'image',
    });
    return result?.result === 'ok' || result?.result === 'not found';
  }
}
