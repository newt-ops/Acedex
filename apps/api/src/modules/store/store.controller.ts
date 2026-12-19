import { Request, Response } from 'express';
import { StoreReleaseChannel } from '@acedex/contracts';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { sendSuccess } from '../../common/utils/response';
import { UnauthorizedError } from '../../common/errors/app-error';
import { StoreService } from './store.service';
import { DownloadSource } from './models/store-download-event.model';

export class StoreController {
  public static async listApps(req: Request, res: Response): Promise<Response> {
    const category = req.query.category as string | undefined;
    const apps = await StoreService.listPublicApps(category);
    return sendSuccess(res, apps);
  }

  public static async getApp(req: Request, res: Response): Promise<Response> {
    const result = await StoreService.getPublicAppBySlug(req.params.slug as string);
    return sendSuccess(res, result);
  }

  public static async checkUpdate(req: Request, res: Response): Promise<Response> {
    const rawVersionCode = parseInt(String(req.query.versionCode || '0'), 10);
    const versionCode = Number.isFinite(rawVersionCode) && rawVersionCode > 0 ? rawVersionCode : 0;
    const abi = req.query.abi as string | undefined;
    const channel = (req.query.channel as StoreReleaseChannel | undefined) || 'production';

    const result = await StoreService.checkForUpdate({
      slug: req.params.slug as string,
      versionCode,
      abi,
      channel,
    });
    return sendSuccess(res, result);
  }

  public static async downloadRelease(req: Request, res: Response): Promise<void> {
    const authReq = req as AuthenticatedRequest;
    const abi = req.query.abi as string | undefined;
    const source = (req.query.source as DownloadSource | undefined) || 'web_store';
    const mode = req.query.mode as string | undefined;

    const forwarded = req.headers['x-forwarded-for'];
    const ip = Array.isArray(forwarded)
      ? forwarded[0]
      : typeof forwarded === 'string'
      ? forwarded.split(',')[0].trim()
      : req.ip || 'unknown';

    const result = await StoreService.recordDownloadAndResolveUrl({
      slug: req.params.slug as string,
      releaseId: req.params.releaseId as string,
      abi,
      source: source === 'in_app_update' ? 'in_app_update' : 'web_store',
      userId: authReq.user?.id || null,
      ip,
      userAgent: req.headers['user-agent'],
    });

    if (mode === 'json') {
      sendSuccess(res, result);
      return;
    }

    res.redirect(302, result.downloadUrl);
  }

  public static async listReviews(req: Request, res: Response): Promise<Response> {
    const page = parseInt(String(req.query.page || '1'), 10) || 1;
    const limit = parseInt(String(req.query.limit || '20'), 10) || 20;
    const result = await StoreService.listPublicReviews(
      req.params.slug as string,
      page,
      limit
    );
    return sendSuccess(res, result);
  }

  public static async submitReview(req: AuthenticatedRequest, res: Response): Promise<Response> {
    if (!req.user) {
      throw new UnauthorizedError('Sign in with your phone and PIN to submit a review.');
    }
    const review = await StoreService.submitReview({
      slug: req.params.slug as string,
      userId: req.user.id,
      authorName: req.user.displayName || 'Acedex Student',
      input: req.body,
    });
    return sendSuccess(res, review, 201);
  }
}
