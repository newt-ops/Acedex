'use client';

import React, { useState, useEffect } from 'react';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { useAuth } from '../../context/AuthContext';
import { useWebAuth } from '../../context/WebAuthContext';
import { normalizePhoneDisplay } from '../../lib/format-store';
import { BrandLogo } from '../../components/ui/BrandLogo';
import { ThemeToggle } from '../../components/ui/ThemeToggle';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  ArrowLeft01Icon,
  ArrowRight01Icon,
  Key01Icon,
  Loading01Icon,
  LockPasswordIcon,
  SmartPhone01Icon,
  ViewIcon,
  ViewOffSlashIcon,
} from '@hugeicons/core-free-icons';

type LoginMode = 'phone' | 'access_id';

export default function PortalLoginPage() {
  const router = useRouter();
  const {
    login: loginCollector,
    isAuthenticated: isCollectorAuth,
    isAdmin: isCollectorAdmin,
    loading: collectorLoading,
  } = useAuth();
  const {
    loginWithPhone,
    isAuthenticated: isWebAuth,
    isAdmin: isWebAdmin,
    loading: webLoading,
  } = useWebAuth();

  const [mode, setMode] = useState<LoginMode>('phone');

  // Phone + PIN state
  const [phoneInput, setPhoneInput] = useState('');
  const [pin, setPin] = useState('');

  // Access ID state
  const [accessId, setAccessId] = useState('');
  const [showId, setShowId] = useState(false);

  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);

  useEffect(() => {
    if (mode === 'phone' && !webLoading && isWebAuth) {
      router.replace(isWebAdmin ? '/admin' : '/store');
    }
    if (mode === 'access_id' && !collectorLoading && isCollectorAuth) {
      router.replace(isCollectorAdmin ? '/admin/questions' : '/student');
    }
  }, [
    mode,
    webLoading,
    isWebAuth,
    isWebAdmin,
    collectorLoading,
    isCollectorAuth,
    isCollectorAdmin,
    router,
  ]);

  const handleModeSwitch = (nextMode: LoginMode) => {
    setMode(nextMode);
    setError(null);
  };

  const handlePhoneSubmit = async (e: React.FormEvent) => {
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
      if (user.role === 'admin' || user.role === 'super_admin') {
        router.push('/admin');
      } else {
        router.push('/store');
      }
    } catch (err: any) {
      setError(err?.message || 'Invalid phone or PIN.');
      setSubmitting(false);
    }
  };

  const handleAccessIdSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    const trimmed = accessId.trim().toUpperCase();
    if (!trimmed) {
      setError('Enter your Access ID.');
      return;
    }

    setSubmitting(true);
    setError(null);
    try {
      const profile = await loginCollector(trimmed);
      router.push(profile.role === 'admin' ? '/admin/questions' : '/student');
    } catch (err: any) {
      setError(err?.message || 'Invalid Access ID.');
      setSubmitting(false);
    }
  };

  return (
    <div className="min-h-screen flex flex-col bg-background">
      <header className="w-full max-w-6xl mx-auto px-5 pt-5 flex items-center justify-between">
        <Link
          href="/"
          className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-full bg-card border border-border text-[12.5px] font-semibold text-muted-foreground hover:text-foreground transition-colors"
        >
          <HugeiconsIcon icon={ArrowLeft01Icon} size={14} strokeWidth={2} />
          <span>Home</span>
        </Link>
        <ThemeToggle variant="orbit" />
      </header>

      <main className="flex-1 flex flex-col items-center justify-center px-4 py-12">
        <div className="w-full max-w-[400px] rounded-2xl border border-border bg-card p-6 sm:p-7 space-y-6">
          <div className="flex flex-col items-center text-center">
            <BrandLogo className="w-11 h-11 rounded-[12px] mb-3" />
            <h1 className="font-display text-[22px] font-extrabold tracking-[-0.025em] text-foreground">
              Sign in
            </h1>
          </div>

          {/* Mode Toggle */}
          <div className="grid grid-cols-2 p-1 rounded-xl bg-secondary border border-border">
            <button
              type="button"
              onClick={() => handleModeSwitch('phone')}
              className={`py-2 rounded-lg text-[13px] font-semibold transition-colors ${
                mode === 'phone'
                  ? 'bg-card text-foreground border border-border'
                  : 'text-muted-foreground hover:text-foreground border border-transparent'
              }`}
            >
              Phone &amp; PIN
            </button>
            <button
              type="button"
              onClick={() => handleModeSwitch('access_id')}
              className={`py-2 rounded-lg text-[13px] font-semibold transition-colors ${
                mode === 'access_id'
                  ? 'bg-card text-foreground border border-border'
                  : 'text-muted-foreground hover:text-foreground border border-transparent'
              }`}
            >
              Access ID
            </button>
          </div>

          {mode === 'phone' ? (
            <form onSubmit={handlePhoneSubmit} className="space-y-4">
              <div className="space-y-1.5">
                <label htmlFor="portal-phone" className="text-[12.5px] font-semibold text-foreground">
                  Phone
                </label>
                <div className="flex items-center rounded-xl border border-border bg-background focus-within:border-[#036D3D] dark:focus-within:border-[#34D399] transition-colors">
                  <span className="pl-3.5 pr-2.5 text-[13.5px] font-semibold text-muted-foreground border-r border-border inline-flex items-center gap-1.5 select-none">
                    <HugeiconsIcon icon={SmartPhone01Icon} size={15} strokeWidth={1.9} />
                    +251
                  </span>
                  <input
                    id="portal-phone"
                    type="tel"
                    inputMode="tel"
                    autoComplete="tel"
                    placeholder="912 345 678"
                    value={phoneInput}
                    onChange={(e) => {
                      setPhoneInput(normalizePhoneDisplay(e.target.value));
                      setError(null);
                    }}
                    className="w-full bg-transparent px-3 py-2.5 text-[14.5px] font-medium text-foreground placeholder:text-muted-foreground/60 focus:outline-none"
                  />
                </div>
              </div>

              <div className="space-y-1.5">
                <label htmlFor="portal-pin" className="text-[12.5px] font-semibold text-foreground">
                  PIN
                </label>
                <div className="flex items-center rounded-xl border border-border bg-background focus-within:border-[#036D3D] dark:focus-within:border-[#34D399] transition-colors">
                  <span className="pl-3.5 text-muted-foreground">
                    <HugeiconsIcon icon={LockPasswordIcon} size={16} strokeWidth={1.9} />
                  </span>
                  <input
                    id="portal-pin"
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
          ) : (
            <form onSubmit={handleAccessIdSubmit} className="space-y-4">
              <div className="space-y-1.5">
                <label htmlFor="portal-access-id" className="text-[12.5px] font-semibold text-foreground">
                  Access ID
                </label>
                <div className="relative flex items-center rounded-xl border border-border bg-background focus-within:border-[#036D3D] dark:focus-within:border-[#34D399] transition-colors">
                  <span className="pl-3.5 text-muted-foreground">
                    <HugeiconsIcon icon={Key01Icon} size={16} strokeWidth={1.9} />
                  </span>
                  <input
                    id="portal-access-id"
                    type={showId ? 'text' : 'password'}
                    autoComplete="off"
                    spellCheck="false"
                    placeholder="Enter ID"
                    value={accessId}
                    onChange={(e) => {
                      setAccessId(e.target.value.toUpperCase());
                      setError(null);
                    }}
                    className="w-full bg-transparent px-3 pr-10 py-2.5 text-[14px] font-mono font-medium text-foreground placeholder:font-sans placeholder:text-muted-foreground/60 focus:outline-none"
                  />
                  <button
                    type="button"
                    aria-label="Toggle visibility"
                    onClick={() => setShowId((s) => !s)}
                    className="absolute right-2 p-1.5 rounded-lg text-muted-foreground hover:text-foreground"
                  >
                    <HugeiconsIcon icon={showId ? ViewOffSlashIcon : ViewIcon} size={16} />
                  </button>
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
          )}
        </div>
      </main>
    </div>
  );
}
