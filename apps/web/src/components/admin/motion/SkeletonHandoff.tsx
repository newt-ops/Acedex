'use client';

import React, { useEffect, useState } from 'react';

interface SkeletonHandoffProps {
  loading: boolean;
  skeleton: React.ReactNode;
  children: React.ReactNode;
  className?: string;
}

/**
 * Smooth vertical crossfade handoff from .erp-shimmer skeleton into real content.
 * Zero layout jump, zero glow.
 */
export function SkeletonHandoff({
  loading,
  skeleton,
  children,
  className = '',
}: SkeletonHandoffProps) {
  const [entered, setEntered] = useState(!loading);

  useEffect(() => {
    if (loading) {
      setEntered(false);
      return;
    }
    const raf = requestAnimationFrame(() => setEntered(true));
    return () => cancelAnimationFrame(raf);
  }, [loading]);

  if (loading) {
    return <div className={className}>{skeleton}</div>;
  }

  return (
    <div
      className={`transition-[opacity,transform] duration-[380ms] ease-[cubic-bezier(0.16,1,0.3,1)] will-change-[opacity,transform] ${
        entered ? 'opacity-100 translate-y-0' : 'opacity-0 translate-y-2'
      } ${className}`}
    >
      {children}
    </div>
  );
}
