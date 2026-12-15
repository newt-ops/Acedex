import { Request, Response } from 'express';
import { asyncHandler } from '../../common/utils/async-handler';
import { sendSuccess } from '../../common/utils/response';
import { VerifyService } from './verify.service';

export class VerifyController {
  /**
   * GET /api/v1/verify/:acedexId
   * Public endpoint for QR candidate credential verification.
   */
  public static verifyCandidate = asyncHandler(
    async (req: Request, res: Response): Promise<Response> => {
      const param = req.params.acedexId;
      const rawId = Array.isArray(param) ? (param[0] ?? '') : (param ?? '');
      const result = await VerifyService.verifyByAcedexId(rawId);
      return sendSuccess(res, result, 200);
    }
  );
}
