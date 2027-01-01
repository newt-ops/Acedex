import { Router } from 'express';
import { requireAuth } from '../../middleware/auth.middleware';
import { asyncHandler } from '../../common/utils/async-handler';
import { LearningController } from './learning.controller';

const router = Router();
router.use(requireAuth);

router.get('/next-actions', asyncHandler(LearningController.getNextActions));
router.get('/reviews', asyncHandler(LearningController.getReviews));
router.post('/adaptive-drill', asyncHandler(LearningController.buildAdaptiveDrill));

export const learningRoutes = router;
export default router;
