'use client';

import React, { useEffect } from 'react';
import { useRouter } from 'next/navigation';
import Link from 'next/link';
import { useWebAuth } from '../../../context/WebAuthContext';
import { PhonePinLoginCard } from '../../../components/auth/PhonePinLoginCard';
import { ThemeToggle } from '../../../components/ui/ThemeToggle';

export default function AdminLoginPage() {
  const { isAuthenticated, isAdmin, loading } = useWebAuth();
  const router = useRouter();

  useEffect(() => {
    if (!loading && isAuthenticated && isAdmin) {
      router.replace('/admin');
    }
  }, [loading, isAuthenticated, isAdmin, router]);

  return (
    <div className="min-h-screen flex flex-col bg-background">
      <div className="h-16 px-6 flex items-center justify-between border-b border-border">
        <Link
          href="/"
          className="text-[13.5px] font-semibold text-muted-foreground hover:text-foreground"
        >
          ← Acedex
        </Link>
        <ThemeToggle variant="orbit" />
      </div>
      <main className="flex-1 flex items-center justify-center p-4">
        <PhonePinLoginCard title="Admin Console" requireAdmin redirectTo="/admin" />
      </main>
    </div>
  );
}
