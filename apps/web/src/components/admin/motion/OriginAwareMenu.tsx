'use client';

import React, { useCallback, useEffect, useLayoutEffect, useRef, useState } from 'react';
import { createPortal } from 'react-dom';

export interface OriginMenuItem {
  id: string;
  label: string;
  icon?: React.ReactNode;
  danger?: boolean;
  disabled?: boolean;
  title?: string;
  separatorBefore?: boolean;
  onSelect: () => void;
}

interface OriginAwareMenuProps {
  trigger: (props: {
    ref: React.RefObject<HTMLButtonElement>;
    open: boolean;
    onClick: (e: React.MouseEvent) => void;
    'aria-expanded': boolean;
    'aria-haspopup': 'menu';
  }) => React.ReactNode;
  items?: OriginMenuItem[];
  children?: (close: () => void) => React.ReactNode;
  align?: 'start' | 'end';
  widthClass?: string;
  open?: boolean;
  onOpenChange?: (open: boolean) => void;
  ariaLabel?: string;
}

/**
 * Portaled origin-aware dropdown menu.
 * Unfolds crisply from the trigger corner with zero clipping and zero blur glow.
 */
export function OriginAwareMenu({
  trigger,
  items,
  children,
  align = 'end',
  widthClass = 'w-[188px]',
  open: controlledOpen,
  onOpenChange,
  ariaLabel = 'Actions menu',
}: OriginAwareMenuProps) {
  const [uncontrolledOpen, setUncontrolledOpen] = useState(false);
  const [mounted, setMounted] = useState(false);
  const [rendered, setRendered] = useState(false);
  const [entered, setEntered] = useState(false);
  const [pos, setPos] = useState<{
    top: number;
    left?: number;
    right?: number;
    origin: string;
  }>({ top: 0, right: 12, origin: 'top right' });

  const triggerRef = useRef<HTMLButtonElement | null>(null);
  const panelRef = useRef<HTMLDivElement | null>(null);

  const isControlled = controlledOpen !== undefined;
  const open = isControlled ? controlledOpen : uncontrolledOpen;

  const setOpen = useCallback(
    (next: boolean) => {
      if (!isControlled) setUncontrolledOpen(next);
      onOpenChange?.(next);
    },
    [isControlled, onOpenChange]
  );

  useEffect(() => {
    setMounted(true);
  }, []);

  const updatePosition = useCallback(() => {
    const el = triggerRef.current;
    if (!el) return;
    const rect = el.getBoundingClientRect();
    const estimatedHeight = panelRef.current?.offsetHeight || 168;
    const spaceBelow = window.innerHeight - rect.bottom;
    const flipUp = spaceBelow < estimatedHeight + 12 && rect.top > estimatedHeight + 12;

    const top = flipUp ? Math.max(8, rect.top - estimatedHeight - 6) : rect.bottom + 6;
    if (align === 'end') {
      const right = Math.max(12, window.innerWidth - rect.right);
      setPos({
        top,
        right,
        left: undefined,
        origin: flipUp ? 'bottom right' : 'top right',
      });
    } else {
      const left = Math.max(12, Math.min(rect.left, window.innerWidth - 200));
      setPos({
        top,
        left,
        right: undefined,
        origin: flipUp ? 'bottom left' : 'top left',
      });
    }
  }, [align]);

  useLayoutEffect(() => {
    if (open) {
      updatePosition();
      setRendered(true);
      const raf1 = requestAnimationFrame(() => {
        requestAnimationFrame(() => setEntered(true));
      });
      return () => cancelAnimationFrame(raf1);
    } else {
      setEntered(false);
      const t = window.setTimeout(() => setRendered(false), 180);
      return () => window.clearTimeout(t);
    }
  }, [open, updatePosition]);

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => {
      if (e.key === 'Escape') setOpen(false);
    };
    const onOutside = (e: MouseEvent) => {
      const target = e.target as Node;
      if (
        panelRef.current?.contains(target) ||
        triggerRef.current?.contains(target)
      ) {
        return;
      }
      setOpen(false);
    };
    const onScrollOrResize = () => updatePosition();

    document.addEventListener('keydown', onKey);
    document.addEventListener('mousedown', onOutside);
    window.addEventListener('resize', onScrollOrResize);
    window.addEventListener('scroll', onScrollOrResize, true);
    return () => {
      document.removeEventListener('keydown', onKey);
      document.removeEventListener('mousedown', onOutside);
      window.removeEventListener('resize', onScrollOrResize);
      window.removeEventListener('scroll', onScrollOrResize, true);
    };
  }, [open, setOpen, updatePosition]);

  const handleTriggerClick = (e: React.MouseEvent) => {
    e.stopPropagation();
    setOpen(!open);
  };

  return (
    <>
      {trigger({
        ref: triggerRef,
        open,
        onClick: handleTriggerClick,
        'aria-expanded': open,
        'aria-haspopup': 'menu',
      })}

      {mounted &&
        rendered &&
        createPortal(
          <div
            ref={panelRef}
            role={items ? 'menu' : 'dialog'}
            aria-label={ariaLabel}
            onClick={(e) => e.stopPropagation()}
            style={{
              top: pos.top,
              left: pos.left,
              right: pos.right,
              transformOrigin: pos.origin,
              transform: entered
                ? 'scale(1) translateY(0)'
                : pos.origin.startsWith('bottom')
                ? 'scale(0.84) translateY(6px)'
                : 'scale(0.84) translateY(-6px)',
              opacity: entered ? 1 : 0,
            }}
            className={`fixed z-[100] ${widthClass} rounded-2xl border border-border bg-card shadow-[0_14px_34px_-8px_rgba(15,23,42,0.20)] dark:shadow-[0_16px_38px_-8px_rgba(0,0,0,0.65)] transition-[opacity,transform] duration-[220ms] ease-[cubic-bezier(0.34,1.4,0.5,1)] will-change-[opacity,transform] ${
              items ? 'p-1.5' : 'overflow-hidden'
            }`}
          >
            {items
              ? items.map((item) => (
                  <React.Fragment key={item.id}>
                    {item.separatorBefore && (
                      <div className="my-1 mx-1.5 h-px bg-border" />
                    )}
                    <button
                      type="button"
                      role="menuitem"
                      disabled={item.disabled}
                      title={item.title}
                      onClick={() => {
                        if (item.disabled) return;
                        setOpen(false);
                        item.onSelect();
                      }}
                      className={`w-full text-left px-2.5 py-2 rounded-[10px] text-[12.5px] font-semibold flex items-center gap-2 transition-colors disabled:opacity-45 disabled:cursor-not-allowed ${
                        item.danger
                          ? 'text-rose-600 dark:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/35'
                          : 'text-foreground hover:bg-secondary'
                      }`}
                    >
                      {item.icon && (
                        <span className="shrink-0 opacity-85">{item.icon}</span>
                      )}
                      <span className="truncate">{item.label}</span>
                    </button>
                  </React.Fragment>
                ))
              : children?.(() => setOpen(false))}
          </div>,
          document.body
        )}
    </>
  );
}
