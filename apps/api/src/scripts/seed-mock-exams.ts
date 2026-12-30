import fs from 'fs';
import path from 'path';
import dotenv from 'dotenv';
import mongoose from 'mongoose';
import { MockExamSeedFileSchema } from '@acedex/contracts';
import { MockExamModel } from '../modules/mock-exams/models/mock-exam.model';
import { MockExamAnswerKeyModel } from '../modules/mock-exams/models/mock-exam-answer-key.model';

dotenv.config({ path: path.resolve(__dirname, '../../.env') });

const MOCK_EXAMS_DIR = path.resolve(__dirname, '../../data/mock-exams');

function normalizeQuestionStem(text: string): string {
  return text.toLowerCase().replace(/\s+/g, ' ').replace(/[^\w$]/g, '').trim();
}

function collectJsonFiles(dir: string): string[] {
  const results: string[] = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      results.push(...collectJsonFiles(full));
    } else if (entry.isFile() && entry.name.toLowerCase().endsWith('.json')) {
      results.push(full);
    }
  }
  return results.sort();
}

async function seedMockExams() {
  if (!fs.existsSync(MOCK_EXAMS_DIR)) {
    fs.mkdirSync(MOCK_EXAMS_DIR, { recursive: true });
    console.log(`Created ${MOCK_EXAMS_DIR}. Drop NotebookLM *.json files here and re-run.`);
    return;
  }

  const files = collectJsonFiles(MOCK_EXAMS_DIR);

  if (files.length === 0) {
    console.log(`No JSON files found in ${MOCK_EXAMS_DIR}.`);
    return;
  }

  const mongoUri = process.env.MONGODB_URI || process.env.MONGO_URI;
  if (!mongoUri) {
    throw new Error('Missing MONGODB_URI in apps/api/.env');
  }
  await mongoose.connect(mongoUri);
  console.log(`Connected to MongoDB. Processing ${files.length} mock exam file(s)...`);

  // Track stems per subjectCode to warn about accidental duplicates across versions
  const stemsBySubject = new Map<string, Map<string, string>>();
  let seededCount = 0;

  for (const filePath of files) {
    const file = path.relative(MOCK_EXAMS_DIR, filePath);
    const raw = JSON.parse(fs.readFileSync(filePath, 'utf8'));
    const parsed = MockExamSeedFileSchema.safeParse(raw);

    if (!parsed.success) {
      console.error(`INVALID [${file}]:`);
      for (const issue of parsed.error.issues) {
        console.error(`  - ${issue.path.join('.')}: ${issue.message}`);
      }
      process.exitCode = 1;
      continue;
    }

    const data = parsed.data;
    const examCode = data.examCode.toUpperCase().trim();
    const subjectCode = data.subjectCode.toUpperCase().trim();

    // Check cross-version duplicate question stems
    const seenStems = stemsBySubject.get(subjectCode) ?? new Map<string, string>();
    let dupWarnings = 0;
    for (const q of data.questions) {
      const stem = normalizeQuestionStem(q.question);
      if (stem.length >= 16) {
        const prev = seenStems.get(stem);
        if (prev && prev !== examCode) {
          dupWarnings++;
          console.warn(
            `  [WARN] Possible duplicate question in ${examCode} Q${q.number} (already seen in ${prev})`
          );
        } else {
          seenStems.set(stem, examCode);
        }
      }
    }
    stemsBySubject.set(subjectCode, seenStems);

    // Compute exact difficultyProfile if missing
    const profile = data.difficultyProfile ?? {
      easy: data.questions.filter((q) => q.difficulty === 'easy').length,
      medium: data.questions.filter((q) => q.difficulty === 'medium').length,
      challenging: data.questions.filter((q) => q.difficulty === 'challenging').length,
    };

    // Strip answers before storing public MockExam document
    const publicQuestions = data.questions.map((q) => ({
      number: q.number,
      externalId: q.externalId,
      sectionId: q.sectionId ?? null,
      unitTopic: q.unitTopic ?? '',
      difficulty: q.difficulty,
      question: q.question,
      options: q.options,
      sourceReference: q.sourceReference ?? '',
    }));

    const exam = await MockExamModel.findOneAndUpdate(
      { examCode },
      {
        $set: {
          examCode,
          subjectCode,
          subjectName: data.subjectName,
          streamCategory: data.streamCategory,
          title: data.title,
          versionNumber: data.versionNumber,
          durationMinutes: data.durationMinutes,
          totalQuestions: data.totalQuestions,
          difficultyProfile: profile,
          instructions: data.instructions ?? [],
          sections: data.sections ?? [],
          questions: publicQuestions,
          isPublished: true,
        },
      },
      { upsert: true, new: true }
    );

    // Sync answer keys cleanly
    await MockExamAnswerKeyModel.deleteMany({ examId: exam._id });
    await MockExamAnswerKeyModel.insertMany(
      data.questions.map((q) => ({
        examId: exam._id,
        examCode,
        externalId: q.externalId,
        correctOptionId: q.correctOptionId,
        explanation: q.explanation,
      }))
    );

    console.log(
      `SEEDED ${examCode} (${data.totalQuestions} Qs, ${data.durationMinutes}m, ` +
        `E:${profile.easy}/M:${profile.medium}/C:${profile.challenging}` +
        `${dupWarnings > 0 ? `, ${dupWarnings} dup warning(s)` : ''})`
    );
    seededCount++;
  }

  await mongoose.disconnect();
  console.log(`Done. Seeded ${seededCount}/${files.length} mock exam file(s).`);
}

seedMockExams().catch(async (err) => {
  console.error('SEED_MOCK_EXAMS_FAILED:', err);
  try {
    await mongoose.disconnect();
  } catch {}
  process.exit(1);
});
