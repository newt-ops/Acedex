'use client';

import React, { useEffect, useRef, useState } from 'react';
import { Search, X } from 'lucide-react';

interface SearchExpandProps {
  value: string;
  onChange: (value: string) => void;
  placeholder?: string;
  shortcut?: string;
  collapsedWidth?: number;
  expandedWidth?: number;
  enableHotkey?: boolean;
  onFocusClick?: () => void;
  onSubmit?: (value: string) => void;
  className?: string;
  inputId?: string;
}

/**
 * Smoothly expanding inline search input (zero glow, crisp 1px border highlight).
 */
export function SearchExpand({
  value,
  onChange,
  placeholder = 'Search...',
  shortcut,
  collapsedWidth = 188,
  expandedWidth = 280,
  enableHotkey = false,
  onFocusClick,
  onSubmit,
  className = '',
  inputId,
}: SearchExpandProps) {
  const [focused, setFocused] = useState(false);
  const inputRef = useRef<HTMLInputElement | null>(null);

  useEffect(() => {
    if (!enableHotkey) return;
    const onKey = (e: KeyboardEvent) => {
      if ((e.metaKey || e.ctrlKey) && e.key.toLowerCase() === 'k') {
        e.preventDefault();
        if (document.activeElement === inputRef.current) {
          inputRef.current?.blur();
        } else {
          inputRef.current?.focus();
        }
      }
    };
    window.addEventListener('keydown', onKey);
    return () => window.removeEventListener('keydown', onKey);
  }, [enableHotkey]);

  const expanded = focused || value.length > 0;

  return (
    <form
      onSubmit={(e) => {
        e.preventDefault();
        onSubmit?.(value);
      }}
      onClick={() => {
        if (onFocusClick) {
          onFocusClick();
        } else {
          inputRef.current?.focus();
        }
      }}
      style={{
        width: expanded ? expandedWidth : collapsedWidth,
      }}
      className={`max-w-full h-[36px] flex items-center gap-2 px-3 rounded-xl border bg-background cursor-text transition-[width,border-color,background-color] duration-[360ms] ease-[cubic-bezier(0.32,0.72,0,1)] ${
        focused
          ? 'border-[#036D3D] dark:border-[#34D399] bg-card'
          : 'border-border hover:border-foreground/25'
      } ${className}`}
    >
      <Search
        className={`w-3.5 h-3.5 shrink-0 transition-colors duration-200 ${
          focused
            ? 'text-[#036D3D] dark:text-[#34D399]'
            : 'text-muted-foreground'
        }`}
        strokeWidth={2.1}
      />
      <input
        id={inputId}
        ref={inputRef}
        type="text"
        value={value}
        onFocus={() => setFocused(true)}
        onBlur={() => setFocused(false)}
        onChange={(e) => onChange(e.target.value)}
        onKeyDown={(e) => {
          if (e.key === 'Escape') {
            if (value) {
              onChange('');
            }
            inputRef.current?.blur();
          }
        }}
        placeholder={placeholder}
        aria-label={placeholder}
        className="w-full min-w-0 bg-transparent text-[13px] text-foreground placeholder:text-muted-foreground focus:outline-none"
      />
      {value ? (
        <button
          type="button"
          aria-label="Clear search"
          onMouseDown={(e) => e.preventDefault()}
          onClick={(e) => {
            e.stopPropagation();
            onChange('');
            inputRef.current?.focus();
          }}
          className="p-0.5 rounded-md text-muted-foreground hover:text-foreground hover:bg-secondary transition-colors shrink-0"
        >
          <X className="w-3.5 h-3.5" strokeWidth={2.2} />
        </button>
      ) : shortcut ? (
        <kbd
          className={`hidden md:inline-block px-1.5 py-0.5 rounded-md border border-border bg-secondary/70 text-[10px] font-mono text-muted-foreground leading-none shrink-0 transition-opacity duration-200 ${
            focused ? 'opacity-60' : 'opacity-100'
          }`}
        >
          {shortcut}
        </kbd>
      ) : null}
    </form>
  );
}
