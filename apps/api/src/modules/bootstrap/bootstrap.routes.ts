import { Router, Response } from 'express';
import { AuthenticatedRequest, requireAuth } from '../../middleware/auth.middleware';
import { asyncHandler } from '../../common/utils/async-handler';
import { sendSuccess } from '../../common/utils/response';
import { BootstrapService } from './bootstrap.service';

const router = Router();
router.use(requireAuth);

// GET /api/v1/bootstrap - Single round-trip startup payload for Home
router.get(
  '/',
  asyncHandler(async (req: AuthenticatedRequest, res: Response) => {
    const data = await BootstrapService.getBootstrap(req.user!.id);
    res.setHeader('X-Bootstrap-Ms', String(data.bootstrapMs));
    return sendSuccess(res, data, 200);
  })
);

export const bootstrapRoutes = router;
export default router;
