import React from 'react';
import { SiteNavbar } from '../../components/layout/SiteNavbar';
import { SiteFooter } from '../../components/layout/SiteFooter';

interface TermSection {
  title: string;
  body: string;
  bullets?: string[];
}

const TERMS_SECTIONS: TermSection[] = [
  {
    title: '1. Platform Scope & Eligibility',
    body: 'Acedex provides Ethiopian Grades 9–12 study guides, quick notes, timed 15-question unit assessments, adaptive EUEE study plans, and digital student verification passes via Android, iOS, and acedex.vercel.app. Accounts are intended for secondary school students, teachers, content contributors, and institutional reviewers.',
  },
  {
    title: '2. Registration, Access & PIN Responsibility',
    body: 'Student accounts register with a valid Ethiopian mobile number (+251) and a private 6-digit PIN without SMS OTP verification fees. Contributors and administrators access the Question Collection & Ingestion Portal (/portal) using private credentials issued by an Acedex administrator. You are responsible for keeping your PIN and contributor Access ID confidential.',
  },
  {
    title: '3. Ace Coins Study Economy Rules',
    body: 'Acedex operates an internal virtual credit system (“Ace Coins” / AC) designed strictly to pace study milestones inside the platform:',
    bullets: [
      'Earning Rules: +25 AC welcome bonus on account creation, +10 AC per completed curriculum unit, +5 AC per completed unit assessment, +5 AC daily streak reward (+50 AC bonus on a 7-day streak), +30 AC per completed AI topic module, and +10 AC per completed rewarded Unity Ad video.',
      'Spending & Unlocks: Unlocking a unit’s 15-question assessment requires a one-time 15 AC unlock for that unit. Optional unlocks (extra exam access tickets at 30 AC or 24-hour offline unit packs) operate according to live in-app store pricing.',
      'No Cash Value: Ace Coins have zero monetary value, cannot be withdrawn, sold, or transferred between student accounts, and may be adjusted if automated abuse or reward tampering is detected.',
    ],
  },
  {
    title: '4. Candidate Pass & Public QR Integrity',
    body: 'Each student receives an ACX Candidate ID linking their Digital Pass QR code to acedex.vercel.app/verify/[id]. Falsifying candidate credentials, sharing screenshots edited to misrepresent verified status, or probing verification endpoints in automated bulk scraping is prohibited and results in account suspension.',
  },
  {
    title: '5. Contributor Portal & Curriculum Submissions',
    body: 'Questions, answer keys, explanations, and unit quick notes submitted through /portal, /student, or /notes undergo automated sanitization and administrator approval before publication. Contributors grant Acedex a non-exclusive license to format, review, and deliver approved educational items to students across mobile and web apps.',
  },
  {
    title: '6. Fair Use & Service Availability',
    body: 'We work to keep study units, assessments, and QR verification continuously accessible, but temporary downtime may occur during maintenance or upstream cloud interruptions. Unauthorized reverse engineering, credential brute-forcing, or circumvention of ad-session verification may lead to immediate revocation of access.',
  },
  {
    title: '7. Updates & Contact',
    body: 'We may revise these Terms as new exam features roll out. Questions regarding contributor policies, student accounts, or legal inquiries may be directed to support@acedex.edu.et.',
  },
];

export default function TermsPage() {
  return (
    <div className="min-h-screen flex flex-col">
      <SiteNavbar />

      <main className="flex-1 max-w-3xl w-full mx-auto px-4 sm:px-6 lg:px-8 pt-12 pb-20 sm:pt-16">
        <h1 className="font-display text-[32px] sm:text-[40px] font-extrabold tracking-[-0.03em] text-[#111C16] dark:text-[#F2F6F3]">
          Terms of Service
        </h1>
        <p className="mt-2 text-[13.5px] text-[#5D665D] dark:text-[#93A89B]">
          Effective: December 2026 &bull; Acedex Education Platform
        </p>

        <div className="mt-8 space-y-5">
          {TERMS_SECTIONS.map((term) => (
            <section
              key={term.title}
              className="rounded-[20px] bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] p-6 space-y-3"
            >
              <h2 className="text-[16px] font-bold text-[#111C16] dark:text-[#F2F6F3]">
                {term.title}
              </h2>
              <p className="text-[14px] leading-relaxed text-[#5D665D] dark:text-[#93A89B]">
                {term.body}
              </p>
              {term.bullets && (
                <ul className="space-y-2 pt-1 text-[13.5px] leading-relaxed text-[#5D665D] dark:text-[#93A89B] list-disc pl-5">
                  {term.bullets.map((b) => (
                    <li key={b}>{b}</li>
                  ))}
                </ul>
              )}
            </section>
          ))}
        </div>
      </main>

      <SiteFooter />
    </div>
  );
}
