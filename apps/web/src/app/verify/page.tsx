'use client';

import React, { useState } from 'react';
import { useRouter } from 'next/navigation';
import { SiteNavbar } from '../../components/layout/SiteNavbar';
import { SiteFooter } from '../../components/layout/SiteFooter';
import { HugeiconsIcon } from '@hugeicons/react';
import { QrCodeIcon, Search01Icon, ArrowRight01Icon } from '@hugeicons/core-free-icons';

export default function VerifyIndexPage() {
  const router = useRouter();
  const [candidateId, setCandidateId] = useState('');
  const [error, setError] = useState<string | null>(null);

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    const cleaned = candidateId.trim().toUpperCase();
    if (!cleaned || cleaned.length < 4) {
      setError('Enter a valid Acedex Candidate ID (e.g. ACX-26-1194).');
      return;
    }
    router.push(`/verify/${encodeURIComponent(cleaned)}`);
  };

  return (
    <div className="min-h-screen flex flex-col">
      <SiteNavbar />

      <main className="flex-1 flex items-center justify-center px-4 py-14 sm:py-20">
        <div className="w-full max-w-lg rounded-[24px] bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] p-6 sm:p-8 space-y-6">
          <div className="w-12 h-12 rounded-[14px] bg-[#E5F0E7] dark:bg-[#123121] border border-[#DFE5DF] dark:border-[#1F3428] flex items-center justify-center text-[#036D3D] dark:text-[#4ADE80]">
            <HugeiconsIcon icon={QrCodeIcon} size={24} strokeWidth={1.9} />
          </div>

          <div className="space-y-2">
            <h1 className="font-display text-[24px] sm:text-[28px] font-extrabold tracking-[-0.025em] text-[#111C16] dark:text-[#F2F6F3]">
              Verify Candidate Pass
            </h1>
            <p className="text-[14px] leading-relaxed text-[#5D665D] dark:text-[#93A89B]">
              Scan a student&apos;s QR code from the Acedex mobile app or enter their
              Candidate ID below to view verified status and study progress.
            </p>
          </div>

          <form onSubmit={handleSubmit} className="space-y-4">
            <div>
              <label
                htmlFor="candidate-id-input"
                className="block text-[12px] font-semibold text-[#5D665D] dark:text-[#93A89B] mb-1.5"
              >
                Candidate ID
              </label>
              <div className="flex items-center gap-2.5 px-3.5 h-12 rounded-[14px] bg-[#FCFBF8] dark:bg-[#080F0B] border border-[#DFE5DF] dark:border-[#1F3428] focus-within:border-[#036D3D] dark:focus-within:border-[#4ADE80] transition-colors">
                <HugeiconsIcon
                  icon={Search01Icon}
                  size={17}
                  strokeWidth={2}
                  className="text-[#5D665D] dark:text-[#93A89B] shrink-0"
                />
                <input
                  id="candidate-id-input"
                  type="text"
                  value={candidateInputValue(candidateId)}
                  onChange={(e) => {
                    setCandidateId(e.target.value.toUpperCase());
                    setError(null);
                  }}
                  placeholder="ACX-26-1194"
                  className="w-full bg-transparent text-[14.5px] font-mono font-semibold text-[#111C16] dark:text-[#F2F6F3] placeholder:text-[#5D665D]/60 focus:outline-none"
                />
              </div>
              {error && (
                <p className="mt-1.5 text-[12.5px] font-medium text-rose-600 dark:text-rose-400">
                  {error}
                </p>
              )}
            </div>

            <button
              type="submit"
              className="w-full h-11 rounded-full bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] dark:hover:bg-[#0C9C5B] text-[#F4FDF7] text-[14px] font-semibold inline-flex items-center justify-center gap-2 transition-colors cursor-pointer"
            >
              <span>Verify Candidate</span>
              <HugeiconsIcon icon={ArrowRight01Icon} size={15} strokeWidth={2.2} />
            </button>
          </form>
        </div>
      </main>

      <SiteFooter />
    </div>
  );
}

function candidateInputValue(value: string): string {
  return value;
}
