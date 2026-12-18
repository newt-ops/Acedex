'use client';

import React, { useMemo } from 'react';
import katex from 'katex';
import 'katex/dist/katex.min.css';
import {
  normalizeLatexToTex,
  tokenizeMathContent,
  toReadableMathText,
} from '../../lib/math-engine';

interface MathTextProps {
  text: string;
  className?: string;
}

export function MathText({ text, className }: MathTextProps) {
  const segments = useMemo(() => tokenizeMathContent(text), [text]);

  if (segments.length === 0 || segments.every((s) => s.type === 'text')) {
    return (
      <span className={className}>
        {segments.length === 0 ? text : segments.map((s) => s.content).join('')}
      </span>
    );
  }

  return (
    <span className={className}>
      {segments.map((seg, idx) => {
        if (seg.type === 'text') {
          return <React.Fragment key={idx}>{seg.content}</React.Fragment>;
        }
        const displayMode = seg.type === 'blockMath';
        const tex = normalizeLatexToTex(seg.content, displayMode);
        const html = katex.renderToString(tex, {
          displayMode,
          throwOnError: false,
          strict: false,
        });
        if (displayMode) {
          return (
            <span
              key={idx}
              className="block my-2 overflow-x-auto py-1"
              title={toReadableMathText(seg.content)}
              dangerouslySetInnerHTML={{ __html: html }}
            />
          );
        }
        return (
          <span
            key={idx}
            className="inline-block align-middle mx-0.5"
            title={toReadableMathText(seg.content)}
            dangerouslySetInnerHTML={{ __html: html }}
          />
        );
      })}
    </span>
  );
}

interface MathFormulaProps {
  expr: string;
  className?: string;
  displayMode?: boolean;
}

export function MathFormula({
  expr,
  className,
  displayMode = false,
}: MathFormulaProps) {
  const html = useMemo(() => {
    const tex = normalizeLatexToTex(expr, true);
    return katex.renderToString(tex, {
      displayMode,
      throwOnError: false,
      strict: false,
    });
  }, [expr, displayMode]);

  return (
    <div
      className={`overflow-x-auto ${className ?? ''}`}
      title={toReadableMathText(expr)}
      dangerouslySetInnerHTML={{ __html: html }}
    />
  );
}
