'use client';

import React, { createContext, useCallback, useContext, useState } from 'react';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  AlertCircleIcon,
  Cancel01Icon,
  CheckmarkCircle02Icon,
  InformationCircleIcon,
} from '@hugeicons/core-free-icons';

export type AdminToastType = 'success' | 'error' | 'info';

interface ToastItem {
  id: number;
  message: string;
  type: AdminToastType;
}

interface ToastContextValue {
  showToast: (message: string, type?: AdminToastType) => void;
}

const AdminToastContext = createContext<ToastContextValue | undefined>(undefined);

export function AdminToastProvider({ children }: { children: React.ReactNode }) {
  const [toasts, setToasts] = useState<ToastItem[]>([]);

  const dismiss = useCallback((id: number) => {
    setToasts((prev) => prev.filter((t) => t.id !== id));
  }, []);

  const showToast = useCallback(
    (message: string, type: AdminToastType = 'success') => {
      const id = Date.now() + Math.floor(Math.random() * 1000);
      setToasts((prev) => [...prev.slice(-3), { id, message, type }]);
      setTimeout(() => dismiss(id), 3400);
    },
    [dismiss]
  );

  return (
    <AdminToastContext.Provider value={{ showToast }}>
      {children}
      <div
        aria-live="polite"
        className="fixed bottom-5 right-5 z-[80] flex flex-col gap-2 max-w-sm w-[calc(100vw-2.5rem)] pointer-events-none"
      >
        {toasts.map((toast) => {
          const icon =
            toast.type === 'error'
              ? AlertCircleIcon
              : toast.type === 'info'
              ? InformationCircleIcon
              : CheckmarkCircle02Icon;
          const iconColor =
            toast.type === 'error'
              ? 'text-rose-600 dark:text-rose-400'
              : toast.type === 'info'
              ? 'text-muted-foreground'
              : 'text-[#036D3D] dark:text-[#34D399]';
          return (
            <div
              key={toast.id}
              className="pointer-events-auto flex items-center gap-2.5 rounded-2xl border border-border bg-card px-4 py-3 text-[13px] font-semibold text-foreground shadow-[0_12px_28px_rgba(15,23,42,0.14)]"
            >
              <HugeiconsIcon
                icon={icon}
                size={18}
                strokeWidth={2}
                className={`shrink-0 ${iconColor}`}
              />
              <span className="flex-1 min-w-0 leading-snug">{toast.message}</span>
              <button
                type="button"
                aria-label="Dismiss notification"
                onClick={() => dismiss(toast.id)}
                className="p-1 rounded-lg text-muted-foreground hover:text-foreground hover:bg-secondary shrink-0"
              >
                <HugeiconsIcon icon={Cancel01Icon} size={14} />
              </button>
            </div>
          );
        })}
      </div>
    </AdminToastContext.Provider>
  );
}

export function useAdminToast() {
  const ctx = useContext(AdminToastContext);
  if (!ctx) {
    return {
      showToast: (_msg: string, _type?: AdminToastType) => {},
    };
  }
  return ctx;
}
