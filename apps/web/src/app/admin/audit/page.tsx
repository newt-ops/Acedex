'use client';

import React, { useCallback, useEffect, useMemo, useState } from 'react';
import { webApi } from '../../../lib/web-api';
import { StatusBadge } from '../../../components/admin/console/StatusBadge';
import { PortalDrawer } from '../../../components/admin/console/PortalDrawer';
import { ErpKpiCard } from '../../../components/admin/erp/ErpKpiCard';
import { ErpAuditSkeleton } from '../../../components/admin/erp/ErpAuditSkeleton';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  Activity01Icon,
  FileValidationIcon,
  Refresh01Icon,
  Search01Icon,
  Shield01Icon,
  UserMultipleIcon,
} from '@hugeicons/core-free-icons';

function toneForAction(action: string): 'success' | 'info' | 'warning' | 'danger' | 'neutral' {
  const a = String(action || '').toLowerCase();
  if (a.includes('delete') || a.includes('suspend') || a.includes('halt') || a.includes('reject')) {
    return 'danger';
  }
  if (a.includes('publish') || a.includes('approve') || a.includes('create') || a.includes('reactivate')) {
    return 'success';
  }
  if (a.includes('update') || a.includes('edit') || a.includes('config') || a.includes('role')) {
    return 'info';
  }
  if (a.includes('pause') || a.includes('warn') || a.includes('draft')) {
    return 'warning';
  }
  return 'neutral';
}

function relativeTime(raw?: string): string {
  if (!raw) return '—';
  const diffSec = Math.max(0, Math.floor((Date.now() - new Date(raw).getTime()) / 1000));
  if (diffSec < 60) return `${diffSec}s ago`;
  if (diffSec < 3600) return `${Math.floor(diffSec / 60)}m ago`;
  if (diffSec < 86400) return `${Math.floor(diffSec / 3600)}h ago`;
  return `${Math.floor(diffSec / 86400)}d ago`;
}

export default function AdminAuditLogsPage() {
  const [logs, setLogs] = useState<any[]>([]);
  const [page, setPage] = useState(1);
  const [total, setTotal] = useState(0);
  const [totalPages, setTotalPages] = useState(1);
  const [loading, setLoading] = useState(true);
  const [initialLoaded, setInitialLoaded] = useState(false);
  const [search, setSearch] = useState('');
  const [resourceFilter, setResourceFilter] = useState('all');
  const [selectedLog, setSelectedLog] = useState<any | null>(null);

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
      setInitialLoaded(true);
    }
  }, []);

  useEffect(() => {
    void load(page);
  }, [page, load]);

  const resources = useMemo(() => {
    const set = new Set<string>();
    for (const l of logs) {
      if (l.resource) set.add(String(l.resource));
    }
    return Array.from(set).sort();
  }, [logs]);

  const uniqueActors = useMemo(() => {
    const set = new Set<string>();
    for (const l of logs) {
      const actor = l.userEmail || l.userId;
      if (actor) set.add(String(actor));
    }
    return set.size;
  }, [logs]);

  const criticalCount = useMemo(
    () => logs.filter((l) => toneForAction(l.action) === 'danger').length,
    [logs]
  );

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    return logs.filter((l) => {
      if (resourceFilter !== 'all' && String(l.resource || '') !== resourceFilter) return false;
      if (!q) return true;
      return (
        String(l.action || '').toLowerCase().includes(q) ||
        String(l.resource || '').toLowerCase().includes(q) ||
        String(l.userEmail || l.userId || '').toLowerCase().includes(q)
      );
    });
  }, [logs, search, resourceFilter]);

  const hasFilters = Boolean(search.trim() || resourceFilter !== 'all');

  return (
    <div className="space-y-5">
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="font-display text-[24px] font-extrabold tracking-[-0.025em]">
            Audit Logs
          </h1>
          <p className="text-[13px] text-muted-foreground">
            Security trail, admin actions, and configuration changes
          </p>
        </div>
        <button
          type="button"
          onClick={() => void load(page)}
          className="inline-flex items-center gap-1.5 px-3.5 py-2 rounded-xl border border-border bg-card hover:bg-secondary text-[13px] font-semibold transition-colors"
        >
          <HugeiconsIcon
            icon={Refresh01Icon}
            size={15}
            className={loading && initialLoaded ? 'animate-spin' : ''}
          />
          <span>Refresh</span>
        </button>
      </div>

      {!initialLoaded && loading ? (
        <ErpAuditSkeleton />
      ) : (
        <>
          {/* Row 1: 4 Hero KPI Cards */}
          <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4">
            <ErpKpiCard
              variant="emerald"
              label="Total Events"
              value={total.toLocaleString()}
              meta={`Page ${page} of ${totalPages}`}
              icon={FileValidationIcon}
            />
            <ErpKpiCard
              variant="obsidian"
              label="Events (Page)"
              value={logs.length.toLocaleString()}
              meta={`${resources.length} resources`}
              icon={Activity01Icon}
            />
            <ErpKpiCard
              label="Unique Actors"
              value={uniqueActors.toLocaleString()}
              meta="Active admins/system"
              icon={UserMultipleIcon}
              iconToneClass="bg-sky-50 dark:bg-sky-950/40 text-sky-600 dark:text-sky-400"
            />
            <ErpKpiCard
              label="Destructive Actions"
              value={criticalCount.toLocaleString()}
              meta={criticalCount > 0 ? 'Delete / suspend / halt' : 'All clear on page'}
              icon={Shield01Icon}
              iconToneClass={
                criticalCount > 0
                  ? 'bg-rose-50 dark:bg-rose-950/40 text-rose-600 dark:text-rose-400'
                  : 'bg-secondary text-muted-foreground'
              }
            />
          </div>

          {/* Row 2: Unified ERP Toolbar */}
          <div className="rounded-2xl border border-border bg-card p-3 flex flex-wrap items-center justify-between gap-3">
            <div className="flex flex-wrap items-center gap-2 flex-1 min-w-0">
              <div className="relative flex-1 min-w-[200px] max-w-sm">
                <HugeiconsIcon
                  icon={Search01Icon}
                  size={15}
                  className="absolute left-3.5 top-1/2 -translate-y-1/2 text-muted-foreground pointer-events-none"
                />
                <input
                  value={search}
                  onChange={(e) => setSearch(e.target.value)}
                  placeholder="Search action, resource, actor..."
                  className="w-full rounded-xl border border-border bg-background pl-9 pr-4 py-1.5 text-[13px] focus:outline-none focus:border-[#036D3D]"
                />
              </div>

              <select
                aria-label="Filter by resource"
                value={resourceFilter}
                onChange={(e) => setResourceFilter(e.target.value)}
                className="rounded-xl border border-border bg-background px-3 py-1.5 text-[12.5px] font-semibold"
              >
                <option value="all">All resources</option>
                {resources.map((res) => (
                  <option key={res} value={res}>
                    {res}
                  </option>
                ))}
              </select>
            </div>

            {hasFilters && (
              <button
                type="button"
                onClick={() => {
                  setSearch('');
                  setResourceFilter('all');
                }}
                className="px-3 py-1.5 rounded-xl text-[12.5px] font-semibold text-muted-foreground hover:text-foreground hover:bg-secondary transition-colors"
              >
                Reset filters
              </button>
            )}
          </div>

          {/* Table */}
          <div
            className={`rounded-2xl border border-border bg-card overflow-hidden transition-opacity ${
              loading ? 'opacity-65' : ''
            }`}
          >
            <div className="overflow-x-auto">
              <table className="w-full text-left text-[13px]">
                <thead className="border-b border-border bg-secondary/40 text-[11px] uppercase tracking-wide text-muted-foreground">
                  <tr>
                    <th className="px-5 py-3 font-semibold">Action</th>
                    <th className="px-3 py-3 font-semibold">Resource</th>
                    <th className="px-3 py-3 font-semibold">Actor</th>
                    <th className="px-5 py-3 font-semibold text-right">Time</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-border">
                  {filtered.length === 0 ? (
                    <tr>
                      <td colSpan={4} className="px-5 py-10 text-center text-muted-foreground">
                        No matching events
                      </td>
                    </tr>
                  ) : (
                    filtered.map((log, i) => {
                      const ts = log.timestamp || log.createdAt;
                      return (
                        <tr
                          key={log.id || log._id || i}
                          onClick={() => setSelectedLog(log)}
                          className="hover:bg-secondary/40 cursor-pointer transition-colors"
                        >
                          <td className="px-5 py-3 whitespace-nowrap">
                            <StatusBadge
                              label={log.action || 'event'}
                              tone={toneForAction(log.action)}
                              dot
                            />
                          </td>
                          <td className="px-3 py-3 font-mono text-[12px] text-foreground/85 whitespace-nowrap">
                            {log.resource || 'system'}
                          </td>
                          <td className="px-3 py-3 font-mono text-[12px] text-muted-foreground whitespace-nowrap">
                            {log.userEmail || log.userId || 'System'}
                          </td>
                          <td className="px-5 py-3 text-right whitespace-nowrap tabular-nums">
                            <div className="text-[12.5px] font-semibold text-foreground">
                              {relativeTime(ts)}
                            </div>
                            <div className="text-[11px] text-muted-foreground">
                              {ts ? new Date(ts).toLocaleString() : '—'}
                            </div>
                          </td>
                        </tr>
                      );
                    })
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
        </>
      )}

      {/* Event Details Drawer */}
      <PortalDrawer
        open={Boolean(selectedLog)}
        title={selectedLog?.action || 'Audit Event'}
        subtitle={selectedLog?.resource || 'system'}
        onClose={() => setSelectedLog(null)}
        footer={
          <div className="flex justify-end">
            <button
              type="button"
              onClick={() => setSelectedLog(null)}
              className="px-4 py-2 rounded-xl bg-secondary hover:bg-secondary/80 text-[12.5px] font-semibold text-foreground"
            >
              Close
            </button>
          </div>
        }
      >
        {selectedLog && (
          <div className="space-y-4">
            <div className="rounded-xl border border-border bg-background divide-y divide-border text-[13px]">
              <div className="px-4 py-2.5 flex justify-between gap-3">
                <span className="text-muted-foreground font-medium">Action</span>
                <StatusBadge
                  label={selectedLog.action || 'event'}
                  tone={toneForAction(selectedLog.action)}
                  dot
                />
              </div>
              <div className="px-4 py-2.5 flex justify-between gap-3">
                <span className="text-muted-foreground font-medium">Resource</span>
                <span className="font-mono text-[12px] font-semibold">
                  {selectedLog.resource || 'system'}
                </span>
              </div>
              {selectedLog.resourceId && (
                <div className="px-4 py-2.5 flex justify-between gap-3">
                  <span className="text-muted-foreground font-medium">Resource ID</span>
                  <span className="font-mono text-[12px] truncate">{selectedLog.resourceId}</span>
                </div>
              )}
              <div className="px-4 py-2.5 flex justify-between gap-3">
                <span className="text-muted-foreground font-medium">Actor</span>
                <span className="font-mono text-[12px]">
                  {selectedLog.userEmail || selectedLog.userId || 'System'}
                </span>
              </div>
              {selectedLog.ipAddress && (
                <div className="px-4 py-2.5 flex justify-between gap-3">
                  <span className="text-muted-foreground font-medium">IP</span>
                  <span className="font-mono text-[12px]">{selectedLog.ipAddress}</span>
                </div>
              )}
              <div className="px-4 py-2.5 flex justify-between gap-3">
                <span className="text-muted-foreground font-medium">Timestamp</span>
                <span className="tabular-nums text-[12px] font-semibold">
                  {(selectedLog.timestamp || selectedLog.createdAt)
                    ? new Date(selectedLog.timestamp || selectedLog.createdAt).toLocaleString()
                    : '—'}
                </span>
              </div>
            </div>

            {selectedLog.details && (
              <div className="space-y-1.5">
                <div className="text-[11.5px] font-bold uppercase tracking-wide text-muted-foreground">
                  Payload Details
                </div>
                <pre className="rounded-xl border border-border bg-secondary/40 p-3.5 text-[11.5px] font-mono overflow-x-auto max-h-80 text-foreground">
                  {JSON.stringify(selectedLog.details, null, 2)}
                </pre>
              </div>
            )}
          </div>
        )}
      </PortalDrawer>
    </div>
  );
}
