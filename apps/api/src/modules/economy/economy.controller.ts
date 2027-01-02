import { Response } from 'express';
import { ClaimAchievementRequest, SpendCoinsRequest } from '@acedex/contracts';
import { AuthenticatedRequest } from '../../middleware/auth.middleware';
import { EconomyService } from './economy.service';
import { AchievementsService } from './achievements.service';
import { sendSuccess } from '../../common/utils/response';

export class EconomyController {
  /**
   * GET /api/v1/economy/wallet
   * Returns current Ace Coins balance, transaction ledger, and store catalog
   */
  public static async getWallet(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const data = await EconomyService.getWalletOverview(req.user!.id);
    return sendSuccess(res, data, 200);
  }

  /**
   * POST /api/v1/economy/spend
   * Atomically spends Ace Coins on study perks, unit assessments, or scholar badges
   */
  public static async spendCoins(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const payload = req.body as SpendCoinsRequest;
    const data = await EconomyService.spendCoins(req.user!.id, payload);
    return sendSuccess(res, data, 200);
  }

  /**
   * GET /api/v1/economy/achievements
   * Returns student XP level progression and all achievements with claim status
   */
  public static async getAchievements(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const data = await AchievementsService.getAchievements(req.user!.id);
    return sendSuccess(res, data, 200);
  }

  /**
   * POST /api/v1/economy/achievements/claim
   * Atomically claims an unlocked achievement's AC and XP reward
   */
  public static async claimAchievement(
    req: AuthenticatedRequest,
    res: Response
  ): Promise<Response> {
    const payload = req.body as ClaimAchievementRequest;
    const data = await AchievementsService.claimAchievement(req.user!.id, payload.key);
    return sendSuccess(res, data, 200);
  }
}
