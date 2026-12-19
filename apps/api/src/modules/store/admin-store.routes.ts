import { Router } from 'express';
import {
  CreateStoreAppSchema,
  CreateStoreReleaseSchema,
  ModerateStoreReviewSchema,
  PresignApkUploadSchema,
  UpdateStoreAppSchema,
  UpdateStoreReleaseSchema,
} from '@acedex/contracts';
import { asyncHandler } from '../../common/utils/async-handler';
import { validate } from '../../middleware/validate';
import { AdminStoreController } from './admin-store.controller';

const router = Router();

router.get('/storage-status', asyncHandler(AdminStoreController.getStorageStatus));
router.post(
  '/uploads/presign-apk',
  validate({ body: PresignApkUploadSchema }),
  asyncHandler(AdminStoreController.presignApkUpload)
);

router.get('/apps', asyncHandler(AdminStoreController.listApps));
router.post(
  '/apps',
  validate({ body: CreateStoreAppSchema }),
  asyncHandler(AdminStoreController.createApp)
);
router.get('/apps/:id', asyncHandler(AdminStoreController.getAppDetail));
router.patch(
  '/apps/:id',
  validate({ body: UpdateStoreAppSchema }),
  asyncHandler(AdminStoreController.updateApp)
);
router.delete('/apps/:id', asyncHandler(AdminStoreController.deleteApp));

router.post(
  '/apps/:id/releases',
  validate({ body: CreateStoreReleaseSchema }),
  asyncHandler(AdminStoreController.createRelease)
);
router.patch(
  '/apps/:id/releases/:releaseId',
  validate({ body: UpdateStoreReleaseSchema }),
  asyncHandler(AdminStoreController.updateRelease)
);
router.post(
  '/apps/:id/releases/:releaseId/publish',
  asyncHandler(AdminStoreController.publishRelease)
);
router.post(
  '/apps/:id/releases/:releaseId/halt',
  asyncHandler(AdminStoreController.haltRelease)
);
router.delete(
  '/apps/:id/releases/:releaseId',
  asyncHandler(AdminStoreController.deleteRelease)
);

router.get('/apps/:id/reviews', asyncHandler(AdminStoreController.listReviews));
router.patch(
  '/reviews/:reviewId',
  validate({ body: ModerateStoreReviewSchema }),
  asyncHandler(AdminStoreController.moderateReview)
);
router.delete('/reviews/:reviewId', asyncHandler(AdminStoreController.deleteReview));

router.get('/apps/:id/analytics', asyncHandler(AdminStoreController.getAnalytics));

export const adminStoreRoutes = router;
