import { Request, Response, NextFunction } from 'express';
import {
  CreateChallengeRequestSchema,
  UpdateChallengeRequestSchema,
  UpsertChallengeDayRequestSchema,
} from '@acedex/contracts';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { UnauthorizedError } from '../../common/errors/app-error';
import { ChallengeService } from './challenge.service';

export class ChallengeController {
  public static async list(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const authReq = req as AuthenticatedRequest;
      if (!authReq.user) throw new UnauthorizedError('Authentication required');
      const items = await ChallengeService.listChallenges(authReq.user.id);
      res.status(200).json({ success: true, data: { challenges: items } });
    } catch (err) {
      next(err);
    }
  }

  public static async create(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const authReq = req as AuthenticatedRequest;
      if (!authReq.user) throw new UnauthorizedError('Authentication required');
      const parsed = CreateChallengeRequestSchema.parse(req.body);
      const challenge = await ChallengeService.createChallenge(authReq.user.id, parsed);
      res.status(201).json({ success: true, data: { challenge } });
    } catch (err) {
      next(err);
    }
  }

  public static async update(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const authReq = req as AuthenticatedRequest;
      if (!authReq.user) throw new UnauthorizedError('Authentication required');
      const parsed = UpdateChallengeRequestSchema.parse(req.body);
      const challenge = await ChallengeService.updateChallenge(
        authReq.user.id,
        String(req.params.id),
        parsed
      );
      res.status(200).json({ success: true, data: { challenge } });
    } catch (err) {
      next(err);
    }
  }

  public static async upsertDay(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const authReq = req as AuthenticatedRequest;
      if (!authReq.user) throw new UnauthorizedError('Authentication required');
      const dayNumber = parseInt(String(req.params.dayNumber), 10);
      const parsed = UpsertChallengeDayRequestSchema.parse(req.body);
      const challenge = await ChallengeService.upsertDayEntry(
        authReq.user.id,
        String(req.params.id),
        dayNumber,
        parsed
      );
      res.status(200).json({ success: true, data: { challenge } });
    } catch (err) {
      next(err);
    }
  }

  public static async remove(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const authReq = req as AuthenticatedRequest;
      if (!authReq.user) throw new UnauthorizedError('Authentication required');
      await ChallengeService.deleteChallenge(authReq.user.id, String(req.params.id));
      res.status(200).json({ success: true, data: { deleted: true } });
    } catch (err) {
      next(err);
    }
  }
}
