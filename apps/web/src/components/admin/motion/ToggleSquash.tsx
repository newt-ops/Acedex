'use client';

import React, { useEffect, useRef, useState } from 'react';

interface ToggleSquashProps {
  checked: boolean;
  onChange: (checked: boolean) => void;
  label?: string;
  disabled?: boolean;
  size?: 'sm' | 'md';
  id?: string;
  ariaLabel?: string;
}

/**
 * Pill switch with mid-slide squash-and-stretch thumb (zero glow).
 */
export function ToggleSquash({
  checked,
  onChange,
  label,
  disabled = false,
  size = 'md',
  id,
  ariaLabel,
}: ToggleSquashProps) {
  const [squashing, setSquashing] = useState(false);
  const timerRef = useRef<number | null>(null);

  useEffect(() => {
    return () => {
      if (timerRef.current) window.clearTimeout(timerRef.current);
    };
  }, []);

  const dims =
    size === 'sm'
      ? {
          trackW: 44,
          trackH: 26,
          pad: 3,
          thumb: 20,
          stretch: 27,
        }
      : {
          trackW: 60,
          trackH: 34,
          pad: 4,
          thumb: 26,
          stretch: 36,
        };

  const thumbWidth = squashing ? dims.stretch : dims.thumb;
  const thumbLeft = checked ? dims.trackW - dims.pad - thumbWidth : dims.pad;

  const handleToggle = () => {
    if (disabled) return;
    setSquashing(true);
    if (timerRef.current) window.clearTimeout(timerRef.current);
    timerRef.current = window.setTimeout(() => setSquashing(false), 140);
    onChange(!checked);
  };

  const buttonEl = (
    <button
      id={id}
      type="button"
      role="switch"
      aria-checked={checked}
      aria-label={ariaLabel || label}
      disabled={disabled}
      onClick={handleToggle}
      style={{
        width: dims.trackW,
        height: dims.trackH,
        padding: dims.pad,
      }}
      className={`relative inline-flex items-center rounded-full shrink-0 border transition-colors duration-300 ease-[cubic-bezier(0.16,1,0.3,1)] focus-visible:outline-none focus-visible:ring-1 focus-visible:ring-[#036D3D] dark:focus-visible:ring-[#34D399] focus-visible:ring-offset-1 focus-visible:ring-offset-card ${
        checked
          ? 'bg-[#036D3D] dark:bg-[#0A874E] border-[#036D3D] dark:border-[#0A874E]'
          : 'bg-[#D8E0DC] dark:bg-[#3A3632] border-transparent'
      } ${disabled ? 'opacity-55 cursor-not-allowed' : 'cursor-pointer'}`}
    >
      <span
        aria-hidden="true"
        style={{
          width: thumbWidth,
          height: dims.thumb,
          left: thumbLeft,
          top: dims.pad,
        }}
        className="absolute rounded-full bg-white shadow-[0_2px_5px_rgba(15,23,42,0.18)] transition-[left,width] duration-[280ms] ease-[cubic-bezier(0.32,0.72,0,1)] will-change-[left,width]"
      />
    </button>
  );

  if (!label) return buttonEl;

  return (
    <div
      className={`inline-flex items-center gap-2.5 select-none ${
        disabled ? 'opacity-65' : ''
      }`}
    >
      {buttonEl}
      <span
        onClick={handleToggle}
        className={`text-[13px] font-semibold text-foreground ${
          disabled ? 'cursor-not-allowed' : 'cursor-pointer'
        }`}
      >
        {label}
      </span>
    </div>
  );
}
