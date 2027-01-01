'use client';

import React, { useCallback, useEffect, useMemo, useRef, useState } from 'react';
import {
  ImagePlus,
  Pencil,
  Plus,
  RefreshCw,
  Smile,
  Trash2,
  Upload,
} from 'lucide-react';
import { AvatarPreset, webApi } from '../../../lib/web-api';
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
  UserCircleIcon,
  UserMultipleIcon,
} from '@hugeicons/core-free-icons';

function readFileAsDataUrl(file: File): Promise<string> {
  return new Promise((resolve, reject) => {
    const reader = new FileReader();
    reader.onload = () => resolve(String(reader.result || ''));
    reader.onerror = () => reject(new Error('Could not read file'));
    reader.readAsDataURL(file);
  });
}

function labelFromFileName(name: string): string {
  return name
    .replace(/\.[^/.]+$/, '')
    .replace(/[-_]+/g, ' ')
    .trim()
    .replace(/\b\w/g, (c) => c.toUpperCase())
    .slice(0, 48) || 'Memoji';
}

export default function AdminAvatarPresetsPage() {
  const { showToast } = useAdminToast();
  const batchFileInputRef = useRef<HTMLInputElement | null>(null);
  const singleFileInputRef = useRef<HTMLInputElement | null>(null);

  const [items, setItems] = useState<AvatarPreset[]>([]);
  const [loading, setLoading] = useState(true);
  const [refreshing, setRefreshing] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const [search, setSearch] = useState('');
  const [genderFilter, setGenderFilter] = useState<'all' | 'male' | 'female'>('all');

  // Batch upload status (male or female target)
  const [batchGender, setBatchGender] = useState<'male' | 'female'>('male');
  const [uploadStatus, setUploadStatus] = useState<ButtonProgressStatus>('idle');
  const [uploadProgress, setUploadProgress] = useState(0);

  // Edit drawer
  const [drawerOpen, setDrawerOpen] = useState(false);
  const [editing, setEditing] = useState<AvatarPreset | null>(null);
  const [editLabel, setEditLabel] = useState('');
  const [editGender, setEditGender] = useState<'male' | 'female'>('male');
  const [editImageUrl, setEditImageUrl] = useState('');
  const [editImagePublicId, setEditImagePublicId] = useState<string | null>(null);
  const [editActive, setEditActive] = useState(true);
  const [replacingPhoto, setReplacingPhoto] = useState(false);
  const [saveStatus, setSaveStatus] = useState<ButtonProgressStatus>('idle');
  const [saveProgress, setSaveProgress] = useState(0);

  const [deleteTarget, setDeleteTarget] = useState<AvatarPreset | null>(null);
  const [deleting, setDeleting] = useState(false);

  const loadPresets = useCallback(async (manual = false) => {
    if (manual) setRefreshing(true);
    else setLoading(true);
    setError(null);
    try {
      const list = await webApi.listAdminAvatarPresets();
      setItems(list);
    } catch (err: any) {
      setError(err?.message || 'Failed to load presets');
    } finally {
      setLoading(false);
      setRefreshing(false);
    }
  }, []);

  useEffect(() => {
    void loadPresets(false);
  }, [loadPresets]);

  const counts = useMemo(
    () => ({
      all: items.length,
      male: items.filter((i) => i.gender === 'male').length,
      female: items.filter((i) => i.gender === 'female').length,
      active: items.filter((i) => i.isActive).length,
    }),
    [items]
  );

  const filtered = useMemo(() => {
    const q = search.trim().toLowerCase();
    return items.filter((i) => {
      if (genderFilter !== 'all' && i.gender !== genderFilter) return false;
      if (!q) return true;
      return i.label.toLowerCase().includes(q) || i.gender.includes(q);
    });
  }, [items, genderFilter, search]);

  const handleBatchUpload = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const files = Array.from(e.target.files || []);
    e.target.value = '';
    if (files.length === 0) return;

    setUploadStatus('progress');
    setUploadProgress(5);
    let uploadedCount = 0;

    try {
      for (let idx = 0; idx < files.length; idx++) {
        const file = files[idx];
        if (file.size > 5 * 1024 * 1024) {
          showToast(`Skipped ${file.name} (>5 MB)`, 'error');
          continue;
        }
        const dataUrl = await readFileAsDataUrl(file);
        const uploaded = await webApi.uploadMedia(dataUrl, 'profile_preset', batchGender);
        const created = await webApi.createAvatarPreset({
          label: labelFromFileName(file.name),
          gender: batchGender,
          imageUrl: uploaded.url,
          imagePublicId: uploaded.publicId,
          isActive: true,
        });
        setItems((prev) => [...prev, created]);
        uploadedCount++;
        setUploadProgress(Math.round(((idx + 1) / files.length) * 100));
      }

      if (uploadedCount > 0) {
        setUploadStatus('done');
        showToast(`Uploaded ${uploadedCount} ${batchGender} preset${uploadedCount === 1 ? '' : 's'}`, 'success');
        window.setTimeout(() => {
          setUploadStatus('idle');
          setUploadProgress(0);
        }, 1100);
      } else {
        setUploadStatus('error');
        window.setTimeout(() => {
          setUploadStatus('idle');
          setUploadProgress(0);
        }, 1200);
      }
    } catch (err: any) {
      setUploadStatus('error');
      showToast(err?.message || 'Upload failed', 'error');
      window.setTimeout(() => {
        setUploadStatus('idle');
        setUploadProgress(0);
      }, 1400);
    }
  };

  const openEdit = (preset: AvatarPreset) => {
    setEditing(preset);
    setEditLabel(preset.label);
    setEditGender(preset.gender);
    setEditImageUrl(preset.imageUrl);
    setEditImagePublicId(preset.imagePublicId);
    setEditActive(preset.isActive);
    setSaveStatus('idle');
    setSaveProgress(0);
    setDrawerOpen(true);
  };

  const handleReplacePhoto = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    e.target.value = '';
    if (!file) return;
    if (file.size > 5 * 1024 * 1024) {
      showToast('Max image size is 5 MB', 'error');
      return;
    }
    setReplacingPhoto(true);
    try {
      const dataUrl = await readFileAsDataUrl(file);
      const uploaded = await webApi.uploadMedia(dataUrl, 'profile_preset', editGender);
      setEditImageUrl(uploaded.url);
      setEditImagePublicId(uploaded.publicId);
      showToast('Image replaced', 'success');
    } catch (err: any) {
      showToast(err?.message || 'Upload failed', 'error');
    } finally {
      setReplacingPhoto(false);
    }
  };

  const handleSaveEdit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!editing || !editLabel.trim()) return;
    setSaveStatus('progress');
    setSaveProgress(35);
    try {
      const updated = await webApi.updateAvatarPreset(editing.id, {
        label: editLabel.trim(),
        gender: editGender,
        imageUrl: editImageUrl,
        imagePublicId: editImagePublicId,
        isActive: editActive,
      });
      setItems((prev) => prev.map((x) => (x.id === updated.id ? updated : x)));
      setSaveProgress(100);
      setSaveStatus('done');
      showToast('Preset updated', 'success');
      window.setTimeout(() => {
        setDrawerOpen(false);
        setSaveStatus('idle');
        setSaveProgress(0);
      }, 650);
    } catch (err: any) {
      setSaveStatus('error');
      showToast(err?.message || 'Save failed', 'error');
      window.setTimeout(() => {
        setSaveStatus('idle');
        setSaveProgress(0);
      }, 1300);
    }
  };

  const handleToggleActive = async (preset: AvatarPreset, nextActive: boolean) => {
    setItems((prev) =>
      prev.map((x) => (x.id === preset.id ? { ...x, isActive: nextActive } : x))
    );
    try {
      await webApi.updateAvatarPreset(preset.id, { isActive: nextActive });
    } catch {
      setItems((prev) =>
        prev.map((x) => (x.id === preset.id ? { ...x, isActive: preset.isActive } : x))
      );
      showToast('Update failed', 'error');
    }
  };

  const handleConfirmDelete = async () => {
    if (!deleteTarget) return;
    setDeleting(true);
    try {
      await webApi.deleteAvatarPreset(deleteTarget.id);
      setItems((prev) => prev.filter((x) => x.id !== deleteTarget.id));
      showToast('Preset deleted', 'success');
      setDeleteTarget(null);
    } catch (err: any) {
      showToast(err?.message || 'Delete failed', 'error');
    } finally {
      setDeleting(false);
    }
  };

  return (
    <div className="space-y-5">
      {/* Header */}
      <div className="flex flex-wrap items-center justify-between gap-4">
        <div>
          <h1 className="font-display text-[24px] font-extrabold tracking-[-0.025em] text-foreground">
            Profile Presets
          </h1>
          <p className="text-[13px] text-muted-foreground">
            Gender-scoped Apple Memojis stored in R2
          </p>
        </div>

        <div className="flex items-center gap-2">
          <button
            type="button"
            aria-label="Refresh presets"
            title="Refresh"
            onClick={() => void loadPresets(true)}
            className="h-9 w-9 rounded-xl border border-border bg-card hover:bg-secondary flex items-center justify-center text-muted-foreground hover:text-foreground transition-colors active:scale-95"
          >
            <RefreshCw className={`w-4 h-4 ${refreshing ? 'animate-spin' : ''}`} />
          </button>
        </div>
      </div>

      {/* Quick Batch Uploader Card */}
      <div className="rounded-2xl border border-border bg-card p-4 flex flex-wrap items-center justify-between gap-4">
        <div className="flex flex-wrap items-center gap-3">
          <span className="text-[13px] font-bold text-foreground">Upload target</span>
          <TabPillGlide
            value={batchGender}
            onChange={setBatchGender}
            options={[
              { value: 'male', label: 'Male' },
              { value: 'female', label: 'Female' },
            ]}
          />
          <span className="text-[11.5px] text-muted-foreground">
            PNG, JPG, or WebP · multi-select supported
          </span>
        </div>

        <input
          ref={batchFileInputRef}
          type="file"
          multiple
          accept="image/png,image/jpeg,image/webp"
          className="hidden"
          onChange={handleBatchUpload}
        />

        <ButtonToProgress
          label={`Upload ${batchGender === 'male' ? 'Male' : 'Female'} Memojis`}
          doneLabel="Uploaded"
          errorLabel="Retry"
          status={uploadStatus}
          progress={uploadProgress}
          icon={<Upload className="w-3.5 h-3.5" />}
          onClick={() => batchFileInputRef.current?.click()}
        />
      </div>

      {error ? (
        <div className="rounded-2xl border border-border bg-card p-10 text-center space-y-3">
          <p className="text-[14px] font-semibold text-foreground">{error}</p>
          <ButtonMorph type="button" onClick={() => void loadPresets()}>
            Retry
          </ButtonMorph>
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
              <div className="grid grid-cols-2 sm:grid-cols-4 xl:grid-cols-6 gap-4">
                {[0, 1, 2, 3, 4, 5].map((i) => (
                  <div key={i} className="h-[176px] rounded-2xl erp-shimmer" />
                ))}
              </div>
            </div>
          }
        >
          <>
            {/* KPI Strip */}
            <div className="grid grid-cols-1 sm:grid-cols-2 xl:grid-cols-4 gap-4">
              <ErpKpiCard
                variant="emerald"
                label="Total Presets"
                value={`${counts.all}`}
                meta={`${counts.active} visible`}
                icon={Image01Icon}
              />
              <ErpKpiCard
                variant="obsidian"
                label="Male"
                value={`${counts.male}`}
                meta="Shown to male users"
                icon={UserCircleIcon}
              />
              <ErpKpiCard
                label="Female"
                value={`${counts.female}`}
                meta="Shown to female users"
                icon={UserMultipleIcon}
                iconToneClass="bg-sky-50 dark:bg-sky-950/40 text-sky-600 dark:text-sky-400"
              />
              <ErpKpiCard
                label="Visible"
                value={`${counts.active}`}
                meta={`${counts.all - counts.active} hidden`}
                icon={CheckmarkCircle02Icon}
                iconToneClass="bg-emerald-50 dark:bg-emerald-950/40 text-emerald-600 dark:text-emerald-400"
              />
            </div>

            {/* Filter Toolbar */}
            <div className="rounded-2xl border border-border bg-card p-3 flex flex-wrap items-center gap-2.5">
              <SearchExpand
                value={search}
                onChange={setSearch}
                placeholder="Search label..."
                collapsedWidth={196}
                expandedWidth={280}
              />
              <TabPillGlide
                value={genderFilter}
                onChange={setGenderFilter}
                options={[
                  { value: 'all', label: 'All', count: counts.all },
                  { value: 'male', label: 'Male', count: counts.male },
                  { value: 'female', label: 'Female', count: counts.female },
                ]}
              />
            </div>

            {/* Memoji Grid */}
            {filtered.length === 0 ? (
              <div className="rounded-2xl border border-border bg-card p-12 text-center space-y-3">
                <Smile className="w-8 h-8 text-muted-foreground mx-auto" />
                <p className="text-[14px] font-semibold text-foreground">No presets yet</p>
                <ButtonMorph
                  type="button"
                  icon={<Plus className="w-4 h-4" />}
                  onClick={() => batchFileInputRef.current?.click()}
                >
                  Upload Memojis
                </ButtonMorph>
              </div>
            ) : (
              <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-4 xl:grid-cols-6 gap-4">
                {filtered.map((preset) => (
                  <div
                    key={preset.id}
                    className="rounded-2xl border border-border bg-card p-4 flex flex-col items-center gap-3"
                  >
                    <div className="w-20 h-20 rounded-full border border-border bg-[#EFF4F1] dark:bg-[#2E2B28] overflow-hidden flex items-center justify-center">
                      <img
                        src={preset.imageUrl}
                        alt={preset.label}
                        className="w-full h-full object-cover"
                      />
                    </div>
                    <div className="w-full text-center space-y-1">
                      <div className="text-[13px] font-bold text-foreground truncate">
                        {preset.label}
                      </div>
                      <StatusBadge
                        label={preset.gender === 'female' ? 'Female' : 'Male'}
                        tone={preset.gender === 'female' ? 'info' : 'success'}
                      />
                    </div>
                    <div className="w-full pt-2 border-t border-border/70 flex items-center justify-between">
                      <ToggleSquash
                        size="sm"
                        checked={preset.isActive}
                        ariaLabel={`Visible ${preset.label}`}
                        onChange={(val) => void handleToggleActive(preset, val)}
                      />
                      <div className="inline-flex items-center gap-1">
                        <button
                          type="button"
                          aria-label={`Edit ${preset.label}`}
                          onClick={() => openEdit(preset)}
                          className="p-1.5 rounded-lg border border-border bg-background hover:bg-secondary text-muted-foreground hover:text-foreground transition-colors"
                        >
                          <Pencil className="w-3.5 h-3.5" />
                        </button>
                        <button
                          type="button"
                          aria-label={`Delete ${preset.label}`}
                          onClick={() => setDeleteTarget(preset)}
                          className="p-1.5 rounded-lg border border-border bg-background hover:bg-rose-50 dark:hover:bg-rose-950/35 text-rose-600 dark:text-rose-400 transition-colors"
                        >
                          <Trash2 className="w-3.5 h-3.5" />
                        </button>
                      </div>
                    </div>
                  </div>
                ))}
              </div>
            )}
          </>
        </SkeletonHandoff>
      )}

      {/* Edit Drawer */}
      <PortalDrawer
        open={drawerOpen}
        title={editing ? `Edit ${editing.label}` : 'Edit Preset'}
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
              label="Save Changes"
              doneLabel="Saved"
              errorLabel="Retry"
              status={saveStatus}
              progress={saveProgress}
              onClick={() => {
                const el = document.getElementById('preset-edit-form') as HTMLFormElement | null;
                el?.requestSubmit();
              }}
            />
          </div>
        }
      >
        <form id="preset-edit-form" onSubmit={handleSaveEdit} className="space-y-5">
          <div className="rounded-2xl border border-border bg-secondary/25 p-4 flex items-center gap-4">
            <div className="w-16 h-16 rounded-full border border-border bg-[#EFF4F1] dark:bg-[#2E2B28] overflow-hidden shrink-0">
              {editImageUrl && (
                <img src={editImageUrl} alt={editLabel} className="w-full h-full object-cover" />
              )}
            </div>
            <div>
              <input
                ref={singleFileInputRef}
                type="file"
                accept="image/png,image/jpeg,image/webp"
                className="hidden"
                onChange={handleReplacePhoto}
              />
              <button
                type="button"
                disabled={replacingPhoto}
                onClick={() => singleFileInputRef.current?.click()}
                className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-lg border border-border bg-card hover:bg-secondary text-[12px] font-semibold"
              >
                <ImagePlus className="w-3.5 h-3.5" />
                <span>{replacingPhoto ? 'Uploading...' : 'Replace Image'}</span>
              </button>
            </div>
          </div>

          <label className="block space-y-1">
            <span className="text-[12px] font-semibold">Label *</span>
            <input
              required
              value={editLabel}
              onChange={(e) => setEditLabel(e.target.value)}
              className="w-full rounded-xl border border-border bg-background px-3 py-2 text-[13px] focus:outline-none focus:border-[#036D3D]"
            />
          </label>

          <div className="space-y-1.5">
            <span className="text-[12px] font-semibold block">Gender</span>
            <TabPillGlide
              value={editGender}
              fullWidth
              onChange={setEditGender}
              options={[
                { value: 'male', label: 'Male' },
                { value: 'female', label: 'Female' },
              ]}
            />
          </div>

          <div className="rounded-2xl border border-border bg-background p-4 flex items-center justify-between">
            <span className="text-[13px] font-semibold">Visible in app</span>
            <ToggleSquash size="sm" checked={editActive} onChange={setEditActive} />
          </div>
        </form>
      </PortalDrawer>

      <ConfirmDialog
        open={Boolean(deleteTarget)}
        title={`Delete ${deleteTarget?.label}?`}
        description="Removes this Memoji from the app and Cloudflare R2."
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
