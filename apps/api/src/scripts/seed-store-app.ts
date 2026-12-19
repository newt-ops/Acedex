import { connectDatabase, disconnectDatabase } from '../config/database';
import { StoreAppModel } from '../modules/store/models/store-app.model';

async function main() {
  await connectDatabase();

  const existing = await StoreAppModel.findOne({ slug: 'acedex' });
  if (existing) {
    console.log(`Store app 'acedex' already exists (id=${existing._id.toString()}).`);
    await disconnectDatabase();
    process.exit(0);
  }

  const created = await StoreAppModel.create({
    slug: 'acedex',
    name: 'Acedex Study',
    shortDescription: 'Ethiopian Grades 9–12 & EUEE offline study companion.',
    fullDescription:
      'Prepare for the Ethiopian University Entrance Examination (EUEE) with structured syllabus units, quick notes with rendered math formulas, interactive unit assessments, daily study plans, AI-guided cross-grade modules, and verifiable digital credentials — built to work smoothly offline.',
    packageName: 'com.aymen.acedex',
    category: 'Education',
    developerName: 'Acedex',
    supportEmail: 'support@acedex.edu.et',
    privacyUrl: 'https://acedex.vercel.app/privacy',
    termsUrl: 'https://acedex.vercel.app/terms',
    websiteUrl: 'https://acedex.vercel.app',
    tags: ['EUEE', 'Education', 'Offline', 'Grades 9-12', 'Ethiopia'],
    minAndroidSdk: 24,
    status: 'published',
    isFeatured: true,
  });

  console.log(`Seeded store app '${created.slug}' (id=${created._id.toString()}).`);
  await disconnectDatabase();
  process.exit(0);
}

main().catch((err) => {
  console.error('Seed failed:', err);
  process.exit(1);
});
