import { Router } from 'express';
import { asyncHandler } from '../../common/utils/async-handler';
import { CreditsController } from './credits.controller';

const router = Router();

// Public list of active team & beta tester credits
router.get('/', asyncHandler(CreditsController.listPublic));

export const creditsRoutes = router;
