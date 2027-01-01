import { Request, Response } from 'express';
import { sendSuccess } from '../../common/utils/response';
import { AvatarPresetsService } from './avatar-presets.service';

export class AvatarPresetsController {
  public static async listPublic(req: Request, res: Response): Promise<Response> {
    const gender =
      typeof req.query.gender === 'string'
        ? req.query.gender.trim().toLowerCase()
        : undefined;
    const items = await AvatarPresetsService.listPublic(gender);
    // Long browser/CDN cache header; app also caches bytes on disk
    res.setHeader('Cache-Control', 'public, max-age=300, stale-while-revalidate=86400');
    return sendSuccess(res, { items }, 200);
  }

  public static async listAdmin(req: Request, res: Response): Promise<Response> {
    const gender =
      typeof req.query.gender === 'string'
        ? req.query.gender.trim().toLowerCase()
        : undefined;
    const items = await AvatarPresetsService.listAllAdmin(gender);
    return sendSuccess(res, { items }, 200);
  }

  public static async create(req: Request, res: Response): Promise<Response> {
    const item = await AvatarPresetsService.create(req.body || {});
    return sendSuccess(res, { item }, 201);
  }

  public static async update(req: Request, res: Response): Promise<Response> {
    const item = await AvatarPresetsService.update(
      String(req.params.id),
      req.body || {}
    );
    return sendSuccess(res, { item }, 200);
  }

  public static async remove(req: Request, res: Response): Promise<Response> {
    const result = await AvatarPresetsService.remove(String(req.params.id));
    return sendSuccess(res, result, 200);
  }

  public static async reorder(req: Request, res: Response): Promise<Response> {
    const items = await AvatarPresetsService.reorder(
      (req.body?.ids as string[]) || []
    );
    return sendSuccess(res, { items }, 200);
  }
}
