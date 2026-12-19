import { Response } from 'express';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { UnauthorizedError } from '../../common/errors/app-error';
import { sendSuccess } from '../../common/utils/response';
import { StoreService } from './store.service';
import { R2StorageService } from './services/r2-storage.service';

export class AdminStoreController {
  public static async getStorageStatus(_req: AuthenticatedRequest, res: Response): Promise<Response> {
    return sendSuccess(res, {
      r2Configured: R2StorageService.isConfigured(),
    });
  }

  public static async presignApkUpload(req: AuthenticatedRequest, res: Response): Promise<Response> {
    const result = await R2StorageService.createPresignedApkUpload(req.body);
    return sendSuccess(res, result, 200);
  }

  public static async listApps(_req: AuthenticatedRequest, res: Response): Promise<Response> {
    const apps = await StoreService.listAdminApps();
    return sendSuccess(res, apps);
  }

  public static async getAppDetail(req: AuthenticatedRequest, res: Response): Promise<Response> {
    const result = await StoreService.getAdminAppDetail(req.params.id as string);
    return sendSuccess(res, result);
  }

  public static async createApp(req: AuthenticatedRequest, res: Response): Promise<Response> {
    if (!req.user) throw new UnauthorizedError('Authentication required');
    const app = await StoreService.createApp(req.body, req.user.id);
    return sendSuccess(res, app, 201);
  }

  public static async updateApp(req: AuthenticatedRequest, res: Response): Promise<Response> {
    if (!req.user) throw new UnauthorizedError('Authentication required');
    const app = await StoreService.updateApp(req.params.id as string, req.body, req.user.id);
    return sendSuccess(res, app);
  }

  public static async deleteApp(req: AuthenticatedRequest, res: Response): Promise<Response> {
    if (!req.user) throw new UnauthorizedError('Authentication required');
    await StoreService.deleteApp(req.params.id as string, req.user.id);
    return sendSuccess(res, { deleted: true });
  }

  public static async createRelease(req: AuthenticatedRequest, res: Response): Promise<Response> {
    if (!req.user) throw new UnauthorizedError('Authentication required');
    const release = await StoreService.createRelease(
      req.params.id as string,
      req.body,
      req.user.id
    );
    return sendSuccess(res, release, 201);
  }

  public static async updateRelease(req: AuthenticatedRequest, res: Response): Promise<Response> {
    if (!req.user) throw new UnauthorizedError('Authentication required');
    const release = await StoreService.updateRelease(
      req.params.id as string,
      req.params.releaseId as string,
      req.body,
      req.user.id
    );
    return sendSuccess(res, release);
  }

  public static async publishRelease(req: AuthenticatedRequest, res: Response): Promise<Response> {
    if (!req.user) throw new UnauthorizedError('Authentication required');
    const release = await StoreService.publishRelease(
      req.params.id as string,
      req.params.releaseId as string,
      req.user.id
    );
    return sendSuccess(res, release);
  }

  public static async haltRelease(req: AuthenticatedRequest, res: Response): Promise<Response> {
    if (!req.user) throw new UnauthorizedError('Authentication required');
    const release = await StoreService.haltRelease(
      req.params.id as string,
      req.params.releaseId as string,
      req.user.id
    );
    return sendSuccess(res, release);
  }

  public static async deleteRelease(req: AuthenticatedRequest, res: Response): Promise<Response> {
    if (!req.user) throw new UnauthorizedError('Authentication required');
    await StoreService.deleteRelease(
      req.params.id as string,
      req.params.releaseId as string,
      req.user.id
    );
    return sendSuccess(res, { deleted: true });
  }

  public static async listReviews(req: AuthenticatedRequest, res: Response): Promise<Response> {
    const reviews = await StoreService.listAdminReviews(req.params.id as string);
    return sendSuccess(res, reviews);
  }

  public static async moderateReview(req: AuthenticatedRequest, res: Response): Promise<Response> {
    if (!req.user) throw new UnauthorizedError('Authentication required');
    const review = await StoreService.moderateReview(
      req.params.reviewId as string,
      req.body,
      req.user.id
    );
    return sendSuccess(res, review);
  }

  public static async deleteReview(req: AuthenticatedRequest, res: Response): Promise<Response> {
    if (!req.user) throw new UnauthorizedError('Authentication required');
    await StoreService.deleteReview(req.params.reviewId as string, req.user.id);
    return sendSuccess(res, { deleted: true });
  }

  public static async getAnalytics(req: AuthenticatedRequest, res: Response): Promise<Response> {
    const summary = await StoreService.getAppAnalytics(req.params.id as string);
    return sendSuccess(res, summary);
  }
}
