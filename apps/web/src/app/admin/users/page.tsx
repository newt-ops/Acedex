'use client';

import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { webApi, WebUserRole } from '../../../lib/web-api';
import { useWebAuth } from '../../../context/WebAuthContext';
import { ConfirmDialog } from '../../../components/admin/console/ConfirmDialog';
import { PortalDrawer } from '../../../components/admin/console/PortalDrawer';
import {
  StatusBadge,
  formatRoleLabel,
  toneForRole,
  toneForUserStatus,
} from '../../../components/admin/console/StatusBadge';
import { AcedexCheckbox } from '../../../components/admin/console/AcedexCheckbox';
import { useAdminToast } from '../../../components/admin/console/AdminToast';
import { ErpKpiCard } from '../../../components/admin/erp/ErpKpiCard';
import { ErpUsersSkeleton } from '../../../components/admin/erp/ErpUsersSkeleton';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  Alert02Icon,
  CheckmarkCircle02Icon,
  Copy01Icon,
  Edit02Icon,
  MoreVerticalIcon,
  RefreshIcon,
  Search01Icon,
  Shield01Icon,
  UserBlock01Icon,
  UserMultipleIcon,
} from '@hugeicons/core-free-icons';

interface UserRow {
  id: string;
  acedexId: string;
  displayName: string;
  phone?: string;
  email?: string;
  avatarUrl?: string;
  gender?: string;
  grade?: number;
  stream?: string | null;
  role: WebUserRole;
  roles?: WebUserRole[];
  status: 'active' | 'suspended' | 'pending_deletion';
  lastLoginAt?: string | null;
  createdAt: string;
}

const ROLE_PRIORITY: Record<WebUserRole, number> = {
  super_admin: 5,
  admin: 4,
  content_manager: 3,
  beta_tester: 2,
  student: 1,
};

const STAFF_ROLES: Array<{ value: WebUserRole; label: string }> = [
  { value: 'super_admin', label: 'Super Admin' },
  { value: 'admin', label: 'Admin' },
  { value: 'content_manager', label: 'Content Manager' },
];

const LEARNER_ROLES: Array<{ value: WebUserRole; label: string }> = [
  { value: 'beta_tester', label: 'Beta Tester' },
  { value: 'student', label: 'Student' },
];

const ROLE_OPTIONS: Array<{ value: string; label: string }> = [
  { value: 'all', label: 'All roles' },
  ...STAFF_ROLES,
  ...LEARNER_ROLES,
];

function getRowRoles(u: Pick<UserRow, 'role' | 'roles'>): WebUserRole[] {
  const raw = Array.isArray(u.roles) && u.roles.length > 0 ? u.roles : [u.role];
  return Array.from(new Set(raw)).sort(
    (a, b) => (ROLE_PRIORITY[b] || 0) - (ROLE_PRIORITY[a] || 0)
  );
}

function sameRoleSet(a: WebUserRole[], b: WebUserRole[]): boolean {
  const sa = Array.from(new Set(a)).sort();
  const sb = Array.from(new Set(b)).sort();
  return sa.length === sb.length && sa.every((val, i) => val === sb[i]);
}

function formatEthiopianPhone(phone?: string): string {
  if (!phone) return '—';
  const digits = phone.replace(/\D/g, '');
  if (digits.startsWith('251') && digits.length === 12) {
    const rest = digits.slice(3);
    return `+251 ${rest.slice(0, 2)} ${rest.slice(2, 5)} ${rest.slice(5)}`;
  }
  return phone;
}

function formatGradeStream(grade?: number, stream?: string | null, compact = false): string {
  if (!grade) return '—';
  const s = stream
    ? stream.charAt(0).toUpperCase() + stream.slice(1).toLowerCase()
    : '';
  if (compact) return s ? `G${grade} · ${s}` : `G${grade}`;
  return s ? `Grade ${grade} · ${s}` : `Grade ${grade}`;
}

function formatRelative(raw?: string | null): string {
  if (!raw) return '';
  const ts = new Date(raw).getTime();
  if (Number.isNaN(ts)) return '';
  const diffSec = Math.max(0, Math.floor((Date.now() - ts) / 1000));
  if (diffSec < 60) return 'just now';
  const min = Math.floor(diffSec / 60);
  if (min < 60) return `${min}m ago`;
  const hr = Math.floor(min / 60);
  if (hr < 24) return `${hr}h ago`;
  const day = Math.floor(hr / 24);
  if (day < 30) return `${day}d ago`;
  const mo = Math.floor(day / 30);
  return mo < 12 ? `${mo}mo ago` : `${Math.floor(mo / 12)}y ago`;
}

function formatDateTime(raw?: string | null, includeTime = false): string {
  if (!raw) return '—';
  const d = new Date(raw);
  if (Number.isNaN(d.getTime())) return '—';
  const datePart = d.toLocaleDateString('en-GB', {
    day: '2-digit',
    month: 'short',
    year: 'numeric',
  });
  if (!includeTime) return datePart;
  const timePart = d.toLocaleTimeString('en-GB', {
    hour: '2-digit',
    minute: '2-digit',
  });
  return `${datePart} · ${timePart}`;
}

type SortField = 'createdAt' | 'displayName' | 'grade';

export default function AdminUsersPage() {
  const { user: currentAdmin } = useWebAuth();
  const { showToast } = useAdminToast();
  const currentRoles = currentAdmin?.roles?.length
    ? currentAdmin.roles
    : currentAdmin?.role
    ? [currentAdmin.role]
    : [];
  const isSuperAdmin = currentRoles.includes('super_admin');

  const [users, setUsers] = useState<UserRow[]>([]);
  const [total, setTotal] = useState(0);
  const [page, setPage] = useState(1);
  const [totalPages, setTotalPages] = useState(1);

  const [search, setSearch] = useState('');
  const [roleFilter, setRoleFilter] = useState('all');
  const [gradeFilter, setGradeFilter] = useState('');
  const [statusFilter, setStatusFilter] = useState('');
  const [sortField, setSortField] = useState<SortField>('createdAt');
  const [sortDir, setSortDir] = useState<'asc' | 'desc'>('desc');
  const [loading, setLoading] = useState(true);
  const [initialLoaded, setInitialLoaded] = useState(false);

  const [selected, setSelected] = useState<UserRow | null>(null);
  const [editingRoles, setEditingRoles] = useState(false);
  const [stagedRoles, setStagedRoles] = useState<WebUserRole[]>(['student']);
  const [confirmTarget, setConfirmTarget] = useState<UserRow | null>(null);
  const [busy, setBusy] = useState(false);

  const [menuState, setMenuState] = useState<{
    user: UserRow;
    top: number;
    right: number;
  } | null>(null);
  const [mounted, setMounted] = useState(false);
  const menuTriggerRef = useRef<HTMLButtonElement | null>(null);

  useEffect(() => {
    setMounted(true);
  }, []);

  useEffect(() => {
    if (!menuState) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setMenuState(null);
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [menuState]);

  const load = useCallback(async () => {
    setLoading(true);
    try {
      const data = await webApi.listStudents({
        search: search.trim() || undefined,
        role: roleFilter !== 'all' ? roleFilter : undefined,
        grade: gradeFilter ? parseInt(gradeFilter, 10) : undefined,
        status: statusFilter || undefined,
        page,
        limit: 20,
      });
      const items = data?.items || data?.students || [];
      setUsers(items);
      setTotal(data?.pagination?.total ?? items.length);
      setTotalPages(Math.max(1, data?.pagination?.totalPages ?? 1));
    } catch (err: any) {
      showToast(err?.message || 'Could not load users', 'error');
      setUsers([]);
    } finally {
      setLoading(false);
      setInitialLoaded(true);
    }
  }, [search, roleFilter, gradeFilter, statusFilter, page, showToast]);

  useEffect(() => {
    const t = setTimeout(load, 200);
    return () => clearTimeout(t);
  }, [load]);

  const sortedUsers = useMemo(() => {
    const list = [...users];
    list.sort((a, b) => {
      let cmp = 0;
      if (sortField === 'displayName') {
        cmp = a.displayName.localeCompare(b.displayName);
      } else if (sortField === 'grade') {
        cmp = (a.grade || 0) - (b.grade || 0);
      } else {
        cmp = new Date(a.createdAt).getTime() - new Date(b.createdAt).getTime();
      }
      return sortDir === 'asc' ? cmp : -cmp;
    });
    return list;
  }, [users, sortField, sortDir]);

  const toggleSort = (field: SortField) => {
    if (sortField === field) {
      setSortDir((d) => (d === 'asc' ? 'desc' : 'asc'));
    } else {
      setSortField(field);
      setSortDir(field === 'displayName' ? 'asc' : 'desc');
    }
  };

  const activeOnPage = users.filter((u) => u.status === 'active').length;
  const suspendedOnPage = users.filter((u) => u.status === 'suspended').length;
  const adminOnPage = users.filter((u) => {
    const roles = getRowRoles(u);
    return roles.includes('admin') || roles.includes('super_admin');
  }).length;

  const isProtectedUser = (u: UserRow | null): { blocked: boolean; reason: string } => {
    if (!u) return { blocked: false, reason: '' };
    if (u.id === currentAdmin?.id) {
      return { blocked: true, reason: 'You cannot suspend your own account' };
    }
    if (getRowRoles(u).includes('super_admin')) {
      return { blocked: true, reason: 'Super Admin accounts cannot be suspended' };
    }
    return { blocked: false, reason: '' };
  };

  const openDrawer = (u: UserRow) => {
    setSelected(u);
    setStagedRoles(getRowRoles(u));
    setEditingRoles(false);
    setMenuState(null);
  };

  const handleCopy = async (value: string, label: string) => {
    try {
      await navigator.clipboard.writeText(value);
      showToast(`${label} copied`, 'success');
    } catch {
      showToast('Copy failed', 'error');
    }
  };

  const handleConfirmStatusToggle = async () => {
    if (!confirmTarget) return;
    setBusy(true);
    const nextStatus = confirmTarget.status === 'suspended' ? 'active' : 'suspended';
    try {
      await webApi.updateStudentStatus(confirmTarget.id, nextStatus);
      showToast(
        nextStatus === 'suspended' ? 'Account suspended' : 'Account reactivated',
        'success'
      );
      if (selected?.id === confirmTarget.id) {
        setSelected({ ...selected, status: nextStatus });
      }
      setConfirmTarget(null);
      load();
    } catch (err: any) {
      showToast(err?.message || 'Action failed', 'error');
    } finally {
      setBusy(false);
    }
  };

  const toggleStagedRole = (role: WebUserRole, checked: boolean) => {
    setStagedRoles((prev) => {
      if (checked) {
        return Array.from(new Set([...prev, role]));
      }
      if (prev.length <= 1) {
        showToast('User must keep at least one role', 'info');
        return prev;
      }
      return prev.filter((r) => r !== role);
    });
  };

  const rolesDirty = selected ? !sameRoleSet(stagedRoles, getRowRoles(selected)) : false;

  const handleSaveRole = async () => {
    if (!selected || !rolesDirty) return;
    setBusy(true);
    try {
      const updated = await webApi.updateStudentRole(selected.id, { roles: stagedRoles });
      const nextRole = (updated?.role || stagedRoles[0]) as WebUserRole;
      const nextRoles = (updated?.roles || stagedRoles) as WebUserRole[];
      showToast('Roles updated', 'success');
      setSelected({ ...selected, role: nextRole, roles: nextRoles });
      setStagedRoles(nextRoles);
      setEditingRoles(false);
      load();
    } catch (err: any) {
      showToast(err?.message || 'Role update failed', 'error');
    } finally {
      setBusy(false);
    }
  };

  const selectedProtection = isProtectedUser(selected);

  const renderRoleCheckboxGroup = (
    title: string,
    items: Array<{ value: WebUserRole; label: string }>
  ) => (
    <div className="space-y-2">
      <div className="text-[11px] font-bold uppercase tracking-[0.05em] text-muted-foreground">
        {title}
      </div>
      <div className="space-y-2">
        {items.map((opt) => (
          <div
            key={opt.value}
            className="flex items-center justify-between gap-2 rounded-lg border border-border/70 bg-card px-3 py-2"
          >
            <AcedexCheckbox
              id={`user-role-${opt.value}`}
              checked={stagedRoles.includes(opt.value)}
              onChange={(checked) => toggleStagedRole(opt.value, checked)}
              label={opt.label}
            />
            <StatusBadge label={opt.label} tone={toneForRole(opt.value)} />
          </div>
        ))}
      </div>
    </div>
  );

  const hasFilters = Boolean(roleFilter !== 'all' || gradeFilter || statusFilter || search);

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="font-display text-[24px] font-extrabold tracking-[-0.025em]">Users</h1>
          <p className="text-[13px] text-muted-foreground tabular-nums">
            Account directory, roles, and access control
          </p>
        </div>
        <button
          type="button"
          aria-label="Refresh users"
          title="Refresh"
          onClick={() => void load()}
          className="h-[38px] w-[38px] rounded-xl border border-border bg-card hover:bg-secondary flex items-center justify-center text-muted-foreground hover:text-foreground transition-colors"
        >
          <HugeiconsIcon
            icon={RefreshIcon}
            size={16}
            className={loading && initialLoaded ? 'animate-spin' : ''}
          />
        </button>
      </div>

      {!initialLoaded && loading ? (
        <ErpUsersSkeleton />
      ) : (
        <>
          {/* Row 1: 4 Hero KPI Cards */}
          <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4">
            <ErpKpiCard
              variant="emerald"
              label="Total Accounts"
              value={total.toLocaleString()}
              meta={`Page ${page} of ${totalPages}`}
              icon={UserMultipleIcon}
            />
            <ErpKpiCard
              variant="obsidian"
              label="Active (Page)"
              value={activeOnPage.toLocaleString()}
              meta={users.length > 0 ? `${Math.round((activeOnPage / users.length) * 100)}% of page` : '—'}
              icon={CheckmarkCircle02Icon}
            />
            <ErpKpiCard
              label="Suspended (Page)"
              value={suspendedOnPage.toLocaleString()}
              meta={suspendedOnPage > 0 ? 'Restricted access' : 'All clear'}
              icon={UserBlock01Icon}
              iconToneClass={
                suspendedOnPage > 0
                  ? 'bg-rose-50 dark:bg-rose-950/40 text-rose-600 dark:text-rose-400'
                  : 'bg-secondary text-muted-foreground'
              }
            />
            <ErpKpiCard
              label="Admins (Page)"
              value={adminOnPage.toLocaleString()}
              meta="Staff & Super Admins"
              icon={Shield01Icon}
              iconToneClass="bg-sky-50 dark:bg-sky-950/40 text-sky-600 dark:text-sky-400"
            />
          </div>

          {/* Row 2: Unified ERP Toolbar */}
          <div className="rounded-2xl border border-border bg-card p-3 flex flex-wrap items-center justify-between gap-3">
            <div className="flex flex-wrap items-center gap-2 flex-1 min-w-0">
              <div className="relative flex-1 min-w-[200px] max-w-xs">
                <HugeiconsIcon
                  icon={Search01Icon}
                  size={15}
                  className="absolute left-3.5 top-1/2 -translate-y-1/2 text-muted-foreground pointer-events-none"
                />
                <input
                  placeholder="Search name, phone, ID..."
                  value={search}
                  onChange={(e) => {
                    setSearch(e.target.value);
                    setPage(1);
                  }}
                  className="w-full rounded-xl border border-border bg-background pl-9 pr-4 py-1.5 text-[13px] focus:outline-none focus:border-[#036D3D]"
                />
              </div>

              <select
                aria-label="Filter by role"
                value={roleFilter}
                onChange={(e) => {
                  setRoleFilter(e.target.value);
                  setPage(1);
                }}
                className="rounded-xl border border-border bg-background px-3 py-1.5 text-[12.5px] font-semibold"
              >
                {ROLE_OPTIONS.map((r) => (
                  <option key={r.value} value={r.value}>
                    {r.label}
                  </option>
                ))}
              </select>

              <select
                aria-label="Filter by grade"
                value={gradeFilter}
                onChange={(e) => {
                  setGradeFilter(e.target.value);
                  setPage(1);
                }}
                className="rounded-xl border border-border bg-background px-3 py-1.5 text-[12.5px] font-semibold"
              >
                <option value="">All grades</option>
                {[9, 10, 11, 12].map((g) => (
                  <option key={g} value={String(g)}>
                    Grade {g}
                  </option>
                ))}
              </select>

              <select
                aria-label="Filter by status"
                value={statusFilter}
                onChange={(e) => {
                  setStatusFilter(e.target.value);
                  setPage(1);
                }}
                className="rounded-xl border border-border bg-background px-3 py-1.5 text-[12.5px] font-semibold"
              >
                <option value="">All statuses</option>
                <option value="active">Active</option>
                <option value="suspended">Suspended</option>
              </select>
            </div>

            {hasFilters && (
              <button
                type="button"
                onClick={() => {
                  setRoleFilter('all');
                  setGradeFilter('');
                  setStatusFilter('');
                  setSearch('');
                  setPage(1);
                }}
                className="px-3 py-1.5 rounded-xl text-[12.5px] font-semibold text-muted-foreground hover:text-foreground hover:bg-secondary transition-colors"
              >
                Reset filters
              </button>
            )}
          </div>

          {/* Table */}
          <div className={`rounded-2xl border border-border bg-card overflow-x-auto transition-opacity ${loading ? 'opacity-65' : ''}`}>
        <table className="w-full text-left text-[13px]">
          <thead className="border-b border-border bg-secondary/40 text-[11px] uppercase tracking-wide text-foreground/70">
            <tr>
              <th className="px-4 py-2.5 font-semibold">
                <button
                  type="button"
                  onClick={() => toggleSort('displayName')}
                  className="inline-flex items-center gap-1 hover:text-foreground uppercase"
                >
                  <span>User</span>
                  {sortField === 'displayName' && (
                    <span>{sortDir === 'asc' ? '↑' : '↓'}</span>
                  )}
                </button>
              </th>
              <th className="px-3 py-2.5 font-semibold whitespace-nowrap">ID</th>
              <th className="px-3 py-2.5 font-semibold whitespace-nowrap">Phone</th>
              <th className="px-3 py-2.5 font-semibold whitespace-nowrap">
                <button
                  type="button"
                  onClick={() => toggleSort('grade')}
                  className="inline-flex items-center gap-1 hover:text-foreground uppercase"
                >
                  <span>Grade</span>
                  {sortField === 'grade' && (
                    <span>{sortDir === 'asc' ? '↑' : '↓'}</span>
                  )}
                </button>
              </th>
              <th className="px-3 py-2.5 font-semibold whitespace-nowrap">Roles</th>
              <th className="px-3 py-2.5 font-semibold whitespace-nowrap">Status</th>
              <th className="px-4 py-2.5 font-semibold text-right sticky right-0 bg-card border-l border-border/60 whitespace-nowrap">
                Action
              </th>
            </tr>
          </thead>
          <tbody className="divide-y divide-border">
            {loading ? (
              <tr>
                <td colSpan={7} className="px-5 py-10 text-center text-muted-foreground">
                  Loading...
                </td>
              </tr>
            ) : sortedUsers.length === 0 ? (
              <tr>
                <td colSpan={7} className="px-5 py-10 text-center text-muted-foreground">
                  No users found
                </td>
              </tr>
            ) : (
              sortedUsers.map((u) => {
                const roles = getRowRoles(u);
                const primaryRole = roles[0];
                const extraCount = roles.length - 1;
                return (
                  <tr
                    key={u.id}
                    onClick={() => openDrawer(u)}
                    className="hover:bg-secondary/40 cursor-pointer transition-colors h-[58px]"
                  >
                    <td className="px-4 py-2.5 max-w-[230px]">
                      <div className="flex items-center gap-2.5 min-w-0">
                        <div className="w-8 h-8 rounded-full border border-border bg-secondary overflow-hidden shrink-0 flex items-center justify-center text-[11px] font-bold text-foreground/75">
                          {u.avatarUrl && u.avatarUrl.startsWith('http') ? (
                            <img src={u.avatarUrl} alt="" className="w-full h-full object-cover" />
                          ) : (
                            u.displayName.slice(0, 2).toUpperCase()
                          )}
                        </div>
                        <span
                          title={u.displayName}
                          className="font-semibold text-foreground truncate block"
                        >
                          {u.displayName}
                        </span>
                      </div>
                    </td>
                    <td className="px-3 py-2.5 font-mono text-[12px] text-foreground/75 whitespace-nowrap">
                      {u.acedexId}
                    </td>
                    <td className="px-3 py-2.5 font-mono text-[12px] text-foreground/75 whitespace-nowrap">
                      {formatEthiopianPhone(u.phone)}
                    </td>
                    <td className="px-3 py-2.5 text-foreground/80 whitespace-nowrap">
                      {formatGradeStream(u.grade, u.stream, true)}
                    </td>
                    <td className="px-3 py-2.5 whitespace-nowrap">
                      <div
                        className="inline-flex items-center gap-1.5 flex-nowrap"
                        title={roles.map(formatRoleLabel).join(', ')}
                      >
                        <StatusBadge
                          label={formatRoleLabel(primaryRole)}
                          tone={toneForRole(primaryRole)}
                        />
                        {extraCount > 0 && (
                          <span className="inline-flex items-center px-1.5 py-0.5 rounded-full border border-border bg-secondary text-[10.5px] font-bold text-foreground/75 tabular-nums">
                            +{extraCount}
                          </span>
                        )}
                      </div>
                    </td>
                    <td className="px-3 py-2.5 whitespace-nowrap">
                      <StatusBadge label={u.status} tone={toneForUserStatus(u.status)} dot />
                    </td>
                    <td
                      className="px-4 py-2.5 text-right sticky right-0 bg-card border-l border-border/60 whitespace-nowrap"
                      onClick={(e) => e.stopPropagation()}
                    >
                      <div className="inline-flex items-center gap-1">
                        <button
                          type="button"
                          onClick={() => openDrawer(u)}
                          className="px-3 py-1 rounded-lg border border-border bg-background hover:bg-secondary text-[12px] font-semibold text-foreground transition-colors"
                        >
                          Manage
                        </button>
                        <button
                          ref={menuState?.user.id === u.id ? menuTriggerRef : null}
                          type="button"
                          aria-label={`More actions for ${u.displayName}`}
                          onClick={(e) => {
                            const rect = e.currentTarget.getBoundingClientRect();
                            setMenuState((prev) =>
                              prev?.user.id === u.id
                                ? null
                                : {
                                    user: u,
                                    top: rect.bottom + 6,
                                    right: Math.max(12, window.innerWidth - rect.right),
                                  }
                            );
                          }}
                          className="p-1.5 rounded-lg border border-transparent hover:border-border hover:bg-secondary text-muted-foreground hover:text-foreground transition-colors"
                        >
                          <HugeiconsIcon icon={MoreVerticalIcon} size={15} />
                        </button>
                      </div>
                    </td>
                  </tr>
                );
              })
            )}
          </tbody>
        </table>
      </div>

      {/* Pagination */}
      {totalPages > 1 && (
        <div className="flex items-center justify-between text-[13px]">
          <span className="text-muted-foreground tabular-nums">
            Page {page} of {totalPages}
          </span>
          <div className="flex items-center gap-2">
            <button
              type="button"
              disabled={page <= 1}
              onClick={() => setPage((p) => Math.max(1, p - 1))}
              className="px-3.5 py-1.5 rounded-lg border border-border disabled:opacity-40 hover:bg-secondary font-semibold"
            >
              Previous
            </button>
            <button
              type="button"
              disabled={page >= totalPages}
              onClick={() => setPage((p) => Math.min(totalPages, p + 1))}
              className="px-3.5 py-1.5 rounded-lg border border-border disabled:opacity-40 hover:bg-secondary font-semibold"
            >
              Next
            </button>
          </div>
        </div>
      )}
        </>
      )}

      {/* Row Overflow Menu (Root Portaled) */}
      {mounted &&
        menuState &&
        createPortal(
          <div className="fixed inset-0 z-[100]">
            <div className="fixed inset-0" onClick={() => setMenuState(null)} />
            <div
              role="menu"
              style={{ top: menuState.top, right: menuState.right }}
              className="fixed w-44 rounded-xl border border-border bg-card shadow-[0_10px_28px_rgba(15,23,42,0.16)] py-1.5 text-[12.5px] font-semibold"
            >
              <button
                type="button"
                role="menuitem"
                onClick={() => openDrawer(menuState.user)}
                className="w-full text-left px-3.5 py-2 hover:bg-secondary text-foreground"
              >
                View details
              </button>
              <button
                type="button"
                role="menuitem"
                onClick={() => {
                  handleCopy(menuState.user.acedexId, 'ID');
                  setMenuState(null);
                }}
                className="w-full text-left px-3.5 py-2 hover:bg-secondary text-foreground"
              >
                Copy ID
              </button>
              <div className="my-1 border-t border-border" />
              {(() => {
                const prot = isProtectedUser(menuState.user);
                const isSusp = menuState.user.status === 'suspended';
                return (
                  <button
                    type="button"
                    role="menuitem"
                    disabled={prot.blocked}
                    title={prot.blocked ? prot.reason : undefined}
                    onClick={() => {
                      const target = menuState.user;
                      setMenuState(null);
                      setConfirmTarget(target);
                    }}
                    className={`w-full text-left px-3.5 py-2 disabled:opacity-45 disabled:cursor-not-allowed ${
                      isSusp
                        ? 'text-[#036D3D] dark:text-[#34D399] hover:bg-secondary'
                        : 'text-rose-600 dark:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/30'
                    }`}
                  >
                    {isSusp ? 'Reactivate' : 'Suspend'}
                  </button>
                );
              })()}
            </div>
          </div>,
          document.body
        )}

      {/* Root-Portaled Account Details Drawer */}
      <PortalDrawer
        open={Boolean(selected)}
        title={selected?.displayName || 'Account Details'}
        subtitle={selected?.acedexId}
        onClose={() => {
          setSelected(null);
          setEditingRoles(false);
        }}
        footer={
          selected && editingRoles ? (
            <div className="flex items-center justify-end gap-2">
              <button
                type="button"
                onClick={() => {
                  setStagedRoles(getRowRoles(selected));
                  setEditingRoles(false);
                }}
                className="px-4 py-2 rounded-xl border border-border bg-background hover:bg-secondary text-[13px] font-semibold text-foreground"
              >
                Cancel
              </button>
              <button
                type="button"
                disabled={busy || !rolesDirty}
                onClick={handleSaveRole}
                className="px-4 py-2 rounded-xl bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] text-white text-[13px] font-semibold disabled:opacity-50"
              >
                {busy ? 'Saving...' : 'Save changes'}
              </button>
            </div>
          ) : selected ? (
            <div className="flex items-center justify-between gap-2">
              <button
                type="button"
                onClick={() => handleCopy(selected.acedexId, 'ID')}
                className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl border border-border bg-background hover:bg-secondary text-[12.5px] font-semibold text-foreground"
              >
                <HugeiconsIcon icon={Copy01Icon} size={14} />
                <span>Copy ID</span>
              </button>
              <button
                type="button"
                onClick={() => setSelected(null)}
                className="px-4 py-2 rounded-xl bg-secondary hover:bg-secondary/80 text-[12.5px] font-semibold text-foreground"
              >
                Close
              </button>
            </div>
          ) : null
        }
      >
        {selected && (
          <div className="space-y-4">
            {/* Identity Block */}
            <div className="rounded-xl border border-border bg-background p-4 flex items-center gap-3.5">
              <div className="w-12 h-12 rounded-full border border-border bg-secondary overflow-hidden flex items-center justify-center text-[15px] font-bold text-foreground/75 shrink-0">
                {selected.avatarUrl && selected.avatarUrl.startsWith('http') ? (
                  <img src={selected.avatarUrl} alt="" className="w-full h-full object-cover" />
                ) : (
                  selected.displayName.slice(0, 2).toUpperCase()
                )}
              </div>
              <div className="min-w-0 flex-1 space-y-1">
                <div className="flex items-center gap-2">
                  <StatusBadge
                    label={selected.status}
                    tone={toneForUserStatus(selected.status)}
                    dot
                  />
                </div>
                <div className="text-[12.5px] font-mono text-foreground/80 truncate">
                  {formatEthiopianPhone(selected.phone)}
                </div>
              </div>
            </div>

            {/* Structured Account Info */}
            <div className="rounded-xl border border-border bg-background divide-y divide-border text-[13px]">
              {selected.email && (
                <div className="px-4 py-2.5 flex justify-between gap-3">
                  <span className="text-foreground/70 font-medium">Email</span>
                  <span className="font-mono text-[12px] font-semibold truncate">
                    {selected.email}
                  </span>
                </div>
              )}
              <div className="px-4 py-2.5 flex justify-between gap-3">
                <span className="text-foreground/70 font-medium">Grade</span>
                <span className="font-semibold">
                  {formatGradeStream(selected.grade, selected.stream, false)}
                </span>
              </div>
              <div className="px-4 py-2.5 flex justify-between gap-3">
                <span className="text-foreground/70 font-medium">Gender</span>
                <span className="capitalize font-semibold">{selected.gender || '—'}</span>
              </div>
              <div className="px-4 py-2.5 flex justify-between gap-3">
                <span className="text-foreground/70 font-medium">Joined</span>
                <span className="font-semibold tabular-nums text-right">
                  {formatDateTime(selected.createdAt, false)}
                  <span className="block text-[11px] font-medium text-muted-foreground">
                    {formatRelative(selected.createdAt)}
                  </span>
                </span>
              </div>
              <div className="px-4 py-2.5 flex justify-between gap-3">
                <span className="text-foreground/70 font-medium">Last login</span>
                <span className="font-semibold tabular-nums text-right">
                  {formatDateTime(selected.lastLoginAt, true)}
                  {selected.lastLoginAt && (
                    <span className="block text-[11px] font-medium text-muted-foreground">
                      {formatRelative(selected.lastLoginAt)}
                    </span>
                  )}
                </span>
              </div>
            </div>

            {/* Roles Section (View Mode with Pills vs Edit Mode with Grouped Checkboxes) */}
            <div className="rounded-xl border border-border bg-background p-4 space-y-3">
              <div className="flex items-center justify-between gap-2">
                <span className="text-[13px] font-bold text-foreground">Roles</span>
                {isSuperAdmin && !editingRoles && (
                  <button
                    type="button"
                    onClick={() => {
                      setStagedRoles(getRowRoles(selected));
                      setEditingRoles(true);
                    }}
                    className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg border border-border bg-card hover:bg-secondary text-[12px] font-semibold text-foreground transition-colors"
                  >
                    <HugeiconsIcon icon={Edit02Icon} size={13} />
                    <span>Edit roles</span>
                  </button>
                )}
              </div>

              {!editingRoles ? (
                <div className="space-y-3">
                  {(() => {
                    const userRoles = getRowRoles(selected);
                    const staff = userRoles.filter((r) =>
                      STAFF_ROLES.some((s) => s.value === r)
                    );
                    const learner = userRoles.filter((r) =>
                      LEARNER_ROLES.some((l) => l.value === r)
                    );
                    return (
                      <>
                        {staff.length > 0 && (
                          <div className="space-y-1.5">
                            <div className="text-[10.5px] font-bold uppercase tracking-[0.05em] text-muted-foreground">
                              Staff
                            </div>
                            <div className="flex flex-wrap gap-1.5">
                              {staff.map((r) => (
                                <StatusBadge
                                  key={r}
                                  label={formatRoleLabel(r)}
                                  tone={toneForRole(r)}
                                />
                              ))}
                            </div>
                          </div>
                        )}
                        {learner.length > 0 && (
                          <div className="space-y-1.5">
                            <div className="text-[10.5px] font-bold uppercase tracking-[0.05em] text-muted-foreground">
                              Learner
                            </div>
                            <div className="flex flex-wrap gap-1.5">
                              {learner.map((r) => (
                                <StatusBadge
                                  key={r}
                                  label={formatRoleLabel(r)}
                                  tone={toneForRole(r)}
                                />
                              ))}
                            </div>
                          </div>
                        )}
                      </>
                    );
                  })()}
                </div>
              ) : (
                <div className="space-y-3.5">
                  {renderRoleCheckboxGroup('Staff', STAFF_ROLES)}
                  {renderRoleCheckboxGroup('Learner', LEARNER_ROLES)}
                </div>
              )}
            </div>

            {/* Danger Zone (Guarded & Secondary) */}
            <div className="rounded-xl border border-rose-200 dark:border-rose-900/60 bg-background p-4 space-y-2.5">
              <div className="flex items-center gap-2 text-[12.5px] font-bold text-foreground">
                <HugeiconsIcon
                  icon={Alert02Icon}
                  size={15}
                  className={
                    selected.status === 'suspended'
                      ? 'text-[#036D3D] dark:text-[#34D399]'
                      : 'text-rose-600 dark:text-rose-400'
                  }
                />
                <span>{selected.status === 'suspended' ? 'Account Access' : 'Danger Zone'}</span>
              </div>
              <button
                type="button"
                disabled={selectedProtection.blocked}
                title={selectedProtection.blocked ? selectedProtection.reason : undefined}
                onClick={() => setConfirmTarget(selected)}
                className={`w-full py-2 rounded-xl border text-[13px] font-semibold transition-colors disabled:opacity-45 disabled:cursor-not-allowed ${
                  selected.status === 'suspended'
                    ? 'border-[#036D3D] dark:border-[#0A874E] text-[#036D3D] dark:text-[#34D399] hover:bg-emerald-50 dark:hover:bg-emerald-950/30'
                    : 'border-rose-300 dark:border-rose-800/80 text-rose-600 dark:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/30'
                }`}
              >
                {selected.status === 'suspended' ? 'Reactivate account' : 'Suspend account'}
              </button>
              {selectedProtection.blocked && (
                <p className="text-[11.5px] text-muted-foreground">
                  {selectedProtection.reason}
                </p>
              )}
            </div>
          </div>
        )}
      </PortalDrawer>

      <ConfirmDialog
        open={Boolean(confirmTarget)}
        title={
          confirmTarget?.status === 'suspended'
            ? `Reactivate ${confirmTarget?.displayName}?`
            : `Suspend ${confirmTarget?.displayName}?`
        }
        description={
          confirmTarget?.status === 'suspended'
            ? 'They will regain access to the app immediately.'
            : 'They will be signed out and blocked until reactivated.'
        }
        confirmLabel={confirmTarget?.status === 'suspended' ? 'Reactivate' : 'Suspend'}
        variant={confirmTarget?.status === 'suspended' ? 'default' : 'danger'}
        loading={busy}
        onConfirm={handleConfirmStatusToggle}
        onClose={() => setConfirmTarget(null)}
      />
    </div>
  );
}
