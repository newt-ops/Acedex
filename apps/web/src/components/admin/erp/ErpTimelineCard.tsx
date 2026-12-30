'use client';

import React from 'react';
import Link from 'next/link';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  ArrowRight01Icon,
  CheckmarkCircle02Icon,
  FileValidationIcon,
  PresentationBarChart01Icon,
  Store01Icon,
  UserMultipleIcon,
} from '@hugeicons/core-free-icons';

interface TimelineLog {
  id: string;
  action: string;
  resource: string;
  actor: string;
  timestamp: string;
}

function relativeTime(iso: string): string {
  const diffSec = Math.max(0, Math.floor((Date.now() - new Date(iso).getTime()) / 1000));
  if (diffSec < 60) return `${diffSec}s ago`;
  if (diffSec < 3600) return `${Math.floor(diffSec / 60)}m ago`;
  if (diffSec < 86400) return `${Math.floor(diffSec / 3600)}h ago`;
  return `${Math.floor(diffSec / 86400)}d ago`;
}

function nodeMeta(action: string, resource: string) {
  const key = `${action} ${resource}`.toLowerCase();
  if (key.includes('app') || key.includes('release') || key.includes('store')) {
    return { icon: Store01Icon, cls: 'bg-emerald-50 dark:bg-emerald-950/50 text-[#036D3D] dark:text-[#34D399]' };
  }
  if (key.includes('user') || key.includes('student') || key.includes('role')) {
    return { icon: UserMultipleIcon, cls: 'bg-sky-50 dark:bg-sky-950/50 text-sky-600 dark:text-sky-400' };
  }
  if (key.includes('ad')) {
    return { icon: PresentationBarChart01Icon, cls: 'bg-amber-50 dark:bg-amber-950/50 text-amber-600 dark:text-amber-400' };
  }
  return { icon: CheckmarkCircle02Icon, cls: 'bg-secondary text-foreground' };
}

export function ErpTimelineCard({ logs }: { logs: TimelineLog[] }) {
  return (
    <section className="rounded-2xl border border-border bg-card p-5 flex flex-col h-full">
      <div className="flex items-center justify-between mb-4">
        <h2 className="font-display text-[15.5px] font-bold text-foreground">
          Activity Timeline
        </h2>
        <Link
          href="/admin/audit"
          className="inline-flex items-center gap-1 text-[12px] font-semibold text-[#036D3D] dark:text-[#34D399] hover:underline"
        >
          <span>View all</span>
          <HugeiconsIcon icon={ArrowRight01Icon} size={12} />
        </Link>
      </div>

      {logs.length === 0 ? (
        <div className="flex-1 flex flex-col items-center justify-center py-8 text-[12.5px] text-muted-foreground gap-1.5">
          <HugeiconsIcon icon={FileValidationIcon} size={20} />
          <span>No recent events</span>
        </div>
      ) : (
        <div className="relative space-y-4">
          <div
            aria-hidden="true"
            className="absolute left-[13px] top-3 bottom-3 w-px bg-border"
          />
          {logs.slice(0, 7).map((log) => {
            const meta = nodeMeta(log.action, log.resource);
            return (
              <div key={log.id} className="relative flex items-start gap-3">
                <div
                  className={`relative z-10 w-7 h-7 rounded-lg border border-border flex items-center justify-center shrink-0 ${meta.cls}`}
                >
                  <HugeiconsIcon icon={meta.icon} size={14} strokeWidth={2} />
                </div>
                <div className="min-w-0 flex-1 pt-0.5">
                  <div className="flex items-center justify-between gap-2">
                    <span className="font-mono text-[11.5px] font-semibold text-foreground truncate">
                      {log.action}
                    </span>
                    <span className="text-[11px] text-muted-foreground whitespace-nowrap tabular-nums">
                      {relativeTime(log.timestamp)}
                    </span>
                  </div>
                  <div className="text-[11px] text-muted-foreground truncate mt-0.5">
                    {log.resource} · {log.actor}
                  </div>
                </div>
              </div>
            );
          })}
        </div>
      )}
    </section>
  );
}
