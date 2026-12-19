'use client';

import React, { Suspense } from 'react';
import { useSearchParams } from 'next/navigation';
import { SiteNavbar } from '../../components/layout/SiteNavbar';
import { SiteFooter } from '../../components/layout/SiteFooter';
import { PhonePinLoginCard } from '../../components/auth/PhonePinLoginCard';

function LoginContent() {
  const params = useSearchParams();
  const next = params.get('next') || '/store';
  const safeNext = next.startsWith('/') ? next : '/store';

  return (
    <main className="flex-1 flex items-center justify-center px-4 py-14">
      <PhonePinLoginCard title="Sign in" redirectTo={safeNext} />
    </main>
  );
}

export default function LoginPage() {
  return (
    <div className="min-h-screen flex flex-col bg-background">
      <SiteNavbar />
      <Suspense
        fallback={
          <main className="flex-1 flex items-center justify-center px-4 py-14">
            <div className="w-full max-w-sm h-72 rounded-2xl border border-border bg-card animate-pulse" />
          </main>
        }
      >
        <LoginContent />
      </Suspense>
      <SiteFooter />
    </div>
  );
}
