'use client';

import React from 'react';
import Link from 'next/link';
import { StoreAppItem } from '../../lib/web-api';
import { formatDownloads, formatFileSize } from '../../lib/format-store';
import { BrandLogo } from '../ui/BrandLogo';
import { HugeiconsIcon } from '@hugeicons/react';
import { Download01Icon, StarIcon } from '@hugeicons/core-free-icons';

interface StoreAppCardProps {
  app: StoreAppItem;
}

export function StoreAppCard({ app }: StoreAppCardProps) {
  const firstArtifact =
    app.latestRelease?.artifacts.find((a) => a.abi === 'arm64-v8a') ||
    app.latestRelease?.artifacts[0];

  return (
    <Link
      href={`/store/${app.slug}`}
      className="group flex flex-col justify-between rounded-2xl border border-border bg-card p-5 hover:border-[#036D3D]/40 dark:hover:border-[#34D399]/40 transition-colors"
    >
      <div className="flex items-start gap-4">
        <div className="w-16 h-16 rounded-[18px] overflow-hidden border border-border bg-secondary shrink-0 flex items-center justify-center">
          {app.iconUrl ? (
            <img
              src={app.iconUrl}
              alt={app.name}
              className="w-full h-full object-cover"
            />
          ) : (
            <BrandLogo className="w-11 h-11 rounded-[10px]" />
          )}
        </div>

        <div className="min-w-0 flex-1">
          <h3 className="text-[16px] font-bold text-foreground truncate group-hover:text-[#036D3D] dark:group-hover:text-[#34D399] transition-colors">
            {app.name}
          </h3>
          <p className="text-[12.5px] font-medium text-muted-foreground truncate">
            {app.category}
          </p>
          <p className="mt-1.5 text-[13px] text-muted-foreground line-clamp-2">
            {app.shortDescription}
          </p>
        </div>
      </div>

      <div className="mt-4 pt-3.5 border-t border-border flex items-center justify-between gap-2 text-[12.5px] text-muted-foreground">
        <div className="flex items-center gap-3">
          <span className="inline-flex items-center gap-1 font-semibold text-foreground">
            <HugeiconsIcon
              icon={StarIcon}
              size={13}
              strokeWidth={2}
              className="text-amber-500 fill-amber-500"
            />
            {app.ratingCount > 0 ? app.ratingAverage.toFixed(1) : '—'}
          </span>
          <span className="inline-flex items-center gap-1">
            <HugeiconsIcon icon={Download01Icon} size={13} strokeWidth={2} />
            {formatDownloads(app.downloadCount)}
          </span>
          {firstArtifact && <span>{formatFileSize(firstArtifact.fileSizeBytes)}</span>}
        </div>
        {app.latestRelease && (
          <span className="font-mono text-[11.5px] font-semibold text-foreground/80">
            v{app.latestRelease.versionName}
          </span>
        )}
      </div>
    </Link>
  );
}
