import React from 'react';
import { SiteNavbar } from '../../components/layout/SiteNavbar';
import { SiteFooter } from '../../components/layout/SiteFooter';

interface PolicySection {
  title: string;
  body: string;
  bullets?: string[];
}

const PRIVACY_SECTIONS: PolicySection[] = [
  {
    title: '1. Data We Collect When You Use Acedex',
    body: 'Acedex collects only the information required to operate student accounts, track Grades 9–12 exam preparation, and verify Candidate IDs across mobile and web:',
    bullets: [
      'Account Identity: Display name, normalized +251 Ethiopian phone number, 6-digit PIN hash, gender, selected grade (9–12), academic stream (Natural Science or Social Science), and generated Acedex Candidate ID (ACX format).',
      'Study & Assessment Activity: Completed curriculum units, 15-question unit assessment attempts and scores, daily study minutes in East Africa Time (UTC+3), study streak counters, bookmarked units, and AI study planner inputs (target exam date, daily study goal, weak subjects).',
      'Ace Coins Wallet Logs: Ledger entries recording earned rewards (+25 AC welcome bonus, +10 AC unit completion, +5 AC assessment completion, +5 AC daily streak, +30 AC topic module completion) and in-app coin spends.',
      'Security & Diagnostic Metadata: Authentication audit records (login/registration timestamps, IP address, and user-agent) to prevent credential abuse.',
    ],
  },
  {
    title: '2. Passcode, Token & On-Device Biometric Security',
    body: 'Your 6-digit login PIN is salted and hashed server-side using bcrypt (10 salt rounds) before storage; plaintext PINs are never saved in MongoDB Atlas or emitted in logs. Refresh tokens are stored using SHA-256 hashes alongside short-lived JWT access tokens. If you enable biometric unlock on Android or iOS (via native device local authentication), biometric templates never leave your device hardware.',
  },
  {
    title: '3. Local Device Storage, Photos & Offline Mode',
    body: 'The Acedex mobile app stores theme preference, cached study units (for 24-hour offline study access), and your chosen profile avatar locally on your device. Custom profile photos selected from your gallery stay encoded locally for your candidate pass and are not publicly shared on the web.',
  },
  {
    title: '4. What Public QR Verification (/verify/[id]) Shows',
    body: 'Scanning a student pass QR code opens acedex.vercel.app/verify/[id], which queries GET /api/v1/verify/:acedexId. By design, the public verification response returns only:',
    bullets: [
      'Candidate ID (acedexId), display name, grade level, stream (Natural/Social Science), gender, account verification status (active/inactive), and member registration month.',
      'Aggregated study stats: completed unit count vs. curriculum total, assessments passed, average assessment score, and total study time.',
      'Strictly Omitted: Phone numbers, email addresses, bcrypt PIN hashes, database internal IDs, Ace Coins balances, transaction logs, and IP/audit records are never exposed on public endpoints.',
    ],
  },
  {
    title: '5. Rewarded Video Ads (Unity Ads)',
    body: 'Optional rewarded video placements use Unity Ads (Android & iOS SDKs) so students can earn +10 AC, repair a streak (24-hour cooldown), unlock 24-hour offline packs, or claim extra exam access tickets. Rewards are credited by the Acedex server only after ad playback completes cleanly; Acedex does not sell or rent student phone numbers or academic records to third-party advertisers.',
  },
  {
    title: '6. AI Study Planning & Infrastructure Providers',
    body: 'Personalized study timelines are generated using non-PII academic parameters (grade, stream, remaining exam days, unit coverage) via the Google Gemini API. Core services run on MongoDB Atlas (database), Render (acedex-api.onrender.com backend), and Vercel (acedex.vercel.app official web portal).',
  },
  {
    title: '7. Data Correction & Account Deletion',
    body: 'Students can update their name, formatted +251 phone number, gender, grade, and stream directly from Profile -> Edit in the Acedex app. To request permanent account deletion or audit export, contact support@acedex.edu.et from your registered details.',
  },
];

export default function PrivacyPage() {
  return (
    <div className="min-h-screen flex flex-col">
      <SiteNavbar />

      <main className="flex-1 max-w-3xl w-full mx-auto px-4 sm:px-6 lg:px-8 pt-12 pb-20 sm:pt-16">
        <h1 className="font-display text-[32px] sm:text-[40px] font-extrabold tracking-[-0.03em] text-[#111C16] dark:text-[#F2F6F3]">
          Privacy Policy
        </h1>
        <p className="mt-2 text-[13.5px] text-[#5D665D] dark:text-[#93A89B]">
          Effective: December 2026 &bull; Applies to Acedex Mobile (v2.1.0), Web Portal, and Public API
        </p>

        <div className="mt-8 space-y-5">
          {PRIVACY_SECTIONS.map((sec) => (
            <section
              key={sec.title}
              className="rounded-[20px] bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] p-6 space-y-3"
            >
              <h2 className="text-[16px] font-bold text-[#111C16] dark:text-[#F2F6F3]">
                {sec.title}
              </h2>
              <p className="text-[14px] leading-relaxed text-[#5D665D] dark:text-[#93A89B]">
                {sec.body}
              </p>
              {sec.bullets && (
                <ul className="space-y-2 pt-1 text-[13.5px] leading-relaxed text-[#5D665D] dark:text-[#93A89B] list-disc pl-5">
                  {sec.bullets.map((b) => (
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
