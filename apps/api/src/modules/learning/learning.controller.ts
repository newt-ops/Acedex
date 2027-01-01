import { Response } from 'express';
import { AdaptiveDrillRequestSchema } from '@acedex/contracts';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { LearningService } from './learning.service';
import { sendSuccess } from '../../common/utils/response';

export class LearningController {
  public static async getNextActions(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const rawLimit = Number(req.query.limit);
    const limit = Number.isFinite(rawLimit) ? Math.min(6, Math.max(1, Math.round(rawLimit))) : 3;
    const data = await LearningService.getRecommendations(req.user!.id, limit);
    return sendSuccess(res, data, 200);
  }

  public static async getReviews(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const data = await LearningService.getDueReviews(req.user!.id);
    return sendSuccess(res, data, 200);
  }

  public static async buildAdaptiveDrill(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const input = AdaptiveDrillRequestSchema.parse(req.body);
    const data = await LearningService.buildAdaptiveDrill(
      req.user!.id,
      input.unitCode,
      input.count
    );
    return sendSuccess(res, data, 200);
  }
}
