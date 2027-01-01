'use client';

import React, { useCallback, useEffect, useRef, useState } from 'react';
import { webApi } from '../../lib/web-api';
import { HugeiconsIcon } from '@hugeicons/react';
import {
  ArrowLeft01Icon,
  ArrowRight01Icon,
  Location01Icon,
  Tick02Icon,
} from '@hugeicons/core-free-icons';

export interface TeamMember {
  id: string;
  initials: string;
  avatarUrl: string | null;
  name: string;
  role: string;
  contribution: string;
  tags: string[];
  isFounder?: boolean;
  isBetaTester?: boolean;
}

const DEFAULT_TEAM_MEMBERS: TeamMember[] = [
  {
    id: 'aymen',
    initials: 'AM',
    avatarUrl: '/images/team/aymen.png',
    name: 'Aymen M.',
    role: 'Founder, CEO & Lead Developer',
    contribution:
      'Platform architecture across mobile, backend API, and web, alongside Economics, Biology, History, and Mathematics content.',
    tags: ['Mobile, API & Web', 'Economics', 'Biology & History', 'Mathematics'],
    isFounder: true,
  },
  {
    id: 'dagim',
    initials: 'DS',
    avatarUrl: '/images/team/dagim.png',
    name: 'Dagim S.',
    role: 'Curriculum Contributor & Beta Tester',
    contribution:
      'Authored Physics and English quick notes, unit summaries, and EUEE practice question banks, and leads early beta testing.',
    tags: ['Physics', 'English', 'Quick Notes', 'Beta Tester'],
    isBetaTester: true,
  },
  {
    id: 'nebiyu',
    initials: 'NE',
    avatarUrl: '/images/team/nebiyu.png',
    name: 'Nebiyu E.',
    role: 'Curriculum Contributor',
    contribution:
      'Authored Chemistry unit notes, core equations, and assessment question sets.',
    tags: ['Chemistry', 'Core Equations', 'Unit Notes', 'Assessments'],
  },
  {
    id: 'abel',
    initials: 'AA',
    avatarUrl: '/images/team/abel.png',
    name: 'Abel A.',
    role: 'Curriculum Contributor',
    contribution:
      'Authored Geography unit summaries, key concepts, and EUEE practice questions.',
    tags: ['Geography', 'Unit Summaries', 'Key Concepts', 'EUEE Practice'],
  },
];

interface TiltState {
  rotateX: number;
  rotateY: number;
}

export function TeamContributorsDeck() {
  const [members, setMembers] = useState<TeamMember[]>(DEFAULT_TEAM_MEMBERS);
  const [activeIndex, setActiveIndex] = useState(0);
  const [tilt, setTilt] = useState<TiltState | null>(null);
  const touchStartX = useRef<number | null>(null);
  const deckStageRef = useRef<HTMLDivElement | null>(null);

  useEffect(() => {
    let active = true;
    webApi
      .listPublicCredits()
      .then((items) => {
        if (!active || !items || items.length === 0) return;
        const mapped: TeamMember[] = items.map((item) => ({
          id: item.id,
          initials: item.initials,
          avatarUrl: item.avatarUrl,
          name: item.name,
          role: item.role,
          contribution: item.scope,
          tags: item.tags,
          isFounder: item.isFounder,
          isBetaTester: item.isBetaTester || item.category === 'beta_tester',
        }));
        setMembers(mapped);
        setActiveIndex((prev) => Math.min(prev, mapped.length - 1));
      })
      .catch(() => {});
    return () => {
      active = false;
    };
  }, []);

  const total = members.length;

  const setActiveCard = useCallback(
    (idx: number) => {
      setTilt(null);
      setActiveIndex(((idx % total) + total) % total);
    },
    [total],
  );

  const nextCard = useCallback(() => {
    setActiveCard(activeIndex + 1);
  }, [activeIndex, setActiveCard]);

  const prevCard = useCallback(() => {
    setActiveCard(activeIndex - 1);
  }, [activeIndex, setActiveCard]);

  useEffect(() => {
    const handleKeyDown = (e: KeyboardEvent) => {
      const target = e.target as HTMLElement | null;
      if (
        target &&
        (target.tagName === 'INPUT' ||
          target.tagName === 'TEXTAREA' ||
          target.tagName === 'SELECT' ||
          target.isContentEditable)
      ) {
        return;
      }

      if (e.key === 'ArrowRight') {
        e.preventDefault();
        nextCard();
      } else if (e.key === 'ArrowLeft') {
        e.preventDefault();
        prevCard();
      }
    };

    window.addEventListener('keydown', handleKeyDown);
    return () => window.removeEventListener('keydown', handleKeyDown);
  }, [nextCard, prevCard]);

  const handlePointerMove = (
    e: React.PointerEvent<HTMLElement>,
    isCurrent: boolean,
  ) => {
    if (!isCurrent || e.pointerType === 'touch') return;
    const rect = e.currentTarget.getBoundingClientRect();
    const x = e.clientX - rect.left;
    const y = e.clientY - rect.top;
    const rotateX = ((y - rect.height / 2) / (rect.height / 2)) * -7;
    const rotateY = ((x - rect.width / 2) / (rect.width / 2)) * 7;
    setTilt({ rotateX, rotateY });
  };

  const handlePointerLeave = () => {
    setTilt(null);
  };

  const handleTouchStart = (e: React.TouchEvent<HTMLDivElement>) => {
    touchStartX.current = e.changedTouches[0]?.screenX ?? null;
  };

  const handleTouchEnd = (e: React.TouchEvent<HTMLDivElement>) => {
    if (touchStartX.current === null) return;
    const endX = e.changedTouches[0]?.screenX ?? touchStartX.current;
    const dx = endX - touchStartX.current;
    touchStartX.current = null;
    if (Math.abs(dx) > 40) {
      if (dx < 0) nextCard();
      else prevCard();
    }
  };

  return (
    <section
      className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 pb-14 overflow-x-hidden"
      aria-labelledby="team-contributors-heading"
    >
      <div className="mb-3 flex flex-col sm:flex-row sm:items-end justify-between gap-3">
        <div>
          <div className="inline-flex items-center gap-1.5 px-3 py-1 rounded-full bg-accent-soft text-[#036D3D] dark:text-[#34D399] text-[11px] font-bold mb-2">
            <HugeiconsIcon icon={Location01Icon} size={12} strokeWidth={2.2} />
            <span>Engineered in Tepi, Ethiopia</span>
          </div>
          <h2
            id="team-contributors-heading"
            className="font-display text-[24px] sm:text-[28px] font-extrabold tracking-[-0.025em] text-foreground"
          >
            Team &amp; Contributors
          </h2>
        </div>
      </div>

      {/* Interactive 3D Overlapping Fan Card Deck */}
      <div
        ref={deckStageRef}
        onTouchStart={handleTouchStart}
        onTouchEnd={handleTouchEnd}
        className="relative w-full h-[452px] flex items-center justify-center touch-pan-y select-none"
        style={{ perspective: '1400px' }}
        aria-live="polite"
      >
        {members.map((member, i) => {
          let offset = (i - activeIndex + total) % total;
          if (offset > Math.floor(total / 2)) offset -= total;

          const isCurrent = offset === 0;
          const isTilting = isCurrent && tilt !== null;

          let zIndex = 10;
          let opacity = 0.68;
          let filter = 'brightness(0.93)';
          let transform =
            'translate3d(-138px, 28px, -60px) rotate(-13deg) scale(0.84)';

          if (offset === 0) {
            zIndex = 30;
            opacity = 1;
            filter = 'brightness(1)';
            transform = isTilting
              ? `translate3d(0px, 0px, 40px) rotateX(${tilt.rotateX.toFixed(2)}deg) rotateY(${tilt.rotateY.toFixed(2)}deg) scale(1.02)`
              : 'translate3d(0px, 0px, 40px) rotate(0deg) scale(1)';
          } else if (offset === -1) {
            zIndex = 20;
            opacity = 0.92;
            filter = 'brightness(0.96)';
            transform =
              'translate3d(-84px, 16px, -20px) rotate(-7.5deg) scale(0.92)';
          } else if (offset === 1) {
            zIndex = 20;
            opacity = 0.92;
            filter = 'brightness(0.96)';
            transform =
              'translate3d(84px, 16px, -20px) rotate(7.5deg) scale(0.92)';
          }

          return (
            <article
              key={member.id}
              onClick={() => {
                if (isCurrent) nextCard();
                else setActiveCard(i);
              }}
              onKeyDown={(e) => {
                if (e.key === 'Enter' || e.key === ' ') {
                  e.preventDefault();
                  if (isCurrent) nextCard();
                  else setActiveCard(i);
                }
              }}
              onPointerMove={(e) => handlePointerMove(e, isCurrent)}
              onPointerLeave={handlePointerLeave}
              tabIndex={0}
              role="button"
              aria-label={`${member.name}, ${member.role}`}
              aria-pressed={isCurrent}
              style={{
                zIndex,
                opacity,
                filter,
                transform,
                transformOrigin: 'center bottom',
                transition: isTilting
                  ? 'border-color 0.25s ease, box-shadow 0.25s ease'
                  : 'transform 0.62s cubic-bezier(0.34, 1.38, 0.64, 1), opacity 0.42s ease, border-color 0.3s ease, box-shadow 0.36s ease, filter 0.36s ease',
              }}
              className={`absolute top-[56px] w-[268px] sm:w-[288px] h-[368px] rounded-[30px] pt-[62px] px-6 pb-6 cursor-pointer will-change-transform bg-card border-[1.5px] ${
                isCurrent
                  ? 'border-[#036D3D]/45 dark:border-[#34D399]/45 shadow-[0_24px_48px_-14px_rgba(15,23,42,0.16)] dark:shadow-[0_26px_54px_-14px_rgba(0,0,0,0.72)]'
                  : 'border-border shadow-[0_16px_34px_-12px_rgba(15,23,42,0.10)] dark:shadow-[0_18px_40px_-14px_rgba(0,0,0,0.58)]'
              }`}
            >
              {/* Overlapping Floating Avatar Medallion popping -46px above card */}
              <div
                className={`absolute -top-[46px] left-1/2 w-[92px] h-[92px] rounded-full p-[6px] bg-card border-[1.5px] shadow-[0_10px_22px_-8px_rgba(15,23,42,0.16)] dark:shadow-[0_12px_24px_-8px_rgba(0,0,0,0.55)] flex items-center justify-center transition-all duration-500 ${
                  isCurrent
                    ? '-translate-x-1/2 scale-[1.06] border-[#036D3D] dark:border-[#10B981]'
                    : '-translate-x-1/2 scale-100 border-border'
                }`}
              >
                <div
                  className={`w-full h-full rounded-full overflow-hidden flex items-center justify-center ${
                    member.isFounder
                      ? 'bg-gradient-to-br from-[#036D3D] to-[#024D2B] dark:from-[#0A874E] dark:to-[#047844]'
                      : 'bg-accent-soft'
                  }`}
                >
                  {member.avatarUrl ? (
                    <img
                      src={member.avatarUrl}
                      alt={member.name}
                      draggable={false}
                      className="w-full h-full object-cover object-top"
                    />
                  ) : (
                    <span
                      className={`text-[24px] font-extrabold tracking-tight ${
                        member.isFounder
                          ? 'text-white'
                          : 'text-[#036D3D] dark:text-[#34D399]'
                      }`}
                    >
                      {member.initials}
                    </span>
                  )}
                </div>
              </div>

              {/* Card Body */}
              <div className="flex flex-col items-center text-center h-full justify-between">
                <div className="w-full">
                  <div className="flex items-center justify-center gap-1.5">
                    <h3 className="font-display text-[21px] font-extrabold tracking-[-0.025em] text-foreground">
                      {member.name}
                    </h3>
                    {member.isFounder && (
                      <span
                        className="inline-flex items-center justify-center w-[18px] h-[18px] rounded-full bg-[#0EA5E9] dark:bg-[#38BDF8] text-white shrink-0"
                        title="Verified Founder"
                        aria-label="Verified Founder"
                      >
                        <HugeiconsIcon
                          icon={Tick02Icon}
                          size={11}
                          strokeWidth={3}
                        />
                      </span>
                    )}
                  </div>

                  <p className="mt-1 text-[12.5px] font-bold tracking-[-0.01em] text-[#036D3D] dark:text-[#34D399]">
                    {member.role}
                  </p>

                  <div className="mx-auto my-3.5 h-[1px] w-14 rounded-full bg-border" />

                  <p className="text-[13.5px] leading-[1.58] text-muted-foreground">
                    {member.contribution}
                  </p>
                </div>

                {/* Scope Tags */}
                <div className="w-full pt-3 flex flex-wrap items-center justify-center gap-1.5 border-t border-border">
                  {member.tags.map((tag) => (
                    <span
                      key={tag}
                      className={`inline-flex items-center px-2.5 py-1 rounded-full text-[10.5px] font-bold transition-colors ${
                        isCurrent
                          ? 'bg-accent-soft text-[#036D3D] dark:text-[#34D399] border border-transparent'
                          : 'bg-secondary text-muted-foreground border border-border'
                      }`}
                    >
                      {tag}
                    </span>
                  ))}
                </div>
              </div>
            </article>
          );
        })}
      </div>

      {/* Bottom Deck Controls (Prev / Progress Dots / Next) */}
      <div className="flex items-center justify-center gap-5 mt-1">
        <button
          type="button"
          onClick={prevCard}
          aria-label="Previous contributor"
          className="w-[42px] h-[42px] rounded-full bg-card border border-border text-foreground inline-flex items-center justify-center transition-all hover:border-[#036D3D] dark:hover:border-[#34D399] hover:bg-accent-soft hover:text-[#036D3D] dark:hover:text-[#34D399] active:scale-90"
        >
          <HugeiconsIcon icon={ArrowLeft01Icon} size={18} strokeWidth={2.1} />
        </button>

        <div className="flex items-center gap-2" role="tablist" aria-label="Contributor position">
          {members.map((member, i) => {
            const isCurrent = i === activeIndex;
            return (
              <button
                key={member.id}
                type="button"
                role="tab"
                aria-selected={isCurrent}
                aria-label={`Show ${member.name}`}
                onClick={() => setActiveCard(i)}
                className={`h-[7px] rounded-full transition-all duration-300 ${
                  isCurrent
                    ? 'w-[26px] bg-[#036D3D] dark:bg-[#10B981]'
                    : 'w-[7px] bg-border hover:bg-muted-foreground/50'
                }`}
              />
            );
          })}
        </div>

        <button
          type="button"
          onClick={nextCard}
          aria-label="Next contributor"
          className="w-[42px] h-[42px] rounded-full bg-card border border-border text-foreground inline-flex items-center justify-center transition-all hover:border-[#036D3D] dark:hover:border-[#34D399] hover:bg-accent-soft hover:text-[#036D3D] dark:hover:text-[#34D399] active:scale-90"
        >
          <HugeiconsIcon icon={ArrowRight01Icon} size={18} strokeWidth={2.1} />
        </button>
      </div>
    </section>
  );
}
