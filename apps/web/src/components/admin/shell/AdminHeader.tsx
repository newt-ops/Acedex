'use client';

import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import {
  Check,
  ChevronDown,
  ChevronRight,
  Command,
  ExternalLink,
  Home,
  LogOut,
  Menu,
  Moon,
  Plus,
  RefreshCw,
  Search,
  Sun,
  User,
  X,
} from 'lucide-react';
import { AdminNotificationsMenu } from '../console/AdminNotificationsMenu';
import { OriginAwareMenu } from '../motion/OriginAwareMenu';
import type { AdminBreadcrumb } from './nav-config';

interface AdminHeaderProps {
  title: string;
  crumbs: AdminBreadcrumb[];
  displayName: string;
  subtitle?: string;
  initials: string;
  onOpenMobileMenu: () => void;
  onOpenCommandPalette: () => void;
  onSync?: () => Promise<void> | void;
  onLogoutClick: () => void;
}

const QUICK_JUMP_ITEMS = [
  { name: 'Overview', tag: 'Dashboard', href: '/admin' },
  { name: 'Students', tag: 'Directory', href: '/admin/users' },
  { name: 'App Store', tag: 'Releases', href: '/admin/store' },
  { name: 'Questions', tag: 'Bank', href: '/admin/questions' },
  { name: 'Notes', tag: 'Curriculum', href: '/admin/notes' },
  { name: 'Ads', tag: 'Monetization', href: '/admin/ads' },
  { name: 'Credits', tag: 'Team & Beta', href: '/admin/credits' },
  { name: 'Presets', tag: 'Memojis', href: '/admin/presets' },
  { name: 'Audit Logs', tag: 'Security', href: '/admin/audit' },
];

export function AdminHeader({
  title,
  crumbs,
  displayName,
  subtitle,
  initials,
  onOpenMobileMenu,
  onOpenCommandPalette,
  onSync,
  onLogoutClick,
}: AdminHeaderProps) {
  const router = useRouter();

  // ---- Expanding Quick-Jump Search ----
  const searchWrapRef = useRef<HTMLDivElement | null>(null);
  const searchInputRef = useRef<HTMLInputElement | null>(null);
  const [searchExpanded, setSearchExpanded] = useState(false);
  const [query, setQuery] = useState('');

  const filteredJump = useMemo(() => {
    const q = query.trim().toLowerCase();
    if (!q) return QUICK_JUMP_ITEMS;
    return QUICK_JUMP_ITEMS.filter(
      (item) =>
        item.name.toLowerCase().includes(q) || item.tag.toLowerCase().includes(q)
    );
  }, [query]);

  const expandSearch = useCallback(() => {
    setSearchExpanded(true);
    window.setTimeout(() => searchInputRef.current?.focus(), 40);
  }, []);

  const collapseSearch = useCallback(() => {
    setSearchExpanded(false);
    searchInputRef.current?.blur();
  }, []);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        setSearchExpanded((prev) => {
          const next = !prev;
          if (next) {
            window.setTimeout(() => searchInputRef.current?.focus(), 40);
          } else {
            searchInputRef.current?.blur();
          }
          return next;
        });
      } else if (e.key === 'Escape' && searchExpanded) {
        collapseSearch();
      }
    };
    const onOutside = (e: MouseEvent) => {
      if (
        searchWrapRef.current &&
        !searchWrapRef.current.contains(e.target as Node)
      ) {
        collapseSearch();
      }
    };
    document.addEventListener('keydown', onKey);
    document.addEventListener('mousedown', onOutside);
    return () => {
      document.removeEventListener('keydown', onKey);
      document.removeEventListener('mousedown', onOutside);
    };
  }, [searchExpanded, collapseSearch]);

  // ---- Sync Button (Spin -> Emerald Check Morph) ----
  const [syncState, setSyncState] = useState<'idle' | 'spinning' | 'done'>('idle');
  const syncTimerRef = useRef<number | null>(null);

  useEffect(() => {
    return () => {
      if (syncTimerRef.current) window.clearTimeout(syncTimerRef.current);
    };
  }, []);

  const handleSync = async () => {
    if (syncState !== 'idle') return;
    setSyncState('spinning');
    try {
      router.refresh();
      await Promise.all([
        Promise.resolve(onSync?.()),
        new Promise((res) => window.setTimeout(res, 560)),
      ]);
      setSyncState('done');
      syncTimerRef.current = window.setTimeout(() => setSyncState('idle'), 1150);
    } catch {
      setSyncState('idle');
    }
  };

  // ---- Sliding Segmented Theme Toggle (Sun / Moon) ----
  const [isDark, setIsDark] = useState(false);

  useEffect(() => {
    const syncTheme = () => {
      setIsDark(document.documentElement.classList.contains('dark'));
    };
    syncTheme();
    const observer = new MutationObserver(syncTheme);
    observer.observe(document.documentElement, {
      attributes: true,
      attributeFilter: ['class'],
    });
    return () => observer.disconnect();
  }, []);

  const toggleTheme = () => {
    const nextDark = !isDark;
    const nextMode = nextDark ? 'dark' : 'light';
    setIsDark(nextDark);
    try {
      localStorage.setItem('acedex_theme', nextMode);
    } catch {}
    if (nextDark) {
      document.documentElement.classList.add('dark');
      document.documentElement.classList.remove('light');
    } else {
      document.documentElement.classList.add('light');
      document.documentElement.classList.remove('dark');
    }
  };

  const currentLabel = crumbs.length > 0 ? crumbs[crumbs.length - 1].label : title;
  const parentCrumbs = crumbs.length > 1 ? crumbs.slice(0, -1) : [];

  return (
    <div className="sticky top-0 z-30 px-4 sm:px-6 pt-3 pb-1 bg-[#EFF4F1] dark:bg-[#161412]">
      <header
        role="banner"
        className="max-w-[1460px] mx-auto h-[68px] px-3 sm:px-5 rounded-2xl border border-border bg-card flex items-center justify-between gap-3 sm:gap-4"
      >
        {/* LEFT: Mobile Menu + Home > Acedex > Breadcrumb */}
        <div className="flex items-center gap-2 min-w-0 shrink">
          <button
            type="button"
            aria-label="Open menu"
            onClick={onOpenMobileMenu}
            className="lg:hidden w-9 h-9 rounded-[10px] border border-border bg-card hover:bg-secondary flex items-center justify-center text-muted-foreground hover:text-foreground transition-colors active:scale-95 shrink-0"
          >
            <Menu className="w-[17px] h-[17px]" strokeWidth={1.8} />
          </button>

          <nav
            aria-label="Breadcrumb"
            className="flex items-center gap-1.5 text-[13.5px] whitespace-nowrap overflow-hidden min-w-0"
          >
            <Link
              href="/admin"
              aria-label="Home"
              className="w-[30px] h-[30px] rounded-[9px] border border-transparent hover:border-border hover:bg-secondary text-muted-foreground hover:text-foreground inline-flex items-center justify-center shrink-0 transition-all active:scale-95"
            >
              <Home className="w-[16px] h-[16px]" strokeWidth={1.75} />
            </Link>

            <span className="hidden sm:inline-flex text-muted-foreground/60 shrink-0">
              <ChevronRight className="w-3.5 h-3.5" strokeWidth={1.9} />
            </span>

            <Link
              href="/admin"
              className="hidden sm:inline-flex px-1.5 py-1 rounded-[7px] text-muted-foreground hover:text-foreground hover:bg-secondary font-medium transition-colors shrink-0"
            >
              Acedex
            </Link>

            {parentCrumbs.map((crumb, idx) => (
              <React.Fragment key={`${crumb.label}-${idx}`}>
                <span className="hidden md:inline-flex text-muted-foreground/60 shrink-0">
                  <ChevronRight className="w-3.5 h-3.5" strokeWidth={1.9} />
                </span>
                {crumb.href ? (
                  <Link
                    href={crumb.href}
                    className="hidden md:inline-flex px-1.5 py-1 rounded-[7px] text-muted-foreground hover:text-foreground hover:bg-secondary font-medium transition-colors truncate max-w-[140px]"
                  >
                    {crumb.label}
                  </Link>
                ) : (
                  <span className="hidden md:inline-flex px-1.5 py-1 text-muted-foreground font-medium truncate max-w-[140px]">
                    {crumb.label}
                  </span>
                )}
              </React.Fragment>
            ))}

            <span className="inline-flex text-muted-foreground/60 shrink-0">
              <ChevronRight className="w-3.5 h-3.5" strokeWidth={1.9} />
            </span>

            <span className="font-semibold tracking-[-0.015em] text-foreground truncate">
              {currentLabel}
            </span>
          </nav>
        </div>

        {/* RIGHT: Search → Sync → Notifications → Theme → + New → | → Profile */}
        <div className="flex items-center gap-2 shrink-0">
          {/* 1. Expanding Icon-to-Bar Search with Live Quick-Jump Popover */}
          <div ref={searchWrapRef} className="relative flex items-center">
            <div
              onClick={() => {
                if (!searchExpanded) expandSearch();
              }}
              className={`h-9 rounded-[10px] border flex items-center overflow-hidden transition-[width,background-color,border-color] duration-[380ms] ease-[cubic-bezier(0.22,1,0.36,1)] ${
                searchExpanded
                  ? 'w-[196px] sm:w-[272px] bg-[#EFF4F1] dark:bg-[#161412] border-foreground/25 cursor-text'
                  : 'w-9 bg-card border-border hover:bg-secondary hover:border-foreground/20 cursor-pointer'
              }`}
            >
              <button
                type="button"
                aria-label="Search (Cmd+K)"
                onClick={(e) => {
                  e.stopPropagation();
                  if (!searchExpanded) {
                    expandSearch();
                  } else {
                    searchInputRef.current?.focus();
                  }
                }}
                className="w-[34px] h-[34px] shrink-0 inline-flex items-center justify-center text-muted-foreground hover:text-foreground transition-colors"
              >
                <Search className="w-[16px] h-[16px]" strokeWidth={1.75} />
              </button>

              <input
                ref={searchInputRef}
                type="text"
                value={query}
                onChange={(e) => setQuery(e.target.value)}
                onKeyDown={(e) => {
                  if (e.key === 'Enter' && filteredJump.length > 0) {
                    e.preventDefault();
                    router.push(filteredJump[0].href);
                    setQuery('');
                    collapseSearch();
                  }
                }}
                placeholder="Quick jump..."
                aria-label="Quick jump search"
                className={`w-full min-w-0 bg-transparent text-[13px] text-foreground placeholder:text-muted-foreground focus:outline-none transition-opacity duration-200 ${
                  searchExpanded ? 'opacity-100 pointer-events-auto' : 'opacity-0 pointer-events-none'
                }`}
              />

              <div
                className={`flex items-center gap-1 pr-1.5 shrink-0 transition-opacity duration-200 ${
                  searchExpanded ? 'opacity-100 pointer-events-auto' : 'opacity-0 pointer-events-none'
                }`}
              >
                {query && (
                  <button
                    type="button"
                    aria-label="Clear search"
                    onClick={(e) => {
                      e.stopPropagation();
                      setQuery('');
                      searchInputRef.current?.focus();
                    }}
                    className="w-[22px] h-[22px] rounded-md hover:bg-secondary text-muted-foreground hover:text-foreground inline-flex items-center justify-center transition-colors"
                  >
                    <X className="w-3.5 h-3.5" strokeWidth={2} />
                  </button>
                )}
                <button
                  type="button"
                  title="Open full command palette"
                  onClick={(e) => {
                    e.stopPropagation();
                    collapseSearch();
                    onOpenCommandPalette();
                  }}
                  className="hidden sm:inline-flex items-center gap-0.5 h-[22px] px-1.5 rounded-md border border-border bg-card text-muted-foreground text-[11px] font-medium hover:text-foreground transition-colors"
                >
                  <Command className="w-2.5 h-2.5" strokeWidth={2} />
                  <span>K</span>
                </button>
              </div>
            </div>

            {/* Live Quick-Jump Results Popover */}
            <div
              role="listbox"
              aria-label="Quick jump results"
              className={`absolute top-[calc(100%+10px)] -right-14 sm:right-0 w-[288px] rounded-[14px] border border-border bg-card shadow-[0_12px_28px_-10px_rgba(15,23,42,0.18)] dark:shadow-[0_12px_30px_-8px_rgba(0,0,0,0.55)] p-1.5 z-40 origin-top-right transition-[opacity,transform] duration-[220ms] ease-[cubic-bezier(0.22,1,0.36,1)] ${
                searchExpanded
                  ? 'opacity-100 translate-y-0 scale-100 pointer-events-auto'
                  : 'opacity-0 -translate-y-1.5 scale-[0.96] pointer-events-none'
              }`}
            >
              <div className="px-2.5 pt-1.5 pb-1 text-[11px] font-semibold text-muted-foreground tracking-[0.02em]">
                Quick jump
              </div>
              {filteredJump.length === 0 ? (
                <div className="py-3.5 px-2.5 text-center text-[12.5px] text-muted-foreground">
                  No matches
                </div>
              ) : (
                filteredJump.map((item) => (
                  <button
                    key={item.href}
                    type="button"
                    onClick={() => {
                      router.push(item.href);
                      setQuery('');
                      collapseSearch();
                    }}
                    className="w-full px-2.5 py-2 rounded-[9px] hover:bg-secondary flex items-center justify-between text-[13px] text-foreground transition-colors text-left"
                  >
                    <span className="inline-flex items-center gap-2.5 min-w-0">
                      <Search className="w-3.5 h-3.5 text-muted-foreground shrink-0" strokeWidth={1.85} />
                      <span className="truncate font-medium">{item.name}</span>
                    </span>
                    <span className="text-[11px] text-muted-foreground shrink-0 ml-2">
                      {item.tag}
                    </span>
                  </button>
                ))
              )}
            </div>
          </div>

          {/* 2. Sync Button (Spin -> Emerald Check Morph) */}
          <button
            type="button"
            aria-label="Sync data"
            title="Sync data"
            onClick={() => void handleSync()}
            className={`relative w-9 h-9 rounded-[10px] border inline-flex items-center justify-center transition-all duration-200 active:scale-[0.94] shrink-0 ${
              syncState === 'done'
                ? 'border-[#036D3D] dark:border-[#10B981] bg-[#E5F0E7] dark:bg-[#142B23] text-[#036D3D] dark:text-[#10B981]'
                : 'border-border bg-card hover:bg-secondary hover:border-foreground/20 text-muted-foreground hover:text-foreground'
            }`}
          >
            <RefreshCw
              className={`w-[16px] h-[16px] transition-[transform,opacity] duration-[560ms] ease-[cubic-bezier(0.22,1,0.36,1)] ${
                syncState === 'spinning'
                  ? 'rotate-[360deg] opacity-100'
                  : syncState === 'done'
                  ? 'rotate-[360deg] scale-50 opacity-0'
                  : 'opacity-100'
              }`}
              strokeWidth={1.75}
            />
            <Check
              className={`absolute w-[17px] h-[17px] transition-[transform,opacity] duration-250 ease-[cubic-bezier(0.22,1,0.36,1)] ${
                syncState === 'done' ? 'scale-100 opacity-100' : 'scale-50 opacity-0'
              }`}
              strokeWidth={2.4}
            />
          </button>

          {/* 3. Notifications Bell (Origin-Aware Popover) */}
          <AdminNotificationsMenu />

          {/* 4. Sliding Segmented Theme Toggle (Sun / Moon) */}
          <button
            type="button"
            aria-label="Toggle dark and light theme"
            title="Toggle theme"
            onClick={toggleTheme}
            className="relative w-[66px] h-9 p-[3px] rounded-[10px] border border-border hover:border-foreground/20 bg-[#EFF4F1] dark:bg-[#161412] grid grid-cols-2 items-center transition-colors shrink-0"
          >
            <span
              aria-hidden="true"
              className={`absolute top-[3px] left-[3px] w-7 h-7 rounded-[7px] bg-card border border-border transition-transform duration-[340ms] ease-[cubic-bezier(0.22,1,0.36,1)] ${
                isDark ? 'translate-x-[30px]' : 'translate-x-0'
              }`}
            />
            <span
              aria-hidden="true"
              className={`relative z-10 flex items-center justify-center transition-colors ${
                !isDark ? 'text-foreground' : 'text-muted-foreground'
              }`}
            >
              <Sun className="w-[14px] h-[14px]" strokeWidth={1.9} />
            </span>
            <span
              aria-hidden="true"
              className={`relative z-10 flex items-center justify-center transition-colors ${
                isDark ? 'text-foreground' : 'text-muted-foreground'
              }`}
            >
              <Moon className="w-[14px] h-[14px]" strokeWidth={1.9} />
            </span>
          </button>

          {/* 5. + New Quick Action Menu */}
          <OriginAwareMenu
            widthClass="w-[204px]"
            ariaLabel="Create new"
            items={[
              {
                id: 'new-release',
                label: 'New App Release',
                icon: <Plus className="w-4 h-4" strokeWidth={2} />,
                onSelect: () => router.push('/admin/store/new'),
              },
              {
                id: 'add-question',
                label: 'Add Question',
                icon: <Plus className="w-4 h-4" strokeWidth={2} />,
                onSelect: () => router.push('/admin/questions'),
              },
              {
                id: 'create-note',
                label: 'Create Note',
                icon: <Plus className="w-4 h-4" strokeWidth={2} />,
                onSelect: () => router.push('/admin/notes'),
              },
            ]}
            trigger={({ ref, onClick, 'aria-expanded': expanded, 'aria-haspopup': hasPopup }) => (
              <button
                ref={ref}
                type="button"
                aria-label="New"
                aria-expanded={expanded}
                aria-haspopup={hasPopup}
                onClick={onClick}
                className="h-9 w-9 sm:w-auto sm:px-3.5 rounded-[10px] bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] dark:hover:bg-[#0C9C5B] text-white text-[13px] font-semibold inline-flex items-center justify-center gap-1.5 transition-all active:scale-[0.96] shrink-0"
              >
                <Plus className="w-4 h-4 shrink-0" strokeWidth={2.3} />
                <span className="hidden sm:inline">New</span>
              </button>
            )}
          />

          <span
            aria-hidden="true"
            className="hidden sm:block w-px h-[22px] bg-border mx-0.5 shrink-0"
          />

          {/* 6. Profile Dropdown */}
          <OriginAwareMenu
            widthClass="w-[216px]"
            ariaLabel="Account menu"
            trigger={({ ref, open, onClick, 'aria-expanded': expanded, 'aria-haspopup': hasPopup }) => (
              <button
                ref={ref}
                type="button"
                aria-label="Account menu"
                aria-expanded={expanded}
                aria-haspopup={hasPopup}
                onClick={onClick}
                className="h-9 pl-[3px] pr-2 py-[3px] rounded-[10px] border border-border bg-card hover:bg-secondary hover:border-foreground/20 inline-flex items-center gap-1.5 transition-all active:scale-[0.96] shrink-0"
              >
                <span className="w-7 h-7 rounded-[7px] bg-[#E5F0E7] dark:bg-[#142B23] text-[#036D3D] dark:text-[#10B981] border border-border text-[11.5px] font-bold flex items-center justify-center select-none">
                  {initials}
                </span>
                <ChevronDown
                  className={`w-3.5 h-3.5 text-muted-foreground transition-transform duration-250 ease-[cubic-bezier(0.22,1,0.36,1)] ${
                    open ? 'rotate-180' : ''
                  }`}
                  strokeWidth={2}
                />
              </button>
            )}
          >
            {(close) => (
              <div className="p-1.5">
                <div className="px-2.5 py-2 border-b border-border mb-1">
                  <div className="text-[13px] font-semibold text-foreground truncate">
                    {displayName}
                  </div>
                  {subtitle && (
                    <div className="text-[11.5px] text-muted-foreground truncate mt-0.5 font-mono">
                      {subtitle}
                    </div>
                  )}
                </div>
                <button
                  type="button"
                  onClick={() => {
                    close();
                    router.push('/admin/users');
                  }}
                  className="w-full text-left px-2.5 py-2 rounded-[8px] hover:bg-secondary text-[13px] font-medium text-foreground flex items-center gap-2.5 transition-colors"
                >
                  <User className="w-[15px] h-[15px] text-muted-foreground" strokeWidth={1.8} />
                  <span>Users</span>
                </button>
                <a
                  href="/store"
                  target="_blank"
                  rel="noreferrer"
                  onClick={close}
                  className="w-full text-left px-2.5 py-2 rounded-[8px] hover:bg-secondary text-[13px] font-medium text-foreground flex items-center gap-2.5 transition-colors"
                >
                  <ExternalLink className="w-[15px] h-[15px] text-muted-foreground" strokeWidth={1.8} />
                  <span>Public Store</span>
                </a>
                <div className="my-1 mx-1.5 h-px bg-border" />
                <button
                  type="button"
                  onClick={() => {
                    close();
                    onLogoutClick();
                  }}
                  className="w-full text-left px-2.5 py-2 rounded-[8px] hover:bg-rose-50 dark:hover:bg-rose-950/35 text-[13px] font-medium text-rose-600 dark:text-rose-400 flex items-center gap-2.5 transition-colors"
                >
                  <LogOut className="w-[15px] h-[15px]" strokeWidth={1.8} />
                  <span>Log out</span>
                </button>
              </div>
            )}
          </OriginAwareMenu>
        </div>
      </header>
    </div>
  );
}
