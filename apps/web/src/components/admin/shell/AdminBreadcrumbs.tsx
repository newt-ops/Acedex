'use client';

import React from 'react';
import Link from 'next/link';
import { Home } from 'lucide-react';
import type { AdminBreadcrumb } from './nav-config';

interface AdminBreadcrumbsProps {
  crumbs: AdminBreadcrumb[];
}

export function AdminBreadcrumbs({ crumbs }: AdminBreadcrumbsProps) {
  return (
    <nav
      aria-label="Breadcrumb"
      className="h-[34px] px-4 sm:px-6 border-t border-border/70 flex items-center gap-2 text-[12px] text-muted-foreground"
    >
      <Link
        href="/admin"
        aria-label="Dashboard home"
        className="inline-flex items-center text-[#036D3D] dark:text-[#34D399] hover:opacity-80 transition-opacity"
      >
        <Home className="w-3.5 h-3.5" strokeWidth={2.2} />
      </Link>
      {crumbs.map((crumb, idx) => {
        const isLast = idx === crumbs.length - 1;
        return (
          <React.Fragment key={`${crumb.label}-${idx}`}>
            <span className="text-muted-foreground/45">/</span>
            {crumb.href && !isLast ? (
              <Link
                href={crumb.href}
                className="truncate hover:text-foreground transition-colors"
              >
                {crumb.label}
              </Link>
            ) : (
              <span
                className={
                  isLast ? 'font-semibold text-foreground/80 truncate' : 'truncate'
                }
              >
                {crumb.label}
              </span>
            )}
          </React.Fragment>
        );
      })}
    </nav>
  );
}
