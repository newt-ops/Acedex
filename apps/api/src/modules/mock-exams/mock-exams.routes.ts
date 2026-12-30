import { Router } from 'express';
import { requireAuth } from '../../middleware/auth.middleware';
import { MockExamsController } from './mock-exams.controller';

const router = Router();

router.use(requireAuth);

router.get('/', MockExamsController.list);
router.post('/:examCode/unlock', MockExamsController.unlock);
router.get('/:examCode/paper', MockExamsController.getPaper);
router.post('/:examCode/submit', MockExamsController.submit);
router.get('/:examCode/attempts', MockExamsController.attempts);

export default router;
