'use client';

import React, { useEffect, useState } from 'react';
import { webApi } from '../../../lib/web-api';

export default function AdminAuditLogsPage() {
  const [logs, setLogs] = useState<any[]>([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    webApi
      .listAuditLogs(1)
      .then((data) => setLogs(data?.logs || data?.items || []))
      .catch(() => setLogs([]))
      .finally(() => setLoading(false));
  }, []);

  return (
    <div className="space-y-6">
      <h1 className="font-display text-[26px] font-extrabold tracking-[-0.025em]">Audit Logs</h1>

      <div className="rounded-2xl border border-border bg-card overflow-x-auto">
        <table className="w-full text-left text-[13px]">
          <thead className="border-b border-border text-muted-foreground">
            <tr>
              <th className="px-5 py-3 font-semibold">Action</th>
              <th className="px-5 py-3 font-semibold">Resource</th>
              <th className="px-5 py-3 font-semibold">User</th>
              <th className="px-5 py-3 font-semibold text-right">Time</th>
            </tr>
          </thead>
          <tbody className="divide-y divide-border">
            {loading ? (
              <tr>
                <td colSpan={4} className="px-5 py-8 text-center text-muted-foreground">
                  Loading...
                </td>
              </tr>
            ) : logs.length === 0 ? (
              <tr>
                <td colSpan={4} className="px-5 py-8 text-center text-muted-foreground">
                  No logs yet
                </td>
              </tr>
            ) : (
              logs.map((log, i) => (
                <tr key={log._id || log.id || i}>
                  <td className="px-5 py-3 font-mono text-[12px] font-semibold text-foreground">
                    {log.action}
                  </td>
                  <td className="px-5 py-3 text-muted-foreground">{log.resource}</td>
                  <td className="px-5 py-3 font-mono text-[12px] text-muted-foreground">
                    {log.userEmail || log.userId || '—'}
                  </td>
                  <td className="px-5 py-3 text-right text-muted-foreground whitespace-nowrap">
                    {log.createdAt ? new Date(log.createdAt).toLocaleString() : '—'}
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
