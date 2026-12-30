'use client';

import React, { useCallback, useEffect, useState } from 'react';
import { usePathname, useRouter } from 'next/navigation';
import { useWebAuth } from '../../context/WebAuthContext';
import { useAuth } from '../../context/AuthContext';
import { webApi } from '../../lib/web-api';
import { ConfirmDialog } from '../../components/admin/console/ConfirmDialog';
import { AdminToastProvider } from '../../components/admin/console/AdminToast';
import { CommandPalette } from '../../components/admin/console/CommandPalette';
import { AdminSidebar, type SidebarBadgeCounts } from '../../components/admin/shell/AdminSidebar';
import { AdminHeader } from '../../components/admin/shell/AdminHeader';
import {
  resolveAdminPageMeta,
  SIDEBAR_COLLAPSE_KEY,
} from '../../components/admin/shell/nav-config';
import {
  LiquidFillLoader,
  resetAdminSplashState,
} from '../../components/admin/motion/LiquidFillLoader';
import { Loader2 } from 'lucide-react';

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
  const [sidebarBadges, setSidebarBadges] = useState<SidebarBadgeCounts>({
    draftApps: 0,
    pendingQuestions: 0,
    pendingNotes: 0,
  });

  const isLoginRoute = pathname === '/admin/login';
  const isCollectorRoute =
    pathname?.startsWith('/admin/questions') || pathname?.startsWith('/admin/notes');

  useEffect(() => {
    try {
      setCollapsed(localStorage.getItem(SIDEBAR_COLLAPSE_KEY) === 'true');
    } catch {}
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

  const refreshBadges = useCallback(async () => {
    try {
      const overview = await webApi.getAdminOverview(7);
      if (overview?.queues) {
        setSidebarBadges({
          draftApps: overview.queues.draftApps || 0,
          pendingQuestions: overview.queues.pendingQuestions || 0,
          pendingNotes: overview.queues.pendingNotes || 0,
        });
      }
    } catch {
      try {
        const list = await webApi.listAdminApps();
        setSidebarBadges((prev) => ({
          ...prev,
          draftApps: (list || []).filter((a) => a.status === 'draft').length,
        }));
      } catch {}
    }
  }, []);

  useEffect(() => {
    if (!authorized || isLoginRoute) return;
    void refreshBadges();
  }, [authorized, isLoginRoute, pathname, refreshBadges]);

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
        localStorage.setItem(SIDEBAR_COLLAPSE_KEY, String(next));
      } catch {}
      return next;
    });
  };

  const pageMeta = resolveAdminPageMeta(pathname);
  const displayName = user?.displayName || collectorProfile?.name || 'Admin';
  const accountSubtitle = user?.email || user?.phone || undefined;
  const initials = displayName
    .split(/\s+/)
    .map((p) => p[0])
    .join('')
    .slice(0, 2)
    .toUpperCase();

  const handleConfirmLogout = async () => {
    setLoggingOut(true);
    try {
      resetAdminSplashState();
      if (isWebAuth) await logout();
      if (isCollectorAuth) logoutCollector();
      setShowLogoutConfirm(false);
      router.replace('/admin/login');
    } finally {
      setLoggingOut(false);
    }
  };

  return (
    <AdminToastProvider>
      {/* One-time liquid fill splash on login / hard refresh (never conflicts with skeletons) */}
      <LiquidFillLoader />

      <div className="min-h-screen flex bg-[#EFF4F1] dark:bg-[#161412]">
        <AdminSidebar
          pathname={pathname}
          collapsed={collapsed}
          mobileOpen={sidebarOpen}
          badges={sidebarBadges}
          onToggleCollapse={toggleCollapsed}
          onCloseMobile={() => setSidebarOpen(false)}
          onLogoutClick={() => setShowLogoutConfirm(true)}
        />

        <div className="flex-1 flex flex-col min-w-0">
          <AdminHeader
            title={pageMeta.title}
            crumbs={pageMeta.crumbs}
            displayName={displayName}
            subtitle={accountSubtitle}
            initials={initials}
            onOpenMobileMenu={() => setSidebarOpen(true)}
            onOpenCommandPalette={() => setCommandOpen(true)}
            onSync={refreshBadges}
            onLogoutClick={() => setShowLogoutConfirm(true)}
          />

          <main className="flex-1 px-4 sm:px-6 py-4 max-w-[1460px] w-full mx-auto">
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
