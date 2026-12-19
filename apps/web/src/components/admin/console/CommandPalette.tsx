'use client';

import React, { useEffect, useState } from 'react';
import { createPortal } from 'react-dom';
import { useRouter } from 'next/navigation';
import { HugeiconsIcon } from '@hugeicons/react';
import { Search01Icon, Cancel01Icon } from '@hugeicons/core-free-icons';

interface CommandItem {
  label: string;
  section: string;
  href: string;
}

const COMMANDS: CommandItem[] = [
  { label: 'Overview Dashboard', section: 'Workspace', href: '/admin' },
  { label: 'App Store Catalog', section: 'Distribution', href: '/admin/store' },
  { label: 'Create New App', section: 'Distribution', href: '/admin/store/new' },
  { label: 'Users Management', section: 'Operations', href: '/admin/users' },
  { label: 'Question Ingestion Queue', section: 'Operations', href: '/admin/questions' },
  { label: 'Quick Notes Review & Sync', section: 'Operations', href: '/admin/notes' },
  { label: 'Audit Logs', section: 'Operations', href: '/admin/audit' },
  { label: 'Ads & Monetization', section: 'Monetization', href: '/admin/ads' },
  { label: 'Public Acedex Store', section: 'External', href: '/store' },
];

export function CommandPalette({
  open,
  onClose,
}: {
  open: boolean;
  onClose: () => void;
}) {
  const router = useRouter();
  const [mounted, setMounted] = useState(false);
  const [query, setQuery] = useState('');

  useEffect(() => {
    setMounted(true);
  }, []);

  useEffect(() => {
    if (!open) {
      setQuery('');
      return;
    }
    const prev = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') onClose();
    };
    window.addEventListener('keydown', onKey);
    return () => {
      document.body.style.overflow = prev;
      window.removeEventListener('keydown', onKey);
    };
  }, [open, onClose]);

  if (!open || !mounted) return null;

  const q = query.trim().toLowerCase();
  const filtered = q
    ? COMMANDS.filter(
        (c) =>
          c.label.toLowerCase().includes(q) || c.section.toLowerCase().includes(q)
      )
    : COMMANDS;

  return createPortal(
    <div
      className="fixed inset-0 z-[100] w-screen h-screen bg-black/50 backdrop-blur-[2px] flex items-start justify-center pt-[12vh] px-4"
      onClick={onClose}
    >
      <div
        role="dialog"
        aria-modal="true"
        className="w-full max-w-lg rounded-2xl border border-border bg-card overflow-hidden shadow-[0_20px_50px_rgba(15,23,42,0.22)]"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="px-4 py-3 border-b border-border flex items-center gap-2.5">
          <HugeiconsIcon icon={Search01Icon} size={17} className="text-muted-foreground shrink-0" />
          <input
            autoFocus
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            placeholder="Jump to page or action..."
            className="flex-1 bg-transparent text-[14px] text-foreground placeholder:text-muted-foreground focus:outline-none"
          />
          <button
            type="button"
            onClick={onClose}
            aria-label="Close search"
            className="p-1 rounded-md text-muted-foreground hover:bg-secondary"
          >
            <HugeiconsIcon icon={Cancel01Icon} size={15} />
          </button>
        </div>

        <div className="max-h-80 overflow-y-auto p-2">
          {filtered.length === 0 ? (
            <div className="py-8 text-center text-[13px] text-muted-foreground">
              No matching pages
            </div>
          ) : (
            filtered.map((item) => (
              <button
                key={item.href}
                type="button"
                onClick={() => {
                  router.push(item.href);
                  onClose();
                }}
                className="w-full px-3 py-2.5 rounded-xl flex items-center justify-between text-left hover:bg-secondary transition-colors"
              >
                <span className="text-[13.5px] font-semibold text-foreground">
                  {item.label}
                </span>
                <span className="text-[11px] font-semibold uppercase tracking-wide text-muted-foreground">
                  {item.section}
                </span>
              </button>
            ))
          )}
        </div>
      </div>
    </div>,
    document.body
  );
}
