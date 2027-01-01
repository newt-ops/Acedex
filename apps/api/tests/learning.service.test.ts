import { describe, expect, it } from 'vitest';
import { LearningService, QuestionPoolItem } from '../src/modules/learning/learning.service';

describe('AcedexMasteryEngine', () => {
  it('weights challenging questions higher than easy questions', () => {
    const easyOnly = LearningService.computeWeightedAccuracy([
      { externalId: 'q1', isCorrect: true, difficulty: 'easy' },
      { externalId: 'q2', isCorrect: false, difficulty: 'challenging' },
    ]);
    const hardOnly = LearningService.computeWeightedAccuracy([
      { externalId: 'q1', isCorrect: false, difficulty: 'easy' },
      { externalId: 'q2', isCorrect: true, difficulty: 'challenging' },
    ]);
    expect(hardOnly).toBeGreaterThan(easyOnly);
    expect(hardOnly).toBe(60);
    expect(easyOnly).toBe(40);
  });

  it('decays mastery over time toward the 0.65 floor', () => {
    const fresh = LearningService.computeDecayedMastery({
      latestWeightedAccuracy: 100,
      daysSinceLastAttempt: 0,
      stabilityDays: 10,
    });
    const monthLater = LearningService.computeDecayedMastery({
      latestWeightedAccuracy: 100,
      daysSinceLastAttempt: 30,
      stabilityDays: 10,
    });
    expect(fresh).toBe(100);
    expect(monthLater).toBeLessThan(fresh);
    expect(monthLater).toBeGreaterThanOrEqual(65);
  });

  it('advances spaced review intervals for fail, pass, and strong pass', () => {
    const now = new Date('2027-01-01T00:00:00Z');
    const failed = LearningService.computeNextReviewSchedule({
      percentage: 40,
      previousBox: 2,
      previousConsecutiveFails: 1,
      previousStabilityDays: 10,
      now,
    });
    expect(failed.reviewBox).toBe(0);
    expect(failed.consecutiveFails).toBe(2);
    expect((failed.nextReviewAt.getTime() - now.getTime()) / 86400000).toBe(1);

    const strong = LearningService.computeNextReviewSchedule({
      percentage: 90,
      previousBox: 1,
      previousConsecutiveFails: 2,
      previousStabilityDays: 3,
      now,
    });
    expect(strong.reviewBox).toBe(2);
    expect(strong.consecutiveFails).toBe(0);
    expect(strong.stabilityDays).toBe(25);
    expect((strong.nextReviewAt.getTime() - now.getTime()) / 86400000).toBe(30);
  });

  it('graduates questions from mistakeQueue after repeated correct retries and caps at 150', () => {
    const now = new Date('2027-01-01T00:00:00Z');
    let queue = LearningService.applyMistakeQueueUpdates(
      [],
      'MAT-G12-U01',
      [{ externalId: 'Q1', isCorrect: false }],
      now
    );
    expect(queue).toHaveLength(1);
    expect(queue[0].box).toBe(0);

    for (let i = 0; i < 4; i++) {
      queue = LearningService.applyMistakeQueueUpdates(
        queue,
        'MAT-G12-U01',
        [{ externalId: 'Q1', isCorrect: true }],
        now
      );
    }
    expect(queue).toHaveLength(0);

    const bigBatch = Array.from({ length: 180 }, (_, i) => ({
      externalId: `Q${i}`,
      isCorrect: false,
    }));
    const capped = LearningService.applyMistakeQueueUpdates([], 'PHY-G12-U01', bigBatch, now);
    expect(capped).toHaveLength(150);
  });

  it('handles cold-start and prioritizes recovery with subject diversity', () => {
    const cold = LearningService.rankNextBestActions(
      [
        { unitId: '1', unitCode: 'MAT-U01', subjectCode: 'MAT', grade: 12, title: 'Seq', masteryScore: 0, attemptsCount: 0, consecutiveFails: 0, dueMistakeCount: 0, unitNumber: 1 },
        { unitId: '2', unitCode: 'PHY-U01', subjectCode: 'PHY', grade: 12, title: 'Vec', masteryScore: 0, attemptsCount: 0, consecutiveFails: 0, dueMistakeCount: 0, unitNumber: 1 },
        { unitId: '3', unitCode: 'CHE-U01', subjectCode: 'CHE', grade: 12, title: 'Atom', masteryScore: 0, attemptsCount: 0, consecutiveFails: 0, dueMistakeCount: 0, unitNumber: 1 },
      ],
      3
    );
    expect(cold.every((a) => a.kind === 'new')).toBe(true);

    const now = new Date('2027-01-10T00:00:00Z');
    const ranked = LearningService.rankNextBestActions(
      [
        { unitId: '1', unitCode: 'MAT-U01', subjectCode: 'MAT', grade: 12, title: 'A', masteryScore: 30, attemptsCount: 3, consecutiveFails: 2, nextReviewAt: new Date('2027-01-01T00:00:00Z'), dueMistakeCount: 4 },
        { unitId: '2', unitCode: 'MAT-U02', subjectCode: 'MAT', grade: 12, title: 'B', masteryScore: 40, attemptsCount: 2, consecutiveFails: 2, nextReviewAt: new Date('2027-01-02T00:00:00Z'), dueMistakeCount: 3 },
        { unitId: '3', unitCode: 'MAT-U03', subjectCode: 'MAT', grade: 12, title: 'C', masteryScore: 45, attemptsCount: 2, consecutiveFails: 2, nextReviewAt: new Date('2027-01-03T00:00:00Z'), dueMistakeCount: 2 },
        { unitId: '4', unitCode: 'PHY-U01', subjectCode: 'PHY', grade: 12, title: 'D', masteryScore: 60, attemptsCount: 1, consecutiveFails: 0, nextReviewAt: new Date('2027-01-05T00:00:00Z'), dueMistakeCount: 1 },
      ],
      3,
      now
    );
    expect(ranked[0].kind).toBe('recovery');
    const matCount = ranked.filter((r) => r.subjectCode === 'MAT').length;
    expect(matCount).toBeLessThanOrEqual(2);
    expect(ranked.some((r) => r.subjectCode === 'PHY')).toBe(true);
  });

  it('selects due mistakes first and adapts difficulty mix', () => {
    const pool: QuestionPoolItem[] = [
      ...Array.from({ length: 5 }, (_, i) => ({ id: `e${i}`, externalId: `E${i}`, unitCode: 'MAT-U01', difficulty: 'easy' as const, question: 'q', options: [] })),
      ...Array.from({ length: 5 }, (_, i) => ({ id: `m${i}`, externalId: `M${i}`, unitCode: 'MAT-U01', difficulty: 'medium' as const, question: 'q', options: [] })),
      ...Array.from({ length: 5 }, (_, i) => ({ id: `c${i}`, externalId: `C${i}`, unitCode: 'MAT-U01', difficulty: 'challenging' as const, question: 'q', options: [] })),
    ];
    const picked = LearningService.selectAdaptiveQuestions({
      pool,
      dueMistakeExternalIds: ['E0', 'M0'],
      masteryScore: 85,
      count: 10,
    });
    expect(picked).toHaveLength(10);
    expect(picked.some((p) => p.externalId === 'E0')).toBe(true);
    expect(picked.some((p) => p.externalId === 'M0')).toBe(true);
    expect(picked.filter((p) => p.difficulty === 'challenging').length).toBeGreaterThanOrEqual(3);
  });
});
