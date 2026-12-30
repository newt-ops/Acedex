'use client';

import React from 'react';
import { CheckMorph } from '../motion/CheckMorph';

interface AcedexCheckboxProps {
  checked: boolean;
  indeterminate?: boolean;
  onChange: (checked: boolean) => void;
  label?: string;
  disabled?: boolean;
  id?: string;
}

/**
 * Custom zero-glow accessible check-morph control for Acedex Console.
 */
export function AcedexCheckbox(props: AcedexCheckboxProps) {
  return <CheckMorph {...props} />;
}
