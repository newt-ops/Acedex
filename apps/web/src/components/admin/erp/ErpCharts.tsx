'use client';

import React, { useState } from 'react';
import {
  Area,
  AreaChart,
  Bar,
  BarChart,
  CartesianGrid,
  Cell,
  Pie,
  PieChart,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import { AdminErpOverview } from '../../../lib/web-api';

const TOOLTIP_STYLE = {
  backgroundColor: '#18181B',
  border: '1px solid #2E2B28',
  borderRadius: '12px',
  color: '#FFFFFF',
  fontSize: '12px',
  padding: '8px 12px',
};

const DONUT_COLORS = ['#036D3D', '#0EA5E9', '#D97706', '#6366F1', '#64748B'];

function ChartTooltip({ active, payload, label }: any) {
  if (!active || !payload?.length) return null;
  return (
    <div style={TOOLTIP_STYLE}>
      {label && <div className="font-semibold text-zinc-300 mb-1">{label}</div>}
      {payload.map((entry: any, i: number) => (
        <div key={i} className="flex items-center justify-between gap-4 tabular-nums">
          <span className="inline-flex items-center gap-1.5 text-zinc-200">
            <span
              className="w-2 h-2 rounded-full"
              style={{ backgroundColor: entry.color || entry.fill }}
            />
            {entry.name}
          </span>
          <span className="font-bold text-white">{Number(entry.value || 0).toLocaleString()}</span>
        </div>
      ))}
    </div>
  );
}

export function ErpGrowthChart({ data }: { data: AdminErpOverview }) {
  const [metric, setMetric] = useState<'signups' | 'downloads' | 'adsCompleted'>('signups');

  const meta = {
    signups: { label: 'Signups', color: '#036D3D', total: data.users.newInPeriod },
    downloads: { label: 'Downloads', color: '#0284C7', total: data.downloads.inPeriod },
    adsCompleted: { label: 'Rewarded Ads', color: '#D97706', total: data.ads.inPeriod },
  }[metric];

  return (
    <section className="rounded-2xl border border-border bg-card p-5 flex flex-col h-full">
      <div className="flex flex-wrap items-center justify-between gap-3 mb-4">
        <div>
          <h2 className="font-display text-[15.5px] font-bold text-foreground">
            Growth Trend
          </h2>
          <p className="text-[12px] text-muted-foreground tabular-nums">
            {meta.total.toLocaleString()} {meta.label.toLowerCase()} in last {data.periodDays}d
          </p>
        </div>

        <div className="inline-flex rounded-xl border border-border bg-secondary/60 p-0.5 text-[12px] font-semibold">
          {([
            ['signups', 'Signups'],
            ['downloads', 'Downloads'],
            ['adsCompleted', 'Ads'],
          ] as const).map(([key, text]) => (
            <button
              key={key}
              type="button"
              onClick={() => setMetric(key)}
              className={`px-3 py-1 rounded-lg transition-colors ${
                metric === key
                  ? 'bg-card text-foreground border border-border'
                  : 'text-muted-foreground hover:text-foreground border border-transparent'
              }`}
            >
              {text}
            </button>
          ))}
        </div>
      </div>

      <div className="h-[260px] w-full min-w-0">
        <ResponsiveContainer width="100%" height="100%">
          <AreaChart data={data.series} margin={{ top: 8, right: 8, left: -18, bottom: 0 }}>
            <defs>
              <linearGradient id={`erpArea_${metric}`} x1="0" y1="0" x2="0" y2="1">
                <stop offset="0%" stopColor={meta.color} stopOpacity={0.22} />
                <stop offset="95%" stopColor={meta.color} stopOpacity={0.0} />
              </linearGradient>
            </defs>
            <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="var(--border)" />
            <XAxis
              dataKey="label"
              tickLine={false}
              axisLine={false}
              tick={{ fill: 'var(--muted-foreground)', fontSize: 11 }}
              minTickGap={22}
            />
            <YAxis
              allowDecimals={false}
              tickLine={false}
              axisLine={false}
              tick={{ fill: 'var(--muted-foreground)', fontSize: 11 }}
            />
            <Tooltip content={<ChartTooltip />} />
            <Area
              type="monotone"
              dataKey={metric}
              name={meta.label}
              stroke={meta.color}
              strokeWidth={2.4}
              fill={`url(#erpArea_${metric})`}
              activeDot={{ r: 5, strokeWidth: 2, stroke: '#fff' }}
            />
          </AreaChart>
        </ResponsiveContainer>
      </div>
    </section>
  );
}

export function ErpActivityBarChart({ data }: { data: AdminErpOverview }) {
  return (
    <section className="rounded-2xl border border-border bg-card p-5 flex flex-col h-full">
      <div className="flex flex-wrap items-center justify-between gap-2 mb-4">
        <div>
          <h2 className="font-display text-[15.5px] font-bold text-foreground">
            Learning Activity
          </h2>
          <p className="text-[12px] text-muted-foreground tabular-nums">
            Assessments vs Mock Exams ({data.periodDays}d)
          </p>
        </div>

        <div className="flex items-center gap-3 text-[11.5px] font-semibold text-muted-foreground">
          <span className="inline-flex items-center gap-1.5">
            <span className="w-2.5 h-2.5 rounded-sm bg-[#036D3D] dark:bg-[#0A874E]" />
            Unit Exams
          </span>
          <span className="inline-flex items-center gap-1.5">
            <span className="w-2.5 h-2.5 rounded-sm bg-[#0EA5E9]" />
            Mocks
          </span>
        </div>
      </div>

      <div className="h-[250px] w-full min-w-0">
        <ResponsiveContainer width="100%" height="100%">
          <BarChart data={data.series} margin={{ top: 8, right: 6, left: -18, bottom: 0 }}>
            <CartesianGrid strokeDasharray="3 3" vertical={false} stroke="var(--border)" />
            <XAxis
              dataKey="label"
              tickLine={false}
              axisLine={false}
              tick={{ fill: 'var(--muted-foreground)', fontSize: 11 }}
              minTickGap={22}
            />
            <YAxis
              allowDecimals={false}
              tickLine={false}
              axisLine={false}
              tick={{ fill: 'var(--muted-foreground)', fontSize: 11 }}
            />
            <Tooltip content={<ChartTooltip />} cursor={{ fill: 'var(--secondary)', opacity: 0.45 }} />
            <Bar
              dataKey="assessments"
              name="Unit Exams"
              fill="#036D3D"
              radius={[5, 5, 0, 0]}
              maxBarSize={22}
            />
            <Bar
              dataKey="mockAttempts"
              name="Mock Exams"
              fill="#0EA5E9"
              radius={[5, 5, 0, 0]}
              maxBarSize={22}
            />
          </BarChart>
        </ResponsiveContainer>
      </div>
    </section>
  );
}

export function ErpDistributionDonut({ data }: { data: AdminErpOverview }) {
  const [mode, setMode] = useState<'stream' | 'grade' | 'ads'>('stream');

  const items =
    mode === 'stream'
      ? data.distributions.streams
      : mode === 'grade'
        ? data.distributions.grades
        : [
            { name: 'Android', value: data.ads.byPlatform.android },
            { name: 'iOS', value: data.ads.byPlatform.ios },
          ];

  const total = items.reduce((sum, item) => sum + item.value, 0);
  const safeChartItems =
    total > 0 ? items.filter((x) => x.value > 0) : [{ name: 'No data', value: 1 }];

  return (
    <section className="rounded-2xl border border-border bg-card p-5 flex flex-col h-full">
      <div className="flex items-center justify-between gap-2 mb-3">
        <h2 className="font-display text-[15.5px] font-bold text-foreground">
          Distribution
        </h2>
        <div className="inline-flex rounded-xl border border-border bg-secondary/60 p-0.5 text-[11px] font-semibold">
          {([
            ['stream', 'Stream'],
            ['grade', 'Grade'],
            ['ads', 'Ads'],
          ] as const).map(([key, label]) => (
            <button
              key={key}
              type="button"
              onClick={() => setMode(key)}
              className={`px-2 py-1 rounded-lg transition-colors ${
                mode === key
                  ? 'bg-card text-foreground border border-border'
                  : 'text-muted-foreground hover:text-foreground border border-transparent'
              }`}
            >
              {label}
            </button>
          ))}
        </div>
      </div>

      <div className="relative h-[176px] w-full">
        <ResponsiveContainer width="100%" height="100%">
          <PieChart>
            <Pie
              data={safeChartItems}
              dataKey="value"
              nameKey="name"
              innerRadius={56}
              outerRadius={78}
              paddingAngle={total > 0 ? 3 : 0}
              stroke="none"
            >
              {safeChartItems.map((_, idx) => (
                <Cell
                  key={idx}
                  fill={total > 0 ? DONUT_COLORS[idx % DONUT_COLORS.length] : 'var(--border)'}
                />
              ))}
            </Pie>
            {total > 0 && <Tooltip content={<ChartTooltip />} />}
          </PieChart>
        </ResponsiveContainer>
        <div className="pointer-events-none absolute inset-0 flex flex-col items-center justify-center">
          <span className="font-display text-[22px] font-extrabold tabular-nums leading-none text-foreground">
            {total.toLocaleString()}
          </span>
          <span className="mt-1 text-[11px] font-medium text-muted-foreground">
            {mode === 'ads' ? 'Claims' : 'Students'}
          </span>
        </div>
      </div>

      <div className="mt-3 space-y-2">
        {items.map((item, idx) => {
          const pct = total > 0 ? Math.round((item.value / total) * 100) : 0;
          return (
            <div key={item.name} className="flex items-center justify-between text-[12.5px]">
              <span className="inline-flex items-center gap-2 text-muted-foreground truncate">
                <span
                  className="w-2.5 h-2.5 rounded-full shrink-0"
                  style={{ backgroundColor: DONUT_COLORS[idx % DONUT_COLORS.length] }}
                />
                {item.name}
              </span>
              <span className="font-bold text-foreground tabular-nums">
                {item.value.toLocaleString()}{' '}
                <span className="text-[11px] font-medium text-muted-foreground">({pct}%)</span>
              </span>
            </div>
          );
        })}
      </div>
    </section>
  );
}
