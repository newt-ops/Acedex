import { Response } from 'express';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { sendSuccess } from '../../common/utils/response';
import { MediaService, MediaScope } from './media.service';

export class MediaController {
  public static async upload(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const body = (req.body || {}) as {
      dataUrl?: string;
      scope?: MediaScope;
      contextRef?: string;
    };

    const result = await MediaService.uploadImage({
      userId: req.user!.id,
      dataUrl: body.dataUrl || '',
      scope: body.scope || 'general',
      contextRef: body.contextRef,
    });

    return sendSuccess(res, result, 201);
  }

  public static async remove(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const body = (req.body || {}) as { publicId?: string };
    const removed = await MediaService.deleteByPublicId(body.publicId || '');
    return sendSuccess(res, { removed }, 200);
  }
}
