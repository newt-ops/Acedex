'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { usePathname, useRouter } from 'next/navigation';
import { useWebAuth } from '../../context/WebAuthContext';
import { BrandLogo } from '../../components/ui/BrandLogo';
import { ThemeToggle } from '../../components/ui/ThemeToggle';
import { HugeiconsIcon } from '@hugeicons/react';
import {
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
  { href: '/admin/questions', label: 'Questions', icon: Note01Icon },
  { href: '/admin/notes', label: 'Notes', icon: SmartPhone01Icon },
];

export default function AdminLayout({ children }: { children: React.ReactNode }) {
  const pathname = usePathname();
  const router = useRouter();
  const { user, loading, isAuthenticated, isAdmin, logout } = useWebAuth();
  const [sidebarOpen, setSidebarOpen] = useState(false);

  const isLoginRoute = pathname === '/admin/login';
  const isLegacyCollectorRoute =
    pathname?.startsWith('/admin/questions') || pathname?.startsWith('/admin/notes');

  useEffect(() => {
    if (isLoginRoute || isLegacyCollectorRoute) return;
    if (!loading && (!isAuthenticated || !isAdmin)) {
      router.replace('/admin/login');
    }
  }, [loading, isAuthenticated, isAdmin, isLoginRoute, isLegacyCollectorRoute, router]);

  // Keep /admin/login and legacy collector-ID routes standalone
  if (isLoginRoute || isLegacyCollectorRoute) {
    return <>{children}</>;
  }

  if (loading || !isAuthenticated || !isAdmin) {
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

  const handleLogout = async () => {
    await logout();
    router.replace('/admin/login');
  };

  const renderSidebarLinks = () => (
    <div className="flex flex-col h-full">
      <div className="h-16 px-5 flex items-center justify-between border-b border-border shrink-0">
        <Link href="/admin" className="inline-flex items-center gap-2.5">
          <BrandLogo className="w-7 h-7 rounded-[8px]" />
          <span className="font-display text-[17px] font-extrabold tracking-[-0.025em] text-foreground">
            Console
          </span>
        </Link>
        <button
          type="button"
          aria-label="Close sidebar"
          onClick={() => setSidebarOpen(false)}
          className="lg:hidden p-1.5 rounded-lg text-muted-foreground hover:bg-secondary"
        >
          <HugeiconsIcon icon={Cancel01Icon} size={18} />
        </button>
      </div>

      <nav className="flex-1 overflow-y-auto px-3 py-4 space-y-6">
        <div className="space-y-1">
          {MAIN_NAV.map((item) => {
            const active = item.exact
              ? pathname === item.href
              : pathname?.startsWith(item.href);
            return (
              <Link
                key={item.href}
                href={item.href}
                onClick={() => setSidebarOpen(false)}
                className={`flex items-center gap-2.5 px-3 py-2 rounded-xl text-[13.5px] font-semibold transition-colors ${
                  active
                    ? 'bg-[#036D3D] dark:bg-[#0A874E] text-white'
                    : 'text-muted-foreground hover:text-foreground hover:bg-secondary'
                }`}
              >
                <HugeiconsIcon icon={item.icon} size={17} strokeWidth={1.9} />
                <span>{item.label}</span>
              </Link>
            );
          })}
        </div>

        <div className="space-y-1 pt-4 border-t border-border">
          {COLLECTOR_NAV.map((item) => (
            <Link
              key={item.href}
              href={item.href}
              onClick={() => setSidebarOpen(false)}
              className="flex items-center gap-2.5 px-3 py-2 rounded-xl text-[13.5px] font-semibold text-muted-foreground hover:text-foreground hover:bg-secondary transition-colors"
            >
              <HugeiconsIcon icon={item.icon} size={17} strokeWidth={1.9} />
              <span>{item.label}</span>
            </Link>
          ))}
        </div>

        <div className="pt-4 border-t border-border">
          <Link
            href="/store"
            className="flex items-center gap-2.5 px-3 py-2 rounded-xl text-[13px] font-semibold text-muted-foreground hover:text-foreground hover:bg-secondary transition-colors"
          >
            <HugeiconsIcon icon={Store01Icon} size={16} strokeWidth={1.9} />
            <span>Public Store ↗</span>
          </Link>
        </div>
      </nav>

      <div className="p-3 border-t border-border shrink-0 space-y-2">
        <div className="px-3 py-1.5 min-w-0">
          <div className="text-[13px] font-semibold text-foreground truncate">
            {user?.displayName}
          </div>
          <div className="text-[11.5px] text-muted-foreground truncate">
            {user?.phone || user?.email}
          </div>
        </div>
        <button
          type="button"
          onClick={handleLogout}
          className="w-full flex items-center gap-2 px-3 py-2 rounded-xl text-[13px] font-semibold text-muted-foreground hover:text-rose-600 dark:hover:text-rose-400 hover:bg-secondary transition-colors"
        >
          <HugeiconsIcon icon={Logout03Icon} size={16} strokeWidth={1.9} />
          <span>Sign out</span>
        </button>
      </div>
    </div>
  );

  return (
    <div className="min-h-screen flex bg-background">
      {/* Desktop Sidebar */}
      <aside className="hidden lg:flex w-60 flex-col border-r border-border bg-card shrink-0 sticky top-0 h-screen">
        {renderSidebarLinks()}
      </aside>

      {/* Mobile Drawer */}
      {sidebarOpen && (
        <div className="fixed inset-0 z-50 lg:hidden flex">
          <div
            className="fixed inset-0 bg-black/50"
            onClick={() => setSidebarOpen(false)}
          />
          <aside className="relative w-64 max-w-[80vw] bg-card border-r border-border h-full z-10">
            {renderSidebarLinks()}
          </aside>
        </div>
      )}

      {/* Main Content */}
      <div className="flex-1 flex flex-col min-w-0">
        <header className="h-16 px-4 sm:px-6 lg:px-8 border-b border-border bg-card/80 backdrop-blur-md sticky top-0 z-30 flex items-center justify-between gap-4">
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
              Acedex Admin
            </span>
          </div>
          <ThemeToggle variant="orbit" />
        </header>

        <main className="flex-1 p-4 sm:p-6 lg:p-8 max-w-6xl w-full mx-auto">
          {children}
        </main>
      </div>
    </div>
  );
}
