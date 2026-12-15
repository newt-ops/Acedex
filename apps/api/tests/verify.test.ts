import { describe, it, expect, beforeAll, afterAll } from 'vitest';
import request from 'supertest';
import { createApp } from '../src/app';
import { connectDatabase, disconnectDatabase } from '../src/config/database';
import { UserModel } from '../src/modules/users/user.model';
import { StudentProgressModel } from '../src/modules/progress/models/student-progress.model';

describe('Public QR Candidate Verification API', () => {
  const app = createApp();
  const testAcedexId = 'ACX-26-VRFY';
  const testPhone = '+251911888777';

  beforeAll(async () => {
    await connectDatabase();
    await UserModel.deleteMany({ acedexId: testAcedexId });

    const user = await UserModel.create({
      acedexId: testAcedexId,
      phone: testPhone,
      displayName: 'Hanna Tesfaye',
      gender: 'female',
      grade: 12,
      stream: 'natural',
      role: 'student',
      status: 'active',
      authProvider: 'phone',
    });

    await StudentProgressModel.deleteMany({ userId: user._id });
    await StudentProgressModel.create({
      userId: user._id,
      overallStats: {
        totalAssessmentsTaken: 4,
        totalAssessmentsPassed: 3,
        averageScore: 86,
        totalTimeSpentSeconds: 5400,
      },
      streak: {
        currentStreak: 5,
        longestStreak: 7,
      },
    });
  });

  afterAll(async () => {
    const user = await UserModel.findOne({ acedexId: testAcedexId });
    if (user) {
      await StudentProgressModel.deleteMany({ userId: user._id });
    }
    await UserModel.deleteMany({ acedexId: testAcedexId });
    await disconnectDatabase();
  });

  it('GET /api/v1/verify/:acedexId returns verified public fields without leaking phone or PIN', async () => {
    const res = await request(app).get('/api/v1/verify/acx-26-vrfy');

    expect(res.status).toBe(200);
    expect(res.body.success).toBe(true);
    expect(res.body.data).toMatchObject({
      acedexId: testAcedexId,
      displayName: 'Hanna Tesfaye',
      grade: 12,
      stream: 'natural',
      gender: 'female',
      status: 'active',
      verified: true,
    });
    expect(res.body.data.progress).toMatchObject({
      totalStudyMinutes: 90,
      assessmentsPassed: 3,
      averageScore: 86,
      currentStreak: 5,
    });

    // Strict privacy check
    expect(res.body.data.phone).toBeUndefined();
    expect(res.body.data.email).toBeUndefined();
    expect(res.body.data.pinHash).toBeUndefined();
    expect(res.body.data._id).toBeUndefined();
  });

  it('GET /api/v1/verify/:acedexId returns 404 for unknown candidate ID', async () => {
    const res = await request(app).get('/api/v1/verify/ACX-26-NOPE99');

    expect(res.status).toBe(404);
    expect(res.body.success).toBe(false);
  });
});
