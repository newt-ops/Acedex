'use client';

import React, { useState } from 'react';
import { ChevronLeft, ChevronRight } from 'lucide-react';

interface CardShuffleProps<T> {
  items: T[];
  renderCard: (item: T, info: { index: number; isTop: boolean; depth: number }) => React.ReactNode;
  maxVisible?: number;
  className?: string;
  deckHeight?: number;
}

/**
 * Stacked spring card shuffle deck (zero glow).
 * Click the top card or arrows to cycle smoothly through items.
 */
export function CardShuffle<T extends { id?: string | number }>({
  items,
  renderCard,
  maxVisible = 3,
  className = '',
  deckHeight = 148,
}: CardShuffleProps<T>) {
  const [activeIndex, setActiveIndex] = useState(0);
  const [shuffling, setShuffling] = useState<'next' | 'prev' | null>(null);

  if (items.length === 0) return null;

  const count = items.length;
  const safeIndex = ((activeIndex % count) + count) % count;

  const step = (dir: 'next' | 'prev') => {
    if (count <= 1 || shuffling) return;
    setShuffling(dir);
    window.setTimeout(() => {
      setActiveIndex((prev) =>
        dir === 'next' ? (prev + 1) % count : (prev - 1 + count) % count
      );
      setShuffling(null);
    }, 180);
  };

  const ordered = Array.from({ length: Math.min(maxVisible, count) }, (_, depth) => {
    const idx = (safeIndex + depth) % count;
    return { item: items[idx], index: idx, depth };
  }).reverse();

  return (
    <div className={`space-y-3 ${className}`}>
      <div
        className="relative w-full select-none"
        style={{ height: deckHeight + (Math.min(maxVisible, count) - 1) * 10 }}
      >
        {ordered.map(({ item, index, depth }) => {
          const isTop = depth === 0;
          const isLeaving = isTop && shuffling !== null;

          const translateY = isLeaving ? -8 : depth * 10;
          const translateX =
            isLeaving && shuffling === 'next'
              ? 36
              : isLeaving && shuffling === 'prev'
              ? -36
              : 0;
          const rotate =
            isLeaving && shuffling === 'next'
              ? 4
              : isLeaving && shuffling === 'prev'
              ? -4
              : 0;
          const scale = isLeaving ? 0.96 : 1 - depth * 0.045;
          const opacity = isLeaving ? 0.15 : 1 - depth * 0.18;

          return (
            <div
              key={item.id ?? index}
              onClick={() => isTop && step('next')}
              style={{
                height: deckHeight,
                zIndex: maxVisible - depth,
                transform: `translate3d(${translateX}px, ${translateY}px, 0) scale(${scale}) rotate(${rotate}deg)`,
                opacity,
              }}
              className={`absolute inset-x-0 top-0 rounded-2xl border border-border bg-card transition-[transform,opacity] duration-[320ms] ease-[cubic-bezier(0.32,0.72,0,1)] will-change-[transform,opacity] ${
                isTop ? 'cursor-pointer' : 'pointer-events-none'
              }`}
            >
              {renderCard(item, { index, isTop, depth })}
            </div>
          );
        })}
      </div>

      {count > 1 && (
        <div className="flex items-center justify-between px-1">
          <div className="flex items-center gap-1.5">
            {items.slice(0, 6).map((_, i) => (
              <span
                key={i}
                className={`h-1.5 rounded-full transition-all duration-200 ${
                  i === safeIndex % 6
                    ? 'w-4 bg-[#036D3D] dark:bg-[#34D399]'
                    : 'w-1.5 bg-border'
                }`}
              />
            ))}
          </div>
          <div className="flex items-center gap-1">
            <button
              type="button"
              aria-label="Previous card"
              onClick={() => step('prev')}
              className="w-7 h-7 rounded-lg border border-border bg-card hover:bg-secondary flex items-center justify-center text-muted-foreground hover:text-foreground transition-colors active:scale-95"
            >
              <ChevronLeft className="w-3.5 h-3.5" strokeWidth={2.2} />
            </button>
            <button
              type="button"
              aria-label="Next card"
              onClick={() => step('next')}
              className="w-7 h-7 rounded-lg border border-border bg-card hover:bg-secondary flex items-center justify-center text-muted-foreground hover:text-foreground transition-colors active:scale-95"
            >
              <ChevronRight className="w-3.5 h-3.5" strokeWidth={2.2} />
            </button>
          </div>
        </div>
      )}
    </div>
  );
}
