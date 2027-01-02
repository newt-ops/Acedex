import { describe, expect, it } from 'vitest';
import { computeLevelFromXp, xpThresholdForLevel } from '../src/modules/economy/level.helper';
import {
  ACHIEVEMENTS_CATALOG,
  AchievementsService,
} from '../src/modules/economy/achievements.service';

describe('XP Level Progression & Achievements', () => {
  it('computes level boundaries and progress accurately', () => {
    expect(xpThresholdForLevel(1)).toBe(0);
    expect(xpThresholdForLevel(2)).toBe(100);
    expect(xpThresholdForLevel(3)).toBe(225);
    expect(xpThresholdForLevel(5)).toBe(550);

    const lv1 = computeLevelFromXp(0);
    expect(lv1.level).toBe(1);
    expect(lv1.title).toBe('Starter');
    expect(lv1.progressPct).toBe(0);

    const almostLv2 = computeLevelFromXp(99);
    expect(almostLv2.level).toBe(1);
    expect(almostLv2.xpIntoLevel).toBe(99);

    const lv2 = computeLevelFromXp(100);
    expect(lv2.level).toBe(2);
    expect(lv2.xpIntoLevel).toBe(0);

    const lv3 = computeLevelFromXp(225);
    expect(lv3.level).toBe(3);
    expect(lv3.title).toBe('Rising');

    const high = computeLevelFromXp(3000);
    expect(high.level).toBeGreaterThanOrEqual(12);
    expect(high.title).toBe('Exam Ready');
  });

  it('defines unique achievements across all 4 categories with positive rewards', () => {
    const keys = ACHIEVEMENTS_CATALOG.map((a) => a.key);
    expect(new Set(keys).size).toBe(keys.length);
    for (const a of ACHIEVEMENTS_CATALOG) {
      expect(a.target).toBeGreaterThan(0);
      expect(a.coinReward).toBeGreaterThan(0);
      expect(a.xpReward).toBeGreaterThan(0);
    }
    const categories = new Set(ACHIEVEMENTS_CATALOG.map((a) => a.category));
    expect(categories.has('time')).toBe(true);
    expect(categories.has('units')).toBe(true);
    expect(categories.has('streak')).toBe(true);
    expect(categories.has('ads')).toBe(true);
  });

  it('maps live student metrics to the right achievement category', () => {
    const m = { totalMinutes: 120, unitsMastered: 5, longestStreak: 14, adsWatched: 12 };
    expect(AchievementsService.valueForCategory('time', m)).toBe(120);
    expect(AchievementsService.valueForCategory('units', m)).toBe(5);
    expect(AchievementsService.valueForCategory('streak', m)).toBe(14);
    expect(AchievementsService.valueForCategory('ads', m)).toBe(12);
  });
});
