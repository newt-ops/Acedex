'use client';

import React, { useCallback, useEffect, useState } from 'react';
import { webApi } from '../../../lib/web-api';
import { useWebAuth } from '../../../context/WebAuthContext';
import { ConfirmDialog } from '../../../components/admin/console/ConfirmDialog';
import { useAdminToast } from '../../../components/admin/console/AdminToast';
import { HugeiconsIcon } from '@hugeicons/react';
import { Cancel01Icon, Search01Icon } from '@hugeicons/core-free-icons';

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
  role: 'student' | 'content_manager' | 'admin' | 'super_admin';
  status: 'active' | 'suspended' | 'pending_deletion';
  lastLoginAt?: string | null;
  createdAt: string;
}

const ROLE_OPTIONS: Array<{ value: string; label: string }> = [
  { value: 'all', label: 'All roles' },
  { value: 'student', label: 'Student' },
  { value: 'content_manager', label: 'Content Manager' },
  { value: 'admin', label: 'Admin' },
  { value: 'super_admin', label: 'Super Admin' },
];

export default function AdminUsersPage() {
  const { user: currentAdmin } = useWebAuth();
  const { showToast } = useAdminToast();
  const isSuperAdmin = currentAdmin?.role === 'super_admin';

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

  const handleRoleChange = async (userRow: UserRow, nextRole: UserRow['role']) => {
    try {
      await webApi.updateStudentRole(userRow.id, nextRole);
      showToast(`Role updated to ${nextRole.replace('_', ' ')}`, 'success');
      if (selected?.id === userRow.id) {
        setSelected({ ...selected, role: nextRole });
      }
      load();
    } catch (err: any) {
      showToast(err?.message || 'Role update failed', 'error');
    }
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="font-display text-[26px] font-extrabold tracking-[-0.025em]">Users</h1>
          <p className="text-[13px] text-muted-foreground">{total} total accounts</p>
        </div>
        <div className="relative w-full sm:w-72">
          <HugeiconsIcon
            icon={Search01Icon}
            size={15}
            className="absolute left-3.5 top-1/2 -translate-y-1/2 text-muted-foreground pointer-events-none"
          />
          <input
            placeholder="Name, phone, ID..."
            value={search}
            onChange={(e) => {
              setSearch(e.target.value);
              setPage(1);
            }}
            className="w-full rounded-full border border-border bg-card pl-9 pr-4 py-2 text-[13px] focus:outline-none focus:border-[#036D3D]"
          />
        </div>
      </div>

      {/* Filters */}
      <div className="flex flex-wrap items-center gap-2.5">
        <select
          aria-label="Filter by role"
          value={roleFilter}
          onChange={(e) => {
            setRoleFilter(e.target.value);
            setPage(1);
          }}
          className="rounded-full border border-border bg-card px-3.5 py-1.5 text-[12.5px] font-semibold focus:outline-none focus:border-[#036D3D]"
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
          className="rounded-full border border-border bg-card px-3.5 py-1.5 text-[12.5px] font-semibold focus:outline-none focus:border-[#036D3D]"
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
          className="rounded-full border border-border bg-card px-3.5 py-1.5 text-[12.5px] font-semibold focus:outline-none focus:border-[#036D3D]"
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
          <thead className="border-b border-border text-muted-foreground">
            <tr>
              <th className="px-5 py-3 font-semibold">User</th>
              <th className="px-5 py-3 font-semibold">ID</th>
              <th className="px-5 py-3 font-semibold">Phone</th>
              <th className="px-5 py-3 font-semibold">Grade</th>
              <th className="px-5 py-3 font-semibold">Role</th>
              <th className="px-5 py-3 font-semibold">Status</th>
              <th className="px-5 py-3 font-semibold text-right">Action</th>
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
                  onClick={() => setSelected(u)}
                  className="hover:bg-secondary/40 cursor-pointer transition-colors"
                >
                  <td className="px-5 py-3">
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
                  <td className="px-5 py-3 font-mono text-[12px] text-muted-foreground">
                    {u.acedexId}
                  </td>
                  <td className="px-5 py-3 font-mono text-[12px] text-muted-foreground">
                    {u.phone || '—'}
                  </td>
                  <td className="px-5 py-3 text-muted-foreground whitespace-nowrap">
                    {u.grade ? `G${u.grade}${u.stream ? ` · ${u.stream}` : ''}` : '—'}
                  </td>
                  <td className="px-5 py-3 text-[12px] font-semibold capitalize text-foreground">
                    {u.role.replace('_', ' ')}
                  </td>
                  <td className="px-5 py-3">
                    <span
                      className={`text-[11.5px] font-semibold uppercase ${
                        u.status === 'suspended'
                          ? 'text-rose-600 dark:text-rose-400'
                          : 'text-[#036D3D] dark:text-[#34D399]'
                      }`}
                    >
                      {u.status}
                    </span>
                  </td>
                  <td
                    className="px-5 py-3 text-right"
                    onClick={(e) => e.stopPropagation()}
                  >
                    <button
                      type="button"
                      onClick={() => setConfirmTarget(u)}
                      className="px-3 py-1 rounded-full border border-border text-[12px] font-semibold hover:bg-secondary"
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
          <span className="text-muted-foreground">
            Page {page} of {totalPages}
          </span>
          <div className="flex items-center gap-2">
            <button
              type="button"
              disabled={page <= 1}
              onClick={() => setPage((p) => Math.max(1, p - 1))}
              className="px-3.5 py-1.5 rounded-full border border-border disabled:opacity-40 hover:bg-secondary font-semibold"
            >
              Prev
            </button>
            <button
              type="button"
              disabled={page >= totalPages}
              onClick={() => setPage((p) => Math.min(totalPages, p + 1))}
              className="px-3.5 py-1.5 rounded-full border border-border disabled:opacity-40 hover:bg-secondary font-semibold"
            >
              Next
            </button>
          </div>
        </div>
      )}

      {/* User Detail Drawer */}
      {selected && (
        <div
          className="fixed inset-0 z-50 bg-black/45 flex justify-end"
          onClick={() => setSelected(null)}
        >
          <div
            className="w-full max-w-md bg-card border-l border-border h-full p-6 flex flex-col gap-6 overflow-y-auto"
            onClick={(e) => e.stopPropagation()}
          >
            <div className="flex items-center justify-between">
              <h2 className="font-display text-[19px] font-bold">Account Details</h2>
              <button
                type="button"
                aria-label="Close"
                onClick={() => setSelected(null)}
                className="w-8 h-8 rounded-full hover:bg-secondary flex items-center justify-center"
              >
                <HugeiconsIcon icon={Cancel01Icon} size={18} />
              </button>
            </div>

            <div className="flex items-center gap-4">
              <div className="w-16 h-16 rounded-full border border-border bg-secondary overflow-hidden flex items-center justify-center text-[18px] font-bold text-muted-foreground shrink-0">
                {selected.avatarUrl && selected.avatarUrl.startsWith('http') ? (
                  <img src={selected.avatarUrl} alt="" className="w-full h-full object-cover" />
                ) : (
                  selected.displayName.slice(0, 2).toUpperCase()
                )}
              </div>
              <div className="min-w-0">
                <div className="text-[17px] font-bold truncate">{selected.displayName}</div>
                <div className="text-[12.5px] font-mono text-muted-foreground">
                  {selected.acedexId}
                </div>
              </div>
            </div>

            <div className="rounded-2xl border border-border bg-background divide-y divide-border text-[13px]">
              <div className="px-4 py-3 flex justify-between">
                <span className="text-muted-foreground">Phone</span>
                <span className="font-mono font-semibold">{selected.phone || '—'}</span>
              </div>
              <div className="px-4 py-3 flex justify-between">
                <span className="text-muted-foreground">Grade</span>
                <span className="font-semibold">
                  {selected.grade
                    ? `Grade ${selected.grade}${selected.stream ? ` · ${selected.stream}` : ''}`
                    : '—'}
                </span>
              </div>
              <div className="px-4 py-3 flex justify-between">
                <span className="text-muted-foreground">Gender</span>
                <span className="capitalize font-semibold">{selected.gender || '—'}</span>
              </div>
              <div className="px-4 py-3 flex justify-between">
                <span className="text-muted-foreground">Status</span>
                <span className="uppercase font-semibold">{selected.status}</span>
              </div>
              <div className="px-4 py-3 flex justify-between">
                <span className="text-muted-foreground">Joined</span>
                <span className="font-semibold">
                  {new Date(selected.createdAt).toLocaleDateString()}
                </span>
              </div>
              <div className="px-4 py-3 flex justify-between">
                <span className="text-muted-foreground">Last login</span>
                <span className="font-semibold">
                  {selected.lastLoginAt
                    ? new Date(selected.lastLoginAt).toLocaleString()
                    : '—'}
                </span>
              </div>
            </div>

            {isSuperAdmin && (
              <label className="space-y-1.5">
                <span className="text-[12px] font-semibold text-foreground">Role</span>
                <select
                  value={selected.role}
                  onChange={(e) =>
                    handleRoleChange(selected, e.target.value as UserRow['role'])
                  }
                  className="w-full rounded-xl border border-border bg-background px-3.5 py-2.5 text-[13.5px] font-semibold"
                >
                  <option value="student">Student</option>
                  <option value="content_manager">Content Manager</option>
                  <option value="admin">Admin</option>
                  <option value="super_admin">Super Admin</option>
                </select>
              </label>
            )}

            <button
              type="button"
              onClick={() => setConfirmTarget(selected)}
              className={`mt-auto w-full py-2.5 rounded-full text-[13.5px] font-semibold text-white transition-colors ${
                selected.status === 'suspended'
                  ? 'bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E]'
                  : 'bg-rose-600 hover:bg-rose-700'
              }`}
            >
              {selected.status === 'suspended' ? 'Activate account' : 'Suspend account'}
            </button>
          </div>
        </div>
      )}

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
