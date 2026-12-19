'use client';

import React, { useCallback, useEffect, useState } from 'react';
import { webApi } from '../../../lib/web-api';

export default function AdminUsersPage() {
  const [students, setStudents] = useState<any[]>([]);
  const [search, setSearch] = useState('');
  const [loading, setLoading] = useState(true);

  const load = useCallback(async () => {
    setLoading(true);
    try {
      const data = await webApi.listStudents({ search: search.trim() || undefined });
      setStudents(data?.students || data?.items || []);
    } catch {
      setStudents([]);
    } finally {
      setLoading(false);
    }
  }, [search]);

  useEffect(() => {
    load();
  }, [load]);

  const toggleStatus = async (student: any) => {
    const nextStatus = student.status === 'suspended' ? 'active' : 'suspended';
    await webApi.updateStudentStatus(student.id || student._id, nextStatus);
    load();
  };

  return (
    <div className="space-y-6">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <h1 className="font-display text-[26px] font-extrabold tracking-[-0.025em]">Users</h1>
        <input
          placeholder="Search name, phone, ID..."
          value={search}
          onChange={(e) => setSearch(e.target.value)}
          className="w-full sm:w-64 rounded-full border border-border bg-card px-4 py-2 text-[13px] focus:outline-none focus:border-[#036D3D]"
        />
      </div>

      <div className="rounded-2xl border border-border bg-card overflow-x-auto">
        <table className="w-full text-left text-[13px]">
          <thead className="border-b border-border text-muted-foreground">
            <tr>
              <th className="px-5 py-3 font-semibold">Name</th>
              <th className="px-5 py-3 font-semibold">ID</th>
              <th className="px-5 py-3 font-semibold">Phone</th>
              <th className="px-5 py-3 font-semibold">Grade</th>
              <th className="px-5 py-3 font-semibold">Status</th>
              <th className="px-5 py-3 font-semibold text-right">Action</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-border">
            {loading ? (
              <tr>
                <td colSpan={6} className="px-5 py-8 text-center text-muted-foreground">
                  Loading...
                </td>
              </tr>
            ) : students.length === 0 ? (
              <tr>
                <td colSpan={6} className="px-5 py-8 text-center text-muted-foreground">
                  No users found
                </td>
              </tr>
            ) : (
              students.map((s) => (
                <tr key={s.id || s._id}>
                  <td className="px-5 py-3 font-semibold text-foreground">{s.displayName}</td>
                  <td className="px-5 py-3 font-mono text-muted-foreground">{s.acedexId}</td>
                  <td className="px-5 py-3 font-mono text-muted-foreground">{s.phone || '—'}</td>
                  <td className="px-5 py-3 text-muted-foreground">{s.grade || '—'}</td>
                  <td className="px-5 py-3 uppercase text-[11.5px] font-semibold text-muted-foreground">
                    {s.status}
                  </td>
                  <td className="px-5 py-3 text-right">
                    <button
                      type="button"
                      onClick={() => toggleStatus(s)}
                      className="px-3 py-1 rounded-full border border-border text-[12px] font-semibold hover:bg-secondary"
                    >
                      {s.status === 'suspended' ? 'Activate' : 'Suspend'}
                    </button>
                  </td>
                </tr>
              ))
            )}
          </tbody>
        </table>
      </div>
    </div>
  );
}
