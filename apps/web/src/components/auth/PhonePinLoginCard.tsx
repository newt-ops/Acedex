'use client';

import React, { useState } from 'react';
import { useRouter } from 'next/navigation';
import { useWebAuth } from '../../context/WebAuthContext';
import { normalizePhoneDisplay } from '../../lib/format-store';
import { BrandLogo } from '../ui/BrandLogo';
import { markAdminSplashPending } from '../admin/motion/LiquidFillLoader';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  ArrowRight01Icon,
  Loading01Icon,
  LockPasswordIcon,
  SmartPhone01Icon,
} from '@hugeicons/core-free-icons';

interface PhonePinLoginCardProps {
  title?: string;
  requireAdmin?: boolean;
  redirectTo?: string;
}

export function PhonePinLoginCard({
  title = 'Sign in',
  requireAdmin = false,
  redirectTo = '/store',
}: PhonePinLoginCardProps) {
  const { loginWithPhone, logout } = useWebAuth();
  const router = useRouter();

  const [phoneInput, setPhoneInput] = useState('');
  const [pin, setPin] = useState('');
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handlePhoneChange = (value: string) => {
    setPhoneInput(normalizePhoneDisplay(value));
    setError(null);
  };

  const handleSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    const digits = phoneInput.replace(/\D/g, '');
    if (digits.length < 9) {
      setError('Enter a valid Ethiopian phone number.');
      return;
    }
    if (pin.trim().length < 4) {
      setError('Enter your account PIN.');
      return;
    }

    setSubmitting(true);
    setError(null);
    try {
      const user = await loginWithPhone(digits, pin.trim());
      if (requireAdmin && user.role !== 'admin' && user.role !== 'super_admin') {
        await logout();
        setError('Admin access required.');
        return;
      }
      if (redirectTo.startsWith('/admin')) {
        markAdminSplashPending();
      }
      router.push(redirectTo);
    } catch (err: any) {
      setError(err?.message || 'Invalid phone or PIN.');
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <div className="w-full max-w-sm rounded-2xl border border-border bg-card p-6 sm:p-7">
      <div className="flex flex-col items-center text-center mb-6">
        <BrandLogo className="w-11 h-11 rounded-[12px] mb-3" />
        <h1 className="font-display text-[22px] font-extrabold tracking-[-0.025em] text-foreground">
          {title}
        </h1>
      </div>

      <form onSubmit={handleSubmit} className="space-y-4">
        <div className="space-y-1.5">
          <label
            htmlFor="phone-input"
            className="text-[12.5px] font-semibold text-foreground"
          >
            Phone
          </label>
          <div className="flex items-center rounded-xl border border-border bg-background focus-within:border-[#036D3D] dark:focus-within:border-[#34D399] transition-colors">
            <span className="pl-3.5 pr-2.5 text-[13.5px] font-semibold text-muted-foreground border-r border-border inline-flex items-center gap-1.5 select-none">
              <HugeiconsIcon icon={SmartPhone01Icon} size={15} strokeWidth={1.9} />
              +251
            </span>
            <input
              id="phone-input"
              type="tel"
              inputMode="tel"
              autoComplete="tel"
              placeholder="912 345 678"
              value={phoneInput}
              onChange={(e) => handlePhoneChange(e.target.value)}
              className="w-full bg-transparent px-3 py-2.5 text-[14.5px] font-medium text-foreground placeholder:text-muted-foreground/60 focus:outline-none"
            />
          </div>
        </div>

        <div className="space-y-1.5">
          <label
            htmlFor="pin-input"
            className="text-[12.5px] font-semibold text-foreground"
          >
            PIN
          </label>
          <div className="flex items-center rounded-xl border border-border bg-background focus-within:border-[#036D3D] dark:focus-within:border-[#34D399] transition-colors">
            <span className="pl-3.5 text-muted-foreground">
              <HugeiconsIcon icon={LockPasswordIcon} size={16} strokeWidth={1.9} />
            </span>
            <input
              id="pin-input"
              type="password"
              inputMode="numeric"
              autoComplete="current-password"
              maxLength={6}
              placeholder="••••••"
              value={pin}
              onChange={(e) => {
                setPin(e.target.value.replace(/\D/g, ''));
                setError(null);
              }}
              className="w-full bg-transparent px-3 py-2.5 text-[15px] font-semibold tracking-[0.25em] text-foreground placeholder:text-muted-foreground/50 focus:outline-none"
            />
          </div>
        </div>

        {error && (
          <p role="alert" className="text-[12.5px] font-medium text-rose-600 dark:text-rose-400">
            {error}
          </p>
        )}

        <button
          type="submit"
          disabled={submitting}
          className="w-full inline-flex items-center justify-center gap-2 rounded-xl bg-[#036D3D] dark:bg-[#0A874E] hover:bg-[#02532E] dark:hover:bg-[#0C9C5B] disabled:opacity-60 text-white text-[14px] font-semibold py-2.5 px-4 transition-colors"
        >
          {submitting ? (
            <HugeiconsIcon icon={Loading01Icon} size={16} className="animate-spin" />
          ) : (
            <>
              <span>Continue</span>
              <HugeiconsIcon icon={ArrowRight01Icon} size={15} strokeWidth={2.2} />
            </>
          )}
        </button>
      </form>
    </div>
  );
}
