'use client';

import React, { useState } from 'react';
import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { BrandLogo } from '../ui/BrandLogo';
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
  { href: '/store', label: 'Store' },
  { href: '/about', label: 'About' },
  { href: '/verify', label: 'Verify Pass' },
  { href: '/contact', label: 'Contact' },
];

export function SiteNavbar() {
  const pathname = usePathname();
  const [mobileOpen, setMobileOpen] = useState(false);

  return (
    <header className="sticky top-0 z-40 bg-background/95 backdrop-blur-xl border-b border-border transition-colors duration-200">
      <div className="max-w-6xl mx-auto px-4 sm:px-6 lg:px-8 h-[68px] flex items-center justify-between gap-4">
        {/* Brand */}
        <Link
          href="/"
          className="inline-flex items-center gap-2.5 shrink-0 hover:opacity-90 transition-opacity"
        >
          <BrandLogo className="w-8 h-8 rounded-[9px]" />
          <span className="font-display text-[21px] font-extrabold tracking-[-0.035em] text-[#036D3D] dark:text-[#34D399] leading-none">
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
                    ? 'bg-secondary text-[#036D3D] dark:text-[#34D399]'
                    : 'text-muted-foreground hover:text-foreground hover:bg-secondary/70'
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
            className="hidden sm:inline-flex items-center gap-1.5 px-3.5 py-2 rounded-full border border-border bg-card text-[13px] font-semibold text-foreground hover:bg-secondary transition-colors"
          >
            <HugeiconsIcon icon={QrCodeIcon} size={15} strokeWidth={2} />
            <span>Verify ID</span>
          </Link>

          <Link
            href="/store"
            className="hidden md:inline-flex items-center gap-1.5 px-4 py-2 rounded-full bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] dark:hover:bg-[#0C9C5B] text-white text-[13px] font-semibold transition-colors"
          >
            <span>Download</span>
            <HugeiconsIcon icon={ArrowRight01Icon} size={14} strokeWidth={2.2} />
          </Link>

          <button
            type="button"
            onClick={() => setMobileOpen(!mobileOpen)}
            aria-label={mobileOpen ? 'Close navigation menu' : 'Open navigation menu'}
            className="md:hidden inline-flex items-center justify-center w-10 h-10 rounded-full border border-border bg-card text-foreground"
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
        <div className="md:hidden border-t border-border bg-background px-4 py-3 space-y-1">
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
                    ? 'bg-secondary text-[#036D3D] dark:text-[#34D399]'
                    : 'text-foreground hover:bg-secondary/70'
                }`}
              >
                {item.label}
              </Link>
            );
          })}
          <Link
            href="/portal"
            onClick={() => setMobileOpen(false)}
            className="block px-3.5 py-2.5 rounded-xl text-[14px] font-semibold text-[#036D3D] dark:text-[#34D399] hover:bg-secondary/70"
          >
            Contributor Portal
          </Link>
        </div>
      )}
    </header>
  );
}
