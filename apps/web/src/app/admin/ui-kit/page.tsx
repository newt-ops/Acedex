'use client';

import React, { useState } from 'react';
import {
  Copy,
  Eye,
  MoreHorizontal,
  RotateCcw,
  Trash2,
  Upload,
} from 'lucide-react';
import {
  ButtonMorph,
  ButtonToProgress,
  CardShuffle,
  CheckMorph,
  HoldToConfirmButton,
  LiquidFillLoader,
  OriginAwareMenu,
  SearchExpand,
  SkeletonHandoff,
  TabPillGlide,
  ToggleSquash,
  type ButtonMorphState,
  type ButtonProgressStatus,
} from '../../../components/admin/motion';

const DEMO_CARDS = [
  { id: 'c1', label: 'Acedex Beta v3.5', meta: '24 downloads today', tone: 'bg-[#036D3D] dark:bg-[#0A874E] text-white' },
  { id: 'c2', label: 'Math Mock v2', meta: '12 awaiting review', tone: 'bg-[#18181B] dark:bg-[#2E2B28] text-white' },
  { id: 'c3', label: 'Unity Ads Config', meta: '3 Android placements', tone: 'bg-[#FEF4E6] dark:bg-[#2C2418] text-[#2A2319] dark:text-[#F5EFE6]' },
];

export default function AdminUiKitPage() {
  const [toggleOn, setToggleOn] = useState(true);
  const [checkedA, setCheckedA] = useState(true);
  const [checkedB, setCheckedB] = useState(false);
  const [search, setSearch] = useState('');
  const [tab, setTab] = useState<'7d' | '30d' | '90d'>('30d');
  const [splashKey, setSplashKey] = useState(0);
  const [morphState, setMorphState] = useState<ButtonMorphState>('idle');
  const [progressStatus, setProgressStatus] = useState<ButtonProgressStatus>('idle');
  const [progress, setProgress] = useState(0);
  const [handoffLoading, setHandoffLoading] = useState(false);

  const runMorphDemo = () => {
    if (morphState !== 'idle') return;
    setMorphState('loading');
    window.setTimeout(() => {
      setMorphState('success');
      window.setTimeout(() => setMorphState('idle'), 1400);
    }, 900);
  };

  const runUploadDemo = () => {
    if (progressStatus === 'progress') return;
    if (progressStatus === 'done') {
      setProgressStatus('idle');
      setProgress(0);
      return;
    }
    setProgressStatus('progress');
    setProgress(0);
    const start = performance.now();
    const duration = 1500;
    const step = (now: number) => {
      const t = Math.min(1, (now - start) / duration);
      const eased = 1 - Math.pow(1 - t, 2.2);
      setProgress(Math.round(eased * 100));
      if (t < 1) {
        requestAnimationFrame(step);
      } else {
        window.setTimeout(() => setProgressStatus('done'), 220);
      }
    };
    requestAnimationFrame(step);
  };

  const replayHandoff = () => {
    setHandoffLoading(true);
    window.setTimeout(() => setHandoffLoading(false), 1100);
  };

  return (
    <div className="space-y-5">
      <div className="flex items-center justify-between gap-3">
        <h1 className="font-display text-[22px] font-extrabold tracking-[-0.02em] text-foreground">
          UI Kit
        </h1>
        <span className="text-[12px] font-mono text-muted-foreground">
          /admin/ui-kit
        </span>
      </div>

      <div className="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4">
        {/* Liquid Fill */}
        <section className="rounded-2xl border border-border bg-card p-5 flex flex-col justify-between gap-4 min-h-[210px]">
          <div className="flex items-center justify-between">
            <h2 className="text-[14px] font-bold">Liquid Fill</h2>
            <button
              type="button"
              onClick={() => setSplashKey((k) => k + 1)}
              className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg border border-border bg-background hover:bg-secondary text-[11.5px] font-semibold"
            >
              <RotateCcw className="w-3 h-3" />
              Replay
            </button>
          </div>
          <LiquidFillLoader preview replayKey={splashKey} />
        </section>

        {/* Toggle Squash */}
        <section className="rounded-2xl border border-border bg-card p-5 flex flex-col justify-between gap-4 min-h-[210px]">
          <h2 className="text-[14px] font-bold">Toggle Squash</h2>
          <div className="flex-1 flex flex-col items-center justify-center gap-4">
            <ToggleSquash
              size="md"
              checked={toggleOn}
              onChange={setToggleOn}
              label={toggleOn ? 'Active' : 'Paused'}
            />
            <ToggleSquash
              size="sm"
              checked={!toggleOn}
              onChange={(v) => setToggleOn(!v)}
            />
          </div>
        </section>

        {/* Check Morph */}
        <section className="rounded-2xl border border-border bg-card p-5 flex flex-col justify-between gap-4 min-h-[210px]">
          <h2 className="text-[14px] font-bold">Check Morph</h2>
          <div className="flex-1 flex flex-col items-start justify-center gap-3.5 mx-auto">
            <CheckMorph
              checked={checkedA}
              onChange={setCheckedA}
              label="Rewarded ads"
            />
            <CheckMorph
              checked={checkedB}
              onChange={setCheckedB}
              label="Beta access"
            />
            <CheckMorph
              checked={false}
              indeterminate
              onChange={() => setCheckedB(true)}
              label="Partial selection"
            />
          </div>
        </section>

        {/* Hold to Confirm */}
        <section className="rounded-2xl border border-border bg-card p-5 flex flex-col justify-between gap-4 min-h-[210px]">
          <h2 className="text-[14px] font-bold">Hold to Confirm</h2>
          <div className="flex-1 flex items-center justify-center">
            <HoldToConfirmButton
              label="Hold to delete"
              doneLabel="Deleted"
              onConfirm={() => {}}
            />
          </div>
        </section>

        {/* Button Morph */}
        <section className="rounded-2xl border border-border bg-card p-5 flex flex-col justify-between gap-4 min-h-[210px]">
          <h2 className="text-[14px] font-bold">Button Morph</h2>
          <div className="flex-1 flex flex-wrap items-center justify-center gap-3">
            <ButtonMorph
              variant="primary"
              state={morphState}
              successLabel="Saved"
              onClick={runMorphDemo}
            >
              Save changes
            </ButtonMorph>
            <ButtonMorph variant="obsidian" magnetic>
              Magnetic CTA
            </ButtonMorph>
          </div>
        </section>

        {/* Button to Progress */}
        <section className="rounded-2xl border border-border bg-card p-5 flex flex-col justify-between gap-4 min-h-[210px]">
          <h2 className="text-[14px] font-bold">Button to Progress</h2>
          <div className="flex-1 flex items-center justify-center">
            <ButtonToProgress
              label="Upload APK"
              doneLabel="Uploaded"
              status={progressStatus}
              progress={progress}
              icon={<Upload className="w-3.5 h-3.5" />}
              onClick={runUploadDemo}
            />
          </div>
        </section>

        {/* Origin-Aware Menu */}
        <section className="rounded-2xl border border-border bg-card p-5 flex flex-col justify-between gap-4 min-h-[210px]">
          <h2 className="text-[14px] font-bold">Origin-Aware Menu</h2>
          <div className="flex-1 flex items-center justify-center">
            <OriginAwareMenu
              ariaLabel="Demo menu"
              items={[
                { id: 'v', label: 'View', icon: <Eye className="w-3.5 h-3.5" />, onSelect: () => {} },
                { id: 'c', label: 'Copy ID', icon: <Copy className="w-3.5 h-3.5" />, onSelect: () => {} },
                { id: 'd', label: 'Delete', danger: true, separatorBefore: true, icon: <Trash2 className="w-3.5 h-3.5" />, onSelect: () => {} },
              ]}
              trigger={({ ref, onClick, 'aria-expanded': expanded, 'aria-haspopup': hasPopup }) => (
                <button
                  ref={ref}
                  type="button"
                  aria-label="Open menu"
                  aria-expanded={expanded}
                  aria-haspopup={hasPopup}
                  onClick={onClick}
                  className="w-10 h-10 rounded-full border border-border bg-background hover:bg-secondary flex items-center justify-center transition-transform active:scale-95"
                >
                  <MoreHorizontal className="w-4 h-4" />
                </button>
              )}
            />
          </div>
        </section>

        {/* Search Expand */}
        <section className="rounded-2xl border border-border bg-card p-5 flex flex-col justify-between gap-4 min-h-[210px]">
          <h2 className="text-[14px] font-bold">Search Expand</h2>
          <div className="flex-1 flex items-center justify-center">
            <SearchExpand
              value={search}
              onChange={setSearch}
              shortcut="⌘K"
              collapsedWidth={168}
              expandedWidth={268}
              enableHotkey
            />
          </div>
        </section>

        {/* Tab Pill Glide */}
        <section className="rounded-2xl border border-border bg-card p-5 flex flex-col justify-between gap-4 min-h-[210px]">
          <h2 className="text-[14px] font-bold">Tab Pill Glide</h2>
          <div className="flex-1 flex flex-col items-center justify-center gap-3">
            <TabPillGlide
              value={tab}
              onChange={setTab}
              size="md"
              options={[
                { value: '7d', label: '7d' },
                { value: '30d', label: '30d' },
                { value: '90d', label: '90d' },
              ]}
            />
          </div>
        </section>

        {/* Skeleton Handoff */}
        <section className="rounded-2xl border border-border bg-card p-5 flex flex-col justify-between gap-4 min-h-[210px]">
          <div className="flex items-center justify-between">
            <h2 className="text-[14px] font-bold">Skeleton Handoff</h2>
            <button
              type="button"
              onClick={replayHandoff}
              className="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg border border-border bg-background hover:bg-secondary text-[11.5px] font-semibold"
            >
              <RotateCcw className="w-3 h-3" />
              Replay
            </button>
          </div>
          <SkeletonHandoff
            loading={handoffLoading}
            skeleton={
              <div className="space-y-2.5">
                <div className="h-5 w-2/3 rounded-lg erp-shimmer" />
                <div className="h-4 w-full rounded-lg erp-shimmer" />
                <div className="h-4 w-1/2 rounded-lg erp-shimmer" />
              </div>
            }
          >
            <div className="space-y-1.5">
              <div className="text-[18px] font-extrabold tabular-nums">12,842</div>
              <div className="text-[12.5px] text-muted-foreground">Active students</div>
            </div>
          </SkeletonHandoff>
        </section>

        {/* Card Shuffle */}
        <section className="rounded-2xl border border-border bg-card p-5 flex flex-col justify-between gap-4 min-h-[210px] md:col-span-2">
          <h2 className="text-[14px] font-bold">Card Shuffle</h2>
          <div className="max-w-sm w-full mx-auto">
            <CardShuffle
              items={DEMO_CARDS}
              deckHeight={116}
              renderCard={(card) => (
                <div className={`h-full rounded-2xl p-5 flex flex-col justify-between ${card.tone}`}>
                  <div className="text-[15px] font-extrabold">{card.label}</div>
                  <div className="text-[12.5px] opacity-85 tabular-nums">{card.meta}</div>
                </div>
              )}
            />
          </div>
        </section>
      </div>
    </div>
  );
}
