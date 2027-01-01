/**
 * Single source of truth for AcedexMasteryEngine tuning constants.
 * All weights are deterministic, transparent, and testable without ML infrastructure.
 */
export const LEARNING_CONFIG = {
  // Difficulty multipliers for weighted accuracy
  DIFFICULTY_WEIGHTS: {
    easy: 1.0,
    medium: 1.25,
    challenging: 1.5,
  } as const,

  // Recency blend between latest and previous attempt
  LATEST_ATTEMPT_WEIGHT: 0.7,
  PREVIOUS_ATTEMPT_WEIGHT: 0.3,

  // Memory retention decay floor so forgotten units dip to "Review" instead of 0%
  DECAY_FLOOR: 0.65,
  DECAY_VARIABLE_WEIGHT: 0.35,

  // Stability steps (days) for unit retention curve
  STABILITY_BY_PASS_TIER: {
    neverPassed: 3,
    passedOnce: 10,
    passedTwice: 25,
    passedThreePlus: 60,
  } as const,

  // SM-2 / Leitner box intervals (days)
  PASS_BOX_INTERVALS_DAYS: [3, 7, 14, 30, 30] as const,
  STRONG_PASS_BOX_INTERVALS_DAYS: [7, 14, 30, 60, 60] as const,
  MISTAKE_BOX_INTERVALS_DAYS: [1, 3, 7, 14, 30] as const,
  MISTAKE_QUEUE_MAX_ITEMS: 150,
  MISTAKE_GRADUATE_BOX: 4,

  // Pass thresholds
  PASS_THRESHOLD_PCT: 70,
  STRONG_PASS_THRESHOLD_PCT: 85,
  BRIDGE_CONSECUTIVE_FAILS: 2,

  // Next-Best-Action priority ranker weights (sum = 1.0)
  PRIORITY_WEIGHTS: {
    weakness: 0.35,
    overdue: 0.25,
    examWeight: 0.20,
    struggle: 0.15,
    novelty: 0.05,
  } as const,
  MAX_SAME_SUBJECT_IN_TOP: 2,

  // Adaptive question difficulty distribution by effective unit mastery tier
  DIFFICULTY_MIX: {
    struggling: { easy: 0.5, medium: 0.4, challenging: 0.1 }, // < 50%
    developing: { easy: 0.25, medium: 0.5, challenging: 0.25 }, // 50-74%
    proficient: { easy: 0.15, medium: 0.4, challenging: 0.45 }, // >= 75%
  } as const,
  MAX_MISTAKE_SHARE_IN_DRILL: 0.4,
} as const;

export type DifficultyBucket = 'easy' | 'medium' | 'challenging';
