'use client';

import React from 'react';
import Link from 'next/link';
import {
  ChevronLeft,
  ChevronRight,
  ExternalLink,
  LogOut,
  Plus,
  X,
} from 'lucide-react';
import { BrandLogo } from '../../ui/BrandLogo';
import { ADMIN_NAV_ITEMS } from './nav-config';

export interface SidebarBadgeCounts {
  draftApps: number;
  pendingQuestions: number;
  pendingNotes: number;
}

interface AdminSidebarProps {
  pathname: string | null;
  collapsed: boolean;
  mobileOpen: boolean;
  badges: SidebarBadgeCounts;
  onToggleCollapse: () => void;
  onCloseMobile: () => void;
  onLogoutClick: () => void;
}

export function AdminSidebar({
  pathname,
  collapsed,
  mobileOpen,
  badges,
  onToggleCollapse,
  onCloseMobile,
  onLogoutClick,
}: AdminSidebarProps) {
  const renderContent = (isMobileDrawer = false) => {
    const isNarrow = !isMobileDrawer && collapsed;

    return (
      <div className="flex flex-col h-full bg-card">
        {/* Top Brand Block */}
        <div
          className={`h-[72px] shrink-0 flex items-center ${
            isNarrow ? 'justify-center px-2' : 'justify-between px-5'
          }`}
        >
          <Link href="/admin" className="inline-flex items-center gap-3 min-w-0">
            <BrandLogo className="w-9 h-9 rounded-[11px] shrink-0" />
            {!isNarrow && (
              <span className="font-display text-[20px] font-extrabold tracking-[-0.03em] text-foreground truncate">
                Acedex
              </span>
            )}
          </Link>

          {isMobileDrawer ? (
            <button
              type="button"
              aria-label="Close sidebar"
              onClick={onCloseMobile}
              className="p-1.5 rounded-xl text-muted-foreground hover:bg-secondary hover:text-foreground transition-colors active:scale-95"
            >
              <X className="w-[18px] h-[18px]" strokeWidth={2} />
            </button>
          ) : (
            !isNarrow && (
              <button
                type="button"
                aria-label="Collapse sidebar"
                title="Collapse sidebar"
                onClick={onToggleCollapse}
                className="w-7 h-7 rounded-lg text-muted-foreground hover:text-foreground hover:bg-secondary flex items-center justify-center transition-all active:scale-95"
              >
                <ChevronLeft className="w-4 h-4" strokeWidth={2} />
              </button>
            )
          )}
        </div>

        {/* Collapsed expand trigger */}
        {!isMobileDrawer && isNarrow && (
          <div className="flex justify-center pb-2">
            <button
              type="button"
              aria-label="Expand sidebar"
              title="Expand sidebar"
              onClick={onToggleCollapse}
              className="w-8 h-8 rounded-xl border border-border text-muted-foreground hover:text-foreground hover:bg-secondary flex items-center justify-center transition-all active:scale-95"
            >
              <ChevronRight className="w-4 h-4" strokeWidth={2} />
            </button>
          </div>
        )}

        {/* Single-Column eDash Navigation */}
        <nav
          className={`flex-1 overflow-y-auto pt-2 pb-4 space-y-1.5 ${
            isNarrow ? 'px-3' : 'px-4'
          }`}
        >
          {ADMIN_NAV_ITEMS.map((item) => {
            const Icon = item.icon;
            const active = item.exact
              ? pathname === item.href
              : Boolean(pathname?.startsWith(item.href));
            const badgeCount = item.badgeKey ? badges[item.badgeKey] || 0 : 0;

            return (
              <Link
                key={item.href}
                href={item.href}
                title={isNarrow ? item.label : undefined}
                aria-label={item.label}
                aria-current={active ? 'page' : undefined}
                onClick={onCloseMobile}
                className={`group relative flex items-center rounded-[14px] text-[13.5px] font-medium transition-all duration-200 active:scale-[0.97] ${
                  isNarrow
                    ? 'w-[48px] h-[48px] mx-auto justify-center'
                    : 'justify-between px-4 py-3'
                } ${
                  active
                    ? 'bg-[#036D3D] dark:bg-[#0A874E] text-white font-semibold'
                    : 'text-[#5C6460] dark:text-[#A4A19D] hover:bg-[#EFF4F1] dark:hover:bg-[#2E2B28] hover:text-foreground'
                }`}
              >
                <span className="inline-flex items-center gap-3.5 min-w-0">
                  <Icon
                    className={`w-[20px] h-[20px] shrink-0 transition-transform duration-200 group-hover:scale-105 ${
                      active
                        ? 'text-white'
                        : 'text-[#5C6460] dark:text-[#A4A19D] group-hover:text-foreground'
                    }`}
                    strokeWidth={active ? 2.1 : 1.85}
                  />
                  {!isNarrow && <span className="truncate">{item.label}</span>}
                </span>

                {!isNarrow && badgeCount > 0 && (
                  <span
                    className={`min-w-[22px] h-[22px] px-1.5 rounded-full inline-flex items-center justify-center text-[11px] font-bold tabular-nums ${
                      active
                        ? 'bg-white/25 text-white'
                        : 'bg-[#FDE9CE] dark:bg-[#3A2B18] text-[#9A5B0A] dark:text-[#FBBF24]'
                    }`}
                  >
                    {badgeCount}
                  </span>
                )}

                {isNarrow && badgeCount > 0 && (
                  <span className="absolute -top-0.5 -right-0.5 min-w-[18px] h-[18px] px-1 rounded-full bg-[#FDE9CE] dark:bg-[#3A2B18] text-[#9A5B0A] dark:text-[#FBBF24] border border-card inline-flex items-center justify-center text-[10px] font-bold tabular-nums">
                    {badgeCount}
                  </span>
                )}
              </Link>
            );
          })}
        </nav>

        {/* Bottom Utility Stack */}
        <div className={`shrink-0 pt-2 pb-5 space-y-2.5 ${isNarrow ? 'px-3' : 'px-4'}`}>
          <Link
            href="/store"
            target="_blank"
            title={isNarrow ? 'Public Store' : undefined}
            aria-label="Public Store"
            className={`flex items-center rounded-[14px] bg-[#EFF2F0] dark:bg-[#2E2B28] hover:bg-[#E4EAE7] dark:hover:bg-[#383430] text-foreground text-[13px] font-semibold transition-all active:scale-[0.98] ${
              isNarrow ? 'w-[48px] h-[44px] mx-auto justify-center' : 'gap-3 px-4 py-3'
            }`}
          >
            <ExternalLink
              className="w-[18px] h-[18px] shrink-0 text-[#454D49] dark:text-[#C5C1BC]"
              strokeWidth={1.9}
            />
            {!isNarrow && <span className="truncate">Public Store</span>}
          </Link>

          <Link
            href="/admin/store/new"
            title={isNarrow ? 'New App' : undefined}
            aria-label="New App"
            onClick={onCloseMobile}
            className={`block rounded-[16px] bg-[#FEF4E6] dark:bg-[#2C2418] hover:bg-[#FDEBD2] dark:hover:bg-[#352B1C] transition-all active:scale-[0.98] ${
              isNarrow ? 'w-[48px] h-[44px] mx-auto flex items-center justify-center' : 'p-3.5'
            }`}
          >
            {isNarrow ? (
              <Plus
                className="w-[19px] h-[19px] text-[#9A5B0A] dark:text-[#FBBF24]"
                strokeWidth={2.2}
              />
            ) : (
              <div className="space-y-1">
                <div className="flex items-center gap-2 text-[13px] font-bold text-[#2A2319] dark:text-[#F5EFE6]">
                  <Plus
                    className="w-4 h-4 text-[#9A5B0A] dark:text-[#FBBF24]"
                    strokeWidth={2.4}
                  />
                  <span>New App Release</span>
                </div>
                <div className="flex items-center justify-between text-[11.5px] font-medium text-[#7A6A53] dark:text-[#B9AA92]">
                  <span>Publish to store</span>
                  <ChevronRight className="w-3.5 h-3.5" strokeWidth={2.2} />
                </div>
              </div>
            )}
          </Link>

          <button
            type="button"
            title={isNarrow ? 'Log out' : undefined}
            aria-label="Log out"
            onClick={onLogoutClick}
            className={`flex items-center rounded-[14px] text-rose-500 dark:text-rose-400 hover:bg-rose-50 dark:hover:bg-rose-950/30 text-[13.5px] font-semibold transition-all active:scale-[0.98] ${
              isNarrow
                ? 'w-[48px] h-[44px] mx-auto justify-center'
                : 'w-full gap-3 px-4 py-2.5'
            }`}
          >
            <LogOut className="w-[18px] h-[18px] shrink-0" strokeWidth={2} />
            {!isNarrow && <span>Log out</span>}
          </button>
        </div>
      </div>
    );
  };

  return (
    <>
      <aside
        className={`hidden lg:flex flex-col border-r border-border bg-card shrink-0 sticky top-0 h-screen transition-[width] duration-200 ease-[cubic-bezier(0.32,0.72,0,1)] ${
          collapsed ? 'w-[80px]' : 'w-[248px]'
        }`}
      >
        {renderContent(false)}
      </aside>

      {mobileOpen && (
        <div className="fixed inset-0 z-[90] lg:hidden flex">
          <div
            className="fixed inset-0 bg-black/50 transition-opacity"
            onClick={onCloseMobile}
          />
          <aside className="relative w-[264px] max-w-[84vw] bg-card border-r border-border h-full z-10">
            {renderContent(true)}
          </aside>
        </div>
      )}
    </>
  );
}
