'use client';

import React from 'react';
import { HugeiconsIcon } from '@hugeicons/react';
import { Tick02Icon } from '@hugeicons/core-free-icons';

interface AcedexCheckboxProps {
  checked: boolean;
  onChange: (checked: boolean) => void;
  label?: string;
  disabled?: boolean;
  id?: string;
}

/**
 * Custom zero-glow accessible checkmark control for Acedex Console.
 */
export function AcedexCheckbox({
  checked,
  onChange,
  label,
  disabled = false,
  id,
}: AcedexCheckboxProps) {
  return (
    <label
      htmlFor={id}
      className={`inline-flex items-center gap-2.5 select-none ${
        disabled ? 'opacity-55 cursor-not-allowed' : 'cursor-pointer'
      }`}
    >
      <button
        id={id}
        type="button"
        role="checkbox"
        aria-checked={checked}
        disabled={disabled}
        onClick={() => !disabled && onChange(!checked)}
        className={`w-[18px] h-[18px] rounded-[6px] border flex items-center justify-center transition-colors shrink-0 ${
          checked
            ? 'bg-[#036D3D] dark:bg-[#0A874E] border-[#036D3D] dark:border-[#0A874E] text-white'
            : 'bg-background border-border hover:border-[#036D3D]/60 dark:hover:border-[#34D399]/60'
        }`}
      >
        {checked && <HugeiconsIcon icon={Tick02Icon} size={13} strokeWidth={3} />}
      </button>
      {label && (
        <span className="text-[13px] font-semibold text-foreground">{label}</span>
      )}
    </label>
  );
}
