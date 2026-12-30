'use client';

import React, { useEffect, useState } from 'react';
import { createPortal } from 'react-dom';
import { HugeiconsIcon } from '@hugeicons/react';
import { AlertCircleIcon, Cancel01Icon, Loading01Icon } from '@hugeicons/core-free-icons';
import { HoldToConfirmButton } from '../motion/HoldToConfirmButton';

interface ConfirmDialogProps {
  open: boolean;
  title: string;
  description?: string;
  confirmLabel?: string;
  cancelLabel?: string;
  variant?: 'default' | 'danger';
  loading?: boolean;
  /** Require a 1.2s press-and-hold sweep to confirm destructive actions. */
  holdToConfirm?: boolean;
  onConfirm: () => void | Promise<void>;
  onClose: () => void;
}

export function ConfirmDialog({
  open,
  title,
  description,
  confirmLabel = 'Confirm',
  cancelLabel = 'Cancel',
  variant = 'default',
  loading = false,
  holdToConfirm = false,
  onConfirm,
  onClose,
}: ConfirmDialogProps) {
  const [mounted, setMounted] = useState(false);

  useEffect(() => {
    setMounted(true);
  }, []);

  useEffect(() => {
    if (!open) return;
    const prevOverflow = document.body.style.overflow;
    document.body.style.overflow = 'hidden';

    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape' && !loading) onClose();
    };
    window.addEventListener('keydown', onKey);
    return () => {
      document.body.style.overflow = prevOverflow;
      window.removeEventListener('keydown', onKey);
    };
  }, [open, loading, onClose]);

  if (!open || !mounted) return null;

  return createPortal(
    <div
      className="fixed inset-0 z-[100] w-screen h-screen bg-black/55 backdrop-blur-[2px] flex items-center justify-center p-4"
      onClick={() => {
        if (!loading && variant !== 'danger') onClose();
      }}
    >
      <div
        role="alertdialog"
        aria-modal="true"
        aria-labelledby="confirm-dialog-title"
        className="w-full max-w-md rounded-2xl border border-border bg-card p-6 space-y-5 shadow-[0_20px_50px_rgba(15,23,42,0.22)]"
        onClick={(e) => e.stopPropagation()}
      >
        <div className="flex items-start justify-between gap-3">
          <div className="flex items-start gap-3">
            {variant === 'danger' && (
              <div className="w-10 h-10 rounded-xl bg-rose-50 dark:bg-rose-950/40 border border-rose-200/80 dark:border-rose-900/60 text-rose-600 dark:text-rose-400 flex items-center justify-center shrink-0">
                <HugeiconsIcon icon={AlertCircleIcon} size={19} strokeWidth={2} />
              </div>
            )}
            <div className="space-y-1">
              <h2
                id="confirm-dialog-title"
                className="font-display text-[17px] font-bold text-foreground leading-snug"
              >
                {title}
              </h2>
              {description && (
                <p className="text-[13px] text-muted-foreground leading-relaxed">
                  {description}
                </p>
              )}
            </div>
          </div>
          <button
            type="button"
            disabled={loading}
            aria-label="Close"
            onClick={onClose}
            className="w-8 h-8 rounded-lg hover:bg-secondary flex items-center justify-center text-muted-foreground shrink-0 transition-colors"
          >
            <HugeiconsIcon icon={Cancel01Icon} size={16} />
          </button>
        </div>

        <div className="flex items-center justify-end gap-2.5 pt-1 border-t border-border/70">
          <button
            type="button"
            disabled={loading}
            onClick={onClose}
            className="px-4 py-2 rounded-xl border border-border bg-background hover:bg-secondary text-[13px] font-semibold text-foreground transition-colors"
          >
            {cancelLabel}
          </button>
          {holdToConfirm ? (
            <HoldToConfirmButton
              label={confirmLabel}
              variant={variant === 'danger' ? 'danger' : 'primary'}
              loading={loading}
              resetAfterMs={0}
              onConfirm={onConfirm}
            />
          ) : (
            <button
              type="button"
              disabled={loading}
              onClick={onConfirm}
              className={`inline-flex items-center gap-1.5 px-4 py-2 rounded-xl text-white text-[13px] font-semibold transition-colors disabled:opacity-60 ${
                variant === 'danger'
                  ? 'bg-rose-600 hover:bg-rose-700'
                  : 'bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] dark:hover:bg-[#0C9C5B]'
              }`}
            >
              {loading && (
                <HugeiconsIcon icon={Loading01Icon} size={14} className="animate-spin" />
              )}
              <span>{confirmLabel}</span>
            </button>
          )}
        </div>
      </div>
    </div>,
    document.body
  );
}
