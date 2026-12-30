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
import { AdminNotificationsMenu } from '../../components/admin/console/AdminNotificationsMenu';
import {
  BarChart3,
  BookOpenText,
  ChevronLeft,
  ChevronRight,
  ExternalLink,
  FolderKanban,
  Home,
  LayoutGrid,
  Loader2,
  LogOut,
  Menu,
  Plus,
  Search,
  ShieldCheck,
  Store,
  Users,
  X,
  type LucideIcon,
} from 'lucide-react';

interface NavItem {
  href: string;
  label: string;
  icon: LucideIcon;
  exact?: boolean;
  badgeKey?: 'draftApps' | 'pendingQuestions' | 'pendingNotes';
}

const NAV_ITEMS: NavItem[] = [
  { href: '/admin', label: 'Overview', icon: LayoutGrid, exact: true },
  { href: '/admin/store', label: 'App Store', icon: Store, badgeKey: 'draftApps' },
  { href: '/admin/users', label: 'Users', icon: Users },
  { href: '/admin/questions', label: 'Questions', icon: FolderKanban, badgeKey: 'pendingQuestions' },
  { href: '/admin/notes', label: 'Notes', icon: BookOpenText, badgeKey: 'pendingNotes' },
  { href: '/admin/ads', label: 'Ads', icon: BarChart3 },
  { href: '/admin/audit', label: 'Audit Logs', icon: ShieldCheck },
];

const COLLAPSE_KEY = 'acedex_admin_sidebar_collapsed';

function resolvePageMeta(pathname: string | null): { title: string; crumbs: string[] } {
  if (!pathname || pathname === '/admin') return { title: 'Dashboard', crumbs: [] };
  if (pathname === '/admin/store/new') return { title: 'New App', crumbs: ['App Store', 'New App'] };
  if (/^\/admin\/store\/[^/]+\/releases\/new/.test(pathname)) {
    const slug = pathname.split('/')[3] || '';
    return { title: 'New Release', crumbs: ['App Store', slug, 'New Release'] };
  }
  if (pathname.startsWith('/admin/store/')) {
    const slug = pathname.split('/')[3] || '';
    return { title: slug, crumbs: ['App Store', slug] };
  }
  if (pathname.startsWith('/admin/store')) return { title: 'App Store', crumbs: ['App Store'] };
  if (pathname.startsWith('/admin/users')) return { title: 'Users', crumbs: ['Users'] };
  if (pathname.startsWith('/admin/ads')) return { title: 'Ads', crumbs: ['Ads'] };
  if (pathname.startsWith('/admin/questions')) return { title: 'Questions', crumbs: ['Questions'] };
  if (pathname.startsWith('/admin/notes')) return { title: 'Notes', crumbs: ['Notes'] };
  if (pathname.startsWith('/admin/audit')) return { title: 'Audit Logs', crumbs: ['Audit Logs'] };
  return { title: 'Console', crumbs: [] };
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
  const [sidebarBadges, setSidebarBadges] = useState({
    draftApps: 0,
    pendingQuestions: 0,
    pendingNotes: 0,
  });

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
      .getAdminOverview(7)
      .then((overview) => {
        if (overview?.queues) {
          setSidebarBadges({
            draftApps: overview.queues.draftApps || 0,
            pendingQuestions: overview.queues.pendingQuestions || 0,
            pendingNotes: overview.queues.pendingNotes || 0,
          });
        }
      })
      .catch(() => {
        webApi
          .listAdminApps()
          .then((list) => {
            setSidebarBadges((prev) => ({
              ...prev,
              draftApps: (list || []).filter((a) => a.status === 'draft').length,
            }));
          })
          .catch(() => {});
      });
  }, [authorized, isLoginRoute, pathname]);

  if (isLoginRoute) {
    return <>{children}</>;
  }

  if (authLoading || !authorized) {
    return (
      <div className="min-h-screen flex items-center justify-center bg-[#EFF4F1] dark:bg-[#161412]">
        <Loader2 className="w-6 h-6 animate-spin text-[#036D3D] dark:text-[#34D399]" />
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

  const pageMeta = resolvePageMeta(pathname);
  const displayName = user?.displayName || collectorProfile?.name || 'Admin';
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

  const renderSidebar = (isMobileDrawer = false) => {
    const isNarrow = !isMobileDrawer && collapsed;

    return (
      <div className="flex flex-col h-full bg-card">
        {/* Top Brand Block (eDash airy spacing) */}
        <div
          className={`h-[72px] shrink-0 flex items-center ${
            isNarrow ? 'justify-center px-2' : 'justify-between px-5'
          }`}
        >
          <Link href="/admin" className="inline-flex items-center gap-3 min-w-0">
            <BrandLogo className="w-9 h-9 rounded-[11px] shrink-0" />
            {!isNarrow && (
              <span className="font-display text-[20px] font-extrabold tracking-[-0.03em] text-foreground truncate">
                Acedex
              </span>
            )}
          </Link>

          {isMobileDrawer ? (
            <button
              type="button"
              aria-label="Close sidebar"
              onClick={() => setSidebarOpen(false)}
              className="p-1.5 rounded-xl text-muted-foreground hover:bg-secondary hover:text-foreground transition-colors"
            >
              <X className="w-[18px] h-[18px]" strokeWidth={2} />
            </button>
          ) : (
            !isNarrow && (
              <button
                type="button"
                aria-label="Collapse sidebar"
                title="Collapse sidebar"
                onClick={toggleCollapsed}
                className="w-7 h-7 rounded-lg text-muted-foreground hover:text-foreground hover:bg-secondary flex items-center justify-center transition-colors"
              >
                <ChevronLeft className="w-4 h-4" strokeWidth={2} />
              </button>
            )
          )}
        </div>

        {/* Collapsed expand trigger */}
        {!isMobileDrawer && isNarrow && (
          <div className="flex justify-center pb-2">
            <button
              type="button"
              aria-label="Expand sidebar"
              title="Expand sidebar"
              onClick={toggleCollapsed}
              className="w-8 h-8 rounded-xl border border-border text-muted-foreground hover:text-foreground hover:bg-secondary flex items-center justify-center transition-colors"
            >
              <ChevronRight className="w-4 h-4" strokeWidth={2} />
            </button>
          </div>
        )}

        {/* Airy Single-Column Nav (eDash signature style) */}
        <nav className={`flex-1 overflow-y-auto pt-2 pb-4 space-y-1.5 ${isNarrow ? 'px-3' : 'px-4'}`}>
          {NAV_ITEMS.map((item) => {
            const Icon = item.icon;
            const active = item.exact
              ? pathname === item.href
              : Boolean(pathname?.startsWith(item.href));
            const badgeCount = item.badgeKey ? sidebarBadges[item.badgeKey] || 0 : 0;

            return (
              <Link
                key={item.href}
                href={item.href}
                title={isNarrow ? item.label : undefined}
                aria-label={item.label}
                onClick={() => setSidebarOpen(false)}
                className={`group relative flex items-center rounded-[14px] text-[13.5px] font-medium transition-colors ${
                  isNarrow
                    ? 'w-[48px] h-[48px] mx-auto justify-center'
                    : 'justify-between px-4 py-3'
                } ${
                  active
                    ? 'bg-[#036D3D] dark:bg-[#0A874E] text-white font-semibold'
                    : 'text-[#5C6460] dark:text-[#A4A19D] hover:bg-[#EFF4F1] dark:hover:bg-[#2E2B28] hover:text-foreground'
                }`}
              >
                <span className="inline-flex items-center gap-3.5 min-w-0">
                  <Icon
                    className={`w-[20px] h-[20px] shrink-0 ${
                      active ? 'text-white' : 'text-[#5C6460] dark:text-[#A4A19D] group-hover:text-foreground'
                    }`}
                    strokeWidth={active ? 2.1 : 1.85}
                  />
                  {!isNarrow && <span className="truncate">{item.label}</span>}
                </span>

                {/* eDash soft circular amber notification bubble */}
                {!isNarrow && badgeCount > 0 && (
                  <span
                    className={`min-w-[22px] h-[22px] px-1.5 rounded-full inline-flex items-center justify-center text-[11px] font-bold tabular-nums ${
                      active
                        ? 'bg-white/25 text-white'
                        : 'bg-[#FDE9CE] dark:bg-[#3A2B18] text-[#9A5B0A] dark:text-[#FBBF24]'
                    }`}
                  >
                    {badgeCount}
                  </span>
                )}

                {isNarrow && badgeCount > 0 && (
                  <span className="absolute -top-0.5 -right-0.5 min-w-[18px] h-[18px] px-1 rounded-full bg-[#FDE9CE] dark:bg-[#3A2B18] text-[#9A5B0A] dark:text-[#FBBF24] border border-card inline-flex items-center justify-center text-[10px] font-bold tabular-nums">
                    {badgeCount}
                  </span>
                )}
              </Link>
            );
          })}
        </nav>

        {/* eDash Bottom Utility Stack */}
        <div className={`shrink-0 pt-2 pb-5 space-y-2.5 ${isNarrow ? 'px-3' : 'px-4'}`}>
          {/* Soft Neutral Pill Button (Public Store) */}
          <Link
            href="/store"
            target="_blank"
            title={isNarrow ? 'Public Store' : undefined}
            aria-label="Public Store"
            className={`flex items-center rounded-[14px] bg-[#EFF2F0] dark:bg-[#2E2B28] hover:bg-[#E4EAE7] dark:hover:bg-[#383430] text-foreground text-[13px] font-semibold transition-colors ${
              isNarrow ? 'w-[48px] h-[44px] mx-auto justify-center' : 'gap-3 px-4 py-3'
            }`}
          >
            <ExternalLink className="w-[18px] h-[18px] shrink-0 text-[#454D49] dark:text-[#C5C1BC]" strokeWidth={1.9} />
            {!isNarrow && <span className="truncate">Public Store</span>}
          </Link>

          {/* Warm Tinted Quick-Action Card (eDash style, zero glow) */}
          <Link
            href="/admin/store/new"
            title={isNarrow ? 'New App' : undefined}
            aria-label="New App"
            onClick={() => setSidebarOpen(false)}
            className={`block rounded-[16px] bg-[#FEF4E6] dark:bg-[#2C2418] hover:bg-[#FDEBD2] dark:hover:bg-[#352B1C] transition-colors ${
              isNarrow ? 'w-[48px] h-[44px] mx-auto flex items-center justify-center' : 'p-3.5'
            }`}
          >
            {isNarrow ? (
              <Plus className="w-[19px] h-[19px] text-[#9A5B0A] dark:text-[#FBBF24]" strokeWidth={2.2} />
            ) : (
              <div className="space-y-1">
                <div className="flex items-center gap-2 text-[13px] font-bold text-[#2A2319] dark:text-[#F5EFE6]">
                  <Plus className="w-4 h-4 text-[#9A5B0A] dark:text-[#FBBF24]" strokeWidth={2.4} />
                  <span>New App Release</span>
                </div>
                <div className="flex items-center justify-between text-[11.5px] font-medium text-[#7A6A53] dark:text-[#B9AA92]">
                  <span>Publish to store</span>
                  <ChevronRight className="w-3.5 h-3.5" strokeWidth={2.2} />
                </div>
              </div>
            )}
          </Link>

          {/* Crisp Rose Logout Action */}
          <button
            type="button"
            title={isNarrow ? 'Log out' : undefined}
            aria-label="Log out"
            onClick={() => setShowLogoutConfirm(true)}
            className={`flex items-center rounded-[14px] text-rose-500 dark:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/30 text-[13.5px] font-semibold transition-colors ${
              isNarrow ? 'w-[48px] h-[44px] mx-auto justify-center' : 'w-full gap-3 px-4 py-2.5'
            }`}
          >
            <LogOut className="w-[18px] h-[18px] shrink-0" strokeWidth={2} />
            {!isNarrow && <span>Log out</span>}
          </button>
        </div>
      </div>
    );
  };

  return (
    <AdminToastProvider>
      <div className="min-h-screen flex bg-[#EFF4F1] dark:bg-[#161412]">
        {/* Desktop eDash Sidebar */}
        <aside
          className={`hidden lg:flex flex-col border-r border-border bg-card shrink-0 sticky top-0 h-screen transition-[width] duration-200 ${
            collapsed ? 'w-[80px]' : 'w-[248px]'
          }`}
        >
          {renderSidebar(false)}
        </aside>

        {/* Mobile Drawer */}
        {sidebarOpen && (
          <div className="fixed inset-0 z-[90] lg:hidden flex">
            <div className="fixed inset-0 bg-black/50" onClick={() => setSidebarOpen(false)} />
            <aside className="relative w-[264px] max-w-[84vw] bg-card border-r border-border h-full z-10">
              {renderSidebar(true)}
            </aside>
          </div>
        )}

        {/* Main Workspace */}
        <div className="flex-1 flex flex-col min-w-0">
          {/* eDash Clean Top Header */}
          <header className="sticky top-0 z-30 bg-card border-b border-border">
            <div className="h-[60px] px-4 sm:px-6 flex items-center justify-between gap-3">
              <div className="flex items-center gap-3 min-w-0">
                <button
                  type="button"
                  aria-label="Open menu"
                  onClick={() => setSidebarOpen(true)}
                  className="lg:hidden p-2 rounded-xl border border-border text-foreground hover:bg-secondary shrink-0"
                >
                  <Menu className="w-[18px] h-[18px]" strokeWidth={2} />
                </button>
                <span className="font-display text-[19px] font-bold tracking-[-0.02em] text-foreground truncate">
                  {pageMeta.title}
                </span>
              </div>

              <div className="flex items-center gap-2.5 shrink-0">
                <button
                  type="button"
                  onClick={() => setCommandOpen(true)}
                  className="hidden sm:inline-flex items-center gap-2 px-3 py-1.5 rounded-xl border border-border bg-[#F4F7F5] dark:bg-[#2E2B28] hover:bg-secondary text-[12.5px] text-muted-foreground transition-colors"
                >
                  <Search className="w-3.5 h-3.5" strokeWidth={2} />
                  <span className="hidden md:inline">Search...</span>
                  <kbd className="hidden md:inline px-1.5 py-0.5 rounded-md bg-card text-[10px] font-mono text-muted-foreground border border-border">
                    ⌘K
                  </kbd>
                </button>

                <AdminNotificationsMenu />

                <ThemeToggle variant="orbit" />

                <div
                  title={displayName}
                  className="w-9 h-9 rounded-[11px] border border-border bg-[#EFF4F1] dark:bg-[#2E2B28] flex items-center justify-center text-[11.5px] font-extrabold text-[#036D3D] dark:text-[#34D399] shrink-0"
                >
                  {initials}
                </div>
              </div>
            </div>

            {/* Subtle Breadcrumb Strip */}
            <div className="h-[34px] px-4 sm:px-6 border-t border-border/70 flex items-center gap-2 text-[12px] text-muted-foreground">
              <Link
                href="/admin"
                aria-label="Dashboard home"
                className="inline-flex items-center text-[#036D3D] dark:text-[#34D399] hover:opacity-80 transition-opacity"
              >
                <Home className="w-3.5 h-3.5" strokeWidth={2.2} />
              </Link>
              {pageMeta.crumbs.map((crumb, idx) => (
                <React.Fragment key={`${crumb}-${idx}`}>
                  <span className="text-muted-foreground/45">/</span>
                  <span
                    className={
                      idx === pageMeta.crumbs.length - 1
                        ? 'font-semibold text-foreground/80 truncate'
                        : 'truncate'
                    }
                  >
                    {crumb}
                  </span>
                </React.Fragment>
              ))}
            </div>
          </header>

          <main className="flex-1 px-4 sm:px-6 py-5 max-w-[1460px] w-full mx-auto">
            {children}
          </main>
        </div>

        <ConfirmDialog
          open={showLogoutConfirm}
          title="Log out?"
          description="You will need your phone and PIN to sign back in."
          confirmLabel="Log out"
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
