import { Router } from 'express';
import { requireAuth } from '../../middleware/auth.middleware';
import { asyncHandler } from '../../common/utils/async-handler';
import { MediaController } from './media.controller';

const router = Router();

router.use(requireAuth);

router.post('/upload', asyncHandler(MediaController.upload));
router.delete('/', asyncHandler(MediaController.remove));

export const mediaRoutes = router;
