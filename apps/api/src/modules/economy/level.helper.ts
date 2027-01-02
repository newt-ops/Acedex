import { LevelProgressData } from '@acedex/contracts';

/**
 * Total cumulative XP required to reach `level` (1-indexed).
 * Lv 1 = 0, Lv 2 = 100, Lv 3 = 225, Lv 4 = 375, Lv 5 = 550, Lv 10 = 1800.
 */
export function xpThresholdForLevel(level: number): number {
  const n = Math.max(1, Math.floor(level));
  if (n === 1) return 0;
  return 100 * (n - 1) + Math.floor((25 * (n - 1) * (n - 2)) / 2);
}

export function getLevelTitle(level: number): string {
  if (level >= 12) return 'Exam Ready';
  if (level >= 8) return 'Honors';
  if (level >= 5) return 'Momentum';
  if (level >= 3) return 'Rising';
  return 'Starter';
}

export function computeLevelFromXp(rawXp: number): LevelProgressData {
  const totalXp = Math.max(0, Math.floor(Number.isFinite(rawXp) ? rawXp : 0));
  let level = 1;
  while (level < 100 && totalXp >= xpThresholdForLevel(level + 1)) {
    level++;
  }
  const currentFloor = xpThresholdForLevel(level);
  const nextFloor = xpThresholdForLevel(level + 1);
  const span = Math.max(1, nextFloor - currentFloor);
  const xpIntoLevel = totalXp - currentFloor;
  const progressPct = Math.min(100, Math.max(0, Math.round((xpIntoLevel / span) * 100)));

  return {
    level,
    title: getLevelTitle(level),
    totalXp,
    xpIntoLevel,
    xpForNextLevel: span,
    progressPct,
  };
}
