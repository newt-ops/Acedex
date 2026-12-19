'use client';

import React from 'react';
import { HugeiconsIcon } from '@hugeicons/react';
import { StarIcon } from '@hugeicons/core-free-icons';

interface StoreStarsProps {
  value: number;
  size?: number;
  interactive?: boolean;
  onChange?: (rating: number) => void;
}

export function StoreStars({ value, size = 15, interactive = false, onChange }: StoreStarsProps) {
  return (
    <div className="inline-flex items-center gap-0.5" role={interactive ? 'radiogroup' : 'img'} aria-label={`${value} out of 5 stars`}>
      {[1, 2, 3, 4, 5].map((star) => {
        const filled = star <= Math.round(value);
        if (interactive) {
          return (
            <button
              key={star}
              type="button"
              onClick={() => onChange?.(star)}
              aria-label={`${star} star${star === 1 ? '' : 's'}`}
              className="p-0.5 transition-transform active:scale-90"
            >
              <HugeiconsIcon
                icon={StarIcon}
                size={size}
                strokeWidth={1.8}
                className={
                  filled
                    ? 'text-amber-500 fill-amber-500'
                    : 'text-muted-foreground/35'
                }
              />
            </button>
          );
        }
        return (
          <HugeiconsIcon
            key={star}
            icon={StarIcon}
            size={size}
            strokeWidth={1.8}
            className={
              filled ? 'text-amber-500 fill-amber-500' : 'text-muted-foreground/30'
            }
          />
        );
      })}
    </div>
  );
}
