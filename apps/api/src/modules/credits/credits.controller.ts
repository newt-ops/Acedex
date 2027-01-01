import { Request, Response } from 'express';
import { sendSuccess } from '../../common/utils/response';
import { CreditsService } from './credits.service';

export class CreditsController {
  public static async listPublic(_req: Request, res: Response): Promise<Response> {
    const items = await CreditsService.listPublic();
    return sendSuccess(res, { items }, 200);
  }

  public static async listAdmin(_req: Request, res: Response): Promise<Response> {
    const items = await CreditsService.listAllAdmin();
    return sendSuccess(res, { items }, 200);
  }

  public static async create(req: Request, res: Response): Promise<Response> {
    const item = await CreditsService.create(req.body || {});
    return sendSuccess(res, { item }, 201);
  }

  public static async update(req: Request, res: Response): Promise<Response> {
    const item = await CreditsService.update(String(req.params.id), req.body || {});
    return sendSuccess(res, { item }, 200);
  }

  public static async remove(req: Request, res: Response): Promise<Response> {
    const result = await CreditsService.remove(String(req.params.id));
    return sendSuccess(res, result, 200);
  }

  public static async reorder(req: Request, res: Response): Promise<Response> {
    const items = await CreditsService.reorder((req.body?.ids as string[]) || []);
    return sendSuccess(res, { items }, 200);
  }
}
