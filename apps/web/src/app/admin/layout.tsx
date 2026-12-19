'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { usePathname, useRouter } from 'next/navigation';
import { useWebAuth } from '../../context/WebAuthContext';
import { useAuth } from '../../context/AuthContext';
import { BrandLogo } from '../../components/ui/BrandLogo';
import { ThemeToggle } from '../../components/ui/ThemeToggle';
import { ConfirmDialog } from '../../components/admin/console/ConfirmDialog';
import { AdminToastProvider } from '../../components/admin/console/AdminToast';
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
  SmartPhone01Icon,
  Store01Icon,
  UserMultipleIcon,
  Loading01Icon,
} from '@hugeicons/core-free-icons';

const MAIN_NAV = [
  { href: '/admin', label: 'Overview', icon: DashboardSquare01Icon, exact: true },
  { href: '/admin/store', label: 'App Store', icon: Store01Icon, exact: false },
  { href: '/admin/users', label: 'Users', icon: UserMultipleIcon, exact: false },
  { href: '/admin/ads', label: 'Ads', icon: PresentationBarChart01Icon, exact: false },
  { href: '/admin/audit', label: 'Audit Logs', icon: FileValidationIcon, exact: false },
];

const COLLECTOR_NAV = [
  { href: '/admin/questions', label: 'Questions', icon: Note01Icon, exact: false },
  { href: '/admin/notes', label: 'Notes', icon: SmartPhone01Icon, exact: false },
];

const COLLAPSE_KEY = 'acedex_admin_sidebar_collapsed';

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

  const isLoginRoute = pathname === '/admin/login';
  const isCollectorRoute =
    pathname?.startsWith('/admin/questions') || pathname?.startsWith('/admin/notes');

  useEffect(() => {
    try {
      setCollapsed(localStorage.getItem(COLLAPSE_KEY) === 'true');
    } catch {}
  }, []);

  const toggleCollapsed = () => {
    setCollapsed((prev) => {
      const next = !prev;
      try {
        localStorage.setItem(COLLAPSE_KEY, String(next));
      } catch {}
      return next;
    });
  };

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

  const displayName = user?.displayName || collectorProfile?.name || 'Admin';
  const displaySub = user?.phone || user?.email || collectorProfile?.contributorId || '';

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
          className={`h-16 border-b border-border shrink-0 flex items-center ${
            isNarrow ? 'justify-center px-2' : 'justify-between px-4'
          }`}
        >
          <Link href="/admin" className="inline-flex items-center gap-2.5 min-w-0">
            <BrandLogo className="w-7 h-7 rounded-[8px] shrink-0" />
            {!isNarrow && (
              <span className="font-display text-[17px] font-extrabold tracking-[-0.025em] text-foreground truncate">
                Console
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
              <HugeiconsIcon icon={Cancel01Icon} size={18} />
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
                <HugeiconsIcon icon={ArrowLeft01Icon} size={16} />
              </button>
            )
          )}
        </div>

        {!isMobileDrawer && isNarrow && (
          <div className="pt-3 flex justify-center">
            <button
              type="button"
              aria-label="Expand sidebar"
              title="Expand sidebar"
              onClick={toggleCollapsed}
              className="p-1.5 rounded-lg text-muted-foreground hover:text-foreground hover:bg-secondary transition-colors"
            >
              <HugeiconsIcon icon={ArrowRight01Icon} size={16} />
            </button>
          </div>
        )}

        <nav className={`flex-1 overflow-y-auto py-4 space-y-6 ${isNarrow ? 'px-2' : 'px-3'}`}>
          <div className="space-y-1">
            {MAIN_NAV.map((item) => {
              const active = item.exact
                ? pathname === item.href
                : pathname?.startsWith(item.href);
              return (
                <Link
                  key={item.href}
                  href={item.href}
                  title={isNarrow ? item.label : undefined}
                  aria-label={item.label}
                  onClick={() => setSidebarOpen(false)}
                  className={`flex items-center rounded-xl text-[13.5px] font-semibold transition-colors ${
                    isNarrow ? 'justify-center p-2.5' : 'gap-2.5 px-3 py-2'
                  } ${
                    active
                      ? 'bg-[#036D3D] dark:bg-[#0A874E] text-white'
                      : 'text-muted-foreground hover:text-foreground hover:bg-secondary'
                  }`}
                >
                  <HugeiconsIcon icon={item.icon} size={17} strokeWidth={1.9} className="shrink-0" />
                  {!isNarrow && <span className="truncate">{item.label}</span>}
                </Link>
              );
            })}
          </div>

          <div className="space-y-1 pt-4 border-t border-border">
            {COLLECTOR_NAV.map((item) => {
              const active = pathname?.startsWith(item.href);
              return (
                <Link
                  key={item.href}
                  href={item.href}
                  title={isNarrow ? item.label : undefined}
                  aria-label={item.label}
                  onClick={() => setSidebarOpen(false)}
                  className={`flex items-center rounded-xl text-[13.5px] font-semibold transition-colors ${
                    isNarrow ? 'justify-center p-2.5' : 'gap-2.5 px-3 py-2'
                  } ${
                    active
                      ? 'bg-[#036D3D] dark:bg-[#0A874E] text-white'
                      : 'text-muted-foreground hover:text-foreground hover:bg-secondary'
                  }`}
                >
                  <HugeiconsIcon icon={item.icon} size={17} strokeWidth={1.9} className="shrink-0" />
                  {!isNarrow && <span className="truncate">{item.label}</span>}
                </Link>
              );
            })}
          </div>

          <div className="pt-4 border-t border-border">
            <Link
              href="/store"
              title={isNarrow ? 'Public Store' : undefined}
              aria-label="Public Store"
              className={`flex items-center rounded-xl text-[13px] font-semibold text-muted-foreground hover:text-foreground hover:bg-secondary transition-colors ${
                isNarrow ? 'justify-center p-2.5' : 'gap-2.5 px-3 py-2'
              }`}
            >
              <HugeiconsIcon icon={Store01Icon} size={16} strokeWidth={1.9} className="shrink-0" />
              {!isNarrow && <span className="truncate">Store ↗</span>}
            </Link>
          </div>
        </nav>

        <div className={`p-3 border-t border-border shrink-0 space-y-2`}>
          {!isNarrow && (
            <div className="px-3 py-1 min-w-0">
              <div className="text-[13px] font-semibold text-foreground truncate">
                {displayName}
              </div>
              {displaySub && (
                <div className="text-[11.5px] text-muted-foreground truncate">
                  {displaySub}
                </div>
              )}
            </div>
          )}
          <button
            type="button"
            title={isNarrow ? 'Sign out' : undefined}
            aria-label="Sign out"
            onClick={() => setShowLogoutConfirm(true)}
            className={`w-full flex items-center rounded-xl text-[13px] font-semibold text-muted-foreground hover:text-rose-600 dark:hover:text-rose-400 hover:bg-secondary transition-colors ${
              isNarrow ? 'justify-center p-2.5' : 'gap-2 px-3 py-2'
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
            collapsed ? 'w-[72px]' : 'w-60'
          }`}
        >
          {renderSidebarLinks(false)}
        </aside>

        {/* Mobile Drawer */}
        {sidebarOpen && (
          <div className="fixed inset-0 z-50 lg:hidden flex">
            <div
              className="fixed inset-0 bg-black/50"
              onClick={() => setSidebarOpen(false)}
            />
            <aside className="relative w-64 max-w-[82vw] bg-card border-r border-border h-full z-10">
              {renderSidebarLinks(true)}
            </aside>
          </div>
        )}

        {/* Main Content */}
        <div className="flex-1 flex flex-col min-w-0">
          <header className="h-16 px-4 sm:px-6 lg:px-8 border-b border-border bg-card/85 backdrop-blur-md sticky top-0 z-30 flex items-center justify-between gap-4">
            <div className="flex items-center gap-3 min-w-0">
              <button
                type="button"
                aria-label="Open menu"
                onClick={() => setSidebarOpen(true)}
                className="lg:hidden p-2 rounded-xl border border-border text-foreground hover:bg-secondary"
              >
                <HugeiconsIcon icon={Menu01Icon} size={18} />
              </button>
              <span className="text-[13px] font-semibold text-muted-foreground truncate">
                Acedex Console
              </span>
            </div>
            <ThemeToggle variant="orbit" />
          </header>

          <main className="flex-1 p-4 sm:p-6 lg:p-8 max-w-[1380px] w-full mx-auto">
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
      </div>
    </AdminToastProvider>
  );
}
