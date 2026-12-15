'use client';

import React, { useState } from 'react';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { SiteNavbar } from '../components/layout/SiteNavbar';
import { SiteFooter } from '../components/layout/SiteFooter';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  QrCodeIcon,
  ArrowRight01Icon,
  BookOpen01Icon,
  CheckmarkCircle02Icon,
  AiSparklesIcon,
  ShieldCheckIcon,
  Mortarboard02Icon,
  Atom01Icon,
} from '@hugeicons/core-free-icons';

const PILLARS = [
  {
    icon: BookOpen01Icon,
    title: 'Grades 9–12 Curriculum',
    body: 'Unit-by-unit quick notes, core formulas, and exam-focused summaries mapped directly to Ethiopian secondary syllabi.',
  },
  {
    icon: CheckmarkCircle02Icon,
    title: 'EUEE Practice Assessments',
    body: 'Timed unit quizzes with instant answer explanations, accuracy analytics, and topic mastery tracking.',
  },
  {
    icon: AiSparklesIcon,
    title: 'Adaptive Study Plans',
    body: 'Daily schedules calibrated to your remaining exam countdown, stream subjects, and study target.',
  },
  {
    icon: ShieldCheckIcon,
    title: 'Verifiable Digital Pass',
    body: 'Every student receives a unique Candidate ID and scannable QR credential verified directly against Acedex.',
  },
];

const NATURAL_SUBJECTS = [
  'Physics',
  'Mathematics',
  'Chemistry',
  'Biology',
  'English',
  'Aptitude',
];

const SOCIAL_SUBJECTS = [
  'History',
  'Geography',
  'Economics',
  'Social Mathematics',
  'English',
  'Aptitude',
];

export default function HomePage() {
  const router = useRouter();
  const [candidateInput, setCandidateInput] = useState('');

  const handleVerifySubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const cleaned = candidateInput.trim().toUpperCase();
    if (!cleaned) {
      router.push('/verify');
      return;
    }
    router.push(`/verify/${encodeURIComponent(cleaned)}`);
  };

  return (
    <div className="min-h-screen flex flex-col">
      <SiteNavbar />

      <main className="flex-1">
        {/* Hero Section */}
        <section className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 pt-12 pb-16 sm:pt-20 sm:pb-24">
          <div className="grid grid-cols-1 lg:grid-cols-12 gap-10 lg:gap-12 items-center">
            <div className="lg:col-span-7 space-y-6">
              <div className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-[#E5F0E7] dark:bg-[#123121] border border-[#DFE5DF] dark:border-[#1F3428] text-[12px] font-semibold text-[#036D3D] dark:text-[#4ADE80]">
                <HugeiconsIcon icon={Mortarboard02Icon} size={15} strokeWidth={2} />
                <span>Ethiopian Grades 9–12 &amp; EUEE Platform</span>
              </div>

              <h1 className="font-display text-[36px] sm:text-[48px] lg:text-[52px] font-extrabold tracking-[-0.035em] leading-[1.08] text-[#111C16] dark:text-[#F2F6F3]">
                Structured mastery for the{' '}
                <span className="text-[#036D3D] dark:text-[#4ADE80]">EUEE</span>.
              </h1>

              <p className="text-[16px] sm:text-[17px] leading-relaxed text-[#5D665D] dark:text-[#93A89B] max-w-2xl">
                Acedex brings together Ethiopian high school curriculum units,
                concise quick notes, adaptive study planning, offline exam practice,
                and verifiable digital student passes in one clean experience.
              </p>

              {/* Inline Candidate Pass Quick Lookup */}
              <form
                onSubmit={handleVerifySubmit}
                className="flex flex-col sm:flex-row items-stretch sm:items-center gap-2.5 max-w-xl pt-1"
              >
                <div className="flex-1 flex items-center gap-2.5 px-3.5 h-12 rounded-full bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] focus-within:border-[#036D3D] dark:focus-within:border-[#4ADE80] transition-colors">
                  <HugeiconsIcon
                    icon={QrCodeIcon}
                    size={17}
                    strokeWidth={2}
                    className="text-[#5D665D] dark:text-[#93A89B] shrink-0"
                  />
                  <input
                    type="text"
                    value={candidateInput}
                    onChange={(e) => setCandidateInput(e.target.value.toUpperCase())}
                    placeholder="Enter Candidate ID (e.g. ACX-26-1194)"
                    aria-label="Candidate ID"
                    className="w-full bg-transparent text-[14px] font-mono font-medium text-[#111C16] dark:text-[#F2F6F3] placeholder:font-sans placeholder:text-[#5D665D]/70 dark:placeholder:text-[#93A89B]/60 focus:outline-none"
                  />
                </div>
                <button
                  type="submit"
                  className="h-12 px-6 rounded-full bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] dark:hover:bg-[#0C9C5B] text-[#F4FDF7] text-[14px] font-semibold inline-flex items-center justify-center gap-2 transition-colors cursor-pointer shrink-0"
                >
                  <span>Verify Pass</span>
                  <HugeiconsIcon icon={ArrowRight01Icon} size={15} strokeWidth={2.2} />
                </button>
              </form>

              <div className="flex flex-wrap items-center gap-5 pt-1 text-[13px] font-semibold">
                <Link
                  href="/about"
                  className="text-[#111C16] dark:text-[#F2F6F3] hover:text-[#036D3D] dark:hover:text-[#4ADE80] transition-colors inline-flex items-center gap-1"
                >
                  <span>Explore Platform</span>
                  <HugeiconsIcon icon={ArrowRight01Icon} size={14} strokeWidth={2} />
                </Link>
                <Link
                  href="/portal"
                  className="text-[#5D665D] dark:text-[#93A89B] hover:text-[#111C16] dark:hover:text-[#F2F6F3] transition-colors"
                >
                  Contributor &amp; Admin Portal
                </Link>
              </div>
            </div>

            {/* Platform Summary Card */}
            <div className="lg:col-span-5">
              <div className="rounded-[24px] bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] p-6 sm:p-7 space-y-5">
                <div className="flex items-center justify-between">
                  <div className="flex items-center gap-2.5">
                    <img
                      src="/images/acedex-logo.png"
                      alt="Acedex"
                      className="w-8 h-8 rounded-[9px] object-contain"
                    />
                    <span className="font-display font-bold text-[15px] text-[#111C16] dark:text-[#F2F6F3]">
                      Acedex Ecosystem
                    </span>
                  </div>
                  <span className="px-2.5 py-1 rounded-full bg-[#E5F0E7] dark:bg-[#123121] text-[11px] font-bold text-[#036D3D] dark:text-[#4ADE80]">
                    Grades 9–12
                  </span>
                </div>

                <div className="divide-y divide-[#DFE5DF] dark:divide-[#1F3428] border-y border-[#DFE5DF] dark:border-[#1F3428]">
                  <div className="py-3.5 flex items-center justify-between">
                    <span className="text-[13px] text-[#5D665D] dark:text-[#93A89B]">
                      Core Subjects
                    </span>
                    <span className="text-[13.5px] font-bold text-[#111C16] dark:text-[#F2F6F3]">
                      8 National Subjects
                    </span>
                  </div>
                  <div className="py-3.5 flex items-center justify-between">
                    <span className="text-[13px] text-[#5D665D] dark:text-[#93A89B]">
                      Streams Supported
                    </span>
                    <span className="text-[13.5px] font-bold text-[#111C16] dark:text-[#F2F6F3]">
                      Natural &amp; Social Science
                    </span>
                  </div>
                  <div className="py-3.5 flex items-center justify-between">
                    <span className="text-[13px] text-[#5D665D] dark:text-[#93A89B]">
                      Offline Capability
                    </span>
                    <span className="text-[13.5px] font-bold text-[#111C16] dark:text-[#F2F6F3]">
                      Cached Notes &amp; Practice
                    </span>
                  </div>
                  <div className="py-3.5 flex items-center justify-between">
                    <span className="text-[13px] text-[#5D665D] dark:text-[#93A89B]">
                      Digital Pass QR
                    </span>
                    <span className="text-[13.5px] font-bold text-[#036D3D] dark:text-[#4ADE80]">
                      Instant Web Verification
                    </span>
                  </div>
                </div>

                <Link
                  href="/verify"
                  className="w-full h-11 rounded-full border border-[#DFE5DF] dark:border-[#1F3428] bg-[#EEF1EC]/60 dark:bg-[#16261E] hover:bg-[#E5F0E7] dark:hover:bg-[#123121] text-[13px] font-semibold text-[#111C16] dark:text-[#F2F6F3] flex items-center justify-center gap-2 transition-colors"
                >
                  <HugeiconsIcon icon={QrCodeIcon} size={15} strokeWidth={2} />
                  <span>Open Credential Verifier</span>
                </Link>
              </div>
            </div>
          </div>
        </section>

        {/* Core Platform Pillars */}
        <section className="border-t border-[#DFE5DF] dark:border-[#1F3428] bg-[#EEF1EC]/45 dark:bg-[#0F1A14]/45 py-16 sm:py-20">
          <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8">
            <div className="max-w-2xl mb-10">
              <h2 className="font-display text-[26px] sm:text-[32px] font-extrabold tracking-[-0.025em] text-[#111C16] dark:text-[#F2F6F3]">
                Built around how students actually revise
              </h2>
              <p className="mt-2.5 text-[15px] text-[#5D665D] dark:text-[#93A89B]">
                Every module focuses on clarity, speed on low-bandwidth connections,
                and measurable EUEE readiness.
              </p>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-5">
              {PILLARS.map((item) => (
                <div
                  key={item.title}
                  className="rounded-[20px] bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] p-5 flex flex-col gap-3"
                >
                  <div className="w-10 h-10 rounded-[12px] bg-[#E5F0E7] dark:bg-[#123121] border border-[#DFE5DF] dark:border-[#1F3428] flex items-center justify-center text-[#036D3D] dark:text-[#4ADE80]">
                    <HugeiconsIcon icon={item.icon} size={20} strokeWidth={1.9} />
                  </div>
                  <h3 className="text-[15.5px] font-bold text-[#111C16] dark:text-[#F2F6F3]">
                    {item.title}
                  </h3>
                  <p className="text-[13.5px] leading-relaxed text-[#5D665D] dark:text-[#93A89B]">
                    {item.body}
                  </p>
                </div>
              ))}
            </div>
          </div>
        </section>

        {/* Curriculum Streams Coverage */}
        <section className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 py-16 sm:py-20">
          <div className="max-w-2xl mb-10">
            <h2 className="font-display text-[26px] sm:text-[32px] font-extrabold tracking-[-0.025em] text-[#111C16] dark:text-[#F2F6F3]">
              Complete stream alignment
            </h2>
            <p className="mt-2.5 text-[15px] text-[#5D665D] dark:text-[#93A89B]">
              Students select their grade (9–12) and academic stream during onboarding
              to receive tailored units, notes, and mock assessments.
            </p>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <div className="rounded-[22px] bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] p-6">
              <div className="flex items-center gap-2.5 mb-4">
                <div className="w-9 h-9 rounded-[10px] bg-[#E5F0E7] dark:bg-[#123121] flex items-center justify-center text-[#036D3D] dark:text-[#4ADE80]">
                  <HugeiconsIcon icon={Atom01Icon} size={18} strokeWidth={2} />
                </div>
                <h3 className="text-[17px] font-bold text-[#111C16] dark:text-[#F2F6F3]">
                  Natural Science Stream
                </h3>
              </div>
              <div className="flex flex-wrap gap-2">
                {NATURAL_SUBJECTS.map((subj) => (
                  <span
                    key={subj}
                    className="px-3 py-1.5 rounded-full bg-[#EEF1EC] dark:bg-[#16261E] border border-[#DFE5DF] dark:border-[#1F3428] text-[13px] font-semibold text-[#111C16] dark:text-[#F2F6F3]"
                  >
                    {subj}
                  </span>
                ))}
              </div>
            </div>

            <div className="rounded-[22px] bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] p-6">
              <div className="flex items-center gap-2.5 mb-4">
                <div className="w-9 h-9 rounded-[10px] bg-[#E5F0E7] dark:bg-[#123121] flex items-center justify-center text-[#036D3D] dark:text-[#4ADE80]">
                  <HugeiconsIcon icon={BookOpen01Icon} size={18} strokeWidth={2} />
                </div>
                <h3 className="text-[17px] font-bold text-[#111C16] dark:text-[#F2F6F3]">
                  Social Science Stream
                </h3>
              </div>
              <div className="flex flex-wrap gap-2">
                {SOCIAL_SUBJECTS.map((subj) => (
                  <span
                    key={subj}
                    className="px-3 py-1.5 rounded-full bg-[#EEF1EC] dark:bg-[#16261E] border border-[#DFE5DF] dark:border-[#1F3428] text-[13px] font-semibold text-[#111C16] dark:text-[#F2F6F3]"
                  >
                    {subj}
                  </span>
                ))}
              </div>
            </div>
          </div>
        </section>

        {/* Bottom CTA Band */}
        <section className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 pb-20">
          <div className="rounded-[24px] bg-[#E5F0E7] dark:bg-[#123121] border border-[#DFE5DF] dark:border-[#1F3428] p-7 sm:p-10 flex flex-col md:flex-row items-start md:items-center justify-between gap-6">
            <div className="max-w-xl">
              <h2 className="font-display text-[22px] sm:text-[26px] font-extrabold text-[#111C16] dark:text-[#F2F6F3]">
                Educator, contributor, or school partner?
              </h2>
              <p className="mt-2 text-[14.5px] text-[#5D665D] dark:text-[#93A89B]">
                Access the Curriculum Ingestion Portal to review questions and notes,
                or reach out to partner with Acedex for your students.
              </p>
            </div>
            <div className="flex flex-wrap items-center gap-3 shrink-0">
              <Link
                href="/portal"
                className="px-5 py-2.5 rounded-full bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] dark:hover:bg-[#0C9C5B] text-[#F4FDF7] text-[13.5px] font-semibold transition-colors"
              >
                Contributor Portal
              </Link>
              <Link
                href="/contact"
                className="px-5 py-2.5 rounded-full bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] text-[#111C16] dark:text-[#F2F6F3] text-[13.5px] font-semibold hover:bg-[#FCFBF8] dark:hover:bg-[#16261E] transition-colors"
              >
                Contact Team
              </Link>
            </div>
          </div>
        </section>
      </main>

      <SiteFooter />
    </div>
  );
}
