import { Router } from 'express';
import { VerifyController } from './verify.controller';

const router = Router();

router.get('/:acedexId', VerifyController.verifyCandidate);

export const verifyRoutes = router;
