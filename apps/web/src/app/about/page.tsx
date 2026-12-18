import React from 'react';
import Link from 'next/link';
import { SiteNavbar } from '../../components/layout/SiteNavbar';
import { SiteFooter } from '../../components/layout/SiteFooter';
import { TeamContributorsDeck } from '../../components/about/TeamContributorsDeck';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  BookOpen01Icon,
  ShieldCheckIcon,
  Mortarboard02Icon,
  CheckmarkCircle02Icon,
} from '@hugeicons/core-free-icons';

const VALUES = [
  {
    icon: BookOpen01Icon,
    title: 'Curriculum Fidelity',
    body: 'Content is structured unit by unit around Ethiopian Ministry of Education textbooks for Grades 9 through 12 across both Natural and Social Science streams.',
  },
  {
    icon: Mortarboard02Icon,
    title: 'Focused EUEE Practice',
    body: 'Instead of unorganized PDF dumps, students study concise topic summaries, work through unit assessments, and monitor readiness on a 600-point scale.',
  },
  {
    icon: ShieldCheckIcon,
    title: 'Offline-Resilient Design',
    body: 'Cached notes, local PIN protection, and lightweight sync allow students to keep revising even when mobile connectivity drops.',
  },
  {
    icon: CheckmarkCircle02Icon,
    title: 'Verifiable Credentials',
    body: 'Each account receives a unique ACX candidate identifier backed by live web QR verification without exposing private phone numbers or credentials.',
  },
];

export default function AboutPage() {
  return (
    <div className="min-h-screen flex flex-col">
      <SiteNavbar />

      <main className="flex-1">
        <section className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 pt-12 pb-10 sm:pt-16">
          <h1 className="font-display text-[32px] sm:text-[42px] font-extrabold tracking-[-0.03em] text-foreground">
            About Acedex
          </h1>
          <p className="mt-4 text-[16px] leading-relaxed text-muted-foreground">
            Acedex is an Ethiopian study management and assessment platform built
            to help high school students prepare systematically for the Ethiopian
            University Entrance Examination (EUEE).
          </p>
        </section>

        <section className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 pb-14">
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-5">
            {VALUES.map((item) => (
              <div
                key={item.title}
                className="rounded-[20px] bg-card border border-border p-6 space-y-3"
              >
                <div className="w-10 h-10 rounded-[12px] bg-secondary border border-border flex items-center justify-center text-[#036D3D] dark:text-[#34D399]">
                  <HugeiconsIcon icon={item.icon} size={20} strokeWidth={1.9} />
                </div>
                <h2 className="text-[16px] font-bold text-foreground">
                  {item.title}
                </h2>
                <p className="text-[14px] leading-relaxed text-muted-foreground">
                  {item.body}
                </p>
              </div>
            ))}
          </div>
        </section>

        <TeamContributorsDeck />

        <section className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 pb-20">
          <div className="rounded-[22px] bg-card border border-border p-6 sm:p-8 flex flex-col sm:flex-row items-start sm:items-center justify-between gap-5">
            <div>
              <h2 className="font-display text-[20px] font-extrabold text-foreground">
                Check a student credential or collaborate with us
              </h2>
              <p className="mt-1.5 text-[14px] text-muted-foreground">
                Verify any Acedex Candidate ID live on the web or message our team.
              </p>
            </div>
            <div className="flex flex-wrap gap-3 shrink-0">
              <Link
                href="/verify"
                className="px-5 py-2.5 rounded-full bg-[#036D3D] dark:bg-[#0A874E] text-white text-[13.5px] font-semibold"
              >
                Verify Pass
              </Link>
              <Link
                href="/contact"
                className="px-5 py-2.5 rounded-full bg-secondary border border-border text-foreground text-[13.5px] font-semibold hover:bg-[#E5E5EA] dark:hover:bg-[#3A3632] transition-colors"
              >
                Contact Us
              </Link>
            </div>
          </div>
        </section>
      </main>

      <SiteFooter />
    </div>
  );
}
