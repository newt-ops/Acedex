'use client';

import React, { useCallback, useEffect, useState } from 'react';
import { webApi, WebUserRole } from '../../../lib/web-api';
import { useWebAuth } from '../../../context/WebAuthContext';
import { ConfirmDialog } from '../../../components/admin/console/ConfirmDialog';
import { PortalDrawer } from '../../../components/admin/console/PortalDrawer';
import { StatusBadge, toneForUserStatus } from '../../../components/admin/console/StatusBadge';
import { AcedexCheckbox } from '../../../components/admin/console/AcedexCheckbox';
import { useAdminToast } from '../../../components/admin/console/AdminToast';
import { HugeiconsIcon } from '@hugeicons/react';
import { Search01Icon } from '@hugeicons/core-free-icons';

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

const ASSIGNABLE_ROLES: Array<{ value: WebUserRole; label: string }> = [
  { value: 'student', label: 'Student' },
  { value: 'beta_tester', label: 'Beta Tester' },
  { value: 'content_manager', label: 'Content Manager' },
  { value: 'admin', label: 'Admin' },
  { value: 'super_admin', label: 'Super Admin' },
];

const ROLE_OPTIONS: Array<{ value: string; label: string }> = [
  { value: 'all', label: 'All roles' },
  ...ASSIGNABLE_ROLES,
];

function getRowRoles(u: Pick<UserRow, 'role' | 'roles'>): WebUserRole[] {
  if (Array.isArray(u.roles) && u.roles.length > 0) {
    return Array.from(new Set(u.roles));
  }
  return [u.role];
}

function sameRoleSet(a: WebUserRole[], b: WebUserRole[]): boolean {
  const sa = Array.from(new Set(a)).sort();
  const sb = Array.from(new Set(b)).sort();
  return sa.length === sb.length && sa.every((val, i) => val === sb[i]);
}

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
  const [loading, setLoading] = useState(true);

  const [selected, setSelected] = useState<UserRow | null>(null);
  const [stagedRoles, setStagedRoles] = useState<WebUserRole[]>(['student']);
  const [confirmTarget, setConfirmTarget] = useState<UserRow | null>(null);
  const [busy, setBusy] = useState(false);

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
    }
  }, [search, roleFilter, gradeFilter, statusFilter, page, showToast]);

  useEffect(() => {
    const t = setTimeout(load, 200);
    return () => clearTimeout(t);
  }, [load]);

  const activeOnPage = users.filter((u) => u.status === 'active').length;
  const suspendedOnPage = users.filter((u) => u.status === 'suspended').length;
  const adminOnPage = users.filter((u) => {
    const roles = getRowRoles(u);
    return roles.includes('admin') || roles.includes('super_admin');
  }).length;

  const openDrawer = (u: UserRow) => {
    setSelected(u);
    setStagedRoles(getRowRoles(u));
  };

  const handleConfirmStatusToggle = async () => {
    if (!confirmTarget) return;
    setBusy(true);
    const nextStatus = confirmTarget.status === 'suspended' ? 'active' : 'suspended';
    try {
      await webApi.updateStudentStatus(confirmTarget.id, nextStatus);
      showToast(
        nextStatus === 'suspended' ? 'Account suspended' : 'Account activated',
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

  const handleSaveRole = async () => {
    if (!selected || sameRoleSet(stagedRoles, getRowRoles(selected))) return;
    setBusy(true);
    try {
      const updated = await webApi.updateStudentRole(selected.id, { roles: stagedRoles });
      const nextRole = (updated?.role || stagedRoles[0]) as WebUserRole;
      const nextRoles = (updated?.roles || stagedRoles) as WebUserRole[];
      showToast('Roles updated', 'success');
      setSelected({ ...selected, role: nextRole, roles: nextRoles });
      setStagedRoles(nextRoles);
      load();
    } catch (err: any) {
      showToast(err?.message || 'Role update failed', 'error');
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="font-display text-[24px] font-extrabold tracking-[-0.025em]">Users</h1>
          <p className="text-[13px] text-muted-foreground tabular-nums">{total} total accounts</p>
        </div>
        <div className="relative w-full sm:w-72">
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
            className="w-full rounded-xl border border-border bg-card pl-9 pr-4 py-2 text-[13px] focus:outline-none focus:border-[#036D3D]"
          />
        </div>
      </div>

      {/* KPI Strip */}
      <div className="grid grid-cols-2 lg:grid-cols-4 gap-3.5">
        <div className="rounded-xl border border-border bg-card p-4">
          <div className="text-[12px] font-semibold text-muted-foreground">Total</div>
          <div className="mt-1 font-display text-[22px] font-extrabold tabular-nums">{total}</div>
        </div>
        <div className="rounded-xl border border-border bg-card p-4">
          <div className="text-[12px] font-semibold text-muted-foreground">Active (page)</div>
          <div className="mt-1 font-display text-[22px] font-extrabold tabular-nums text-[#036D3D] dark:text-[#34D399]">
            {activeOnPage}
          </div>
        </div>
        <div className="rounded-xl border border-border bg-card p-4">
          <div className="text-[12px] font-semibold text-muted-foreground">Suspended (page)</div>
          <div className="mt-1 font-display text-[22px] font-extrabold tabular-nums text-rose-600 dark:text-rose-400">
            {suspendedOnPage}
          </div>
        </div>
        <div className="rounded-xl border border-border bg-card p-4">
          <div className="text-[12px] font-semibold text-muted-foreground">Admins (page)</div>
          <div className="mt-1 font-display text-[22px] font-extrabold tabular-nums">
            {adminOnPage}
          </div>
        </div>
      </div>

      {/* Filters */}
      <div className="flex flex-wrap items-center gap-2">
        <select
          aria-label="Filter by role"
          value={roleFilter}
          onChange={(e) => {
            setRoleFilter(e.target.value);
            setPage(1);
          }}
          className="rounded-xl border border-border bg-card px-3 py-1.5 text-[12.5px] font-semibold"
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
          className="rounded-xl border border-border bg-card px-3 py-1.5 text-[12.5px] font-semibold"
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
          className="rounded-xl border border-border bg-card px-3 py-1.5 text-[12.5px] font-semibold"
        >
          <option value="">All status</option>
          <option value="active">Active</option>
          <option value="suspended">Suspended</option>
        </select>

        {(roleFilter !== 'all' || gradeFilter || statusFilter || search) && (
          <button
            type="button"
            onClick={() => {
              setRoleFilter('all');
              setGradeFilter('');
              setStatusFilter('');
              setSearch('');
              setPage(1);
            }}
            className="px-3 py-1.5 text-[12.5px] font-semibold text-muted-foreground hover:text-foreground"
          >
            Reset
          </button>
        )}
      </div>

      {/* Table */}
      <div className="rounded-2xl border border-border bg-card overflow-x-auto">
        <table className="w-full text-left text-[13px]">
          <thead className="border-b border-border bg-secondary/40 text-[11px] uppercase tracking-wide text-muted-foreground">
            <tr>
              <th className="px-4 py-2.5 font-semibold">User</th>
              <th className="px-3 py-2.5 font-semibold">ID</th>
              <th className="px-3 py-2.5 font-semibold">Phone</th>
              <th className="px-3 py-2.5 font-semibold">Grade</th>
              <th className="px-3 py-2.5 font-semibold">Role</th>
              <th className="px-3 py-2.5 font-semibold">Status</th>
              <th className="px-4 py-2.5 font-semibold text-right sticky right-0 bg-card border-l border-border/60">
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
            ) : users.length === 0 ? (
              <tr>
                <td colSpan={7} className="px-5 py-10 text-center text-muted-foreground">
                  No users found
                </td>
              </tr>
            ) : (
              users.map((u) => (
                <tr
                  key={u.id}
                  onClick={() => openDrawer(u)}
                  className="hover:bg-secondary/40 cursor-pointer transition-colors"
                >
                  <td className="px-4 py-3">
                    <div className="flex items-center gap-2.5 min-w-0">
                      <div className="w-8 h-8 rounded-full border border-border bg-secondary overflow-hidden shrink-0 flex items-center justify-center text-[11px] font-bold text-muted-foreground">
                        {u.avatarUrl && u.avatarUrl.startsWith('http') ? (
                          <img src={u.avatarUrl} alt="" className="w-full h-full object-cover" />
                        ) : (
                          u.displayName.slice(0, 2).toUpperCase()
                        )}
                      </div>
                      <span className="font-semibold text-foreground truncate">{u.displayName}</span>
                    </div>
                  </td>
                  <td className="px-3 py-3 font-mono text-[12px] text-muted-foreground whitespace-nowrap">
                    {u.acedexId}
                  </td>
                  <td className="px-3 py-3 font-mono text-[12px] text-muted-foreground whitespace-nowrap">
                    {u.phone || '—'}
                  </td>
                  <td className="px-3 py-3 text-muted-foreground whitespace-nowrap">
                    {u.grade ? `G${u.grade}${u.stream ? ` · ${u.stream}` : ''}` : '—'}
                  </td>
                  <td className="px-3 py-3 whitespace-nowrap">
                    <div className="flex flex-wrap items-center gap-1">
                      {getRowRoles(u).map((r) => (
                        <StatusBadge
                          key={r}
                          label={r.replace('_', ' ')}
                          tone={
                            r === 'super_admin' || r === 'admin'
                              ? 'success'
                              : r === 'beta_tester'
                              ? 'info'
                              : 'neutral'
                          }
                        />
                      ))}
                    </div>
                  </td>
                  <td className="px-3 py-3">
                    <StatusBadge label={u.status} tone={toneForUserStatus(u.status)} dot />
                  </td>
                  <td
                    className="px-4 py-3 text-right sticky right-0 bg-card border-l border-border/60 whitespace-nowrap"
                    onClick={(e) => e.stopPropagation()}
                  >
                    <button
                      type="button"
                      onClick={() => setConfirmTarget(u)}
                      className="px-3 py-1 rounded-lg border border-border text-[12px] font-semibold hover:bg-secondary"
                    >
                      {u.status === 'suspended' ? 'Activate' : 'Suspend'}
                    </button>
                  </td>
                </tr>
              ))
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
              Prev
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

      {/* Root-Portaled Account Details Drawer */}
      <PortalDrawer
        open={Boolean(selected)}
        title={selected?.displayName || 'Account Details'}
        subtitle={selected?.acedexId}
        onClose={() => setSelected(null)}
        footer={
          selected ? (
            <button
              type="button"
              onClick={() => setConfirmTarget(selected)}
              className={`w-full py-2.5 rounded-xl text-[13.5px] font-semibold text-white transition-colors ${
                selected.status === 'suspended'
                  ? 'bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E]'
                  : 'bg-rose-600 hover:bg-rose-700'
              }`}
            >
              {selected.status === 'suspended' ? 'Activate account' : 'Suspend account'}
            </button>
          ) : null
        }
      >
        {selected && (
          <div className="space-y-5">
            <div className="flex items-center gap-3.5">
              <div className="w-14 h-14 rounded-full border border-border bg-secondary overflow-hidden flex items-center justify-center text-[16px] font-bold text-muted-foreground shrink-0">
                {selected.avatarUrl && selected.avatarUrl.startsWith('http') ? (
                  <img src={selected.avatarUrl} alt="" className="w-full h-full object-cover" />
                ) : (
                  selected.displayName.slice(0, 2).toUpperCase()
                )}
              </div>
              <div className="space-y-1">
                <StatusBadge label={selected.status} tone={toneForUserStatus(selected.status)} dot />
                <div className="text-[12px] font-mono text-muted-foreground">
                  {selected.phone || '—'}
                </div>
              </div>
            </div>

            <div className="rounded-xl border border-border bg-background divide-y divide-border text-[13px]">
              <div className="px-4 py-2.5 flex justify-between">
                <span className="text-muted-foreground">Grade</span>
                <span className="font-semibold">
                  {selected.grade
                    ? `Grade ${selected.grade}${selected.stream ? ` · ${selected.stream}` : ''}`
                    : '—'}
                </span>
              </div>
              <div className="px-4 py-2.5 flex justify-between">
                <span className="text-muted-foreground">Gender</span>
                <span className="capitalize font-semibold">{selected.gender || '—'}</span>
              </div>
              <div className="px-4 py-2.5 flex justify-between">
                <span className="text-muted-foreground">Joined</span>
                <span className="font-semibold tabular-nums">
                  {new Date(selected.createdAt).toLocaleDateString()}
                </span>
              </div>
              <div className="px-4 py-2.5 flex justify-between">
                <span className="text-muted-foreground">Last login</span>
                <span className="font-semibold tabular-nums">
                  {selected.lastLoginAt
                    ? new Date(selected.lastLoginAt).toLocaleString()
                    : '—'}
                </span>
              </div>
            </div>

            {isSuperAdmin && (
              <div className="rounded-xl border border-border bg-background p-4 space-y-3">
                <div className="text-[12px] font-semibold text-foreground">Roles</div>
                <div className="space-y-2.5">
                  {ASSIGNABLE_ROLES.map((opt) => (
                    <div key={opt.value} className="flex items-center justify-between">
                      <AcedexCheckbox
                        id={`user-role-${opt.value}`}
                        checked={stagedRoles.includes(opt.value)}
                        onChange={(checked) => toggleStagedRole(opt.value, checked)}
                        label={opt.label}
                      />
                    </div>
                  ))}
                </div>
                {!sameRoleSet(stagedRoles, getRowRoles(selected)) && (
                  <div className="flex justify-end gap-2 pt-1">
                    <button
                      type="button"
                      onClick={() => setStagedRoles(getRowRoles(selected))}
                      className="px-3 py-1.5 rounded-lg border border-border text-[12px] font-semibold"
                    >
                      Cancel
                    </button>
                    <button
                      type="button"
                      disabled={busy}
                      onClick={handleSaveRole}
                      className="px-3 py-1.5 rounded-lg bg-[#036D3D] dark:bg-[#0A874E] text-white text-[12px] font-semibold disabled:opacity-60"
                    >
                      Save roles
                    </button>
                  </div>
                )}
              </div>
            )}
          </div>
        )}
      </PortalDrawer>

      <ConfirmDialog
        open={Boolean(confirmTarget)}
        title={
          confirmTarget?.status === 'suspended'
            ? `Activate ${confirmTarget?.displayName}?`
            : `Suspend ${confirmTarget?.displayName}?`
        }
        description={
          confirmTarget?.status === 'suspended'
            ? 'They will regain access to the app immediately.'
            : 'They will be signed out and blocked until reactivated.'
        }
        confirmLabel={confirmTarget?.status === 'suspended' ? 'Activate' : 'Suspend'}
        variant={confirmTarget?.status === 'suspended' ? 'default' : 'danger'}
        loading={busy}
        onConfirm={handleConfirmStatusToggle}
        onClose={() => setConfirmTarget(null)}
      />
    </div>
  );
}
