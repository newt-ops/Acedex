import { Router } from 'express';
import { requireAuth } from '../../middleware/auth.middleware';
import { ChallengeController } from './challenge.controller';

const router = Router();

router.use(requireAuth);

router.get('/', ChallengeController.list);
router.post('/', ChallengeController.create);
router.patch('/:id', ChallengeController.update);
router.put('/:id/days/:dayNumber', ChallengeController.upsertDay);
router.delete('/:id', ChallengeController.remove);

export default router;
