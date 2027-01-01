import {
  BarChart3,
  BookOpenText,
  FolderKanban,
  HeartHandshake,
  LayoutGrid,
  ShieldCheck,
  Smile,
  Store,
  Users,
  type LucideIcon,
} from 'lucide-react';

export interface AdminNavItem {
  href: string;
  label: string;
  icon: LucideIcon;
  exact?: boolean;
  badgeKey?: 'draftApps' | 'pendingQuestions' | 'pendingNotes';
}

export interface AdminBreadcrumb {
  label: string;
  href?: string;
}

export interface AdminPageMeta {
  title: string;
  crumbs: AdminBreadcrumb[];
}

export const SIDEBAR_COLLAPSE_KEY = 'acedex_admin_sidebar_collapsed';

export const ADMIN_NAV_ITEMS: AdminNavItem[] = [
  { href: '/admin', label: 'Overview', icon: LayoutGrid, exact: true },
  { href: '/admin/store', label: 'App Store', icon: Store, badgeKey: 'draftApps' },
  { href: '/admin/users', label: 'Users', icon: Users },
  { href: '/admin/questions', label: 'Questions', icon: FolderKanban, badgeKey: 'pendingQuestions' },
  { href: '/admin/notes', label: 'Notes', icon: BookOpenText, badgeKey: 'pendingNotes' },
  { href: '/admin/ads', label: 'Ads', icon: BarChart3 },
  { href: '/admin/credits', label: 'Credits', icon: HeartHandshake },
  { href: '/admin/presets', label: 'Presets', icon: Smile },
  { href: '/admin/audit', label: 'Audit Logs', icon: ShieldCheck },
];

export function resolveAdminPageMeta(pathname: string | null): AdminPageMeta {
  if (!pathname || pathname === '/admin') return { title: 'Dashboard', crumbs: [] };
  if (pathname === '/admin/store/new') {
    return {
      title: 'New App',
      crumbs: [{ label: 'App Store', href: '/admin/store' }, { label: 'New App' }],
    };
  }
  if (/^\/admin\/store\/[^/]+\/releases\/new/.test(pathname)) {
    const slug = pathname.split('/')[3] || '';
    return {
      title: 'New Release',
      crumbs: [
        { label: 'App Store', href: '/admin/store' },
        { label: slug, href: `/admin/store/${slug}` },
        { label: 'New Release' },
      ],
    };
  }
  if (pathname.startsWith('/admin/store/')) {
    const slug = pathname.split('/')[3] || '';
    return {
      title: slug,
      crumbs: [{ label: 'App Store', href: '/admin/store' }, { label: slug }],
    };
  }
  if (pathname.startsWith('/admin/store')) {
    return { title: 'App Store', crumbs: [{ label: 'App Store' }] };
  }
  if (pathname.startsWith('/admin/users')) {
    return { title: 'Users', crumbs: [{ label: 'Users' }] };
  }
  if (pathname.startsWith('/admin/ads')) {
    return { title: 'Ads', crumbs: [{ label: 'Ads' }] };
  }
  if (pathname.startsWith('/admin/credits')) {
    return { title: 'Credits', crumbs: [{ label: 'Credits' }] };
  }
  if (pathname.startsWith('/admin/presets')) {
    return { title: 'Presets', crumbs: [{ label: 'Presets' }] };
  }
  if (pathname.startsWith('/admin/questions')) {
    return { title: 'Questions', crumbs: [{ label: 'Questions' }] };
  }
  if (pathname.startsWith('/admin/notes')) {
    return { title: 'Notes', crumbs: [{ label: 'Notes' }] };
  }
  if (pathname.startsWith('/admin/audit')) {
    return { title: 'Audit Logs', crumbs: [{ label: 'Audit Logs' }] };
  }
  if (pathname.startsWith('/admin/ui-kit')) {
    return { title: 'UI Kit', crumbs: [{ label: 'UI Kit' }] };
  }
  return { title: 'Console', crumbs: [] };
}
