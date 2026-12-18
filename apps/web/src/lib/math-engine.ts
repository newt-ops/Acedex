export type MathSegmentType = 'text' | 'inlineMath' | 'blockMath';

export interface MathSegment {
  type: MathSegmentType;
  content: string;
}

const SUBSCRIPT_DIGITS: Record<string, string> = {
  '₀': '0',
  '₁': '1',
  '₂': '2',
  '₃': '3',
  '₄': '4',
  '₅': '5',
  '₆': '6',
  '₇': '7',
  '₈': '8',
  '₉': '9',
  'ₐ': 'a',
  'ₑ': 'e',
  'ₕ': 'h',
  'ᵢ': 'i',
  'ⱼ': 'j',
  'ₖ': 'k',
  'ₗ': 'l',
  'ₘ': 'm',
  'ₙ': 'n',
  'ₒ': 'o',
  'ₚ': 'p',
  'ᵣ': 'r',
  'ₛ': 's',
  'ₜ': 't',
  'ᵤ': 'u',
  'ᵥ': 'v',
  'ₓ': 'x',
  '₊': '+',
  '₋': '-',
  '₌': '=',
  '₍': '(',
  '₎': ')',
};

const SUPERSCRIPT_CHARS: Record<string, string> = {
  '⁰': '0',
  '¹': '1',
  '²': '2',
  '³': '3',
  '⁴': '4',
  '⁵': '5',
  '⁶': '6',
  '⁷': '7',
  '⁸': '8',
  '⁹': '9',
  '⁺': '+',
  '⁻': '-',
  '⁼': '=',
  '⁽': '(',
  '⁾': ')',
  'ⁿ': 'n',
  'ⁱ': 'i',
};

const UNICODE_TO_TEX: Record<string, string> = {
  '−': '-',
  '–': '-',
  '—': '-',
  '′': "'",
  '″': "''",
  '±': ' \\pm ',
  '∓': ' \\mp ',
  '×': ' \\times ',
  '·': ' \\cdot ',
  '÷': ' \\div ',
  '≤': ' \\le ',
  '≥': ' \\ge ',
  '≠': ' \\neq ',
  '≈': ' \\approx ',
  '≡': ' \\equiv ',
  '∝': ' \\propto ',
  '→': ' \\to ',
  '⟶': ' \\longrightarrow ',
  '←': ' \\leftarrow ',
  '↔': ' \\leftrightarrow ',
  '⇌': ' \\rightleftharpoons ',
  '⇒': ' \\Rightarrow ',
  '⇔': ' \\Leftrightarrow ',
  '∞': '\\infty',
  '¬': '\\neg ',
  '∩': ' \\cap ',
  '∪': ' \\cup ',
  '∈': ' \\in ',
  '∉': ' \\notin ',
  '⊂': ' \\subset ',
  '⊆': ' \\subseteq ',
  '∀': '\\forall ',
  '∃': '\\exists ',
  '∂': '\\partial ',
  '∇': '\\nabla ',
  '∑': '\\sum ',
  'Σ': '\\sum ',
  '∫': '\\int ',
  '√': '\\sqrt',
  '°': '^{\\circ}',
  'α': '\\alpha',
  'β': '\\beta',
  'γ': '\\gamma',
  'δ': '\\delta',
  'Δ': '\\Delta',
  'ε': '\\varepsilon',
  'ζ': '\\zeta',
  'η': '\\eta',
  'θ': '\\theta',
  'ι': '\\iota',
  'κ': '\\kappa',
  'λ': '\\lambda',
  'μ': '\\mu',
  'ν': '\\nu',
  'ξ': '\\xi',
  'π': '\\pi',
  'ρ': '\\rho',
  'σ': '\\sigma',
  'τ': '\\tau',
  'φ': '\\phi',
  'Φ': '\\Phi',
  'χ': '\\chi',
  'ψ': '\\psi',
  'ω': '\\omega',
  'Ω': '\\Omega',
  '½': '\\frac{1}{2}',
  '⅓': '\\frac{1}{3}',
  '¼': '\\frac{1}{4}',
  '¾': '\\frac{3}{4}',
};

const TEX_TO_UNICODE: Record<string, string> = {
  alpha: 'α',
  beta: 'β',
  gamma: 'γ',
  delta: 'δ',
  Delta: 'Δ',
  epsilon: 'ε',
  varepsilon: 'ε',
  theta: 'θ',
  Theta: 'Θ',
  lambda: 'λ',
  mu: 'μ',
  nu: 'ν',
  xi: 'ξ',
  pi: 'π',
  rho: 'ρ',
  sigma: 'σ',
  Sigma: 'Σ',
  tau: 'τ',
  phi: 'φ',
  Phi: 'Φ',
  chi: 'χ',
  psi: 'ψ',
  omega: 'ω',
  Omega: 'Ω',
  times: '×',
  cdot: '·',
  div: '÷',
  pm: '±',
  mp: '∓',
  le: '≤',
  leq: '≤',
  ge: '≥',
  geq: '≥',
  neq: '≠',
  ne: '≠',
  approx: '≈',
  to: '→',
  rightarrow: '→',
  leftarrow: '←',
  leftrightarrow: '↔',
  rightleftharpoons: '⇌',
  infty: '∞',
  neg: '¬',
  partial: '∂',
  nabla: '∇',
  sum: 'Σ',
  int: '∫',
  sin: 'sin',
  cos: 'cos',
  tan: 'tan',
  log: 'log',
  ln: 'ln',
  lim: 'lim',
};

const NAKED_LATEX_RE =
  /\\(?:d?frac|sqrt|binom|sum|int|prod|lim|vec|bar|hat|text|mathrm|left|right|alpha|beta|gamma|delta|Delta|epsilon|varepsilon|theta|Theta|lambda|Lambda|mu|nu|pi|Pi|rho|sigma|Sigma|tau|phi|Phi|omega|Omega|times|cdot|div|pm|mp|le|leq|ge|geq|neq|ne|approx|equiv|propto|to|rightarrow|leftarrow|leftrightarrow|rightleftharpoons|Rightarrow|Leftrightarrow|infty|neg|partial|nabla|sin|cos|tan|log|ln)\b/;

const BRACED_SCRIPT_RE =
  /(?<!\\)\b(?:d?frac|sqrt|vec|hat|bar|binom)\{[^{}]+\}(?:\{[^{}]+\})?|(?:[A-Za-z0-9)\]}]+|\^\{[^{}]+\}|_\{[^{}]+\})(?:[_^]\{[^{}]+\})+|[A-Za-z0-9)\]]+\^\([^()]+\)|\b[A-Za-z]_[A-Za-z0-9]{1,3}\b|\b(?:sin|cos|tan)\s+(?:theta|alpha|beta|phi|2theta)\b/;

export function recoverCorruptedLatex(raw: string): string {
  if (!raw) return raw;
  return raw
    .replace(/\x0c(?=(rac|orall)(?![a-zA-Z]))/g, '\\f')
    .replace(/\x09(?=(heta|an|imes|extbf|ext|au|o|riangle|herefore)(?![a-zA-Z]))/g, '\\t')
    .replace(/\x0d(?=(ho|ightarrow|ight|angle)(?![a-zA-Z]))/gi, '\\r')
    .replace(/\x08(?=(eta|ar|inom|egin|igcap|igcup|ot)(?![a-zA-Z]))/g, '\\b')
    .replace(/\x0a(?=(eq|abla|u|ot|atural)(?![a-zA-Z]))/g, '\\n');
}

export function collapseDoubleEscapes(raw: string): string {
  if (!raw.includes('\\\\')) return raw;
  return raw
    .replace(/\\\\([a-zA-Z]+)/g, '\\$1')
    .replace(/\\\\([{}()[\],.|&%$#_])/g, '\\$1');
}

export function stripMathDelimiters(raw: string): string {
  const s = raw.trim();
  if (s.length >= 4 && s.startsWith('$$') && s.endsWith('$$')) return s.slice(2, -2).trim();
  if (s.length >= 4 && s.startsWith('\\[') && s.endsWith('\\]')) return s.slice(2, -2).trim();
  if (s.length >= 4 && s.startsWith('\\(') && s.endsWith('\\)')) return s.slice(2, -2).trim();
  if (s.length >= 2 && s.startsWith('$') && s.endsWith('$')) return s.slice(1, -1).trim();
  if (s.length >= 2 && s.startsWith('`') && s.endsWith('`')) return s.slice(1, -1).trim();
  return s;
}

function replaceScriptRuns(input: string, map: Record<string, string>, prefix: '^' | '_'): string {
  let out = '';
  let i = 0;
  while (i < input.length) {
    if (map[input[i]]) {
      let run = '';
      while (i < input.length && map[input[i]]) {
        run += map[input[i]];
        i++;
      }
      out += `${prefix}{${run}}`;
    } else {
      out += input[i];
      i++;
    }
  }
  return out;
}

export function normalizeLatexToTex(raw: string, isStandaloneFormula = false): string {
  let s = collapseDoubleEscapes(recoverCorruptedLatex(raw)).trim();
  if (isStandaloneFormula) {
    s = stripMathDelimiters(s);
  }
  if (!s) return s;

  s = s
    .replace(/(?<!\\)\b(d?frac|sqrt|vec|hat|bar|binom)\{/g, '\\$1{')
    .replace(/\\hat\{i\}/g, '\\hat{\\imath}')
    .replace(/\\hat\{j\}/g, '\\hat{\\jmath}')
    .replace(/\^\(([^()]+)\)/g, '^{$1}');

  s = s.replace(/([A-Za-z0-9])\u0304/g, '\\bar{$1}');
  s = replaceScriptRuns(s, SUBSCRIPT_DIGITS, '_');
  s = replaceScriptRuns(s, SUPERSCRIPT_CHARS, '^');

  if (isStandaloneFormula) {
    s = s
      .replaceAll('DNA Copies', '\\text{DNA Copies}')
      .replaceAll('constant', '\\text{constant}')
      .replaceAll('Metric_Output', '\\text{Metric Output}')
      .replaceAll('Standard_Input', '\\text{Standard Input}')
      .replaceAll('E°cell', 'E^{\\circ}_{\\text{cell}}')
      .replaceAll('E°cathode', 'E^{\\circ}_{\\text{cathode}}')
      .replaceAll('E°anode', 'E^{\\circ}_{\\text{anode}}')
      .replaceAll('pKa', '\\text{p}K_{a}')
      .replace(/\bpH\b/g, '\\text{pH}')
      .replace(/\btheta_c\b/g, '\\theta_{c}');
  }

  let mapped = '';
  for (let i = 0; i < s.length; i++) {
    const ch = s[i];
    const rep = UNICODE_TO_TEX[ch];
    if (rep) {
      const nextCh = i + 1 < s.length ? s[i + 1] : '';
      const needsSpace =
        rep.startsWith('\\') &&
        !rep.endsWith(' ') &&
        !rep.endsWith('}') &&
        Boolean(nextCh) &&
        (/[A-Za-z0-9]/.test(nextCh) || Boolean(UNICODE_TO_TEX[nextCh]));
      mapped += needsSpace ? `${rep} ` : rep;
    } else {
      mapped += ch;
    }
  }
  s = mapped
    .replace(/\+-/g, ' \\pm ')
    .replace(/-\+/g, ' \\mp ')
    .replace(/<=/g, ' \\le ')
    .replace(/>=/g, ' \\ge ')
    .replace(/!=/g, ' \\neq ')
    .replace(/<=>/g, ' \\Leftrightarrow ')
    .replace(/->/g, ' \\to ')
    .replace(/=>/g, ' \\Rightarrow ')
    .replace(/\s*\*\s*/g, ' \\cdot ')
    .replace(/(?<!\\)\b(sin|cos|tan|csc|sec|cot|log|ln|lim|theta|alpha|beta|gamma|lambda|mu|omega|sigma|rho|phi|pi)\b/g, '\\$1')
    .replace(/([_^])(-?[A-Za-z0-9]{2,})/g, '$1{$2}')
    .replace(/([_^])([A-Za-z0-9])(?![A-Za-z0-9{])/g, '$1{$2}');

  return s.replace(/\s{2,}/g, ' ').trim();
}

export function toReadableMathText(raw: string): string {
  let out = collapseDoubleEscapes(recoverCorruptedLatex(raw)).trim();
  out = out
    .replace(/\$\$/g, '')
    .replace(/\\\[|\\\]|\\\(|\\\)/g, '')
    .replace(/(?<!\\)\$([^$]+?)\$/g, '$1')
    .replace(/\\\$/g, '$')
    .replace(/\\left|\\right/g, '')
    .replace(/\\(?:text|mathrm|vec)\{([^{}]*)\}/g, '$1')
    .replace(/\\bar\{([^{}]*)\}/g, '$1\u0304');

  const fracRe = /\\d?frac\{([^{}]+)\}\{([^{}]+)\}/g;
  for (let i = 0; i < 3 && fracRe.test(out); i++) {
    out = out.replace(fracRe, '$1 / $2');
  }
  out = out.replace(/\\sqrt\{([^{}]+)\}/g, (_, inner: string) =>
    inner.length <= 2 ? `√${inner}` : `√(${inner})`
  );
  out = out.replace(/\\([a-zA-Z]+)/g, (_, cmd: string) => TEX_TO_UNICODE[cmd] ?? cmd);
  return out
    .replace(/[{}]/g, '')
    .replace(/\s*\*\s*/g, ' · ')
    .replace(/\s{2,}/g, ' ')
    .trim();
}

function skipBalancedGroup(s: string, openIdx: number, openChar: string, closeChar: string): number {
  let depth = 0;
  for (let i = openIdx; i < s.length; i++) {
    if (s[i] === openChar && (i === 0 || s[i - 1] !== '\\')) depth++;
    else if (s[i] === closeChar && (i === 0 || s[i - 1] !== '\\')) {
      depth--;
      if (depth === 0) return i + 1;
    }
  }
  return openIdx + 1;
}

function consumeLatexCommandSpan(s: string, start: number): number {
  let idx = start + 1;
  while (idx < s.length && /[a-zA-Z]/.test(s[idx])) idx++;
  let consumedArg = true;
  while (consumedArg && idx < s.length) {
    consumedArg = false;
    let probe = idx;
    while (probe < s.length && s[probe] === ' ') probe++;
    if (probe >= s.length) break;
    const ch = s[probe];
    if (ch === '{') {
      idx = skipBalancedGroup(s, probe, '{', '}');
      consumedArg = true;
    } else if (ch === '[') {
      idx = skipBalancedGroup(s, probe, '[', ']');
      consumedArg = true;
    } else if (ch === '^' || ch === '_') {
      idx = probe + 1;
      while (idx < s.length && s[idx] === ' ') idx++;
      if (s[idx] === '{') idx = skipBalancedGroup(s, idx, '{', '}');
      else if (idx < s.length && /[A-Za-z0-9]/.test(s[idx])) idx++;
      consumedArg = true;
    }
  }
  return idx;
}

function appendPlainAndNakedMath(plain: string, out: MathSegment[]): void {
  if (!plain) return;
  let cursor = 0;
  while (cursor < plain.length) {
    const tail = plain.slice(cursor);
    const cmdMatch = NAKED_LATEX_RE.exec(tail);
    const scriptMatch = BRACED_SCRIPT_RE.exec(tail);

    let nextIdx: number | null = null;
    let isCmd = false;
    if (cmdMatch) {
      nextIdx = cursor + cmdMatch.index;
      isCmd = true;
    }
    if (scriptMatch) {
      const sIdx = cursor + scriptMatch.index;
      if (nextIdx === null || sIdx < nextIdx) {
        nextIdx = sIdx;
        isCmd = false;
      }
    }

    if (nextIdx === null) {
      out.push({ type: 'text', content: plain.slice(cursor) });
      break;
    }

    if (nextIdx > cursor) {
      out.push({ type: 'text', content: plain.slice(cursor, nextIdx) });
    }

    if (isCmd) {
      const end = consumeLatexCommandSpan(plain, nextIdx);
      out.push({ type: 'inlineMath', content: plain.slice(nextIdx, end).trim() });
      cursor = end;
    } else if (scriptMatch) {
      const token = scriptMatch[0];
      out.push({ type: 'inlineMath', content: token });
      cursor = nextIdx + token.length;
    }
  }
}

export function tokenizeMathContent(raw: string): MathSegment[] {
  if (!raw) return [];
  const normalized = collapseDoubleEscapes(recoverCorruptedLatex(raw));
  const segments: MathSegment[] = [];
  let textBuf = '';
  let i = 0;

  const flushText = () => {
    if (textBuf) {
      appendPlainAndNakedMath(textBuf, segments);
      textBuf = '';
    }
  };

  const findClosing = (start: number, delim: string): number => {
    let idx = start;
    while (idx < normalized.length) {
      if (normalized.startsWith(delim, idx) && (idx === 0 || normalized[idx - 1] !== '\\')) {
        return idx;
      }
      idx++;
    }
    return -1;
  };

  while (i < normalized.length) {
    const ch = normalized[i];
    if (ch === '\\' && normalized[i + 1] === '$') {
      textBuf += '$';
      i += 2;
      continue;
    }
    if (ch === '$' && normalized[i + 1] === '$') {
      const close = findClosing(i + 2, '$$');
      if (close !== -1) {
        const inner = normalized.slice(i + 2, close).trim();
        if (inner) {
          flushText();
          segments.push({ type: 'blockMath', content: inner });
          i = close + 2;
          continue;
        }
      }
    }
    if (ch === '\\' && normalized[i + 1] === '[') {
      const close = findClosing(i + 2, '\\]');
      if (close !== -1) {
        const inner = normalized.slice(i + 2, close).trim();
        if (inner) {
          flushText();
          segments.push({ type: 'blockMath', content: inner });
          i = close + 2;
          continue;
        }
      }
    }
    if (ch === '\\' && normalized[i + 1] === '(') {
      const close = findClosing(i + 2, '\\)');
      if (close !== -1) {
        const inner = normalized.slice(i + 2, close).trim();
        if (inner) {
          flushText();
          segments.push({ type: 'inlineMath', content: inner });
          i = close + 2;
          continue;
        }
      }
    }
    if (ch === '$') {
      let close = -1;
      for (let idx = i + 1; idx < normalized.length; idx++) {
        if (normalized[idx] === '\n') break;
        if (normalized[idx] === '$' && normalized[idx - 1] !== '\\') {
          if (idx + 1 < normalized.length && normalized[idx + 1] === '$') {
            close = -1;
          } else {
            close = idx;
          }
          break;
        }
      }
      if (close !== -1) {
        const inner = normalized.slice(i + 1, close).trim();
        const precededByDigit = i > 0 && /[0-9]/.test(normalized[i - 1]);
        const currencyStart =
          /^\d[\d,.]*(?:\s+[a-zA-Z]{2,}|$)/.test(inner) &&
          !(/\\[a-zA-Z]+|[\\^_=]/.test(inner) && !/^[\d,.]+\s+.*\\\$/.test(inner));
        if (inner && !precededByDigit && !currencyStart) {
          flushText();
          segments.push({ type: 'inlineMath', content: inner });
          i = close + 1;
          continue;
        }
      }
    }
    if (ch === '`') {
      const close = normalized.indexOf('`', i + 1);
      if (close > i + 1) {
        const inner = normalized.slice(i + 1, close).trim();
        if (
          inner.length <= 96 &&
          (NAKED_LATEX_RE.test(inner) ||
            inner.includes('^{') ||
            inner.includes('_{') ||
            /[=^±∓×·÷≤≥≠→]|\b(?:sin|cos|tan|log)\s*\(/.test(inner))
        ) {
          flushText();
          segments.push({ type: 'inlineMath', content: inner });
          i = close + 1;
          continue;
        }
      }
    }

    textBuf += ch;
    i++;
  }

  flushText();
  return segments;
}
