'use client';

import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  ArrowDown,
  ArrowUp,
  BadgeCheck,
  Eye,
  FlaskConical,
  ImagePlus,
  Pencil,
  Plus,
  RefreshCw,
  Trash2,
  Users,
  X,
} from 'lucide-react';
import { CreditEntry, webApi } from '../../../lib/web-api';
import { useAdminToast } from '../../../components/admin/console/AdminToast';
import { ConfirmDialog } from '../../../components/admin/console/ConfirmDialog';
import { PortalDrawer } from '../../../components/admin/console/PortalDrawer';
import { StatusBadge } from '../../../components/admin/console/StatusBadge';
import {
  ButtonMorph,
  ButtonToProgress,
  SearchExpand,
  SkeletonHandoff,
  TabPillGlide,
  ToggleSquash,
  type ButtonProgressStatus,
} from '../../../components/admin/motion';
import { ErpKpiCard } from '../../../components/admin/erp/ErpKpiCard';
import {
  CheckmarkCircle02Icon,
  Image01Icon,
  StarIcon,
  UserMultipleIcon,
} from '@hugeicons/core-free-icons';

interface CreditFormState {
  name: string;
  initials: string;
  role: string;
  scope: string;
  tagsInput: string;
  category: 'team' | 'beta_tester';
  avatarUrl: string | null;
  avatarPublicId: string | null;
  isFounder: boolean;
  isBetaTester: boolean;
  isActive: boolean;
}

const EMPTY_FORM: CreditFormState = {
  name: '',
  initials: '',
  role: '',
  scope: '',
  tagsInput: '',
  category: 'beta_tester',
  avatarUrl: null,
  avatarPublicId: null,
  isFounder: false,
  isBetaTester: true,
  isActive: true,
};

function readFileAsDataUrl(file: File): Promise<string> {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(String(reader.result || ''));
    reader.onerror = () => reject(new Error('Could not read file'));
    reader.readAsDataURL(file);
  });
}

export default function AdminCreditsPage() {
  const { showToast } = useAdminToast();
  const fileInputRef = useRef<HTMLInputElement | null>(null);

  const [items, setItems] = useState<CreditEntry[]>([]);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const [search, setSearch] = useState('');
  const [filter, setFilter] = useState<'all' | 'team' | 'beta_tester'>('all');

  const [drawerOpen, setDrawerOpen] = useState(false);
  const [editing, setEditing] = useState<CreditEntry | null>(null);
  const [form, setForm] = useState<CreditFormState>(EMPTY_FORM);
  const [uploadingPhoto, setUploadingPhoto] = useState(false);
  const [saveStatus, setSaveStatus] = useState<ButtonProgressStatus>('idle');
  const [saveProgress, setSaveProgress] = useState(0);

  const [deleteTarget, setDeleteTarget] = useState<CreditEntry | null>(null);
  const [deleting, setDeleting] = useState(false);

  const loadCredits = useCallback(async (manual = false) => {
    if (manual) setRefreshing(true);
    else setLoading(true);
    setError(null);
    try {
      const list = await webApi.listAdminCredits();
      setItems(list);
    } catch (err: any) {
      setError(err?.message || 'Failed to load credits');
    } finally {
      setLoading(false);
      setRefreshing(false);
    }
  }, []);

  useEffect(() => {
    void loadCredits(false);
  }, [loadCredits]);

  const counts = useMemo(() => {
    return {
      all: items.length,
      team: items.filter((i) => i.category === 'team').length,
      beta_tester: items.filter((i) => i.isBetaTester || i.category === 'beta_tester').length,
      active: items.filter((i) => i.isActive).length,
      withPhoto: items.filter((i) => Boolean(i.avatarUrl)).length,
    };
  }, [items]);

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    return items.filter((item) => {
      if (filter === 'team' && item.category !== 'team') return false;
      if (filter === 'beta_tester' && !item.isBetaTester && item.category !== 'beta_tester') {
        return false;
      }
      if (!q) return true;
      return (
        item.name.toLowerCase().includes(q) ||
        item.role.toLowerCase().includes(q) ||
        item.scope.toLowerCase().includes(q) ||
        item.tags.some((t) => t.toLowerCase().includes(q))
      );
    });
  }, [items, filter, search]);

  const openCreate = () => {
    setEditing(null);
    setForm(EMPTY_FORM);
    setSaveStatus('idle');
    setSaveProgress(0);
    setDrawerOpen(true);
  };

  const openEdit = (entry: CreditEntry) => {
    setEditing(entry);
    setForm({
      name: entry.name,
      initials: entry.initials,
      role: entry.role,
      scope: entry.scope,
      tagsInput: entry.tags.join(', '),
      category: entry.category,
      avatarUrl: entry.avatarUrl,
      avatarPublicId: entry.avatarPublicId,
      isFounder: entry.isFounder,
      isBetaTester: entry.isBetaTester,
      isActive: entry.isActive,
    });
    setSaveStatus('idle');
    setSaveProgress(0);
    setDrawerOpen(true);
  };

  const handlePhotoSelect = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    e.target.value = '';
    if (!file) return;
    if (file.size > 5 * 1024 * 1024) {
      showToast('Max image size is 5 MB', 'error');
      return;
    }
    setUploadingPhoto(true);
    try {
      const dataUrl = await readFileAsDataUrl(file);
      const refSlug = (editing?.id || form.name || 'member')
        .toLowerCase()
        .replace(/[^a-z0-9_-]/g, '-');
      const uploaded = await webApi.uploadMedia(dataUrl, 'credit_avatar', refSlug);
      setForm((prev) => ({
        ...prev,
        avatarUrl: uploaded.url,
        avatarPublicId: uploaded.publicId,
      }));
      showToast('Photo uploaded', 'success');
    } catch (err: any) {
      showToast(err?.message || 'Upload failed', 'error');
    } finally {
      setUploadingPhoto(false);
    }
  };

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!form.name.trim() || !form.role.trim()) {
      showToast('Name and role are required', 'error');
      return;
    }

    setSaveStatus('progress');
    setSaveProgress(22);
    const tick = window.setInterval(() => {
      setSaveProgress((prev) =>
        prev < 86 ? prev + Math.max(4, Math.round((88 - prev) * 0.25)) : prev
      );
    }, 110);

    const tags = form.tagsInput
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean)
      .slice(0, 8);

    const payload: Partial<CreditEntry> = {
      name: form.name.trim(),
      initials: form.initials.trim().toUpperCase() || undefined,
      role: form.role.trim(),
      scope: form.scope.trim(),
      tags,
      category: form.category,
      avatarUrl: form.avatarUrl,
      avatarPublicId: form.avatarPublicId,
      isFounder: form.isFounder,
      isBetaTester: form.isBetaTester || form.category === 'beta_tester',
      isActive: form.isActive,
    };

    try {
      if (editing) {
        const updated = await webApi.updateCredit(editing.id, payload);
        setItems((prev) => prev.map((x) => (x.id === updated.id ? updated : x)));
      } else {
        const created = await webApi.createCredit(payload);
        setItems((prev) => [...prev, created]);
      }
      window.clearInterval(tick);
      setSaveProgress(100);
      setSaveStatus('done');
      showToast(editing ? 'Credit updated' : 'Credit added', 'success');
      window.setTimeout(() => {
        setDrawerOpen(false);
        setSaveStatus('idle');
        setSaveProgress(0);
      }, 650);
    } catch (err: any) {
      window.clearInterval(tick);
      setSaveStatus('error');
      showToast(err?.message || 'Save failed', 'error');
      window.setTimeout(() => {
        setSaveStatus('idle');
        setSaveProgress(0);
      }, 1400);
    }
  };

  const handleToggleActive = async (entry: CreditEntry, nextActive: boolean) => {
    setItems((prev) =>
      prev.map((x) => (x.id === entry.id ? { ...x, isActive: nextActive } : x))
    );
    try {
      await webApi.updateCredit(entry.id, { isActive: nextActive });
      showToast(nextActive ? 'Visible in credits' : 'Hidden from credits', 'success');
    } catch (err: any) {
      setItems((prev) =>
        prev.map((x) => (x.id === entry.id ? { ...x, isActive: entry.isActive } : x))
      );
      showToast(err?.message || 'Update failed', 'error');
    }
  };

  const handleMove = async (index: number, delta: -1 | 1) => {
    const targetIdx = index + delta;
    if (targetIdx < 0 || targetIdx >= items.length) return;
    const next = [...items];
    const [moved] = next.splice(index, 1);
    next.splice(targetIdx, 0, moved);
    setItems(next);
    try {
      const saved = await webApi.reorderCredits(next.map((i) => i.id));
      setItems(saved);
    } catch {
      showToast('Reorder failed', 'error');
      void loadCredits(true);
    }
  };

  const handleConfirmDelete = async () => {
    if (!deleteTarget) return;
    setDeleting(true);
    try {
      await webApi.deleteCredit(deleteTarget.id);
      setItems((prev) => prev.filter((x) => x.id !== deleteTarget.id));
      showToast('Credit deleted', 'success');
      setDeleteTarget(null);
    } catch (err: any) {
      showToast(err?.message || 'Delete failed', 'error');
    } finally {
      setDeleting(false);
    }
  };

  return (
    <div className="space-y-5">
      {/* Page Header */}
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="font-display text-[24px] font-extrabold tracking-[-0.025em] text-foreground">
            Credits
          </h1>
          <p className="text-[13px] text-muted-foreground">
            Team contributors, beta testers, and profile photos
          </p>
        </div>

        <div className="flex items-center gap-2">
          <button
            type="button"
            aria-label="Refresh credits"
            title="Refresh"
            onClick={() => void loadCredits(true)}
            className="h-9 w-9 rounded-xl border border-border bg-card hover:bg-secondary flex items-center justify-center text-muted-foreground hover:text-foreground transition-colors active:scale-95"
          >
            <RefreshCw className={`w-4 h-4 ${refreshing ? 'animate-spin' : ''}`} />
          </button>
          <ButtonMorph
            type="button"
            variant="primary"
            icon={<Plus className="w-4 h-4" strokeWidth={2.2} />}
            onClick={openCreate}
          >
            Add Credit
          </ButtonMorph>
        </div>
      </div>

      {error ? (
        <div className="rounded-2xl border border-border bg-card p-10 text-center space-y-3">
          <p className="text-[14px] font-semibold text-foreground">{error}</p>
          <button
            type="button"
            onClick={() => void loadCredits()}
            className="px-4 py-2 rounded-xl bg-[#036D3D] dark:bg-[#0A874E] text-white text-[13px] font-semibold"
          >
            Retry
          </button>
        </div>
      ) : (
        <SkeletonHandoff
          loading={loading}
          className="space-y-5"
          skeleton={
            <div className="space-y-5">
              <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4">
                {[0, 1, 2, 3].map((i) => (
                  <div key={i} className="h-[108px] rounded-2xl erp-shimmer" />
                ))}
              </div>
              <div className="h-[340px] rounded-2xl erp-shimmer" />
            </div>
          }
        >
          <>
            {/* KPI Strip */}
            <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4">
              <ErpKpiCard
                variant="emerald"
                label="Team Members"
                value={`${counts.team}`}
                meta={`${counts.all} total credits`}
                icon={UserMultipleIcon}
              />
              <ErpKpiCard
                variant="obsidian"
                label="Beta Testers"
                value={`${counts.beta_tester}`}
                meta="Credited testers"
                icon={StarIcon}
              />
              <ErpKpiCard
                label="Visible"
                value={`${counts.active}`}
                meta={`${counts.all - counts.active} hidden`}
                icon={CheckmarkCircle02Icon}
                iconToneClass="bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400"
              />
              <ErpKpiCard
                label="With Photos"
                value={`${counts.withPhoto}`}
                meta="Uploaded portraits"
                icon={Image01Icon}
                iconToneClass="bg-sky-50 dark:bg-sky-950/40 text-sky-600 dark:text-sky-400"
              />
            </div>

            {/* Toolbar */}
            <div className="rounded-2xl border border-border bg-card p-3 flex flex-wrap items-center justify-between gap-3">
              <div className="flex flex-wrap items-center gap-2.5 flex-1 min-w-0">
                <SearchExpand
                  value={search}
                  onChange={setSearch}
                  placeholder="Search name, role, tag..."
                  collapsedWidth={206}
                  expandedWidth={300}
                />
                <TabPillGlide
                  value={filter}
                  onChange={setFilter}
                  options={[
                    { value: 'all', label: 'All', count: counts.all },
                    { value: 'team', label: 'Team', count: counts.team },
                    { value: 'beta_tester', label: 'Beta', count: counts.beta_tester },
                  ]}
                />
              </div>
            </div>

            {/* Credits Table */}
            {filtered.length === 0 ? (
              <div className="rounded-2xl border border-border bg-card p-12 text-center space-y-3">
                <Users className="w-8 h-8 text-muted-foreground mx-auto" />
                <p className="text-[14px] font-semibold text-foreground">No matching credits</p>
                <ButtonMorph type="button" onClick={openCreate}>
                  Add Credit
                </ButtonMorph>
              </div>
            ) : (
              <div className="rounded-2xl border border-border bg-card overflow-hidden">
                <div className="overflow-x-auto">
                  <table className="w-full text-left border-collapse min-w-[760px]">
                    <thead>
                      <tr className="border-b border-border text-[11.5px] font-bold text-muted-foreground uppercase tracking-wider bg-secondary/35">
                        <th className="py-3 px-4 w-[76px]">Order</th>
                        <th className="py-3 px-4">Member</th>
                        <th className="py-3 px-4">Category</th>
                        <th className="py-3 px-4">Tags</th>
                        <th className="py-3 px-4">Visible</th>
                        <th className="py-3 px-4 text-right sticky right-0 bg-secondary/35 border-l border-border/60">
                          Actions
                        </th>
                      </tr>
                    </thead>
                    <tbody className="divide-y divide-border text-[13px]">
                      {filtered.map((entry) => {
                        const globalIdx = items.findIndex((i) => i.id === entry.id);
                        const canReorder = filter === 'all' && !search.trim();
                        return (
                          <tr
                            key={entry.id}
                            className="hover:bg-secondary/30 transition-colors"
                          >
                            <td className="py-3 px-4">
                              <div className="inline-flex items-center gap-0.5">
                                <button
                                  type="button"
                                  disabled={!canReorder || globalIdx <= 0}
                                  onClick={() => void handleMove(globalIdx, -1)}
                                  aria-label="Move up"
                                  className="p-1 rounded-md hover:bg-secondary disabled:opacity-30"
                                >
                                  <ArrowUp className="w-3.5 h-3.5" />
                                </button>
                                <button
                                  type="button"
                                  disabled={!canReorder || globalIdx >= items.length - 1}
                                  onClick={() => void handleMove(globalIdx, 1)}
                                  aria-label="Move down"
                                  className="p-1 rounded-md hover:bg-secondary disabled:opacity-30"
                                >
                                  <ArrowDown className="w-3.5 h-3.5" />
                                </button>
                              </div>
                            </td>
                            <td className="py-3 px-4">
                              <div className="flex items-center gap-3 min-w-0">
                                <div className="w-10 h-10 rounded-full border border-border bg-[#E5F0E7] dark:bg-[#142B23] overflow-hidden flex items-center justify-center shrink-0">
                                  {entry.avatarUrl ? (
                                    <img
                                      src={entry.avatarUrl}
                                      alt={entry.name}
                                      className="w-full h-full object-cover object-top"
                                    />
                                  ) : (
                                    <span className="text-[12px] font-extrabold text-[#036D3D] dark:text-[#34D399]">
                                      {entry.initials}
                                    </span>
                                  )}
                                </div>
                                <div className="min-w-0">
                                  <div className="flex items-center gap-1.5 font-bold text-foreground truncate">
                                    <span>{entry.name}</span>
                                    {entry.isFounder && (
                                      <BadgeCheck className="w-4 h-4 text-sky-500 shrink-0" />
                                    )}
                                  </div>
                                  <div className="text-[12px] text-muted-foreground truncate max-w-[260px]">
                                    {entry.role}
                                  </div>
                                </div>
                              </div>
                            </td>
                            <td className="py-3 px-4">
                              <div className="inline-flex items-center gap-1.5 flex-wrap">
                                <StatusBadge
                                  label={entry.category === 'beta_tester' ? 'Beta Tester' : 'Team'}
                                  tone={entry.category === 'beta_tester' ? 'info' : 'success'}
                                />
                                {entry.category === 'team' && entry.isBetaTester && (
                                  <StatusBadge label="Beta" tone="info" />
                                )}
                              </div>
                            </td>
                            <td className="py-3 px-4">
                              <div className="flex items-center gap-1 flex-wrap max-w-[260px]">
                                {entry.tags.slice(0, 3).map((tag) => (
                                  <span
                                    key={tag}
                                    className="px-2 py-0.5 rounded-full border border-border bg-background text-[11px] font-semibold text-muted-foreground"
                                  >
                                    {tag}
                                  </span>
                                ))}
                                {entry.tags.length > 3 && (
                                  <span className="text-[11px] font-bold text-muted-foreground tabular-nums">
                                    +{entry.tags.length - 3}
                                  </span>
                                )}
                              </div>
                            </td>
                            <td className="py-3 px-4">
                              <ToggleSquash
                                size="sm"
                                checked={entry.isActive}
                                ariaLabel={`Toggle visibility for ${entry.name}`}
                                onChange={(val) => void handleToggleActive(entry, val)}
                              />
                            </td>
                            <td className="py-3 px-4 text-right sticky right-0 bg-card border-l border-border/60 whitespace-nowrap">
                              <div className="inline-flex items-center gap-1.5">
                                <button
                                  type="button"
                                  onClick={() => openEdit(entry)}
                                  className="inline-flex items-center gap-1 px-2.5 py-1.5 rounded-lg border border-border bg-background hover:bg-secondary text-[12px] font-semibold transition-colors"
                                >
                                  <Pencil className="w-3.5 h-3.5" />
                                  <span>Edit</span>
                                </button>
                                <button
                                  type="button"
                                  aria-label={`Delete ${entry.name}`}
                                  onClick={() => setDeleteTarget(entry)}
                                  className="p-1.5 rounded-lg border border-border bg-background hover:bg-rose-50 dark:hover:bg-rose-950/35 text-rose-600 dark:text-rose-400 transition-colors"
                                >
                                  <Trash2 className="w-3.5 h-3.5" />
                                </button>
                              </div>
                            </td>
                          </tr>
                        );
                      })}
                    </tbody>
                  </table>
                </div>
              </div>
            )}
          </>
        </SkeletonHandoff>
      )}

      {/* Create / Edit Drawer */}
      <PortalDrawer
        open={drawerOpen}
        title={editing ? `Edit ${editing.name}` : 'Add Credit'}
        onClose={() => setDrawerOpen(false)}
        footer={
          <div className="flex items-center justify-end gap-2">
            <button
              type="button"
              onClick={() => setDrawerOpen(false)}
              className="px-4 py-2 rounded-xl border border-border bg-background hover:bg-secondary text-[13px] font-semibold"
            >
              Cancel
            </button>
            <ButtonToProgress
              type="submit"
              label={editing ? 'Save Changes' : 'Create Credit'}
              doneLabel="Saved"
              errorLabel="Retry"
              status={saveStatus}
              progress={saveProgress}
              onClick={() => {
                const formEl = document.getElementById(
                  'credit-editor-form'
                ) as HTMLFormElement | null;
                formEl?.requestSubmit();
              }}
            />
          </div>
        }
      >
        <form id="credit-editor-form" onSubmit={handleSave} className="space-y-5">
          {/* Profile Photo Upload (Direct to Cloudflare R2) */}
          <div className="rounded-2xl border border-border bg-secondary/25 p-4 flex items-center gap-4">
            <div className="relative w-16 h-16 rounded-full border-[1.5px] border-[#036D3D]/40 dark:border-[#34D399]/40 bg-[#E5F0E7] dark:bg-[#142B23] overflow-hidden flex items-center justify-center shrink-0">
              {form.avatarUrl ? (
                <img
                  src={form.avatarUrl}
                  alt={form.name || 'Preview'}
                  className="w-full h-full object-cover object-top"
                />
              ) : (
                <span className="text-[18px] font-extrabold text-[#036D3D] dark:text-[#34D399]">
                  {(form.initials || form.name.slice(0, 2) || 'AC').toUpperCase()}
                </span>
              )}
            </div>

            <div className="flex-1 min-w-0 space-y-2">
              <div className="flex flex-wrap items-center gap-2">
                <input
                  ref={fileInputRef}
                  type="file"
                  accept="image/png,image/jpeg,image/webp"
                  className="hidden"
                  onChange={handlePhotoSelect}
                />
                <button
                  type="button"
                  disabled={uploadingPhoto}
                  onClick={() => fileInputRef.current?.click()}
                  className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg border border-border bg-card hover:bg-secondary text-[12px] font-semibold transition-colors disabled:opacity-55"
                >
                  <ImagePlus className="w-3.5 h-3.5" />
                  <span>{uploadingPhoto ? 'Uploading...' : form.avatarUrl ? 'Replace Photo' : 'Upload Photo'}</span>
                </button>
                {form.avatarUrl && (
                  <button
                    type="button"
                    onClick={() =>
                      setForm((prev) => ({
                        ...prev,
                        avatarUrl: null,
                        avatarPublicId: null,
                      }))
                    }
                    className="inline-flex items-center gap-1 px-2.5 py-1.5 rounded-lg text-[12px] font-semibold text-rose-600 dark:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/35"
                  >
                    <X className="w-3.5 h-3.5" />
                    <span>Remove</span>
                  </button>
                )}
              </div>
              <p className="text-[11px] text-muted-foreground">
                PNG, JPG, or WebP (max 5 MB)
              </p>
            </div>
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
            <label className="sm:col-span-2 space-y-1">
              <span className="text-[12px] font-semibold">Name *</span>
              <input
                required
                value={form.name}
                onChange={(e) => setForm({ ...form, name: e.target.value })}
                placeholder="Dagim S."
                className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px] focus:outline-none focus:border-[#036D3D]"
              />
            </label>
            <label className="space-y-1">
              <span className="text-[12px] font-semibold">Initials</span>
              <input
                maxLength={3}
                value={form.initials}
                onChange={(e) => setForm({ ...form, initials: e.target.value.toUpperCase() })}
                placeholder="DS"
                className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px] font-mono uppercase focus:outline-none focus:border-[#036D3D]"
              />
            </label>
          </div>

          <label className="block space-y-1">
            <span className="text-[12px] font-semibold">Role *</span>
            <input
              required
              value={form.role}
              onChange={(e) => setForm({ ...form, role: e.target.value })}
              placeholder="Beta Tester"
              className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px] focus:outline-none focus:border-[#036D3D]"
            />
          </label>

          <div className="space-y-1.5">
            <span className="text-[12px] font-semibold block">Category</span>
            <TabPillGlide
              value={form.category}
              fullWidth
              onChange={(cat) =>
                setForm((prev) => ({
                  ...prev,
                  category: cat,
                  isBetaTester: cat === 'beta_tester' ? true : prev.isBetaTester,
                }))
              }
              options={[
                { value: 'team', label: 'Team' },
                { value: 'beta_tester', label: 'Beta Tester' },
              ]}
            />
          </div>

          <label className="block space-y-1">
            <span className="text-[12px] font-semibold">Contribution</span>
            <textarea
              rows={3}
              value={form.scope}
              onChange={(e) => setForm({ ...form, scope: e.target.value })}
              placeholder="Authored notes, tested releases..."
              className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px] focus:outline-none focus:border-[#036D3D]"
            />
          </label>

          <label className="block space-y-1">
            <span className="text-[12px] font-semibold">Tags (comma separated)</span>
            <input
              value={form.tagsInput}
              onChange={(e) => setForm({ ...form, tagsInput: e.target.value })}
              placeholder="Physics, Beta Tester, QA"
              className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px] focus:outline-none focus:border-[#036D3D]"
            />
          </label>

          <div className="rounded-2xl border border-border bg-background p-4 space-y-3">
            <div className="flex items-center justify-between">
              <span className="inline-flex items-center gap-2 text-[13px] font-semibold">
                <FlaskConical className="w-4 h-4 text-sky-600 dark:text-sky-400" />
                Beta Tester badge
              </span>
              <ToggleSquash
                size="sm"
                checked={form.isBetaTester}
                onChange={(v) => setForm({ ...form, isBetaTester: v })}
              />
            </div>
            <div className="flex items-center justify-between">
              <span className="inline-flex items-center gap-2 text-[13px] font-semibold">
                <BadgeCheck className="w-4 h-4 text-sky-500" />
                Verified Founder
              </span>
              <ToggleSquash
                size="sm"
                checked={form.isFounder}
                onChange={(v) => setForm({ ...form, isFounder: v })}
              />
            </div>
            <div className="flex items-center justify-between">
              <span className="inline-flex items-center gap-2 text-[13px] font-semibold">
                <Eye className="w-4 h-4 text-[#036D3D] dark:text-[#34D399]" />
                Visible on app &amp; web
              </span>
              <ToggleSquash
                size="sm"
                checked={form.isActive}
                onChange={(v) => setForm({ ...form, isActive: v })}
              />
            </div>
          </div>
        </form>
      </PortalDrawer>

      <ConfirmDialog
        open={Boolean(deleteTarget)}
        title={`Delete ${deleteTarget?.name}?`}
        description="Removes this entry and any uploaded portrait from storage."
        confirmLabel="Hold to delete"
        variant="danger"
        holdToConfirm
        loading={deleting}
        onConfirm={handleConfirmDelete}
        onClose={() => setDeleteTarget(null)}
      />
    </div>
  );
}
