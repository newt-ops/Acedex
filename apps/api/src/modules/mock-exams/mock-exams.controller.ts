import { Request, Response, NextFunction } from 'express';
import { MockExamSubmissionSchema } from '@acedex/contracts';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { UnauthorizedError } from '../../common/errors/app-error';
import { MockExamsService } from './mock-exams.service';

export class MockExamsController {
  public static async list(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const authReq = req as AuthenticatedRequest;
      if (!authReq.user) throw new UnauthorizedError('Authentication required');
      const stream =
        typeof req.query.stream === 'string' ? req.query.stream : undefined;
      const subjects = await MockExamsService.listForStudent(
        authReq.user.id,
        stream
      );
      res.status(200).json({ success: true, data: { subjects } });
    } catch (err) {
      next(err);
    }
  }

  public static async unlock(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const authReq = req as AuthenticatedRequest;
      if (!authReq.user) throw new UnauthorizedError('Authentication required');
      const result = await MockExamsService.unlockExam(
        authReq.user.id,
        String(req.params.examCode)
      );
      res.status(200).json({ success: true, data: result });
    } catch (err) {
      next(err);
    }
  }

  public static async getPaper(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const authReq = req as AuthenticatedRequest;
      if (!authReq.user) throw new UnauthorizedError('Authentication required');
      const paper = await MockExamsService.getPaper(
        authReq.user.id,
        String(req.params.examCode)
      );
      res.status(200).json({ success: true, data: { paper } });
    } catch (err) {
      next(err);
    }
  }

  public static async submit(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const authReq = req as AuthenticatedRequest;
      if (!authReq.user) throw new UnauthorizedError('Authentication required');
      const parsed = MockExamSubmissionSchema.parse(req.body);
      const result = await MockExamsService.submitAttempt(
        authReq.user.id,
        String(req.params.examCode),
        parsed
      );
      res.status(200).json({ success: true, data: { result } });
    } catch (err) {
      next(err);
    }
  }

  public static async attempts(req: Request, res: Response, next: NextFunction): Promise<void> {
    try {
      const authReq = req as AuthenticatedRequest;
      if (!authReq.user) throw new UnauthorizedError('Authentication required');
      const attempts = await MockExamsService.listAttempts(
        authReq.user.id,
        String(req.params.examCode)
      );
      res.status(200).json({ success: true, data: { attempts } });
    } catch (err) {
      next(err);
    }
  }
}
