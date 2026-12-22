'use client';

import React, { useCallback, useEffect, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { webApi } from '../../../lib/web-api';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  Notification01Icon,
  Refresh01Icon,
  UserAdd01Icon,
  Store01Icon,
  PresentationBarChart01Icon,
  Shield01Icon,
  FileValidationIcon,
  Note01Icon,
  Cancel01Icon,
} from '@hugeicons/core-free-icons';

interface AuditEvent {
  id?: string;
  _id?: string;
  action: string;
  resource?: string;
  userEmail?: string;
  userId?: string;
  timestamp?: string;
  createdAt?: string;
}

const SEEN_KEY = 'acedex_admin_notif_seen_at';

const NOISY_ACTIONS = new Set(['USER_LOGIN_PHONE', 'USER_LOGOUT', 'LOGIN']);

function formatRelativeTime(raw?: string): string {
  if (!raw) return '';
  const ts = new Date(raw).getTime();
  if (Number.isNaN(ts)) return '';
  const diffSec = Math.max(0, Math.floor((Date.now() - ts) / 1000));
  if (diffSec < 60) return 'now';
  const diffMin = Math.floor(diffSec / 60);
  if (diffMin < 60) return `${diffMin}m`;
  const diffHr = Math.floor(diffMin / 60);
  if (diffHr < 24) return `${diffHr}h`;
  const diffDay = Math.floor(diffHr / 24);
  if (diffDay < 30) return `${diffDay}d`;
  return new Date(ts).toLocaleDateString();
}

function describeEvent(ev: AuditEvent): {
  label: string;
  href: string;
  icon: any;
  tone: string;
} {
  switch (ev.action) {
    case 'USER_REGISTERED_PHONE':
      return {
        label: 'New user registered',
        href: '/admin/users',
        icon: UserAdd01Icon,
        tone: 'text-emerald-700 dark:text-emerald-300 bg-emerald-50 dark:bg-emerald-950/40',
      };
    case 'USER_ROLE_UPDATED':
      return {
        label: 'User role updated',
        href: '/admin/users',
        icon: Shield01Icon,
        tone: 'text-sky-700 dark:text-sky-300 bg-sky-50 dark:bg-sky-950/40',
      };
    case 'STUDENT_STATUS_UPDATED':
      return {
        label: 'User status updated',
        href: '/admin/users',
        icon: Shield01Icon,
        tone: 'text-amber-700 dark:text-amber-300 bg-amber-50 dark:bg-amber-950/40',
      };
    case 'STORE_APP_CREATED':
      return {
        label: 'App created',
        href: '/admin/store',
        icon: Store01Icon,
        tone: 'text-emerald-700 dark:text-emerald-300 bg-emerald-50 dark:bg-emerald-950/40',
      };
    case 'STORE_APP_UPDATED':
      return {
        label: 'App updated',
        href: '/admin/store',
        icon: Store01Icon,
        tone: 'text-foreground bg-secondary',
      };
    case 'STORE_APP_DELETED':
      return {
        label: 'App deleted',
        href: '/admin/store',
        icon: Store01Icon,
        tone: 'text-rose-700 dark:text-rose-300 bg-rose-50 dark:bg-rose-950/40',
      };
    case 'STORE_RELEASE_CREATED':
      return {
        label: 'Release created',
        href: '/admin/store',
        icon: Store01Icon,
        tone: 'text-foreground bg-secondary',
      };
    case 'STORE_RELEASE_PUBLISHED':
      return {
        label: 'Release published',
        href: '/admin/store',
        icon: Store01Icon,
        tone: 'text-emerald-700 dark:text-emerald-300 bg-emerald-50 dark:bg-emerald-950/40',
      };
    case 'STORE_RELEASE_HALTED':
      return {
        label: 'Release halted',
        href: '/admin/store',
        icon: Store01Icon,
        tone: 'text-amber-700 dark:text-amber-300 bg-amber-50 dark:bg-amber-950/40',
      };
    case 'STORE_RELEASE_DELETED':
      return {
        label: 'Release deleted',
        href: '/admin/store',
        icon: Store01Icon,
        tone: 'text-rose-700 dark:text-rose-300 bg-rose-50 dark:bg-rose-950/40',
      };
    case 'STORE_REVIEW_MODERATED':
      return {
        label: 'Review moderated',
        href: '/admin/store',
        icon: Store01Icon,
        tone: 'text-foreground bg-secondary',
      };
    case 'UPDATE_AD_CONFIG':
      return {
        label: 'Ad config updated',
        href: '/admin/ads',
        icon: PresentationBarChart01Icon,
        tone: 'text-sky-700 dark:text-sky-300 bg-sky-50 dark:bg-sky-950/40',
      };
    case 'QUESTION_BANK_IMPORTED':
      return {
        label: 'Questions imported',
        href: '/admin/questions',
        icon: Note01Icon,
        tone: 'text-emerald-700 dark:text-emerald-300 bg-emerald-50 dark:bg-emerald-950/40',
      };
    case 'UNIT_STATUS_UPDATED':
      return {
        label: 'Unit status updated',
        href: '/admin/notes',
        icon: Note01Icon,
        tone: 'text-foreground bg-secondary',
      };
    case 'SECURITY_ALERT_REFRESH_TOKEN_REUSE':
      return {
        label: 'Security alert',
        href: '/admin/audit',
        icon: Shield01Icon,
        tone: 'text-rose-700 dark:text-rose-300 bg-rose-50 dark:bg-rose-950/40',
      };
    default: {
      const formatted = (ev.action || 'Event')
        .toLowerCase()
        .replace(/_/g, ' ')
        .replace(/^\w/, (c) => c.toUpperCase());
      return {
        label: formatted,
        href: '/admin/audit',
        icon: FileValidationIcon,
        tone: 'text-muted-foreground bg-secondary',
      };
    }
  }
}

export function AdminNotificationsMenu() {
  const router = useRouter();
  const triggerRef = useRef<HTMLButtonElement | null>(null);
  const [mounted, setMounted] = useState(false);
  const [open, setOpen] = useState(false);
  const [loading, setLoading] = useState(false);
  const [events, setEvents] = useState<AuditEvent[]>([]);
  const [unreadCount, setUnreadCount] = useState(0);
  const [anchorPos, setAnchorPos] = useState<{ top: number; right: number }>({
    top: 60,
    right: 16,
  });

  useEffect(() => {
    setMounted(true);
  }, []);

  const fetchEvents = useCallback(async (markAllSeen = false) => {
    setLoading(true);
    try {
      const data = await webApi.listAuditLogs(1);
      const raw: AuditEvent[] = data?.items || data?.logs || [];
      const meaningful = raw.filter((e) => !NOISY_ACTIONS.has(e.action));
      const list = (meaningful.length > 0 ? meaningful : raw).slice(0, 12);
      setEvents(list);

      if (markAllSeen) {
        const newest = list.reduce((max, e) => {
          const ts = new Date(e.timestamp || e.createdAt || 0).getTime();
          return Number.isNaN(ts) ? max : Math.max(max, ts);
        }, Date.now());
        try {
          localStorage.setItem(SEEN_KEY, String(newest));
        } catch {}
        setUnreadCount(0);
        return;
      }

      let seenAt = 0;
      try {
        seenAt = Number(localStorage.getItem(SEEN_KEY) || '0');
      } catch {}

      if (seenAt > 0) {
        const newer = list.filter((e) => {
          const ts = new Date(e.timestamp || e.createdAt || 0).getTime();
          return ts > seenAt;
        }).length;
        setUnreadCount(newer);
      } else {
        setUnreadCount(Math.min(list.length, 9));
      }
    } catch {
      // Fail silently in header bell
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    fetchEvents(false);
  }, [fetchEvents]);

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setOpen(false);
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [open]);

  const handleToggle = () => {
    if (!open) {
      const rect = triggerRef.current?.getBoundingClientRect();
      if (rect) {
        setAnchorPos({
          top: rect.bottom + 8,
          right: Math.max(12, window.innerWidth - rect.right),
        });
      }
      setOpen(true);
      setUnreadCount(0);
      fetchEvents(true);
    } else {
      setOpen(false);
    }
  };

  return (
    <>
      <button
        ref={triggerRef}
        type="button"
        onClick={handleToggle}
        aria-label="Recent activity"
        title="Recent activity"
        className={`relative p-1.5 rounded-lg border transition-colors ${
          open
            ? 'border-[#036D3D] dark:border-[#0A874E] bg-secondary text-foreground'
            : 'border-border bg-background hover:bg-secondary text-muted-foreground hover:text-foreground'
        }`}
      >
        <HugeiconsIcon icon={Notification01Icon} size={16} />
        {unreadCount > 0 && (
          <span className="absolute -top-1 -right-1 min-w-[16px] h-4 px-1 rounded-full bg-[#036D3D] dark:bg-[#0A874E] text-white text-[10px] font-bold flex items-center justify-center tabular-nums">
            {unreadCount > 9 ? '9+' : unreadCount}
          </span>
        )}
      </button>

      {mounted &&
        open &&
        createPortal(
          <div className="fixed inset-0 z-[100]">
            <div
              className="fixed inset-0 bg-black/20"
              onClick={() => setOpen(false)}
            />
            <div
              role="dialog"
              aria-label="Recent activity"
              style={{ top: anchorPos.top, right: anchorPos.right }}
              className="fixed w-[340px] max-w-[calc(100vw-24px)] rounded-2xl border border-border bg-card shadow-[0_12px_32px_rgba(15,23,42,0.18)] overflow-hidden"
            >
              <div className="px-4 py-3 border-b border-border flex items-center justify-between">
                <h2 className="text-[13.5px] font-bold text-foreground">Activity</h2>
                <div className="flex items-center gap-1">
                  <button
                    type="button"
                    aria-label="Refresh activity"
                    title="Refresh"
                    onClick={() => fetchEvents(true)}
                    className="p-1.5 rounded-lg text-muted-foreground hover:text-foreground hover:bg-secondary transition-colors"
                  >
                    <HugeiconsIcon
                      icon={Refresh01Icon}
                      size={14}
                      className={loading ? 'animate-spin' : ''}
                    />
                  </button>
                  <button
                    type="button"
                    aria-label="Close"
                    onClick={() => setOpen(false)}
                    className="p-1.5 rounded-lg text-muted-foreground hover:text-foreground hover:bg-secondary transition-colors"
                  >
                    <HugeiconsIcon icon={Cancel01Icon} size={14} />
                  </button>
                </div>
              </div>

              <div className="max-h-[360px] overflow-y-auto divide-y divide-border">
                {loading && events.length === 0 ? (
                  <div className="px-4 py-8 text-center text-[12.5px] text-muted-foreground">
                    Loading...
                  </div>
                ) : events.length === 0 ? (
                  <div className="px-4 py-8 text-center text-[12.5px] text-muted-foreground">
                    No activity yet
                  </div>
                ) : (
                  events.map((ev, i) => {
                    const meta = describeEvent(ev);
                    const timeLabel = formatRelativeTime(ev.timestamp || ev.createdAt);
                    const actor = ev.userEmail || ev.resource || '';
                    return (
                      <button
                        key={ev.id || ev._id || i}
                        type="button"
                        onClick={() => {
                          setOpen(false);
                          router.push(meta.href);
                        }}
                        className="w-full text-left px-4 py-3 flex items-start gap-3 hover:bg-secondary/50 transition-colors"
                      >
                        <span
                          className={`w-8 h-8 rounded-lg border border-border/60 flex items-center justify-center shrink-0 mt-0.5 ${meta.tone}`}
                        >
                          <HugeiconsIcon icon={meta.icon} size={15} strokeWidth={1.9} />
                        </span>
                        <span className="min-w-0 flex-1">
                          <span className="flex items-center justify-between gap-2">
                            <span className="text-[12.5px] font-semibold text-foreground truncate">
                              {meta.label}
                            </span>
                            {timeLabel && (
                              <span className="text-[11px] text-muted-foreground tabular-nums shrink-0">
                                {timeLabel}
                              </span>
                            )}
                          </span>
                          {actor && (
                            <span className="block text-[11.5px] font-mono text-muted-foreground truncate mt-0.5">
                              {actor}
                            </span>
                          )}
                        </span>
                      </button>
                    );
                  })
                )}
              </div>

              <div className="px-4 py-2.5 border-t border-border bg-secondary/20">
                <Link
                  href="/admin/audit"
                  onClick={() => setOpen(false)}
                  className="block text-center text-[12px] font-semibold text-[#036D3D] dark:text-[#34D399] hover:underline"
                >
                  View all logs
                </Link>
              </div>
            </div>
          </div>,
          document.body,
        )}
    </>
  );
}
