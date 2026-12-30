'use client';

import React, { useEffect, useRef, useState } from 'react';

interface CheckMorphProps {
  checked: boolean;
  indeterminate?: boolean;
  onChange: (checked: boolean) => void;
  label?: string;
  disabled?: boolean;
  id?: string;
  size?: 'sm' | 'md';
  className?: string;
}

/**
 * Animated SVG stroke check-morph control (zero glow).
 */
export function CheckMorph({
  checked,
  indeterminate = false,
  onChange,
  label,
  disabled = false,
  id,
  size = 'md',
  className = '',
}: CheckMorphProps) {
  const [popping, setPopping] = useState(false);
  const firstRender = useRef(true);

  useEffect(() => {
    if (firstRender.current) {
      firstRender.current = false;
      return;
    }
    if (checked || indeterminate) {
      setPopping(true);
      const t = window.setTimeout(() => setPopping(false), 260);
      return () => window.clearTimeout(t);
    }
  }, [checked, indeterminate]);

  const boxSize = size === 'sm' ? 'w-[16px] h-[16px] rounded-[5px]' : 'w-[19px] h-[19px] rounded-[6px]';
  const iconSize = size === 'sm' ? 11 : 13;
  const active = checked || indeterminate;

  return (
    <label
      htmlFor={id}
      className={`inline-flex items-center gap-2.5 select-none ${
        disabled ? 'opacity-55 cursor-not-allowed' : 'cursor-pointer'
      } ${className}`}
    >
      <button
        id={id}
        type="button"
        role="checkbox"
        aria-checked={indeterminate ? 'mixed' : checked}
        disabled={disabled}
        onClick={() => !disabled && onChange(!checked)}
        style={{
          transform: popping ? 'scale(1.12)' : 'scale(1)',
        }}
        className={`${boxSize} border flex items-center justify-center shrink-0 transition-[background-color,border-color,transform] duration-200 ease-[cubic-bezier(0.34,1.56,0.64,1)] active:scale-90 focus-visible:outline-none focus-visible:ring-1 focus-visible:ring-[#036D3D] dark:focus-visible:ring-[#34D399] focus-visible:ring-offset-1 focus-visible:ring-offset-card ${
          active
            ? 'bg-[#036D3D] dark:bg-[#0A874E] border-[#036D3D] dark:border-[#0A874E] text-white'
            : 'bg-background border-border hover:border-[#036D3D]/60 dark:hover:border-[#34D399]/60'
        }`}
      >
        {indeterminate ? (
          <svg
            width={iconSize}
            height={iconSize}
            viewBox="0 0 16 16"
            fill="none"
            aria-hidden="true"
          >
            <path
              d="M3.5 8H12.5"
              stroke="currentColor"
              strokeWidth="2.6"
              strokeLinecap="round"
              className="acedex-check-draw"
            />
          </svg>
        ) : checked ? (
          <svg
            width={iconSize}
            height={iconSize}
            viewBox="0 0 16 16"
            fill="none"
            aria-hidden="true"
          >
            <path
              d="M3 8.5L6.4 11.8L13.2 4.5"
              stroke="currentColor"
              strokeWidth="2.5"
              strokeLinecap="round"
              strokeLinejoin="round"
              className="acedex-check-draw"
            />
          </svg>
        ) : null}
      </button>
      {label && (
        <span className="text-[13px] font-semibold text-foreground">{label}</span>
      )}
    </label>
  );
}
