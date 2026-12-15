'use client';

import React, { useState } from 'react';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { SiteNavbar } from '../components/layout/SiteNavbar';
import { SiteFooter } from '../components/layout/SiteFooter';
import { BrandLogo } from '../components/ui/BrandLogo';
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
              <div className="inline-flex items-center gap-2 px-3.5 py-1.5 rounded-full bg-card border border-border text-[12px] font-semibold text-foreground">
                <HugeiconsIcon
                  icon={Mortarboard02Icon}
                  size={15}
                  strokeWidth={2}
                  className="text-[#036D3D] dark:text-[#34D399]"
                />
                <span>Ethiopian Grades 9–12 &amp; EUEE Platform</span>
              </div>

              <h1 className="font-display text-[36px] sm:text-[48px] lg:text-[52px] font-extrabold tracking-[-0.035em] leading-[1.08] text-foreground">
                Structured mastery for the{' '}
                <span className="text-[#036D3D] dark:text-[#34D399]">EUEE</span>.
              </h1>

              <p className="text-[16px] sm:text-[17px] leading-relaxed text-muted-foreground max-w-2xl">
                Acedex brings together Ethiopian high school curriculum units,
                concise quick notes, adaptive study planning, offline exam practice,
                and verifiable digital student passes in one clean experience.
              </p>

              {/* Inline Candidate Pass Quick Lookup */}
              <form
                onSubmit={handleVerifySubmit}
                className="flex flex-col sm:flex-row items-stretch sm:items-center gap-2.5 max-w-xl pt-1"
              >
                <div className="flex-1 flex items-center gap-2.5 px-3.5 h-12 rounded-full bg-card border border-border focus-within:border-[#036D3D] dark:focus-within:border-[#34D399] transition-colors">
                  <HugeiconsIcon
                    icon={QrCodeIcon}
                    size={17}
                    strokeWidth={2}
                    className="text-muted-foreground shrink-0"
                  />
                  <input
                    type="text"
                    value={candidateInput}
                    onChange={(e) => setCandidateInput(e.target.value.toUpperCase())}
                    placeholder="Enter Candidate ID (e.g. ACX-26-1194)"
                    aria-label="Candidate ID"
                    className="w-full bg-transparent text-[14px] font-mono font-medium text-foreground placeholder:font-sans placeholder:text-muted-foreground/70 focus:outline-none"
                  />
                </div>
                <button
                  type="submit"
                  className="h-12 px-6 rounded-full bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] dark:hover:bg-[#0C9C5B] text-white text-[14px] font-semibold inline-flex items-center justify-center gap-2 transition-colors cursor-pointer shrink-0"
                >
                  <span>Verify Pass</span>
                  <HugeiconsIcon icon={ArrowRight01Icon} size={15} strokeWidth={2.2} />
                </button>
              </form>

              <div className="flex flex-wrap items-center gap-5 pt-1 text-[13px] font-semibold">
                <Link
                  href="/about"
                  className="text-foreground hover:text-[#036D3D] dark:hover:text-[#34D399] transition-colors inline-flex items-center gap-1"
                >
                  <span>Explore Platform</span>
                  <HugeiconsIcon icon={ArrowRight01Icon} size={14} strokeWidth={2} />
                </Link>
                <Link
                  href="/portal"
                  className="text-muted-foreground hover:text-foreground transition-colors"
                >
                  Contributor &amp; Admin Portal
                </Link>
              </div>
            </div>

            {/* Platform Summary Card */}
            <div className="lg:col-span-5">
              <div className="rounded-[24px] bg-card border border-border p-6 sm:p-7 space-y-5">
                <div className="flex items-center justify-between">
                  <div className="flex items-center gap-2.5">
                    <BrandLogo className="w-8 h-8 rounded-[9px]" />
                    <span className="font-display font-bold text-[15px] text-foreground">
                      Acedex Ecosystem
                    </span>
                  </div>
                  <span className="px-2.5 py-1 rounded-full bg-secondary border border-border text-[11px] font-bold text-muted-foreground">
                    Grades 9–12
                  </span>
                </div>

                <div className="divide-y divide-border border-y border-border">
                  <div className="py-3.5 flex items-center justify-between">
                    <span className="text-[13px] text-muted-foreground">
                      Core Subjects
                    </span>
                    <span className="text-[13.5px] font-bold text-foreground">
                      8 National Subjects
                    </span>
                  </div>
                  <div className="py-3.5 flex items-center justify-between">
                    <span className="text-[13px] text-muted-foreground">
                      Streams Supported
                    </span>
                    <span className="text-[13.5px] font-bold text-foreground">
                      Natural &amp; Social Science
                    </span>
                  </div>
                  <div className="py-3.5 flex items-center justify-between">
                    <span className="text-[13px] text-muted-foreground">
                      Offline Capability
                    </span>
                    <span className="text-[13.5px] font-bold text-foreground">
                      Cached Notes &amp; Practice
                    </span>
                  </div>
                  <div className="py-3.5 flex items-center justify-between">
                    <span className="text-[13px] text-muted-foreground">
                      Digital Pass QR
                    </span>
                    <span className="text-[13.5px] font-bold text-[#036D3D] dark:text-[#34D399]">
                      Instant Web Verification
                    </span>
                  </div>
                </div>

                <Link
                  href="/verify"
                  className="w-full h-11 rounded-full border border-border bg-secondary hover:bg-[#E5E5EA] dark:hover:bg-[#3A3632] text-[13px] font-semibold text-foreground flex items-center justify-center gap-2 transition-colors"
                >
                  <HugeiconsIcon icon={QrCodeIcon} size={15} strokeWidth={2} />
                  <span>Open Credential Verifier</span>
                </Link>
              </div>
            </div>
          </div>
        </section>

        {/* Core Platform Pillars */}
        <section className="border-t border-border py-16 sm:py-20">
          <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8">
            <div className="max-w-2xl mb-10">
              <h2 className="font-display text-[26px] sm:text-[32px] font-extrabold tracking-[-0.025em] text-foreground">
                Built around how students actually revise
              </h2>
              <p className="mt-2.5 text-[15px] text-muted-foreground">
                Every module focuses on clarity, speed on low-bandwidth connections,
                and measurable EUEE readiness.
              </p>
            </div>

            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-5">
              {PILLARS.map((item) => (
                <div
                  key={item.title}
                  className="rounded-[20px] bg-card border border-border p-5 flex flex-col gap-3"
                >
                  <div className="w-10 h-10 rounded-[12px] bg-secondary border border-border flex items-center justify-center text-[#036D3D] dark:text-[#34D399]">
                    <HugeiconsIcon icon={item.icon} size={20} strokeWidth={1.9} />
                  </div>
                  <h3 className="text-[15.5px] font-bold text-foreground">
                    {item.title}
                  </h3>
                  <p className="text-[13.5px] leading-relaxed text-muted-foreground">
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
            <h2 className="font-display text-[26px] sm:text-[32px] font-extrabold tracking-[-0.025em] text-foreground">
              Complete stream alignment
            </h2>
            <p className="mt-2.5 text-[15px] text-muted-foreground">
              Students select their grade (9–12) and academic stream during onboarding
              to receive tailored units, notes, and mock assessments.
            </p>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <div className="rounded-[22px] bg-card border border-border p-6">
              <div className="flex items-center gap-2.5 mb-4">
                <div className="w-9 h-9 rounded-[10px] bg-secondary border border-border flex items-center justify-center text-[#036D3D] dark:text-[#34D399]">
                  <HugeiconsIcon icon={Atom01Icon} size={18} strokeWidth={2} />
                </div>
                <h3 className="text-[17px] font-bold text-foreground">
                  Natural Science Stream
                </h3>
              </div>
              <div className="flex flex-wrap gap-2">
                {NATURAL_SUBJECTS.map((subj) => (
                  <span
                    key={subj}
                    className="px-3 py-1.5 rounded-full bg-secondary border border-border text-[13px] font-semibold text-foreground"
                  >
                    {subj}
                  </span>
                ))}
              </div>
            </div>

            <div className="rounded-[22px] bg-card border border-border p-6">
              <div className="flex items-center gap-2.5 mb-4">
                <div className="w-9 h-9 rounded-[10px] bg-secondary border border-border flex items-center justify-center text-[#036D3D] dark:text-[#34D399]">
                  <HugeiconsIcon icon={BookOpen01Icon} size={18} strokeWidth={2} />
                </div>
                <h3 className="text-[17px] font-bold text-foreground">
                  Social Science Stream
                </h3>
              </div>
              <div className="flex flex-wrap gap-2">
                {SOCIAL_SUBJECTS.map((subj) => (
                  <span
                    key={subj}
                    className="px-3 py-1.5 rounded-full bg-secondary border border-border text-[13px] font-semibold text-foreground"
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
          <div className="rounded-[24px] bg-card border border-border p-7 sm:p-10 flex flex-col md:flex-row items-start md:items-center justify-between gap-6">
            <div className="max-w-xl">
              <h2 className="font-display text-[22px] sm:text-[26px] font-extrabold text-foreground">
                Educator, contributor, or school partner?
              </h2>
              <p className="mt-2 text-[14.5px] text-muted-foreground">
                Access the Curriculum Ingestion Portal to review questions and notes,
                or reach out to partner with Acedex for your students.
              </p>
            </div>
            <div className="flex flex-wrap items-center gap-3 shrink-0">
              <Link
                href="/portal"
                className="px-5 py-2.5 rounded-full bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] dark:hover:bg-[#0C9C5B] text-white text-[13.5px] font-semibold transition-colors"
              >
                Contributor Portal
              </Link>
              <Link
                href="/contact"
                className="px-5 py-2.5 rounded-full bg-secondary border border-border text-foreground text-[13.5px] font-semibold hover:bg-[#E5E5EA] dark:hover:bg-[#3A3632] transition-colors"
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
