'use client';

import React, { useCallback, useEffect, useState } from 'react';
import { webApi } from '../../../lib/web-api';
import { StatusBadge } from '../../../components/admin/console/StatusBadge';
import { HugeiconsIcon } from '@hugeicons/react';
import { Refresh01Icon } from '@hugeicons/core-free-icons';

export default function AdminAuditLogsPage() {
  const [logs, setLogs] = useState<any[]>([]);
  const [page, setPage] = useState(1);
  const [total, setTotal] = useState(0);
  const [totalPages, setTotalPages] = useState(1);
  const [loading, setLoading] = useState(true);

  const load = useCallback(async (targetPage: number) => {
    setLoading(true);
    try {
      const data = await webApi.listAuditLogs(targetPage);
      const items = data?.items || data?.logs || [];
      setLogs(items);
      setTotal(data?.pagination?.total ?? items.length);
      setTotalPages(Math.max(1, data?.pagination?.totalPages ?? 1));
    } catch {
      setLogs([]);
    } finally {
      setLoading(false);
    }
  }, []);

  useEffect(() => {
    load(page);
  }, [page, load]);

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="font-display text-[24px] font-extrabold tracking-[-0.025em]">
            Audit Logs
          </h1>
          <p className="text-[13px] text-muted-foreground tabular-nums">{total} events</p>
        </div>
        <button
          type="button"
          onClick={() => load(page)}
          className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl border border-border bg-card hover:bg-secondary text-[13px] font-semibold"
        >
          <HugeiconsIcon icon={Refresh01Icon} size={15} className={loading ? 'animate-spin' : ''} />
          <span>Refresh</span>
        </button>
      </div>

      <div className="rounded-2xl border border-border bg-card overflow-hidden">
        <div className="overflow-x-auto">
          <table className="w-full text-left text-[13px]">
            <thead className="border-b border-border bg-secondary/40 text-[11px] uppercase tracking-wide text-muted-foreground">
              <tr>
                <th className="px-5 py-2.5 font-semibold">Action</th>
                <th className="px-3 py-2.5 font-semibold">Resource</th>
                <th className="px-3 py-2.5 font-semibold">Actor</th>
                <th className="px-5 py-2.5 font-semibold text-right">Time</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-border">
              {loading ? (
                <tr>
                  <td colSpan={4} className="px-5 py-10 text-center text-muted-foreground">
                    Loading...
                  </td>
                </tr>
              ) : logs.length === 0 ? (
                <tr>
                  <td colSpan={4} className="px-5 py-10 text-center text-muted-foreground">
                    No logs yet
                  </td>
                </tr>
              ) : (
                logs.map((log, i) => (
                  <tr key={log.id || log._id || i} className="hover:bg-secondary/35">
                    <td className="px-5 py-3 font-mono text-[12px] font-semibold text-foreground whitespace-nowrap">
                      {log.action}
                    </td>
                    <td className="px-3 py-3 whitespace-nowrap">
                      <StatusBadge label={log.resource || 'system'} tone="neutral" />
                    </td>
                    <td className="px-3 py-3 font-mono text-[12px] text-muted-foreground whitespace-nowrap">
                      {log.userEmail || log.userId || '—'}
                    </td>
                    <td className="px-5 py-3 text-right text-muted-foreground whitespace-nowrap tabular-nums">
                      {(log.timestamp || log.createdAt)
                        ? new Date(log.timestamp || log.createdAt).toLocaleString()
                        : '—'}
                    </td>
                  </tr>
                ))
              )}
            </tbody>
          </table>
        </div>

        {totalPages > 1 && (
          <div className="px-5 py-3 border-t border-border bg-secondary/20 flex items-center justify-between text-[12.5px]">
            <span className="text-muted-foreground tabular-nums">
              Page {page} of {totalPages}
            </span>
            <div className="flex items-center gap-2">
              <button
                type="button"
                disabled={page <= 1 || loading}
                onClick={() => setPage((p) => Math.max(1, p - 1))}
                className="px-3 py-1 rounded-lg border border-border bg-card disabled:opacity-40 hover:bg-secondary font-semibold"
              >
                Previous
              </button>
              <button
                type="button"
                disabled={page >= totalPages || loading}
                onClick={() => setPage((p) => Math.min(totalPages, p + 1))}
                className="px-3 py-1 rounded-lg border border-border bg-card disabled:opacity-40 hover:bg-secondary font-semibold"
              >
                Next
              </button>
            </div>
          </div>
        )}
      </div>
    </div>
  );
}
