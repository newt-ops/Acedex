import { Router } from 'express';
import { healthRoutes } from '../modules/health/health.routes';
import { authRoutes } from '../modules/auth/auth.routes';
import { curriculumRoutes } from '../modules/curriculum/curriculum.routes';
import assessmentRoutes from '../modules/assessments/assessment.routes';
import progressRoutes from '../modules/progress/progress.routes';
import { studyRoutes } from '../modules/study/study.routes';
import topicsRoutes from '../modules/topics/topics.routes';
import { adsRoutes } from '../modules/ads/ads.routes';
import { economyRoutes } from '../modules/economy/economy.routes';
import adminRoutes from '../modules/admin/admin.routes';
import { collectorRoutes } from '../modules/collector/collector.routes';
import notesCollectorRoutes from '../modules/notes-collector/notes-collector.routes';
import { verifyRoutes } from '../modules/verify/verify.routes';
import { mediaRoutes } from '../modules/media/media.routes';
import { storeRoutes } from '../modules/store/store.routes';
import challengeRoutes from '../modules/challenges/challenge.routes';
import mockExamsRoutes from '../modules/mock-exams/mock-exams.routes';
import { creditsRoutes } from '../modules/credits/credits.routes';
import { avatarPresetsRoutes } from '../modules/avatar-presets/avatar-presets.routes';
import { learningRoutes } from '../modules/learning/learning.routes';
import { bootstrapRoutes } from '../modules/bootstrap/bootstrap.routes';

const router = Router();

// Health and Diagnostics
router.use('/health', healthRoutes);

// Authentication & Identity
router.use('/auth', authRoutes);

// Curriculum & Question Bank
router.use('/curriculum', curriculumRoutes);

// Assessments & Scoring
router.use('/assessments', assessmentRoutes);

// Study Management & Unit Tracking
router.use('/study', studyRoutes);

// AI Cross-Grade Topic Study & Gemini Planner
router.use('/topics', topicsRoutes);

// Student Progress & Analytics
router.use('/progress', progressRoutes);

// Rewarded Ads & Monetization
router.use('/ads', adsRoutes);

// Ace Coins Economy & Rewards Store
router.use('/economy', economyRoutes);

// Administration & Management (Protected with RBAC)
router.use('/admin', adminRoutes);

// Temporary Subject Question Collector & Exporter
router.use('/collector', collectorRoutes);

// Quick Notes Collector & Ingestion Portal
router.use('/notes-collector', notesCollectorRoutes);

// Public QR Candidate Verification
router.use('/verify', verifyRoutes);

// Media & Cloudflare R2 Asset Storage
router.use('/media', mediaRoutes);

// Public Acedex App Store & Mobile Update Check
router.use('/store', storeRoutes);

// 30/60/90/Custom-Day Study Challenges & Calendar
router.use('/challenges', challengeRoutes);

// Mock Exams & Print-Ready EUEE Booklets
router.use('/mock-exams', mockExamsRoutes);

// Public Team & Beta Tester Credits
router.use('/credits', creditsRoutes);

// Public Gender-Scoped Profile Avatar Presets (Apple Memojis)
router.use('/avatar-presets', avatarPresetsRoutes);

// Single round-trip cold-start bootstrap for Home
router.use('/bootstrap', bootstrapRoutes);

// AcedexCore Learning Algorithm (Next-Best-Action, Spaced Review, Adaptive Drill)
router.use('/learning', learningRoutes);

export const v1Routes = router;
