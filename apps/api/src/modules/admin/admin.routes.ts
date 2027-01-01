import { Router } from 'express';
import { z } from 'zod';
import { AdminController } from './admin.controller';
import { AdminAdsController } from '../ads/admin-ads.controller';
import { CreditsController } from '../credits/credits.controller';
import { AvatarPresetsController } from '../avatar-presets/avatar-presets.controller';
import { adminStoreRoutes } from '../store/admin-store.routes';
import { requireAuth, requireRole } from '../../middleware/auth.middleware';
import { validate } from '../../middleware/validate';
import { asyncHandler } from '../../common/utils/async-handler';
import { PublicationStatusSchema } from '@acedex/contracts';

const router = Router();

// Guard all admin routes with authentication and role check
router.use(requireAuth);
router.use(requireRole('admin', 'super_admin'));

// GET /api/v1/admin/dashboard - High-level metrics
router.get('/dashboard', AdminController.getDashboard);

// GET /api/v1/admin/overview?days=7|30|90 - Full ERP overview analytics
router.get('/overview', AdminController.getOverview);

// Question Bank Ingestion & Review
router.post('/question-bank/preview', AdminController.previewQuestionBank);
router.post('/question-bank/import', AdminController.importQuestionBank);

// Unit Publication Status Management
router.patch(
  '/units/:unitId/status',
  validate({
    body: z.object({
      status: PublicationStatusSchema,
    }),
  }),
  AdminController.updateUnitStatus
);

// Student Account Management
router.get('/students', AdminController.listStudents);
router.patch(
  '/students/:studentId/status',
  validate({
    body: z.object({
      status: z.enum(['active', 'suspended']),
    }),
  }),
  AdminController.updateStudentStatus
);

router.patch(
  '/students/:studentId/role',
  requireRole('super_admin'),
  validate({
    body: z
      .object({
        role: z
          .enum(['student', 'beta_tester', 'content_manager', 'admin', 'super_admin'])
          .optional(),
        roles: z
          .array(z.enum(['student', 'beta_tester', 'content_manager', 'admin', 'super_admin']))
          .min(1)
          .optional(),
      })
      .refine((data) => Boolean(data.role || (data.roles && data.roles.length > 0)), {
        message: 'Provide either role or non-empty roles array',
      }),
  }),
  AdminController.updateStudentRole
);

// Rewarded Ads Analytics & Remote Configuration
router.get('/ads/analytics', asyncHandler(AdminAdsController.getAnalytics));
router.get('/ads/sessions', asyncHandler(AdminAdsController.getSessions));
router.get('/ads/config', asyncHandler(AdminAdsController.getConfig));
router.put('/ads/config', asyncHandler(AdminAdsController.updateConfig));

// System Audit Logs
router.get('/audit-logs', AdminController.listAuditLogs);

// Team & Beta Tester Credits Management
router.get('/credits', asyncHandler(CreditsController.listAdmin));
router.post('/credits', asyncHandler(CreditsController.create));
router.post('/credits/reorder', asyncHandler(CreditsController.reorder));
router.patch('/credits/:id', asyncHandler(CreditsController.update));
router.delete('/credits/:id', asyncHandler(CreditsController.remove));

// Gender-Scoped Profile Avatar Presets (Apple Memojis)
router.get('/avatar-presets', asyncHandler(AvatarPresetsController.listAdmin));
router.post('/avatar-presets', asyncHandler(AvatarPresetsController.create));
router.post('/avatar-presets/reorder', asyncHandler(AvatarPresetsController.reorder));
router.patch('/avatar-presets/:id', asyncHandler(AvatarPresetsController.update));
router.delete('/avatar-presets/:id', asyncHandler(AvatarPresetsController.remove));

// Acedex App Store Management (Play Console)
router.use('/store', adminStoreRoutes);

export default router;
