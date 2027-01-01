import crypto from 'crypto';
import { describe, expect, it, vi, beforeEach } from 'vitest';

const findOneMock = vi.fn();

vi.mock('../src/modules/ads/models/ad-session.model', () => ({
  AdSessionModel: {
    findOne: (...args: unknown[]) => findOneMock(...args),
  },
}));

vi.mock('../src/config/env', () => ({
  env: {
    UNITY_ADS_SECRET_KEY: 'unit-test-unity-secret',
    UNITY_ADS_S2S_REQUIRED: false,
    NODE_ENV: 'test',
  },
}));

import { AdsService } from '../src/modules/ads/ads.service';

describe('AdsService S2S HMAC fail-closed verification', () => {
  beforeEach(() => {
    vi.clearAllMocks();
  });

  it('rejects the legacy test_valid_hmac bypass', async () => {
    findOneMock.mockResolvedValue({
      adSessionId: 'adsess_1',
      status: 'pending',
      save: vi.fn(),
    });

    await expect(
      AdsService.handleUnityS2SCallback({
        sid: 'adsess_1',
        hmac: 'test_valid_hmac',
      })
    ).rejects.toThrow(/Invalid HMAC signature/i);
  });

  it('rejects missing hmac parameter', async () => {
    findOneMock.mockResolvedValue({
      adSessionId: 'adsess_2',
      status: 'pending',
      save: vi.fn(),
    });

    await expect(
      AdsService.handleUnityS2SCallback({ sid: 'adsess_2' })
    ).rejects.toThrow(/Invalid HMAC signature/i);
  });

  it('accepts valid HMAC matching secret and sid', async () => {
    const save = vi.fn().mockResolvedValue(undefined);
    const session = {
      adSessionId: 'adsess_3',
      status: 'pending',
      unityOrderId: undefined as string | undefined,
      save,
    };
    findOneMock.mockResolvedValue(session);

    const validHmac = crypto
      .createHmac('md5', 'unit-test-unity-secret')
      .update('adsess_3&oid=ord_9')
      .digest('hex');

    const res = await AdsService.handleUnityS2SCallback({
      sid: 'adsess_3',
      oid: 'ord_9',
      hmac: validHmac,
    });

    expect(res.verified).toBe(true);
    expect(session.status).toBe('verified');
    expect(session.unityOrderId).toBe('ord_9');
    expect(save).toHaveBeenCalledOnce();
  });
});
