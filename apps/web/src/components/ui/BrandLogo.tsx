import React from 'react';

interface BrandLogoProps {
  className?: string;
  alt?: string;
}

export function BrandLogo({ className = 'w-8 h-8', alt = 'Acedex' }: BrandLogoProps) {
  return (
    <>
      <img
        src="/images/acedex-logo-emerald.png"
        alt={alt}
        className={`${className} object-contain dark:hidden`}
      />
      <img
        src="/images/acedex-logo.png"
        alt={alt}
        className={`${className} object-contain hidden dark:block`}
      />
    </>
  );
}
