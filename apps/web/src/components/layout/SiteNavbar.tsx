'use client';

import React, { useState } from 'react';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { ThemeToggle } from '../ui/ThemeToggle';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  Menu01Icon,
  Cancel01Icon,
  QrCodeIcon,
  ArrowRight01Icon,
} from '@hugeicons/core-free-icons';

const NAV_LINKS = [
  { href: '/', label: 'Home' },
  { href: '/about', label: 'About' },
  { href: '/verify', label: 'Verify Pass' },
  { href: '/contact', label: 'Contact' },
];

export function SiteNavbar() {
  const pathname = usePathname();
  const [mobileOpen, setMobileOpen] = useState(false);

  return (
    <header className="sticky top-0 z-40 bg-[#FCFBF8]/95 dark:bg-[#080F0B]/95 backdrop-blur-xl border-b border-[#DFE5DF] dark:border-[#1F3428] transition-colors duration-200">
      <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 h-[68px] flex items-center justify-between gap-4">
        {/* Brand */}
        <Link
          href="/"
          className="inline-flex items-center gap-2.5 shrink-0 hover:opacity-90 transition-opacity"
        >
          <img
            src="/images/acedex-logo.png"
            alt="Acedex"
            className="w-8 h-8 rounded-[9px] object-contain"
          />
          <span className="font-display text-[21px] font-extrabold tracking-[-0.035em] text-[#036D3D] dark:text-[#4ADE80] leading-none">
            ACEDEX
          </span>
        </Link>

        {/* Desktop Nav */}
        <nav aria-label="Main navigation" className="hidden md:flex items-center gap-1">
          {NAV_LINKS.map((item) => {
            const isActive =
              item.href === '/'
                ? pathname === '/'
                : pathname?.startsWith(item.href);

            return (
              <Link
                key={item.href}
                href={item.href}
                className={`px-3.5 py-2 rounded-full text-[13.5px] font-semibold transition-colors ${
                  isActive
                    ? 'bg-[#E5F0E7] dark:bg-[#123121] text-[#036D3D] dark:text-[#4ADE80]'
                    : 'text-[#5D665D] dark:text-[#93A89B] hover:text-[#111C16] dark:hover:text-[#F2F6F3] hover:bg-[#EEF1EC]/70 dark:hover:bg-[#0F1A14]'
                }`}
              >
                {item.label}
              </Link>
            );
          })}
        </nav>

        {/* Actions */}
        <div className="flex items-center gap-2.5 shrink-0">
          <ThemeToggle variant="orbit" />

          <Link
            href="/verify"
            className="hidden sm:inline-flex items-center gap-1.5 px-3.5 py-2 rounded-full border border-[#DFE5DF] dark:border-[#1F3428] bg-white dark:bg-[#0F1A14] text-[13px] font-semibold text-[#111C16] dark:text-[#F2F6F3] hover:bg-[#EEF1EC] dark:hover:bg-[#16261E] transition-colors"
          >
            <HugeiconsIcon icon={QrCodeIcon} size={15} strokeWidth={2} />
            <span>Verify ID</span>
          </Link>

          <Link
            href="/portal"
            className="hidden md:inline-flex items-center gap-1.5 px-4 py-2 rounded-full bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] dark:hover:bg-[#0C9C5B] text-[#F4FDF7] text-[13px] font-semibold transition-colors"
          >
            <span>Portal</span>
            <HugeiconsIcon icon={ArrowRight01Icon} size={14} strokeWidth={2.2} />
          </Link>

          <button
            type="button"
            onClick={() => setMobileOpen(!mobileOpen)}
            aria-label={mobileOpen ? 'Close navigation menu' : 'Open navigation menu'}
            className="md:hidden inline-flex items-center justify-center w-10 h-10 rounded-full border border-[#DFE5DF] dark:border-[#1F3428] bg-white dark:bg-[#0F1A14] text-[#111C16] dark:text-[#F2F6F3]"
          >
            <HugeiconsIcon
              icon={mobileOpen ? Cancel01Icon : Menu01Icon}
              size={18}
              strokeWidth={2}
            />
          </button>
        </div>
      </div>

      {/* Mobile Drawer */}
      {mobileOpen && (
        <div className="md:hidden border-t border-[#DFE5DF] dark:border-[#1F3428] bg-[#FCFBF8] dark:bg-[#080F0B] px-4 py-3 space-y-1">
          {NAV_LINKS.map((item) => {
            const isActive =
              item.href === '/'
                ? pathname === '/'
                : pathname?.startsWith(item.href);

            return (
              <Link
                key={item.href}
                href={item.href}
                onClick={() => setMobileOpen(false)}
                className={`block px-3.5 py-2.5 rounded-xl text-[14px] font-semibold ${
                  isActive
                    ? 'bg-[#E5F0E7] dark:bg-[#123121] text-[#036D3D] dark:text-[#4ADE80]'
                    : 'text-[#111C16] dark:text-[#F2F6F3] hover:bg-[#EEF1EC] dark:hover:bg-[#0F1A14]'
                }`}
              >
                {item.label}
              </Link>
            );
          })}
          <Link
            href="/portal"
            onClick={() => setMobileOpen(false)}
            className="block px-3.5 py-2.5 rounded-xl text-[14px] font-semibold text-[#036D3D] dark:text-[#4ADE80] hover:bg-[#EEF1EC] dark:hover:bg-[#0F1A14]"
          >
            Contributor Portal
          </Link>
        </div>
      )}
    </header>
  );
}
