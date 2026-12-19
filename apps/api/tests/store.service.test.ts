import { describe, expect, it } from 'vitest';
import { StoreArtifact } from '@acedex/contracts';
import {
  evaluateForceUpdate,
  formatBytesCompact,
  selectRecommendedArtifact,
} from '../src/modules/store/store.service';

const artifacts: StoreArtifact[] = [
  {
    abi: 'armeabi-v7a',
    downloadUrl: 'https://cdn.example.com/v7a.apk',
    storageProvider: 'external_url',
    fileSizeBytes: 21 * 1024 * 1024,
    sha256: '',
  },
  {
    abi: 'arm64-v8a',
    downloadUrl: 'https://cdn.example.com/arm64.apk',
    storageProvider: 'external_url',
    fileSizeBytes: 25 * 1024 * 1024,
    sha256: '',
  },
  {
    abi: 'universal',
    downloadUrl: 'https://cdn.example.com/universal.apk',
    storageProvider: 'external_url',
    fileSizeBytes: 60 * 1024 * 1024,
    sha256: '',
  },
];

describe('StoreService helpers', () => {
  it('selects exact requested ABI when available', () => {
    expect(selectRecommendedArtifact(artifacts, 'armeabi-v7a')?.abi).toBe('armeabi-v7a');
    expect(selectRecommendedArtifact(artifacts, 'arm64-v8a')?.abi).toBe('arm64-v8a');
  });

  it('falls back to arm64-v8a then universal when requested ABI missing', () => {
    expect(selectRecommendedArtifact(artifacts, 'x86_64')?.abi).toBe('arm64-v8a');
    expect(selectRecommendedArtifact([artifacts[0], artifacts[2]], 'x86_64')?.abi).toBe(
      'universal'
    );
    expect(selectRecommendedArtifact([], 'arm64-v8a')).toBeNull();
  });

  it('evaluates forceUpdate properly', () => {
    expect(
      evaluateForceUpdate(22, {
        versionCode: 22,
        forceUpdate: true,
        minSupportedVersionCode: 25,
      })
    ).toBe(false);

    expect(
      evaluateForceUpdate(22, {
        versionCode: 23,
        forceUpdate: true,
        minSupportedVersionCode: null,
      })
    ).toBe(true);

    expect(
      evaluateForceUpdate(20, {
        versionCode: 23,
        forceUpdate: false,
        minSupportedVersionCode: 21,
      })
    ).toBe(true);

    expect(
      evaluateForceUpdate(22, {
        versionCode: 23,
        forceUpdate: false,
        minSupportedVersionCode: 21,
      })
    ).toBe(false);
  });

  it('formats byte sizes cleanly', () => {
    expect(formatBytesCompact(0)).toBe('0 B');
    expect(formatBytesCompact(512 * 1024)).toBe('512 KB');
    expect(formatBytesCompact(24.5 * 1024 * 1024)).toBe('24.5 MB');
  });
});
