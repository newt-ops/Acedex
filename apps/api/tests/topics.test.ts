import { describe, it, expect, beforeAll, afterAll, vi } from 'vitest';
import request from 'supertest';
import jwt from 'jsonwebtoken';
import fs from 'fs';
import path from 'path';
import { createApp } from '../src/app';
import { connectDatabase, disconnectDatabase } from '../src/config/database';
import { TopicBankParserService } from '../src/modules/topics/topic-bank-parser.service';
import { TopicModuleModel } from '../src/modules/topics/models/topic-module.model';
import { GeminiPlannerService } from '../src/modules/topics/gemini-planner.service';
import { UserModel } from '../src/modules/users/user.model';
import { StudentProgressModel } from '../src/modules/progress/models/student-progress.model';
import { AdSessionModel } from '../src/modules/ads/models/ad-session.model';
import { env } from '../src/config/env';

describe('AI Cross-Grade Topic Study & Gemini Planner Backend Tests', { timeout: 60000 }, () => {
  const app = createApp();

  let studentId = '';
  let studentToken = '';

  beforeAll(async () => {
    await connectDatabase();
    await TopicBankParserService.seedTopicsFromDisk();

    const studentUser = await UserModel.create({
      acedexId: `ACEDEX-TOP-${Date.now().toString().slice(-6)}`,
      phone: `+2519${Date.now().toString().slice(-8)}`,
      displayName: 'Topic Study Test Student',
      grade: 12,
      stream: 'natural',
      role: 'student',
      status: 'active',
      authProvider: 'phone',
    });

    studentId = studentUser._id.toString();

    studentToken = jwt.sign(
      {
        sub: studentId,
        id: studentId,
        acedexId: studentUser.acedexId,
        role: studentUser.role,
        grade: studentUser.grade,
        displayName: studentUser.displayName,
      },
      env.JWT_ACCESS_SECRET,
      { expiresIn: '15m' }
    );
  }, 60000);

  afterAll(async () => {
    if (studentId) {
      await AdSessionModel.deleteMany({ userId: studentId });
      await StudentProgressModel.deleteMany({ userId: studentId });
    }
    await UserModel.deleteMany({ displayName: 'Topic Study Test Student' });
    await disconnectDatabase();
  }, 60000);

  it('1. TopicBankParserService parses all 7 markdown files cleanly (including History) and seeds all 8 JSON subjects (80 modules)', async () => {
    const dir = TopicBankParserService.resolveTopicBankDir();
    const expectedFiles = [
      { file: 'mathematics.md', code: 'MAT' },
      { file: 'physics.md', code: 'PHY' },
      { file: 'biology.md', code: 'BIO' },
      { file: 'chemistry.md', code: 'CHE' },
      { file: 'economics.md', code: 'ECO' },
      { file: 'geography.md', code: 'GEO' },
      { file: 'history.md', code: 'HIS' },
    ];

    for (const item of expectedFiles) {
      const raw = fs.readFileSync(path.join(dir, item.file), 'utf-8');
      const parsed = TopicBankParserService.parseSubjectMarkdown(raw, item.file);
      expect(parsed).toHaveLength(10);
      expect(parsed[0].moduleId).toBe(`${item.code}-M01`);
      expect(parsed[0].references.length).toBeGreaterThanOrEqual(1);
      expect(parsed[0].references[0].pages).toMatch(/pp\./i);
      expect(parsed[0].sequence.length).toBeGreaterThanOrEqual(2);
      expect(parsed[0].masteryCheckpoint.length).toBeGreaterThan(10);
      // Confirm clean plain/Unicode formatting (no raw citation brackets or dollar LaTeX markers)
      expect(parsed[0].masteryCheckpoint).not.toMatch(/\[\d+/);
      expect(parsed[0].masteryCheckpoint).not.toContain('$');
    }

    // Verify History multi-unit & Textbook References parsing (HIS-M08 previously had 0 refs)
    const hisRaw = fs.readFileSync(path.join(dir, 'history.md'), 'utf-8');
    const hisParsed = TopicBankParserService.parseSubjectMarkdown(hisRaw, 'history.md');
    expect(hisParsed[7].moduleId).toBe('HIS-M08');
    expect(hisParsed[7].references.length).toBe(2);
    expect(hisParsed[9].moduleId).toBe('HIS-M10');
    expect(hisParsed[9].references.length).toBe(8);

    // Verify seeded MongoDB modules include all 8 subjects (including ENG curated JSON)
    const seededCount = await TopicModuleModel.countDocuments();
    expect(seededCount).toBe(80);
    const hisM08Db = await TopicModuleModel.findOne({ moduleId: 'HIS-M08' }).lean();
    expect(hisM08Db?.references[0]?.unitTitle).not.toMatch(/^Unit\s+\d+$/i);
    const engM01Db = await TopicModuleModel.findOne({ moduleId: 'ENG-M01' }).lean();
    expect(engM01Db?.references.length).toBe(4);
  });

  it('2. GET /api/v1/topics/program returns hasProgram: false and 0% baseline mastery for fresh student', async () => {
    const res = await request(app)
      .get('/api/v1/topics/program')
      .set('Authorization', `Bearer ${studentToken}`);

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data.hasProgram).toBe(false);
    expect(res.body.data.canGenerateToday).toBe(true);
    expect(res.body.data.program).toBeNull();

    const summaries = res.body.data.subjectSummaries;
    expect(Array.isArray(summaries)).toBe(true);
    expect(summaries.length).toBeGreaterThanOrEqual(4);
    for (const s of summaries) {
      expect(s.masteryPercentage).toBe(0);
      expect(s.completedModules).toBe(0);
    }
  });

  it('3. POST /api/v1/topics/program requires 1 rewarded ad, enforces 1-per-day limit, and persists AI program', async () => {
    const calibrationPayload = {
      tierId: 'competitive',
      targetScore: 495,
      weakSubjectCodes: ['PHY', 'MAT'],
      dailyMinutes: 90,
      peakWindow: 'Morning',
      prepStageId: 'reviewing',
    };

    // 3a. Direct generation without watching rewarded ad must fail with 403 AD_REQUIRED_FOR_AI_PLAN
    const noAdRes = await request(app)
      .post('/api/v1/topics/program')
      .set('Authorization', `Bearer ${studentToken}`)
      .send(calibrationPayload);

    expect(noAdRes.status).toBe(403);
    expect(noAdRes.body.error.code).toBe('AD_REQUIRED_FOR_AI_PLAN');

    // 3b. Watch & claim 1 rewarded ad for ai_study_plan
    const startAdRes = await request(app)
      .post('/api/v1/ads/session/start')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ rewardType: 'ai_study_plan', platform: 'android' });

    expect(startAdRes.status).toBe(201);
    const adSessionId = startAdRes.body.data.adSessionId;

    const claimAdRes = await request(app)
      .post('/api/v1/ads/reward/claim')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ adSessionId, rewardType: 'ai_study_plan' });

    expect(claimAdRes.status).toBe(200);
    expect(claimAdRes.body.data.aiStudyPlanUnlocked).toBe(true);

    // 3c. Now POST /api/v1/topics/program succeeds using the verified adSessionId
    const res = await request(app)
      .post('/api/v1/topics/program')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ ...calibrationPayload, adSessionId });

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data.hasProgram).toBe(true);

    const program = res.body.data.program;
    expect(program.stream).toBe('natural');
    expect(program.projectedScore).toBe(505);
    expect(program.diagnosticSummary).toContain('Physics');
    expect(program.subjectAllocations[0].subjectCode).toBe('PHY');
    expect(program.subjectAllocations[0].priorityRank).toBe(1);
    expect(program.dailyFocusTasks.length).toBe(4);
    expect(program.dailyFocusTasks[0].whereToRead).toContain('pp.');

    // Verify program persists on subsequent GET and daily limit updates
    const getRes = await request(app)
      .get('/api/v1/topics/program')
      .set('Authorization', `Bearer ${studentToken}`);

    expect(getRes.status).toBe(200);
    expect(getRes.body.data.hasProgram).toBe(true);
    expect(getRes.body.data.canGenerateToday).toBe(false);
    expect(getRes.body.data.nextGenerationAt).toBeTruthy();
    expect(getRes.body.data.program.calibration.targetScore).toBe(495);

    // Verify second generation attempt on the same day is blocked (429) without calling Gemini
    const repeatRes = await request(app)
      .post('/api/v1/topics/program')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({
        tierId: 'merit',
        targetScore: 550,
        weakSubjectCodes: ['MAT'],
        dailyMinutes: 120,
        peakWindow: 'Night',
        prepStageId: 'sprint',
      });

    expect(repeatRes.status).toBe(429);
    expect(repeatRes.body.success).toBe(false);
    expect(repeatRes.body.error.code).toBe('DAILY_PLAN_LIMIT_REACHED');
  });

  it('4. Adaptive planner builds countdown-aware schedule with exact MongoDB page references and zero Gemini calls', async () => {
    const matModules = await TopicModuleModel.find({ subjectCode: 'MAT' })
      .sort({ moduleNumber: 1 })
      .lean();
    expect(matModules.length).toBe(10);

    const fetchSpy = vi.spyOn(globalThis, 'fetch');

    try {
      const program = await GeminiPlannerService.generateStudyProgram({
        stream: 'natural',
        grade: 12,
        calibration: {
          tierId: 'merit',
          targetScore: 545,
          weakSubjectCodes: ['MAT'],
          dailyMinutes: 150,
          peakWindow: 'Morning',
          prepStageId: 'sprint',
        },
        modules: matModules as any,
        completedUnitCodes: [],
        completedModuleIds: [],
      });

      expect(program.generatedBy).toBe('adaptive');
      expect(program.remainingDays).toBeGreaterThanOrEqual(1);
      expect(program.remainingWeeks).toBeGreaterThanOrEqual(1);
      expect(program.examTargetDate).toBeTruthy();
      expect(program.phaseTimeline?.length).toBe(3);
      expect(program.recommendedModulesPerWeek).toBeGreaterThanOrEqual(1);
      expect(program.diagnosticSummary).toContain('days left until EUEE');
      expect(program.dailyFocusTasks[0].whereToRead).toContain('G');
      expect(program.dailyFocusTasks[0].whereToRead).toContain('pp.');
      expect(fetchSpy).not.toHaveBeenCalled();
    } finally {
      fetchSpy.mockRestore();
      GeminiPlannerService.resetRuntimeState();
    }
  });

  it('5. GET /api/v1/topics/subjects/MAT/modules returns 10 sequential cross-grade modules with reading refs', async () => {
    const res = await request(app)
      .get('/api/v1/topics/subjects/MAT/modules')
      .set('Authorization', `Bearer ${studentToken}`);

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data).toHaveLength(10);

    const mod1 = res.body.data[0];
    expect(mod1.moduleId).toBe('MAT-M01');
    expect(mod1.progressPercentage).toBe(0);
    expect(mod1.isCompleted).toBe(false);
    expect(mod1.references[0].unitCode).toBe('MAT-G09-U01');
    expect(mod1.references[0].pages).toContain('1–26');

    // Slug form ('mathematics') also resolves cleanly to MAT modules
    const slugRes = await request(app)
      .get('/api/v1/topics/subjects/mathematics/modules')
      .set('Authorization', `Bearer ${studentToken}`);

    expect(slugRes.status).toBe(200);
    expect(slugRes.body.data).toHaveLength(10);
    expect(slugRes.body.data[0].moduleId).toBe('MAT-M01');
  });

  it('6. POST /api/v1/topics/modules/:moduleId/progress persists step & module completion from 0% to 100%', async () => {
    // 1. Toggle step 1 complete
    const stepRes = await request(app)
      .post('/api/v1/topics/modules/MAT-M01/progress')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ stepNumber: 1, stepCompleted: true });

    expect(stepRes.status).toBe(200);
    expect(stepRes.body.data.completedSteps).toContain(1);
    expect(stepRes.body.data.progressPercentage).toBeGreaterThan(0);
    expect(stepRes.body.data.isCompleted).toBe(false);

    // 2. Mark entire module mastered
    const completeRes = await request(app)
      .post('/api/v1/topics/modules/MAT-M01/progress')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ isCompleted: true });

    expect(completeRes.status).toBe(200);
    expect(completeRes.body.data.isCompleted).toBe(true);
    expect(completeRes.body.data.progressPercentage).toBe(100);
    expect(completeRes.body.data.subjectMasteryPercentage).toBe(10); // 1 of 10 MAT modules = 10%

    // 3. Confirm persistence in GET /api/v1/topics/program
    const overviewRes = await request(app)
      .get('/api/v1/topics/program')
      .set('Authorization', `Bearer ${studentToken}`);

    const matSummary = overviewRes.body.data.subjectSummaries.find(
      (s: any) => s.subjectCode === 'MAT'
    );
    expect(matSummary.completedModules).toBe(1);
    expect(matSummary.masteryPercentage).toBe(10);

    // 4. Unmark module resets back to 0%
    const unmarkRes = await request(app)
      .post('/api/v1/topics/modules/MAT-M01/progress')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ isCompleted: false });

    expect(unmarkRes.status).toBe(200);
    expect(unmarkRes.body.data.isCompleted).toBe(false);
    expect(unmarkRes.body.data.progressPercentage).toBe(0);
    expect(unmarkRes.body.data.subjectMasteryPercentage).toBe(0);
  });

  it('7. Unified unit mastery syncs bidirectionally between Topic Modules and Study Screen units', async () => {
    // 7a. Mark MAT-G09-U01 mastered from inside module MAT-M01
    const masteryRes = await request(app)
      .post('/api/v1/topics/units/MAT-G09-U01/mastery')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ completed: true, moduleId: 'MAT-M01' });

    expect(masteryRes.status).toBe(200);
    expect(masteryRes.body.data.unitCode).toBe('MAT-G09-U01');
    expect(masteryRes.body.data.isStudyCompleted).toBe(true);
    expect(masteryRes.body.data.syncedStepNumbers.length).toBeGreaterThanOrEqual(1);
    expect(masteryRes.body.data.updatedModule?.progressPercentage).toBeGreaterThan(0);

    // 7b. Study Screen curriculum endpoint immediately reflects MAT-G09-U01 completed & exam unlocked
    const studyUnitsRes = await request(app)
      .get('/api/v1/curriculum/units?grade=9&subject=MAT')
      .set('Authorization', `Bearer ${studentToken}`);

    expect(studyUnitsRes.status).toBe(200);
    const matU1 = studyUnitsRes.body.data.find((u: any) => u.code === 'MAT-G09-U01');
    expect(matU1).toBeDefined();
    expect(matU1.isStudyCompleted).toBe(true);
    expect(matU1.isExamUnlocked).toBe(true);

    // 7c. Topic Modules endpoint immediately reflects MAT-G09-U01 isUnitCompleted: true
    const matModsRes = await request(app)
      .get('/api/v1/topics/subjects/MAT/modules')
      .set('Authorization', `Bearer ${studentToken}`);
    expect(matModsRes.status).toBe(200);
    const m1Ref1 = matModsRes.body.data[0].references.find(
      (r: any) => r.unitCode === 'MAT-G09-U01'
    );
    expect(m1Ref1?.isUnitCompleted).toBe(true);

    // 7d. Reverse check: completing PHY-G09-U01 on Study Screen reflects in PHY topic modules
    const studyCompleteRes = await request(app)
      .post('/api/v1/study/units/PHY-G09-U01/complete')
      .set('Authorization', `Bearer ${studentToken}`);
    expect(studyCompleteRes.status).toBe(200);

    const phyModsRes = await request(app)
      .get('/api/v1/topics/subjects/PHY/modules')
      .set('Authorization', `Bearer ${studentToken}`);
    expect(phyModsRes.status).toBe(200);
    const phyRef = phyModsRes.body.data[0].references.find(
      (r: any) => r.unitCode === 'PHY-G09-U01'
    );
    expect(phyRef?.isUnitCompleted).toBe(true);

    // 7e. Legacy Grade 9 Physics topic-bank reference (PHY-G09-U06) also saves cleanly without 404
    const g9U6Res = await request(app)
      .post('/api/v1/topics/units/PHY-G09-U06/mastery')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ completed: true });
    expect(g9U6Res.status).toBe(200);
    expect(g9U6Res.body.data.isStudyCompleted).toBe(true);

    // 7f. Unknown non-existent unit code rejects cleanly with 404
    const unknownRes = await request(app)
      .post('/api/v1/topics/units/FAKE-G99-U99/mastery')
      .set('Authorization', `Bearer ${studentToken}`)
      .send({ completed: true });
    expect(unknownRes.status).toBe(404);
  });

  it('8. Adaptive planner scales pacing by countdown horizon & weak assessments without external API calls', async () => {
    const allNaturalModules = await TopicModuleModel.find({
      streamCategory: { $in: ['common', 'natural'] },
    })
      .sort({ subjectCode: 1, moduleNumber: 1 })
      .lean();
    expect(allNaturalModules.length).toBeGreaterThanOrEqual(40);

    const fetchSpy = vi.spyOn(globalThis, 'fetch');

    try {
      const baseCalibration = {
        tierId: 'competitive' as const,
        targetScore: 495,
        weakSubjectCodes: ['PHY', 'CHE'],
        dailyMinutes: 90,
        peakWindow: 'Morning' as const,
        prepStageId: 'reviewing' as const,
      };

      // 8a. Weak assessment unit floats that module to top of PHY schedule
      const weakUnitPlan = await GeminiPlannerService.generateStudyProgram({
        stream: 'natural',
        grade: 12,
        calibration: baseCalibration,
        modules: allNaturalModules as any,
        completedUnitCodes: [],
        weakAssessmentUnits: [{ unitCode: 'PHY-G11-U04', bestPercentage: 40 }],
        completedModuleIds: [],
        now: new Date('2026-04-01T09:00:00.000Z'), // 68 days before June 8
      });

      expect(weakUnitPlan.generatedBy).toBe('adaptive');
      expect(weakUnitPlan.remainingDays).toBe(68);
      expect(weakUnitPlan.intensityLabel).toBe('Accelerated Bridge');
      expect(weakUnitPlan.revisionBufferDays).toBe(14);
      expect(weakUnitPlan.dailyFocusTasks[0].priorityTag).toBe('Score Repair');
      expect(weakUnitPlan.dailyFocusTasks[0].coachingNote).toContain('PHY-G11-U04');

      // 8b. Tight 30-day sprint flips to High-Yield Sprint intensity and higher modules/week
      const sprintPlan = await GeminiPlannerService.generateStudyProgram({
        stream: 'natural',
        grade: 12,
        calibration: { ...baseCalibration, prepStageId: 'sprint' },
        modules: allNaturalModules as any,
        completedUnitCodes: [],
        completedModuleIds: [],
        now: new Date('2026-05-09T09:00:00.000Z'), // 30 days before June 8
      });

      expect(sprintPlan.remainingDays).toBe(30);
      expect(sprintPlan.intensityLabel).toBe('High-Yield Sprint');
      expect(sprintPlan.recommendedModulesPerWeek!).toBeGreaterThan(
        weakUnitPlan.recommendedModulesPerWeek!
      );
      expect(fetchSpy).not.toHaveBeenCalled();
    } finally {
      fetchSpy.mockRestore();
    }
  });
});
