import { Router } from 'express';
import { asyncHandler } from '../../common/utils/async-handler';
import { AvatarPresetsController } from './avatar-presets.controller';

const router = Router();

// Public gender-scoped Apple Memoji profile presets
router.get('/', asyncHandler(AvatarPresetsController.listPublic));

export const avatarPresetsRoutes = router;
