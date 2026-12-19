'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { usePathname, useRouter } from 'next/navigation';
import { useWebAuth } from '../../context/WebAuthContext';
import { useAuth } from '../../context/AuthContext';
import { webApi } from '../../lib/web-api';
import { BrandLogo } from '../../components/ui/BrandLogo';
import { ThemeToggle } from '../../components/ui/ThemeToggle';
import { ConfirmDialog } from '../../components/admin/console/ConfirmDialog';
import { AdminToastProvider } from '../../components/admin/console/AdminToast';
import { CommandPalette } from '../../components/admin/console/CommandPalette';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  ArrowLeft01Icon,
  ArrowRight01Icon,
  Cancel01Icon,
  DashboardSquare01Icon,
  FileValidationIcon,
  Logout03Icon,
  Menu01Icon,
  Note01Icon,
  PresentationBarChart01Icon,
  Search01Icon,
  SmartPhone01Icon,
  Store01Icon,
  UserMultipleIcon,
  Loading01Icon,
  Notification01Icon,
} from '@hugeicons/core-free-icons';

interface NavGroup {
  title: string;
  items: Array<{
    href: string;
    label: string;
    icon: any;
    exact?: boolean;
    external?: boolean;
    badgeKey?: 'draftApps' | 'draftUnits';
  }>;
}

const NAV_GROUPS: NavGroup[] = [
  {
    title: 'Workspace',
    items: [{ href: '/admin', label: 'Overview', icon: DashboardSquare01Icon, exact: true }],
  },
  {
    title: 'Distribution',
    items: [{ href: '/admin/store', label: 'App Store', icon: Store01Icon, badgeKey: 'draftApps' }],
  },
  {
    title: 'Operations',
    items: [
      { href: '/admin/users', label: 'Users', icon: UserMultipleIcon },
      { href: '/admin/questions', label: 'Questions', icon: Note01Icon },
      { href: '/admin/notes', label: 'Notes', icon: SmartPhone01Icon },
      { href: '/admin/audit', label: 'Audit Logs', icon: FileValidationIcon },
    ],
  },
  {
    title: 'Monetization',
    items: [{ href: '/admin/ads', label: 'Ads', icon: PresentationBarChart01Icon }],
  },
  {
    title: 'External',
    items: [{ href: '/store', label: 'Public Store', icon: Store01Icon, external: true }],
  },
];

const COLLAPSE_KEY = 'acedex_admin_sidebar_collapsed';

function resolveBreadcrumb(pathname: string | null): string {
  if (!pathname || pathname === '/admin') return 'Overview';
  if (pathname === '/admin/store/new') return 'App Store / New App';
  if (/^\/admin\/store\/[^/]+\/releases\/new/.test(pathname)) return 'App Store / New Release';
  if (pathname.startsWith('/admin/store/')) {
    const slug = pathname.split('/')[3] || '';
    return `App Store / ${slug}`;
  }
  if (pathname.startsWith('/admin/store')) return 'App Store';
  if (pathname.startsWith('/admin/users')) return 'Users';
  if (pathname.startsWith('/admin/ads')) return 'Ads';
  if (pathname.startsWith('/admin/questions')) return 'Questions';
  if (pathname.startsWith('/admin/notes')) return 'Notes';
  if (pathname.startsWith('/admin/audit')) return 'Audit Logs';
  return 'Console';
}

export default function AdminLayout({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const router = useRouter();
  const { user, loading: webLoading, isAuthenticated: isWebAuth, isAdmin: isWebAdmin, logout } =
    useWebAuth();
  const {
    profile: collectorProfile,
    loading: collectorLoading,
    isAuthenticated: isCollectorAuth,
    isAdmin: isCollectorAdmin,
    logout: logoutCollector,
  } = useAuth();

  const [sidebarOpen, setSidebarOpen] = useState(false);
  const [collapsed, setCollapsed] = useState(false);
  const [showLogoutConfirm, setShowLogoutConfirm] = useState(false);
  const [loggingOut, setLoggingOut] = useState(false);
  const [commandOpen, setCommandOpen] = useState(false);
  const [draftAppsCount, setDraftAppsCount] = useState(0);
  const [apiHealthy, setApiHealthy] = useState<boolean | null>(null);

  const isLoginRoute = pathname === '/admin/login';
  const isCollectorRoute =
    pathname?.startsWith('/admin/questions') || pathname?.startsWith('/admin/notes');

  useEffect(() => {
    try {
      setCollapsed(localStorage.getItem(COLLAPSE_KEY) === 'true');
    } catch {}
  }, []);

  useEffect(() => {
    const onKey = (e: KeyboardEvent) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        setCommandOpen((o) => !o);
      }
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, []);

  const authLoading = isCollectorRoute ? webLoading && collectorLoading : webLoading;
  const authorized = isCollectorRoute
    ? (isWebAuth && isWebAdmin) || (isCollectorAuth && isCollectorAdmin)
    : isWebAuth && isWebAdmin;

  useEffect(() => {
    if (isLoginRoute) return;
    if (!authLoading && !authorized) {
      router.replace('/admin/login');
    }
  }, [authLoading, authorized, isLoginRoute, router]);

  useEffect(() => {
    if (!authorized || isLoginRoute) return;
    webApi
      .listAdminApps()
      .then((list) => {
        setDraftAppsCount((list || []).filter((a) => a.status === 'draft').length);
        setApiHealthy(true);
      })
      .catch(() => setApiHealthy(false));
  }, [authorized, isLoginRoute, pathname]);

  if (isLoginRoute) {
    return <>{children}</>;
  }

  if (authLoading || !authorized) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-background">
        <HugeiconsIcon
          icon={Loading01Icon}
          size={24}
          className="animate-spin text-muted-foreground"
        />
      </div>
    );
  }

  const toggleCollapsed = () => {
    setCollapsed((prev) => {
      const next = !prev;
      try {
        localStorage.setItem(COLLAPSE_KEY, String(next));
      } catch {}
      return next;
    });
  };

  const displayName = user?.displayName || collectorProfile?.name || 'Admin';
  const displaySub = user?.phone || user?.email || collectorProfile?.contributorId || '';
  const initials = displayName
    .split(/\s+/)
    .map((p) => p[0])
    .join('')
    .slice(0, 2)
    .toUpperCase();

  const handleConfirmLogout = async () => {
    setLoggingOut(true);
    try {
      if (isWebAuth) await logout();
      if (isCollectorAuth) logoutCollector();
      setShowLogoutConfirm(false);
      router.replace('/admin/login');
    } finally {
      setLoggingOut(false);
    }
  };

  const renderSidebarLinks = (isMobileDrawer = false) => {
    const isNarrow = !isMobileDrawer && collapsed;
    return (
      <div className="flex flex-col h-full">
        <div
          className={`h-14 border-b border-border shrink-0 flex items-center ${
            isNarrow ? 'justify-center px-2' : 'justify-between px-4'
          }`}
        >
          <Link href="/admin" className="inline-flex items-center gap-2.5 min-w-0">
            <BrandLogo className="w-7 h-7 rounded-[8px] shrink-0" />
            {!isNarrow && (
              <span className="font-display text-[16px] font-extrabold tracking-[-0.025em] text-foreground truncate">
                Acedex
              </span>
            )}
          </Link>
          {isMobileDrawer ? (
            <button
              type="button"
              aria-label="Close sidebar"
              onClick={() => setSidebarOpen(false)}
              className="p-1.5 rounded-lg text-muted-foreground hover:bg-secondary"
            >
              <HugeiconsIcon icon={Cancel01Icon} size={17} />
            </button>
          ) : (
            !isNarrow && (
              <button
                type="button"
                aria-label="Collapse sidebar"
                title="Collapse sidebar"
                onClick={toggleCollapsed}
                className="p-1.5 rounded-lg text-muted-foreground hover:text-foreground hover:bg-secondary transition-colors"
              >
                <HugeiconsIcon icon={ArrowLeft01Icon} size={15} />
              </button>
            )
          )}
        </div>

        {!isMobileDrawer && isNarrow && (
          <div className="pt-2.5 flex justify-center">
            <button
              type="button"
              aria-label="Expand sidebar"
              title="Expand sidebar"
              onClick={toggleCollapsed}
              className="p-1.5 rounded-lg text-muted-foreground hover:text-foreground hover:bg-secondary transition-colors"
            >
              <HugeiconsIcon icon={ArrowRight01Icon} size={15} />
            </button>
          </div>
        )}

        <nav className={`flex-1 overflow-y-auto py-3 space-y-4 ${isNarrow ? 'px-2' : 'px-3'}`}>
          {NAV_GROUPS.map((group) => (
            <div key={group.title} className="space-y-1">
              {!isNarrow ? (
                <div className="px-2.5 pb-1 text-[10.5px] font-bold uppercase tracking-[0.06em] text-muted-foreground/80">
                  {group.title}
                </div>
              ) : (
                <div className="mx-2 my-1 border-t border-border/70 first:hidden" />
              )}
              {group.items.map((item) => {
                const active = item.exact
                  ? pathname === item.href
                  : !item.external && pathname?.startsWith(item.href);
                const badgeCount = item.badgeKey === 'draftApps' ? draftAppsCount : 0;

                return (
                  <Link
                    key={item.href}
                    href={item.href}
                    title={isNarrow ? item.label : undefined}
                    aria-label={item.label}
                    onClick={() => setSidebarOpen(false)}
                    className={`relative flex items-center rounded-xl text-[13px] font-semibold transition-colors ${
                      isNarrow ? 'justify-center p-2.5' : 'justify-between px-2.5 py-2'
                    } ${
                      active
                        ? 'bg-[#036D3D] dark:bg-[#0A874E] text-white'
                        : 'text-muted-foreground hover:text-foreground hover:bg-secondary'
                    }`}
                  >
                    <span className="inline-flex items-center gap-2.5 min-w-0">
                      <HugeiconsIcon icon={item.icon} size={17} strokeWidth={1.9} className="shrink-0" />
                      {!isNarrow && <span className="truncate">{item.label}</span>}
                    </span>
                    {!isNarrow && badgeCount > 0 && (
                      <span
                        className={`text-[10.5px] font-bold px-1.5 py-0.5 rounded-md tabular-nums ${
                          active
                            ? 'bg-white/20 text-white'
                            : 'bg-amber-50 dark:bg-amber-950/50 text-amber-700 dark:text-amber-300 border border-amber-200 dark:border-amber-800/70'
                        }`}
                      >
                        {badgeCount}
                      </span>
                    )}
                    {isNarrow && badgeCount > 0 && (
                      <span className="absolute top-1.5 right-1.5 w-2 h-2 rounded-full bg-amber-500" />
                    )}
                  </Link>
                );
              })}
            </div>
          ))}
        </nav>

        <div className="p-2.5 border-t border-border shrink-0 space-y-1.5">
          {!isNarrow && (
            <div className="flex items-center gap-2.5 px-2.5 py-1.5 min-w-0">
              <div className="w-8 h-8 rounded-full border border-border bg-secondary flex items-center justify-center text-[11px] font-bold text-foreground shrink-0">
                {initials}
              </div>
              <div className="min-w-0">
                <div className="text-[12.5px] font-semibold text-foreground truncate">
                  {displayName}
                </div>
                {displaySub && (
                  <div className="text-[11px] font-mono text-muted-foreground truncate">
                    {displaySub}
                  </div>
                )}
              </div>
            </div>
          )}
          <button
            type="button"
            title={isNarrow ? 'Sign out' : undefined}
            aria-label="Sign out"
            onClick={() => setShowLogoutConfirm(true)}
            className={`w-full flex items-center rounded-xl text-[13px] font-semibold text-muted-foreground hover:text-rose-600 dark:hover:text-rose-400 hover:bg-secondary transition-colors ${
              isNarrow ? 'justify-center p-2.5' : 'gap-2 px-2.5 py-2'
            }`}
          >
            <HugeiconsIcon icon={Logout03Icon} size={16} strokeWidth={1.9} className="shrink-0" />
            {!isNarrow && <span>Sign out</span>}
          </button>
        </div>
      </div>
    );
  };

  return (
    <AdminToastProvider>
      <div className="min-h-screen flex bg-background">
        {/* Desktop Collapsible Sidebar */}
        <aside
          className={`hidden lg:flex flex-col border-r border-border bg-card shrink-0 sticky top-0 h-screen transition-[width] duration-200 ${
            collapsed ? 'w-[68px]' : 'w-60'
          }`}
        >
          {renderSidebarLinks(false)}
        </aside>

        {/* Mobile Drawer */}
        {sidebarOpen && (
          <div className="fixed inset-0 z-[90] lg:hidden flex">
            <div
              className="fixed inset-0 bg-black/50"
              onClick={() => setSidebarOpen(false)}
            />
            <aside className="relative w-64 max-w-[82vw] bg-card border-r border-border h-full z-10">
              {renderSidebarLinks(true)}
            </aside>
          </div>
        )}

        {/* Main Content Area */}
        <div className="flex-1 flex flex-col min-w-0">
          <header className="h-14 px-4 sm:px-6 border-b border-border bg-card sticky top-0 z-30 flex items-center justify-between gap-3">
            <div className="flex items-center gap-2.5 min-w-0">
              <button
                type="button"
                aria-label="Open menu"
                onClick={() => setSidebarOpen(true)}
                className="lg:hidden p-1.5 rounded-lg border border-border text-foreground hover:bg-secondary shrink-0"
              >
                <HugeiconsIcon icon={Menu01Icon} size={17} />
              </button>
              <div className="flex items-center gap-1.5 text-[13px] min-w-0">
                <span className="hidden sm:inline font-medium text-muted-foreground">
                  Acedex Console
                </span>
                <span className="hidden sm:inline text-muted-foreground/50">/</span>
                <span className="font-semibold text-foreground truncate">
                  {resolveBreadcrumb(pathname)}
                </span>
              </div>
              <span className="hidden md:inline-flex items-center gap-1 px-2 py-0.5 rounded-md border border-emerald-200 dark:border-emerald-800/70 bg-emerald-50 dark:bg-emerald-950/40 text-[10.5px] font-bold uppercase tracking-wide text-emerald-700 dark:text-emerald-300">
                Production
              </span>
            </div>

            <div className="flex items-center gap-2 shrink-0">
              <button
                type="button"
                onClick={() => setCommandOpen(true)}
                className="hidden sm:inline-flex items-center gap-2 px-3 py-1.5 rounded-lg border border-border bg-background hover:bg-secondary text-[12.5px] text-muted-foreground transition-colors"
              >
                <HugeiconsIcon icon={Search01Icon} size={14} />
                <span className="hidden md:inline">Search...</span>
                <kbd className="hidden md:inline px-1.5 py-0.5 rounded bg-secondary text-[10px] font-mono text-muted-foreground border border-border">
                  ⌘K
                </kbd>
              </button>

              {apiHealthy !== null && (
                <span
                  title={apiHealthy ? 'API online' : 'API unreachable'}
                  className="hidden md:inline-flex items-center gap-1.5 px-2.5 py-1 rounded-lg border border-border bg-background text-[11.5px] font-semibold text-muted-foreground"
                >
                  <span
                    className={`w-1.5 h-1.5 rounded-full ${
                      apiHealthy ? 'bg-emerald-500' : 'bg-rose-500'
                    }`}
                  />
                  <span>{apiHealthy ? 'Online' : 'Offline'}</span>
                </span>
              )}

              <Link
                href="/admin/store"
                aria-label="Draft queue"
                title={draftAppsCount > 0 ? `${draftAppsCount} draft apps` : 'No pending drafts'}
                className="relative p-1.5 rounded-lg border border-border bg-background hover:bg-secondary text-muted-foreground hover:text-foreground transition-colors"
              >
                <HugeiconsIcon icon={Notification01Icon} size={16} />
                {draftAppsCount > 0 && (
                  <span className="absolute -top-1 -right-1 min-w-[16px] h-4 px-1 rounded-full bg-amber-500 text-white text-[10px] font-bold flex items-center justify-center tabular-nums">
                    {draftAppsCount}
                  </span>
                )}
              </Link>

              <ThemeToggle variant="orbit" />
            </div>
          </header>

          <main className="flex-1 px-4 sm:px-6 py-6 max-w-[1440px] w-full mx-auto">
            {children}
          </main>
        </div>

        <ConfirmDialog
          open={showLogoutConfirm}
          title="Sign out?"
          description="You will need your phone and PIN to sign back in."
          confirmLabel="Sign out"
          variant="danger"
          loading={loggingOut}
          onConfirm={handleConfirmLogout}
          onClose={() => setShowLogoutConfirm(false)}
        />

        <CommandPalette open={commandOpen} onClose={() => setCommandOpen(false)} />
      </div>
    </AdminToastProvider>
  );
}
