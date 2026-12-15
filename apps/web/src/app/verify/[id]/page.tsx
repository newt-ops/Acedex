'use client';

import React, { useCallback, useEffect, useState } from 'react';
import Link from 'next/link';
import { useParams } from 'next/navigation';
import { SiteNavbar } from '../../../components/layout/SiteNavbar';
import { SiteFooter } from '../../../components/layout/SiteFooter';
import { getBaseApiUrl } from '../../../lib/api';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  CheckmarkCircle02Icon,
  AlertCircleIcon,
  Refresh01Icon,
  Search01Icon,
  ShieldCheckIcon,
} from '@hugeicons/core-free-icons';

interface VerifiedCandidateData {
  acedexId: string;
  displayName: string;
  grade: number | null;
  stream: 'natural' | 'social' | null;
  gender: 'male' | 'female' | null;
  status: string;
  verified: boolean;
  memberSince: string;
  verifiedAt: string;
  progress: {
    completedUnits: number;
    totalUnits: number;
    totalStudyMinutes: number;
    assessmentsPassed: number;
    averageScore: number;
    currentStreak: number;
  };
}

function formatStudyDuration(minutes: number): string {
  if (minutes < 60) return `${minutes}m`;
  const hrs = Math.floor(minutes / 60);
  const mins = minutes % 60;
  return mins > 0 ? `${hrs}h ${mins}m` : `${hrs}h`;
}

function formatStream(stream: 'natural' | 'social' | null): string {
  if (stream === 'natural') return 'Natural Science';
  if (stream === 'social') return 'Social Science';
  return 'Unassigned';
}

export default function VerifyCandidateDetailPage() {
  const params = useParams<{ id: string }>();
  const rawId = decodeURIComponent(params?.id ?? '').trim().toUpperCase();

  const [candidate, setCandidate] = useState<VerifiedCandidateData | null>(null);
  const [loading, setLoading] = useState(true);
  const [errorMessage, setErrorMessage] = useState<string | null>(null);
  const [notFound, setNotFound] = useState(false);

  const loadVerification = useCallback(async () => {
    if (!rawId) {
      setNotFound(true);
      setLoading(false);
      return;
    }

    setLoading(true);
    setErrorMessage(null);
    setNotFound(false);

    try {
      const res = await fetch(
        `${getBaseApiUrl()}/api/v1/verify/${encodeURIComponent(rawId)}`,
        { cache: 'no-store' }
      );
      const json = await res.json().catch(() => ({}));

      if (res.status === 404 || res.status === 400) {
        setNotFound(true);
        setCandidate(null);
        return;
      }

      if (!res.ok || !json?.data) {
        throw new Error(json?.error?.message || 'Unable to verify candidate right now.');
      }

      setCandidate(json.data as VerifiedCandidateData);
    } catch (err: any) {
      setErrorMessage(err?.message || 'Could not reach Acedex verification server.');
    } finally {
      setLoading(false);
    }
  }, [rawId]);

  useEffect(() => {
    loadVerification();
  }, [loadVerification]);

  return (
    <div className="min-h-screen flex flex-col">
      <SiteNavbar />

      <main className="flex-1 flex items-center justify-center px-4 py-12 sm:py-16">
        <div className="w-full max-w-xl">
          {loading ? (
            <div className="rounded-[24px] bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] p-7 space-y-5 animate-pulse">
              <div className="flex items-center justify-between">
                <div className="h-6 w-36 rounded-full bg-[#EEF1EC] dark:bg-[#16261E]" />
                <div className="h-6 w-24 rounded-full bg-[#EEF1EC] dark:bg-[#16261E]" />
              </div>
              <div className="h-8 w-56 rounded-lg bg-[#EEF1EC] dark:bg-[#16261E]" />
              <div className="h-4 w-44 rounded-lg bg-[#EEF1EC] dark:bg-[#16261E]" />
              <div className="grid grid-cols-2 gap-3 pt-2">
                <div className="h-20 rounded-2xl bg-[#EEF1EC] dark:bg-[#16261E]" />
                <div className="h-20 rounded-2xl bg-[#EEF1EC] dark:bg-[#16261E]" />
                <div className="h-20 rounded-2xl bg-[#EEF1EC] dark:bg-[#16261E]" />
                <div className="h-20 rounded-2xl bg-[#EEF1EC] dark:bg-[#16261E]" />
              </div>
            </div>
          ) : notFound ? (
            <div className="rounded-[24px] bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] p-7 sm:p-8 text-center space-y-4">
              <div className="w-12 h-12 mx-auto rounded-full bg-rose-50 dark:bg-rose-950/40 border border-rose-200 dark:border-rose-900 flex items-center justify-center text-rose-600 dark:text-rose-400">
                <HugeiconsIcon icon={AlertCircleIcon} size={24} strokeWidth={2} />
              </div>
              <h1 className="font-display text-[22px] font-extrabold text-[#111C16] dark:text-[#F2F6F3]">
                Candidate ID Not Found
              </h1>
              <p className="text-[14px] text-[#5D665D] dark:text-[#93A89B]">
                No registered Acedex student matches{' '}
                <span className="font-mono font-bold text-[#111C16] dark:text-[#F2F6F3]">
                  {rawId || 'EMPTY'}
                </span>
                .
              </p>
              <div className="pt-2">
                <Link
                  href="/verify"
                  className="inline-flex items-center gap-2 px-5 py-2.5 rounded-full bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] text-white text-[13.5px] font-semibold transition-colors"
                >
                  <HugeiconsIcon icon={Search01Icon} size={15} strokeWidth={2} />
                  <span>Search Another ID</span>
                </Link>
              </div>
            </div>
          ) : errorMessage ? (
            <div className="rounded-[24px] bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] p-7 sm:p-8 text-center space-y-4">
              <div className="w-12 h-12 mx-auto rounded-full bg-amber-50 dark:bg-amber-950/40 border border-amber-200 dark:border-amber-900 flex items-center justify-center text-amber-600 dark:text-amber-400">
                <HugeiconsIcon icon={AlertCircleIcon} size={24} strokeWidth={2} />
              </div>
              <h1 className="font-display text-[20px] font-extrabold text-[#111C16] dark:text-[#F2F6F3]">
                Verification Unavailable
              </h1>
              <p className="text-[14px] text-[#5D665D] dark:text-[#93A89B]">
                {errorMessage}
              </p>
              <div className="pt-2 flex items-center justify-center gap-3">
                <button
                  type="button"
                  onClick={loadVerification}
                  className="inline-flex items-center gap-2 px-5 py-2.5 rounded-full bg-[#036D3D] dark:bg-[#0A874E] text-white text-[13.5px] font-semibold cursor-pointer"
                >
                  <HugeiconsIcon icon={Refresh01Icon} size={15} strokeWidth={2} />
                  <span>Retry</span>
                </button>
                <Link
                  href="/verify"
                  className="px-5 py-2.5 rounded-full border border-[#DFE5DF] dark:border-[#1F3428] text-[13.5px] font-semibold text-[#111C16] dark:text-[#F2F6F3]"
                >
                  Search ID
                </Link>
              </div>
            </div>
          ) : candidate ? (
            <div className="rounded-[26px] bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] overflow-hidden">
              {/* Credential Header Band */}
              <div className="px-6 py-5 bg-[#E5F0E7]/65 dark:bg-[#123121]/70 border-b border-[#DFE5DF] dark:border-[#1F3428] flex flex-wrap items-center justify-between gap-3">
                <div className="flex items-center gap-2.5">
                  <img
                    src="/images/acedex-logo.png"
                    alt="Acedex"
                    className="w-7 h-7 rounded-[8px] object-contain"
                  />
                  <span className="font-display text-[15px] font-extrabold text-[#111C16] dark:text-[#F2F6F3]">
                    Acedex Digital Pass
                  </span>
                </div>

                {candidate.verified ? (
                  <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-white dark:bg-[#0F1A14] border border-[#DFE5DF] dark:border-[#1F3428] text-[12px] font-bold text-[#036D3D] dark:text-[#4ADE80]">
                    <HugeiconsIcon icon={CheckmarkCircle02Icon} size={15} strokeWidth={2.2} />
                    <span>Verified Candidate</span>
                  </span>
                ) : (
                  <span className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-amber-50 dark:bg-amber-950/50 border border-amber-300 dark:border-amber-800 text-[12px] font-bold text-amber-800 dark:text-amber-300">
                    <HugeiconsIcon icon={AlertCircleIcon} size={15} strokeWidth={2.2} />
                    <span>Account {candidate.status}</span>
                  </span>
                )}
              </div>

              {/* Candidate Identity */}
              <div className="p-6 sm:p-7 space-y-6">
                <div className="flex flex-col sm:flex-row sm:items-start justify-between gap-4">
                  <div>
                    <h1 className="font-display text-[26px] font-extrabold tracking-[-0.02em] text-[#111C16] dark:text-[#F2F6F3]">
                      {candidate.displayName}
                    </h1>
                    <p className="mt-1 text-[14px] font-medium text-[#5D665D] dark:text-[#93A89B]">
                      {candidate.grade ? `Grade ${candidate.grade}` : 'Grade Unassigned'} ·{' '}
                      {formatStream(candidate.stream)}
                    </p>
                  </div>

                  <div className="sm:text-right">
                    <div className="text-[11px] font-semibold uppercase tracking-[0.06em] text-[#5D665D] dark:text-[#93A89B]">
                      Candidate ID
                    </div>
                    <div className="mt-0.5 font-mono text-[16px] font-bold text-[#036D3D] dark:text-[#4ADE80]">
                      {candidate.acedexId}
                    </div>
                  </div>
                </div>

                {/* Live Study Progress Grid */}
                <div>
                  <h2 className="text-[12px] font-bold uppercase tracking-[0.06em] text-[#5D665D] dark:text-[#93A89B] mb-3">
                    Verified Study Progress
                  </h2>
                  <div className="grid grid-cols-2 gap-3">
                    <div className="rounded-2xl bg-[#FCFBF8] dark:bg-[#080F0B] border border-[#DFE5DF] dark:border-[#1F3428] p-4">
                      <div className="text-[12px] text-[#5D665D] dark:text-[#93A89B]">
                        Units Completed
                      </div>
                      <div className="mt-1 text-[20px] font-display font-extrabold text-[#111C16] dark:text-[#F2F6F3]">
                        {candidate.progress.completedUnits}
                        {candidate.progress.totalUnits > 0
                          ? ` / ${candidate.progress.totalUnits}`
                          : ''}
                      </div>
                    </div>

                    <div className="rounded-2xl bg-[#FCFBF8] dark:bg-[#080F0B] border border-[#DFE5DF] dark:border-[#1F3428] p-4">
                      <div className="text-[12px] text-[#5D665D] dark:text-[#93A89B]">
                        Assessments Passed
                      </div>
                      <div className="mt-1 text-[20px] font-display font-extrabold text-[#111C16] dark:text-[#F2F6F3]">
                        {candidate.progress.assessmentsPassed}
                      </div>
                    </div>

                    <div className="rounded-2xl bg-[#FCFBF8] dark:bg-[#080F0B] border border-[#DFE5DF] dark:border-[#1F3428] p-4">
                      <div className="text-[12px] text-[#5D665D] dark:text-[#93A89B]">
                        Average Score
                      </div>
                      <div className="mt-1 text-[20px] font-display font-extrabold text-[#036D3D] dark:text-[#4ADE80]">
                        {candidate.progress.averageScore}%
                      </div>
                    </div>

                    <div className="rounded-2xl bg-[#FCFBF8] dark:bg-[#080F0B] border border-[#DFE5DF] dark:border-[#1F3428] p-4">
                      <div className="text-[12px] text-[#5D665D] dark:text-[#93A89B]">
                        Study Time
                      </div>
                      <div className="mt-1 text-[20px] font-display font-extrabold text-[#111C16] dark:text-[#F2F6F3]">
                        {formatStudyDuration(candidate.progress.totalStudyMinutes)}
                      </div>
                    </div>
                  </div>
                </div>

                {/* Metadata Footer */}
                <div className="pt-4 border-t border-[#DFE5DF] dark:border-[#1F3428] flex flex-wrap items-center justify-between gap-2 text-[12px] text-[#5D665D] dark:text-[#93A89B]">
                  <span className="inline-flex items-center gap-1.5">
                    <HugeiconsIcon
                      icon={ShieldCheckIcon}
                      size={14}
                      strokeWidth={2}
                      className="text-[#036D3D] dark:text-[#4ADE80]"
                    />
                    <span>
                      Member since{' '}
                      {new Date(candidate.memberSince).toLocaleDateString('en-US', {
                        year: 'numeric',
                        month: 'short',
                      })}
                    </span>
                  </span>
                  <Link
                    href="/verify"
                    className="font-semibold text-[#036D3D] dark:text-[#4ADE80] hover:underline"
                  >
                    Verify another ID
                  </Link>
                </div>
              </div>
            </div>
          ) : null}
        </div>
      </main>

      <SiteFooter />
    </div>
  );
}
