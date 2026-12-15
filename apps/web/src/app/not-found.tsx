'use client';

import React from 'react';
import Link from 'next/link';
import { SiteNavbar } from '../components/layout/SiteNavbar';
import { SiteFooter } from '../components/layout/SiteFooter';
import { HugeiconsIcon } from '@hugeicons/react';
import { Home01Icon } from '@hugeicons/core-free-icons';

export default function NotFound() {
  return (
    <div className="flex-1 flex flex-col min-h-screen">
      <SiteNavbar />
      <main className="flex-1 flex flex-col items-center justify-center p-6 text-center">
        <div className="space-y-4 max-w-md">
          <span className="text-6xl font-display font-black text-[#036D3D] dark:text-[#4ADE80]">
            404
          </span>
          <h1 className="text-xl font-bold text-[#111C16] dark:text-[#F2F6F3]">
            Page Not Found
          </h1>
          <p className="text-sm text-[#5D665D] dark:text-[#93A89B]">
            The page you requested could not be found on Acedex.
          </p>
          <div className="pt-2">
            <Link
              href="/"
              className="inline-flex items-center gap-2 px-5 py-2.5 rounded-full bg-[#036D3D] dark:bg-[#0A874E] text-white text-sm font-semibold hover:bg-[#02532E] dark:hover:bg-[#0C9C5B] transition-colors"
            >
              <HugeiconsIcon icon={Home01Icon} size={16} strokeWidth={1.8} />
              <span>Return Home</span>
            </Link>
          </div>
        </div>
      </main>
      <SiteFooter />
    </div>
  );
}
