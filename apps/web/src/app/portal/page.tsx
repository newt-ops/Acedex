'use client';

import React, { useState, useEffect, useRef } from 'react';
import Link from 'next/link';
import { useRouter } from 'next/navigation';
import { useAuth } from '../../context/AuthContext';
import { useWebAuth } from '../../context/WebAuthContext';
import { normalizePhoneDisplay } from '../../lib/format-store';
import { ThemeToggle } from '../../components/ui/ThemeToggle';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  Key01Icon,
  LockPasswordIcon,
  SmartPhone01Icon,
  ViewIcon,
  ViewOffSlashIcon,
  ArrowRight01Icon,
  ArrowLeft01Icon,
  CheckmarkCircle02Icon,
  ShieldCheckIcon,
} from '@hugeicons/core-free-icons';

type LoginMode = 'phone' | 'access_id';

export default function PortalLoginPage() {
  const {
    login: loginCollector,
    isAuthenticated: isCollectorAuth,
    isAdmin: isCollectorAdmin,
    loading: authLoading,
  } = useAuth();
  const {
    loginWithPhone,
    isAuthenticated: isWebAuth,
    isAdmin: isWebAdmin,
    loading: webLoading,
  } = useWebAuth();
  const router = useRouter();

  const [mode, setMode] = useState<LoginMode>('phone');

  // Phone + PIN state
  const [phoneInput, setPhoneInput] = useState<string>('');
  const [pin, setPin] = useState<string>('');
  const [showPin, setShowPin] = useState<boolean>(false);

  // Access ID state
  const [accessId, setAccessId] = useState<string>('');
  const [showPassword, setShowPassword] = useState<boolean>(false);

  const [submitting, setSubmitting] = useState<boolean>(false);
  const [error, setError] = useState<string | null>(null);
  const [verifiedProfile, setVerifiedProfile] = useState<{
    label: string;
    role: string;
  } | null>(null);

  const cardRef = useRef<HTMLDivElement>(null);
  const brandRef = useRef<HTMLDivElement>(null);
  const keyIconRef = useRef<HTMLDivElement>(null);
  const canvasRef = useRef<HTMLCanvasElement>(null);
  const isHoveringCard = useRef<boolean>(false);

  useEffect(() => {
    if (verifiedProfile) return;
    if (mode === 'phone' && !webLoading && isWebAuth) {
      router.push(isWebAdmin ? '/admin' : '/store');
    } else if (mode === 'access_id' && !authLoading && isCollectorAuth) {
      router.push(isCollectorAdmin ? '/admin/questions' : '/student');
    }
  }, [
    mode,
    isWebAuth,
    isWebAdmin,
    webLoading,
    isCollectorAuth,
    isCollectorAdmin,
    authLoading,
    router,
    verifiedProfile,
  ]);

  useEffect(() => {
    const handleMouseMove = (e: MouseEvent) => {
      const card = cardRef.current;
      const brand = brandRef.current;
      if (!card || !brand) return;

      const rect = card.getBoundingClientRect();
      const cardCenterX = rect.left + rect.width / 2;
      const cardCenterY = rect.top + rect.height / 2;

      const normWindowX = (e.clientX / window.innerWidth - 0.5) * 2;
      const normWindowY = (e.clientY / window.innerHeight - 0.5) * 2;
      brand.style.transform = `perspective(1000px) rotateX(${(-normWindowY * 4).toFixed(2)}deg) rotateY(${(normWindowX * 5).toFixed(2)}deg) translate3d(${(normWindowX * 4).toFixed(1)}px, ${(normWindowY * 3).toFixed(1)}px, 0)`;

      const relX = (e.clientX - cardCenterX) / (rect.width / 2);
      const relY = (e.clientY - cardCenterY) / (rect.height / 2);

      const maxTilt = isHoveringCard.current ? 8.5 : 3.2;
      const clampedX = Math.max(-1.4, Math.min(1.4, relX));
      const clampedY = Math.max(-1.4, Math.min(1.4, relY));

      const rotateY = (clampedX * maxTilt).toFixed(2);
      const rotateX = (-clampedY * maxTilt).toFixed(2);

      card.classList.remove('is-resetting');
      document.documentElement.style.setProperty('--rx', `${rotateX}deg`);
      document.documentElement.style.setProperty('--ry', `${rotateY}deg`);

      const localX = ((e.clientX - rect.left) / rect.width) * 100;
      const localY = ((e.clientY - rect.top) / rect.height) * 100;
      document.documentElement.style.setProperty('--glare-x', `${localX.toFixed(1)}%`);
      document.documentElement.style.setProperty('--glare-y', `${localY.toFixed(1)}%`);
    };

    const handleMouseLeave = () => {
      const card = cardRef.current;
      const brand = brandRef.current;
      if (card) {
        card.classList.add('is-resetting');
        document.documentElement.style.setProperty('--rx', '0deg');
        document.documentElement.style.setProperty('--ry', '0deg');
        document.documentElement.style.setProperty('--glare-opacity', '0');
      }
      if (brand) {
        brand.style.transform =
          'perspective(1000px) rotateX(0deg) rotateY(0deg) translate3d(0,0,0)';
      }
    };

    window.addEventListener('mousemove', handleMouseMove);
    window.addEventListener('mouseleave', handleMouseLeave);
    return () => {
      window.removeEventListener('mousemove', handleMouseMove);
      window.removeEventListener('mouseleave', handleMouseLeave);
    };
  }, []);

  useEffect(() => {
    const canvas = canvasRef.current;
    if (!canvas) return;
    const ctx = canvas.getContext('2d');
    if (!ctx) return;

    let animId: number;
    let pointer = { x: -1000, y: -1000 };

    const resize = () => {
      const dpr = window.devicePixelRatio || 1;
      canvas.width = window.innerWidth * dpr;
      canvas.height = window.innerHeight * dpr;
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    };

    resize();
    window.addEventListener('resize', resize);

    const onPointerMove = (e: MouseEvent) => {
      pointer.x = e.clientX;
      pointer.y = e.clientY;
    };
    const onPointerLeave = () => {
      pointer = { x: -1000, y: -1000 };
    };

    window.addEventListener('mousemove', onPointerMove);
    window.addEventListener('mouseleave', onPointerLeave);

    const render = () => {
      const w = window.innerWidth;
      const h = window.innerHeight;
      ctx.clearRect(0, 0, w, h);

      const isDark = document.documentElement.classList.contains('dark');
      const spacing = 36;
      const influenceRadius = 155;

      for (let x = spacing / 2; x < w; x += spacing) {
        for (let y = spacing / 2; y < h; y += spacing) {
          const dx = pointer.x - x;
          const dy = pointer.y - y;
          const dist = Math.sqrt(dx * dx + dy * dy);

          let radius = 1;
          let alpha = isDark ? 0.07 : 0.09;
          let offsetX = 0;
          let offsetY = 0;

          if (dist < influenceRadius) {
            const factor = 1 - dist / influenceRadius;
            offsetX = -(dx / (dist || 1)) * factor * 4.5;
            offsetY = -(dy / (dist || 1)) * factor * 4.5;
            radius = 1 + factor * 1.45;
            alpha += factor * 0.28;

            ctx.fillStyle = isDark
              ? `rgba(52, 211, 153, ${alpha})`
              : `rgba(3, 109, 61, ${alpha})`;
          } else {
            ctx.fillStyle = isDark
              ? `rgba(245, 243, 236, ${alpha})`
              : `rgba(24, 24, 24, ${alpha})`;
          }

          ctx.beginPath();
          ctx.arc(x + offsetX, y + offsetY, radius, 0, Math.PI * 2);
          ctx.fill();
        }
      }

      animId = requestAnimationFrame(render);
    };

    render();

    return () => {
      cancelAnimationFrame(animId);
      window.removeEventListener('resize', resize);
      window.removeEventListener('mousemove', onPointerMove);
      window.removeEventListener('mouseleave', onPointerLeave);
    };
  }, []);

  const triggerWobble = () => {
    const card = cardRef.current;
    if (card) {
      card.classList.remove('animate-wobble-3d');
      void card.offsetWidth;
      card.classList.add('animate-wobble-3d');
    }
  };

  const handleModeSwitch = (nextMode: LoginMode) => {
    setMode(nextMode);
    setError(null);
  };

  const handleInputChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    const val = e.target.value.toUpperCase();
    setAccessId(val);
    setError(null);

    const keyIcon = keyIconRef.current;
    if (keyIcon) {
      const angle = Math.min(25, val.length * 3.5);
      keyIcon.style.transform = `rotate(${-14 + angle}deg) scale(1.12)`;
    }
  };

  const handleInputFocus = (focused: boolean) => {
    const keyIcon = keyIconRef.current;
    if (!keyIcon) return;
    keyIcon.style.transform = focused ? 'rotate(-14deg) scale(1.12)' : 'rotate(0deg) scale(1)';
  };

  const handlePhoneSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (submitting) return;

    const digits = phoneInput.replace(/\D/g, '');
    if (digits.length < 9) {
      setError('Enter a valid Ethiopian phone number.');
      triggerWobble();
      return;
    }
    if (pin.trim().length < 4) {
      setError('Enter your account PIN.');
      triggerWobble();
      return;
    }

    setSubmitting(true);
    setError(null);
    try {
      const user = await loginWithPhone(digits, pin.trim());
      setVerifiedProfile({
        label: user.phone ? `+251 •••• ${user.phone.slice(-4)}` : user.displayName,
        role: user.role,
      });
      const destination =
        user.role === 'admin' || user.role === 'super_admin' ? '/admin' : '/store';
      setTimeout(() => {
        router.push(destination);
      }, 1200);
    } catch (err: any) {
      setError(err?.message || 'Invalid phone number or PIN.');
      triggerWobble();
      setSubmitting(false);
    }
  };

  const handleAccessIdSubmit = async (e: React.FormEvent) => {
    e.preventDefault();
    if (submitting) return;

    const trimmed = accessId.trim().toUpperCase();
    if (!trimmed) {
      setError('Please enter your private Access ID to continue.');
      triggerWobble();
      return;
    }

    setSubmitting(true);
    setError(null);

    try {
      const profile = await loginCollector(trimmed);
      setVerifiedProfile({ label: `ID ••••-${trimmed.slice(-4)}`, role: profile.role });
      setTimeout(() => {
        if (profile.role === 'admin') {
          router.push('/admin/questions');
        } else {
          router.push('/student');
        }
      }, 1200);
    } catch (err: any) {
      setError(err.message || 'Invalid Access ID or server unreachable');
      triggerWobble();
      setSubmitting(false);
    }
  };

  if (authLoading && webLoading) {
    return (
      <div className="flex-1 flex items-center justify-center min-h-screen bg-background">
        <div className="w-8 h-8 rounded-full border-2 border-[#036D3D] dark:border-[#34D399] border-t-transparent animate-spin" />
      </div>
    );
  }

  return (
    <div className="relative min-h-screen flex flex-col selection:bg-[#036D3D]/15 selection:text-[#036D3D] dark:selection:text-[#34D399] overflow-x-hidden">
      <canvas ref={canvasRef} className="fixed inset-0 w-full h-full pointer-events-none z-0" />

      <header className="relative z-20 w-full max-w-6xl mx-auto px-5 pt-5 flex items-center justify-between">
        <Link
          href="/"
          className="inline-flex items-center gap-1.5 px-3 py-1.5 rounded-full bg-card border border-border text-[12.5px] font-semibold text-muted-foreground hover:text-foreground transition-colors"
        >
          <HugeiconsIcon icon={ArrowLeft01Icon} size={14} strokeWidth={2} />
          <span>Back to Acedex</span>
        </Link>
        <ThemeToggle variant="capsule" />
      </header>

      <main className="relative z-10 flex-1 flex flex-col items-center justify-center px-4 pb-12 pt-4 perspective-stage">
        <div
          ref={brandRef}
          className="text-center mb-8 animate-3d-in delay-1 transition-transform duration-200 ease-out"
        >
          <h1 className="font-display text-[36px] sm:text-[40px] font-extrabold tracking-[-0.035em] text-[#036D3D] dark:text-[#34D399] leading-none select-none">
            ACEDEX
          </h1>
          <p className="mt-2.5 text-[14.5px] sm:text-[15px] font-normal text-muted-foreground tracking-[-0.01em]">
            {mode === 'phone'
              ? 'Student & Admin Sign In'
              : 'Question Collection & Ingestion Portal (Grades 9–12)'}
          </p>
        </div>

        <div className="relative w-full max-w-[432px] animate-3d-in delay-2">
          <div
            ref={cardRef}
            onMouseEnter={() => {
              isHoveringCard.current = true;
              document.documentElement.style.setProperty('--glare-opacity', '1');
            }}
            onMouseLeave={() => {
              isHoveringCard.current = false;
              document.documentElement.style.setProperty('--glare-opacity', '0');
            }}
            className="card-3d-shell is-resetting relative w-full bg-card rounded-[24px] p-7 sm:p-8 border border-border shadow-[0_12px_32px_rgba(15,23,42,0.06)]"
          >
            {!verifiedProfile ? (
              <div className="relative" style={{ transformStyle: 'preserve-3d' }}>
                {/* Mode Toggle */}
                <div className="layer-z-10 grid grid-cols-2 p-1 mb-6 rounded-[13px] bg-secondary border border-border">
                  <button
                    type="button"
                    onClick={() => handleModeSwitch('phone')}
                    className={`py-2 rounded-[10px] text-[12.5px] font-semibold transition-all duration-200 ${
                      mode === 'phone'
                        ? 'bg-card text-[#036D3D] dark:text-[#34D399] border border-border'
                        : 'text-muted-foreground hover:text-foreground border border-transparent'
                    }`}
                  >
                    Phone &amp; PIN
                  </button>
                  <button
                    type="button"
                    onClick={() => handleModeSwitch('access_id')}
                    className={`py-2 rounded-[10px] text-[12.5px] font-semibold transition-all duration-200 ${
                      mode === 'access_id'
                        ? 'bg-card text-[#036D3D] dark:text-[#34D399] border border-border'
                        : 'text-muted-foreground hover:text-foreground border border-transparent'
                    }`}
                  >
                    Access ID
                  </button>
                </div>

                {mode === 'phone' ? (
                  <form
                    onSubmit={handlePhoneSubmit}
                    noValidate
                    className="relative space-y-4"
                    style={{ transformStyle: 'preserve-3d' }}
                  >
                    <div>
                      <label
                        htmlFor="portalPhoneInput"
                        className="layer-z-10 block mb-2 text-[11px] font-bold tracking-[0.065em] uppercase text-slate-600 dark:text-slate-300"
                      >
                        Phone Number
                      </label>
                      <div
                        className={`layer-z-20 relative flex items-center rounded-[14px] bg-secondary border ${
                          error
                            ? 'border-rose-500 ring-2 ring-rose-500/20'
                            : 'border-border focus-within:border-[#036D3D] dark:focus-within:border-[#34D399]'
                        } transition-all duration-200`}
                      >
                        <span className="pl-3.5 pr-2.5 text-[13.5px] font-semibold text-[#036D3D] dark:text-[#34D399] border-r border-border inline-flex items-center gap-1.5 select-none">
                          <HugeiconsIcon icon={SmartPhone01Icon} size={16} strokeWidth={2} />
                          +251
                        </span>
                        <input
                          id="portalPhoneInput"
                          type="tel"
                          inputMode="tel"
                          autoComplete="tel"
                          placeholder="912 345 678"
                          value={phoneInput}
                          onChange={(e) => {
                            setPhoneInput(normalizePhoneDisplay(e.target.value));
                            setError(null);
                          }}
                          className="w-full py-3.5 px-3 bg-transparent text-[14.5px] font-mono font-medium text-slate-900 dark:text-white placeholder:font-sans placeholder:font-normal placeholder:text-slate-400 dark:placeholder:text-slate-500 focus:outline-none"
                        />
                      </div>
                    </div>

                    <div>
                      <label
                        htmlFor="portalPinInput"
                        className="layer-z-10 block mb-2 text-[11px] font-bold tracking-[0.065em] uppercase text-slate-600 dark:text-slate-300"
                      >
                        PIN
                      </label>
                      <div
                        className={`layer-z-20 relative flex items-center rounded-[14px] bg-secondary border ${
                          error
                            ? 'border-rose-500 ring-2 ring-rose-500/20'
                            : 'border-border focus-within:border-[#036D3D] dark:focus-within:border-[#34D399]'
                        } transition-all duration-200`}
                      >
                        <div className="pl-3.5 pr-2.5 text-[#036D3D] dark:text-[#34D399] flex items-center pointer-events-none">
                          <HugeiconsIcon icon={LockPasswordIcon} size={18} strokeWidth={2} />
                        </div>
                        <input
                          id="portalPinInput"
                          type={showPin ? 'text' : 'password'}
                          inputMode="numeric"
                          autoComplete="current-password"
                          maxLength={6}
                          placeholder="••••••"
                          value={pin}
                          onChange={(e) => {
                            setPin(e.target.value.replace(/\D/g, ''));
                            setError(null);
                          }}
                          className="w-full py-3.5 pr-12 bg-transparent text-[15px] font-mono font-semibold tracking-[0.22em] text-slate-900 dark:text-white placeholder:text-slate-400 dark:placeholder:text-slate-500 focus:outline-none"
                        />
                        <button
                          type="button"
                          onClick={() => setShowPin(!showPin)}
                          aria-label="Toggle PIN visibility"
                          className="absolute right-2.5 p-1.5 rounded-lg text-slate-400 hover:text-slate-600 dark:hover:text-slate-200 hover:bg-slate-100/80 dark:hover:bg-white/[0.06] transition-colors"
                        >
                          {showPin ? (
                            <HugeiconsIcon icon={ViewOffSlashIcon} size={16} strokeWidth={1.8} />
                          ) : (
                            <HugeiconsIcon icon={ViewIcon} size={16} strokeWidth={1.8} />
                          )}
                        </button>
                      </div>
                    </div>

                    {error && (
                      <p className="layer-z-10 text-[12.5px] text-rose-500 font-medium">{error}</p>
                    )}

                    <button
                      type="submit"
                      disabled={submitting}
                      className="layer-z-30 group mt-2 w-full h-[48px] rounded-[14px] btn-3d-acedex text-white font-semibold text-[14.5px] tracking-[-0.01em] flex items-center justify-center gap-2 cursor-pointer select-none"
                    >
                      {!submitting ? (
                        <span className="inline-flex items-center gap-2">
                          <span>Enter Workspace</span>
                          <HugeiconsIcon
                            icon={ArrowRight01Icon}
                            size={16}
                            strokeWidth={2.2}
                            className="transition-transform duration-300 ease-out group-hover:translate-x-1"
                          />
                        </span>
                      ) : (
                        <span className="inline-flex items-center gap-1.5">
                          <span className="loading-dot w-2 h-2 rounded-full bg-white" />
                          <span className="loading-dot w-2 h-2 rounded-full bg-white" />
                          <span className="loading-dot w-2 h-2 rounded-full bg-white" />
                        </span>
                      )}
                    </button>
                  </form>
                ) : (
                  <form
                    onSubmit={handleAccessIdSubmit}
                    noValidate
                    className="relative"
                    style={{ transformStyle: 'preserve-3d' }}
                  >
                    <div className="layer-z-10 mb-2.5 flex items-center justify-between">
                      <label
                        htmlFor="accessIdInput"
                        className="block text-[11px] font-bold tracking-[0.065em] uppercase text-slate-600 dark:text-slate-300"
                      >
                        Contributor / Admin Access ID
                      </label>
                    </div>

                    <div
                      className={`layer-z-20 relative flex items-center rounded-[14px] bg-secondary border ${
                        error
                          ? 'border-rose-500 ring-2 ring-rose-500/20'
                          : 'border-border focus-within:border-[#036D3D] dark:focus-within:border-[#34D399]'
                      } transition-all duration-200`}
                    >
                      <div
                        ref={keyIconRef}
                        className="pl-3.5 pr-2.5 text-[#036D3D] dark:text-[#34D399] flex items-center pointer-events-none transition-transform duration-300 ease-out"
                      >
                        <HugeiconsIcon icon={Key01Icon} size={18} strokeWidth={2} />
                      </div>

                      <input
                        id="accessIdInput"
                        type={showPassword ? 'text' : 'password'}
                        autoComplete="off"
                        spellCheck="false"
                        placeholder="Enter your ID"
                        value={accessId}
                        onChange={handleInputChange}
                        onFocus={() => handleInputFocus(true)}
                        onBlur={() => handleInputFocus(false)}
                        className="w-full py-3.5 pr-12 bg-transparent text-[14.5px] font-mono font-medium text-slate-900 dark:text-white placeholder:font-sans placeholder:font-normal placeholder:text-slate-400 dark:placeholder:text-slate-500 focus:outline-none"
                      />

                      <button
                        type="button"
                        onClick={() => setShowPassword(!showPassword)}
                        aria-label="Toggle Access ID visibility"
                        className="absolute right-2.5 p-1.5 rounded-lg text-slate-400 hover:text-slate-600 dark:hover:text-slate-200 hover:bg-slate-100/80 dark:hover:bg-white/[0.06] transition-colors"
                      >
                        {showPassword ? (
                          <HugeiconsIcon icon={ViewOffSlashIcon} size={16} strokeWidth={1.8} />
                        ) : (
                          <HugeiconsIcon icon={ViewIcon} size={16} strokeWidth={1.8} />
                        )}
                      </button>
                    </div>

                    <p
                      className={`layer-z-10 mt-2.5 text-[12.5px] transition-colors duration-200 ${
                        error ? 'text-rose-500 font-medium' : 'text-slate-600 dark:text-slate-400'
                      }`}
                    >
                      {error || 'Enter your private credential provided by the administrator.'}
                    </p>

                    <button
                      type="submit"
                      disabled={submitting}
                      className="layer-z-30 group mt-6 w-full h-[48px] rounded-[14px] btn-3d-acedex text-white font-semibold text-[14.5px] tracking-[-0.01em] flex items-center justify-center gap-2 cursor-pointer select-none"
                    >
                      {!submitting ? (
                        <span className="inline-flex items-center gap-2">
                          <span>Enter Workspace</span>
                          <HugeiconsIcon
                            icon={ArrowRight01Icon}
                            size={16}
                            strokeWidth={2.2}
                            className="transition-transform duration-300 ease-out group-hover:translate-x-1"
                          />
                        </span>
                      ) : (
                        <span className="inline-flex items-center gap-1.5">
                          <span className="loading-dot w-2 h-2 rounded-full bg-white" />
                          <span className="loading-dot w-2 h-2 rounded-full bg-white" />
                          <span className="loading-dot w-2 h-2 rounded-full bg-white" />
                        </span>
                      )}
                    </button>
                  </form>
                )}
              </div>
            ) : (
              <div className="relative text-center py-3" style={{ transformStyle: 'preserve-3d' }}>
                <div className="layer-z-30 mx-auto w-14 h-14 rounded-2xl bg-secondary border border-border flex items-center justify-center text-[#036D3D] dark:text-[#34D399] animate-flip-check">
                  <HugeiconsIcon icon={CheckmarkCircle02Icon} size={28} strokeWidth={2.4} />
                </div>

                <h2 className="layer-z-20 mt-4 text-[16px] font-bold tracking-tight text-foreground">
                  Credential Verified
                </h2>
                <p className="layer-z-10 mt-1 text-[13px] text-muted-foreground">
                  Redirecting to Workspace...
                </p>

                <div className="layer-z-10 mt-4 inline-flex items-center gap-2 px-3 py-1.5 rounded-full bg-secondary border border-border text-xs font-mono text-[#036D3D] dark:text-[#34D399]">
                  <span>{verifiedProfile.label}</span>
                </div>
              </div>
            )}
          </div>
        </div>

        <div className="mt-7 flex items-center justify-center gap-2 text-[12.5px] font-medium text-muted-foreground animate-3d-in delay-3 select-none">
          <HugeiconsIcon
            icon={ShieldCheckIcon}
            size={17}
            className="text-[#036D3D] dark:text-[#34D399] shrink-0"
            strokeWidth={2}
          />
          <span>Role-Gated Access &bull; Direct Question Bank Sync</span>
        </div>
      </main>
    </div>
  );
}
