import { Router } from 'express';
import { CreateStoreReviewSchema } from '@acedex/contracts';
import { asyncHandler } from '../../common/utils/async-handler';
import { optionalAuth, requireAuth } from '../../middleware/auth.middleware';
import { validate } from '../../middleware/validate';
import { StoreController } from './store.controller';

const router = Router();

router.get('/apps', asyncHandler(StoreController.listApps));
router.get('/apps/:slug', asyncHandler(StoreController.getApp));
router.get('/apps/:slug/latest', asyncHandler(StoreController.checkUpdate));
router.get(
  '/apps/:slug/releases/:releaseId/download',
  optionalAuth,
  asyncHandler(StoreController.downloadRelease)
);
router.get('/apps/:slug/reviews', asyncHandler(StoreController.listReviews));
router.post(
  '/apps/:slug/reviews',
  requireAuth,
  validate({ body: CreateStoreReviewSchema }),
  asyncHandler(StoreController.submitReview)
);

export const storeRoutes = router;
