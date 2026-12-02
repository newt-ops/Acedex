import {
  AiCalibrationInput,
  AiDailyTaskItem,
  AiStudyProgram,
  AiSubjectAllocation,
  StudentStream,
  StudyProgramPhasePlan,
} from '@acedex/contracts';
import { EUEE_SUBJECTS } from '../curriculum/curriculum-seeder.service';
import { ITopicModuleDocument } from './models/topic-module.model';
import { env } from '../../config/env';

export interface ExamCountdownWindow {
  examYear: number;
  targetDateIso: string;
  remainingDays: number;
  remainingWeeks: number;
  revisionBufferDays: number;
  activeStudyDays: number;
  activeStudyWeeks: number;
  intensityLabel: string;
}

/**
 * Countdown-Aware Adaptive Study Planner Service.
 *
 * Synthesizes personalized, zero-quota cross-grade EUEE study programs directly
 * from student calibration inputs, live MongoDB module/unit mastery, weak unit
 * assessment signals, Quick Notes availability, and remaining days until the
 * upcoming June 8 EUEE examination.
 */
export class GeminiPlannerService {
  /** Retained as a no-op hook for test lifecycle compatibility. */
  public static resetRuntimeState(): void {}

  /** Retained for config introspection compatibility. */
  public static getCandidateModels(): string[] {
    const raw = [
      env.GEMINI_MODEL,
      ...(env.GEMINI_FALLBACK_MODELS || '').split(','),
    ];
    const seen = new Set<string>();
    const models: string[] = [];
    for (const item of raw) {
      const clean = item.trim();
      if (!clean || seen.has(clean)) continue;
      seen.add(clean);
      models.push(clean);
    }
    return models;
  }

  /**
   * Computes remaining days/weeks to the upcoming June 8 EUEE examination
   * (09:00 EAT / 06:00 UTC) matching `/api/v1/curriculum/exam-countdown`.
   */
  public static computeExamCountdownWindow(now = new Date()): ExamCountdownWindow {
    let examYear = now.getUTCFullYear();
    let targetDate = new Date(Date.UTC(examYear, 5, 8, 6, 0, 0));
    if (now.getTime() >= targetDate.getTime()) {
      examYear += 1;
      targetDate = new Date(Date.UTC(examYear, 5, 8, 6, 0, 0));
    }

    const remainingMs = Math.max(0, targetDate.getTime() - now.getTime());
    const remainingDays = Math.max(1, Math.ceil(remainingMs / (1000 * 60 * 60 * 24)));
    const remainingWeeks = Math.max(1, Number((remainingDays / 7).toFixed(1)));

    let intensityLabel = 'Steady Builder';
    let revisionBufferDays = 21;
    if (remainingDays <= 45) {
      intensityLabel = 'High-Yield Sprint';
      revisionBufferDays = Math.max(3, Math.floor(remainingDays * 0.2));
    } else if (remainingDays <= 120) {
      intensityLabel = 'Accelerated Bridge';
      revisionBufferDays = 14;
    }

    const activeStudyDays = Math.max(3, remainingDays - revisionBufferDays);
    const activeStudyWeeks = Math.max(1, Number((activeStudyDays / 7).toFixed(1)));

    return {
      examYear,
      targetDateIso: targetDate.toISOString(),
      remainingDays,
      remainingWeeks,
      revisionBufferDays,
      activeStudyDays,
      activeStudyWeeks,
      intensityLabel,
    };
  }

  /**
   * Formats exact reading locations (Grade, Unit & Textbook Pages) for a module.
   */
  public static formatWhereToRead(mod: ITopicModuleDocument): string {
    if (!mod.references || mod.references.length === 0) {
      return `${mod.subjectName} Module ${mod.moduleNumber}`;
    }
    return mod.references
      .slice(0, 3)
      .map((r) => `G${r.grade} U${r.unitNumber} (${r.pages})`)
      .join(' • ');
  }

  /**
   * Computes personalized time & velocity allocations across all stream subjects,
   * factoring in weak subjects (#1..#3), weak assessment units (<65%), remaining
   * modules, and active countdown weeks.
   */
  private static computeSubjectAllocations(params: {
    stream: StudentStream;
    calibration: AiCalibrationInput;
    modulesBySubject: Map<string, ITopicModuleDocument[]>;
    completedSet: Set<string>;
    weakUnitSet: Set<string>;
    activeStudyWeeks: number;
  }): AiSubjectAllocation[] {
    const {
      stream,
      calibration,
      modulesBySubject,
      completedSet,
      weakUnitSet,
      activeStudyWeeks,
    } = params;

    const streamSubjects = EUEE_SUBJECTS.filter(
      (s) => s.streamCategory === 'common' || s.streamCategory === stream
    );
    const weakUpper = calibration.weakSubjectCodes.map((c) => c.toUpperCase().trim());
    const weeklyMinutesTotal = calibration.dailyMinutes * 7;

    const weighted = streamSubjects.map((s) => {
      const rankIdx = weakUpper.indexOf(s.code);
      const priorityRank = rankIdx !== -1 ? rankIdx + 1 : null;
      const subjectMods = modulesBySubject.get(s.code) || [];
      const totalModules = subjectMods.length;
      const remainingModules = subjectMods.filter(
        (m) => !completedSet.has(m.moduleId)
      ).length;
      const hasWeakUnit = subjectMods.some((m) =>
        (m.references || []).some((r) =>
          weakUnitSet.has((r.unitCode || '').toUpperCase().trim())
        )
      );

      let weight =
        priorityRank === 1
          ? 2.35
          : priorityRank === 2
            ? 1.95
            : priorityRank === 3
              ? 1.65
              : 1.0;

      if (hasWeakUnit && priorityRank === null) {
        weight += 0.35;
      }
      if (totalModules > 0 && remainingModules === 0) {
        weight *= 0.35; // Already mastered all modules: lighter maintenance review
      }

      return {
        subject: s,
        priorityRank,
        weight,
        totalModules,
        remainingModules,
      };
    });

    const totalWeight = weighted.reduce((acc, w) => acc + w.weight, 0) || 1;

    return weighted
      .map((w) => {
        const weeklyMinutes = Math.round((w.weight / totalWeight) * weeklyMinutesTotal);
        const dailyMinutes = Math.max(10, Math.round(weeklyMinutes / 7));
        const sharePercentage = Math.round((w.weight / totalWeight) * 100);
        const targetModulesPerWeek =
          w.remainingModules === 0
            ? 0
            : Number(Math.min(w.remainingModules, w.remainingModules / activeStudyWeeks).toFixed(1));

        return {
          subjectCode: w.subject.code,
          subjectName: w.subject.name,
          priorityRank: w.priorityRank,
          weeklyMinutes,
          dailyMinutes,
          sharePercentage,
          totalModules: w.totalModules,
          remainingModules: w.remainingModules,
          targetModulesPerWeek,
        };
      })
      .sort((a, b) => {
        if (a.priorityRank && b.priorityRank) return a.priorityRank - b.priorityRank;
        if (a.priorityRank) return -1;
        if (b.priorityRank) return 1;
        return b.weeklyMinutes - a.weeklyMinutes;
      });
  }

  /**
   * Builds a 3-phase countdown roadmap across the remaining active days + final revision buffer.
   */
  private static buildPhaseTimeline(params: {
    countdown: ExamCountdownWindow;
    allocations: AiSubjectAllocation[];
    calibration: AiCalibrationInput;
    totalRemainingModules: number;
  }): StudyProgramPhasePlan[] {
    const { countdown, allocations, calibration, totalRemainingModules } = params;
    const prioritySubjects = allocations
      .filter((a) => a.priorityRank !== null)
      .map((a) => a.subjectCode);
    const coreSubjects = allocations
      .filter((a) => a.priorityRank === null)
      .map((a) => a.subjectCode);

    const activeDays = countdown.activeStudyDays;
    const phase1Ratio =
      calibration.prepStageId === 'starting'
        ? 0.45
        : calibration.prepStageId === 'sprint'
          ? 0.35
          : 0.4;

    const phase1End = Math.max(1, Math.min(activeDays - 1, Math.round(activeDays * phase1Ratio)));
    const phase2Start = Math.min(activeDays, phase1End + 1);
    const phase2End = activeDays;
    const phase3Start = Math.min(countdown.remainingDays, activeDays + 1);
    const weeklyModuleGoal = Math.max(
      1,
      Number((totalRemainingModules / countdown.activeStudyWeeks).toFixed(1))
    );

    const p1Title =
      calibration.prepStageId === 'starting'
        ? 'Priority Foundations'
        : calibration.prepStageId === 'sprint'
          ? 'High-Yield Gap Repair'
          : 'Priority Cross-Grade Core';

    const p2Title =
      calibration.prepStageId === 'sprint'
        ? 'Full-Stream Topic Sprint'
        : 'Cross-Grade Bridge & Rotation';

    return [
      {
        phaseNumber: 1,
        title: p1Title,
        startDay: 1,
        endDay: phase1End,
        focusSubjects: prioritySubjects.length > 0 ? prioritySubjects : allocations.slice(0, 2).map((a) => a.subjectCode),
        weeklyModuleGoal,
        summary: `Clear ${prioritySubjects.join(', ') || 'priority'} bottleneck modules & <65% units (${calibration.dailyMinutes}m ${calibration.peakWindow.toLowerCase()} blocks).`,
      },
      {
        phaseNumber: 2,
        title: p2Title,
        startDay: phase2Start,
        endDay: phase2End,
        focusSubjects: coreSubjects.length > 0 ? coreSubjects : allocations.map((a) => a.subjectCode),
        weeklyModuleGoal,
        summary: 'Complete remaining G9–12 bridge modules across all exam subjects at steady pace.',
      },
      {
        phaseNumber: 3,
        title: 'Final Mock & Quick Notes Buffer',
        startDay: phase3Start,
        endDay: countdown.remainingDays,
        focusSubjects: allocations.map((a) => a.subjectCode),
        weeklyModuleGoal: 0,
        summary: `Final ${countdown.revisionBufferDays}-day buffer before June 8 EUEE for formula drills, Quick Notes, and unit assessments.`,
      },
    ];
  }

  /**
   * Generates a countdown-aware personalized study program directly from user
   * inputs and MongoDB curriculum/progress state (0 external AI token usage).
   */
  public static async generateStudyProgram(params: {
    stream: StudentStream;
    grade: number;
    calibration: AiCalibrationInput;
    modules: ITopicModuleDocument[];
    completedUnitCodes: string[];
    weakAssessmentUnits?: Array<{ unitCode: string; bestPercentage: number }>;
    quickNotesUnitCodes?: string[];
    completedModuleIds: string[];
    now?: Date;
  }): Promise<AiStudyProgram> {
    const {
      stream,
      grade,
      calibration,
      modules,
      completedUnitCodes,
      weakAssessmentUnits = [],
      quickNotesUnitCodes = [],
      completedModuleIds,
      now = new Date(),
    } = params;

    const countdown = this.computeExamCountdownWindow(now);
    const completedSet = new Set(completedModuleIds);
    const completedUnitSet = new Set(
      completedUnitCodes.map((c) => c.toUpperCase().trim())
    );
    const quickNotesSet = new Set(
      quickNotesUnitCodes.map((c) => c.toUpperCase().trim())
    );
    const weakUnitMap = new Map<string, number>();
    for (const w of weakAssessmentUnits) {
      weakUnitMap.set(w.unitCode.toUpperCase().trim(), w.bestPercentage);
    }

    const modulesBySubject = new Map<string, ITopicModuleDocument[]>();
    for (const mod of modules) {
      const list = modulesBySubject.get(mod.subjectCode) || [];
      list.push(mod);
      modulesBySubject.set(mod.subjectCode, list);
    }

    for (const list of modulesBySubject.values()) {
      list.sort((a, b) => a.moduleNumber - b.moduleNumber);
    }

    const allocations = this.computeSubjectAllocations({
      stream,
      calibration,
      modulesBySubject,
      completedSet,
      weakUnitSet: new Set(weakUnitMap.keys()),
      activeStudyWeeks: countdown.activeStudyWeeks,
    });

    const totalRemainingModules = modules.filter(
      (m) => !completedSet.has(m.moduleId)
    ).length;
    const recommendedModulesPerWeek = Math.max(
      1,
      Number((totalRemainingModules / countdown.activeStudyWeeks).toFixed(1))
    );

    const phaseTimeline = this.buildPhaseTimeline({
      countdown,
      allocations,
      calibration,
      totalRemainingModules,
    });

    const modulePriorityBySubject: Record<string, string[]> = {};
    for (const [code, mods] of modulesBySubject.entries()) {
      const prioritized = mods.slice().sort((a, b) => {
        const aDone = completedSet.has(a.moduleId);
        const bDone = completedSet.has(b.moduleId);
        if (aDone !== bDone) return aDone ? 1 : -1;

        const aWeak = (a.references || []).some((r) =>
          weakUnitMap.has((r.unitCode || '').toUpperCase().trim())
        );
        const bWeak = (b.references || []).some((r) =>
          weakUnitMap.has((r.unitCode || '').toUpperCase().trim())
        );
        if (aWeak !== bWeak) return aWeak ? -1 : 1;

        // In sprint mode for Grade 12, bring higher-grade bridging modules slightly earlier
        if (calibration.prepStageId === 'sprint' && grade >= 11) {
          const aHasG12 = (a.references || []).some((r) => r.grade >= 11);
          const bHasG12 = (b.references || []).some((r) => r.grade >= 11);
          if (aHasG12 !== bHasG12) return aHasG12 ? -1 : 1;
        }

        return a.moduleNumber - b.moduleNumber;
      });
      modulePriorityBySubject[code] = prioritized.map((m) => m.moduleId);
    }

    const dailyFocusTasks: AiDailyTaskItem[] = [];
    const blockMinutes = Math.max(15, Math.round(calibration.dailyMinutes / 4));

    for (const alloc of allocations) {
      if (dailyFocusTasks.length >= 4) break;
      const subjectMods = modulesBySubject.get(alloc.subjectCode) || [];
      if (subjectMods.length === 0) continue;

      const prioritizedIds = modulePriorityBySubject[alloc.subjectCode] || [];
      const topId = prioritizedIds[0];
      const nextMod =
        subjectMods.find((m) => m.moduleId === topId) ||
        subjectMods.find((m) => !completedSet.has(m.moduleId)) ||
        subjectMods[0];

      const weakRef = (nextMod.references || []).find((r) =>
        weakUnitMap.has((r.unitCode || '').toUpperCase().trim())
      );
      const hasNotesRef = (nextMod.references || []).some((r) =>
        quickNotesSet.has((r.unitCode || '').toUpperCase().trim())
      );
      const incompleteRef = (nextMod.references || []).find(
        (r) => !completedUnitSet.has((r.unitCode || '').toUpperCase().trim())
      );

      let coachingNote = nextMod.rationale
        ? nextMod.rationale.slice(0, 130)
        : `Unifies key ${nextMod.subjectName} concepts across grades.`;

      if (weakRef) {
        const score = weakUnitMap.get((weakRef.unitCode || '').toUpperCase().trim());
        coachingNote = `Targets weak ${weakRef.unitCode} (${score ?? 0}% score) — study G${weakRef.grade} U${weakRef.unitNumber} (${weakRef.pages})${hasNotesRef ? ' with Quick Notes' : ''}.`;
      } else if (hasNotesRef && incompleteRef) {
        coachingNote = `Start with Quick Notes on G${incompleteRef.grade} U${incompleteRef.unitNumber} (${incompleteRef.pages}) during your ${calibration.peakWindow.toLowerCase()} block.`;
      } else if (alloc.priorityRank) {
        coachingNote = `Priority #${alloc.priorityRank} block (${alloc.dailyMinutes ?? blockMinutes}m/day) • ${this.formatWhereToRead(nextMod)}.`;
      }

      dailyFocusTasks.push({
        id: `ai-task-${nextMod.moduleId}`,
        moduleId: nextMod.moduleId,
        subjectCode: nextMod.subjectCode,
        subjectName: nextMod.subjectName,
        title: `Module ${nextMod.moduleNumber}: ${nextMod.title}`,
        durationMinutes: alloc.priorityRank
          ? blockMinutes + 5
          : Math.max(15, blockMinutes - 5),
        priorityTag: weakRef
          ? 'Score Repair'
          : alloc.priorityRank
            ? `Priority #${alloc.priorityRank}`
            : 'Core Rotation',
        whereToRead: this.formatWhereToRead(nextMod),
        coachingNote,
      });
    }

    const projectedScore = Math.min(595, calibration.targetScore + 10);
    const streamLabel = stream === 'social' ? 'Social Science' : 'Natural Science';
    const weakNames = allocations
      .filter((a) => a.priorityRank !== null)
      .map((a) => a.subjectName);
    const weakText =
      weakNames.length === 1
        ? weakNames[0]
        : weakNames.length === 2
          ? `${weakNames[0]} & ${weakNames[1]}`
          : weakNames.length >= 3
            ? `${weakNames[0]}, ${weakNames[1]} & ${weakNames[2]}`
            : 'priority subjects';

    const diagnosticSummary =
      `${countdown.remainingDays} days left until EUEE (${countdown.intensityLabel} mode). ` +
      `Grade ${grade} ${streamLabel} roadmap focusing on ${weakText} with ${calibration.dailyMinutes}m ${calibration.peakWindow.toLowerCase()} sessions (~${recommendedModulesPerWeek} modules/wk, ${countdown.revisionBufferDays}d final revision buffer).`;

    return {
      calibration,
      stream,
      projectedScore,
      diagnosticSummary,
      subjectAllocations: allocations,
      dailyFocusTasks,
      modulePriorityBySubject,
      examTargetDate: countdown.targetDateIso,
      remainingDays: countdown.remainingDays,
      remainingWeeks: countdown.remainingWeeks,
      intensityLabel: countdown.intensityLabel,
      revisionBufferDays: countdown.revisionBufferDays,
      recommendedModulesPerWeek,
      phaseTimeline,
      generatedBy: 'adaptive',
      generatedAt: now.toISOString(),
    };
  }

  /**
   * Hydrates live countdown metadata on any previously saved program loaded from MongoDB.
   */
  public static hydrateCountdownMetadata(params: {
    program: AiStudyProgram;
    modules: ITopicModuleDocument[];
    completedModuleIds: string[];
    now?: Date;
  }): AiStudyProgram {
    const { program, modules, completedModuleIds, now = new Date() } = params;
    const countdown = this.computeExamCountdownWindow(now);
    const completedSet = new Set(completedModuleIds);
    const modulesBySubject = new Map<string, ITopicModuleDocument[]>();
    for (const mod of modules) {
      const list = modulesBySubject.get(mod.subjectCode) || [];
      list.push(mod);
      modulesBySubject.set(mod.subjectCode, list);
    }

    const totalRemainingModules = modules.filter(
      (m) => !completedSet.has(m.moduleId)
    ).length;
    const recommendedModulesPerWeek = Math.max(
      1,
      Number((totalRemainingModules / countdown.activeStudyWeeks).toFixed(1))
    );

    const hydratedAllocations = program.subjectAllocations.map((alloc) => {
      const mods = modulesBySubject.get(alloc.subjectCode) || [];
      const rem = mods.filter((m) => !completedSet.has(m.moduleId)).length;
      return {
        ...alloc,
        dailyMinutes: alloc.dailyMinutes ?? Math.max(10, Math.round(alloc.weeklyMinutes / 7)),
        totalModules: alloc.totalModules ?? mods.length,
        remainingModules: rem,
        targetModulesPerWeek:
          rem === 0 ? 0 : Number(Math.min(rem, rem / countdown.activeStudyWeeks).toFixed(1)),
      };
    });

    const phaseTimeline =
      program.phaseTimeline && program.phaseTimeline.length > 0
        ? program.phaseTimeline
        : this.buildPhaseTimeline({
            countdown,
            allocations: hydratedAllocations,
            calibration: program.calibration,
            totalRemainingModules,
          });

    return {
      ...program,
      subjectAllocations: hydratedAllocations,
      examTargetDate: countdown.targetDateIso,
      remainingDays: countdown.remainingDays,
      remainingWeeks: countdown.remainingWeeks,
      intensityLabel: countdown.intensityLabel,
      revisionBufferDays: countdown.revisionBufferDays,
      recommendedModulesPerWeek,
      phaseTimeline,
    };
  }
}
