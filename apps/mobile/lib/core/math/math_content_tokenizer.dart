import 'latex_normalizer.dart';

enum MathSegmentType { text, inlineMath, blockMath }

class MathSegment {
  final MathSegmentType type;
  final String content;

  const MathSegment({required this.type, required this.content});

  bool get isMath =>
      type == MathSegmentType.inlineMath || type == MathSegmentType.blockMath;
}

/// Tokenizes arbitrary prose (unit summaries, exam questions, options, rationales)
/// into ordered plain text, inline TeX math, and block TeX display segments.
class MathContentTokenizer {
  MathContentTokenizer._();

  static final RegExp _nakedLatexCommandRe = RegExp(
    r'\\(?:d?frac|sqrt|binom|sum|int|prod|lim|vec|bar|hat|text|mathrm|left|right|alpha|beta|gamma|delta|Delta|epsilon|varepsilon|theta|Theta|lambda|Lambda|mu|nu|pi|Pi|rho|sigma|Sigma|tau|phi|Phi|omega|Omega|times|cdot|div|pm|mp|le|leq|ge|geq|neq|ne|approx|equiv|propto|to|rightarrow|leftarrow|leftrightarrow|rightleftharpoons|Rightarrow|Leftrightarrow|infty|neg|partial|nabla|sin|cos|tan|log|ln)\b',
  );

  static final RegExp _bracedScriptTokenRe = RegExp(
    r'(?<!\\)\b(?:d?frac|sqrt|vec|hat|bar|binom)\{[^{}]+\}(?:\{[^{}]+\})?|(?:[A-Za-z0-9\)\]\}]+|\^\{[^{}]+\}|_\{[^{}]+\})(?:[\^_]\{[^{}]+\})+|[A-Za-z0-9\)\]]+\^\([^()]+\)|(?<![A-Za-z0-9_])[A-Za-zΔΦεθαβγλμρσωΩ]_[A-Za-z0-9]{1,4}\b|\b(?:sin|cos|tan)\s+(?:theta|alpha|beta|phi|2theta)\b',
  );

  static const Set<String> _mathWords = {
    'sin',
    'cos',
    'tan',
    'csc',
    'sec',
    'cot',
    'log',
    'ln',
    'lim',
    'theta',
    'alpha',
    'beta',
    'gamma',
    'delta',
    'lambda',
    'mu',
    'omega',
    'sigma',
    'rho',
    'phi',
    'pi',
    'constant',
  };

  /// Splits [raw] into ordered [MathSegment] items.
  static List<MathSegment> tokenize(String raw) {
    if (raw.isEmpty) return const [];

    var normalized = LatexNormalizer.recoverCorruptedEscapes(raw);
    normalized = LatexNormalizer.collapseDoubleEscapes(normalized);

    final segments = <MathSegment>[];
    final textBuffer = StringBuffer();
    int i = 0;

    void flushText() {
      if (textBuffer.isNotEmpty) {
        _appendPlainAndNakedMath(textBuffer.toString(), segments);
        textBuffer.clear();
      }
    }

    while (i < normalized.length) {
      final ch = normalized[i];

      // 1. Escaped dollar sign `\$` -> literal `$`
      if (ch == r'\' &&
          i + 1 < normalized.length &&
          normalized[i + 1] == r'$') {
        textBuffer.write(r'$');
        i += 2;
        continue;
      }

      // 2. Display block math `$$ ... $$`
      if (ch == r'$' &&
          i + 1 < normalized.length &&
          normalized[i + 1] == r'$') {
        final closeIdx = _findClosingDelimiter(normalized, i + 2, r'$$');
        if (closeIdx != -1) {
          final inner = normalized.substring(i + 2, closeIdx).trim();
          if (inner.isNotEmpty) {
            flushText();
            segments.add(
              MathSegment(type: MathSegmentType.blockMath, content: inner),
            );
            i = closeIdx + 2;
            continue;
          }
        }
      }

      // 3. Display block math `\[ ... \]`
      if (ch == r'\' && i + 1 < normalized.length && normalized[i + 1] == '[') {
        final closeIdx = _findClosingDelimiter(normalized, i + 2, r'\]');
        if (closeIdx != -1) {
          final inner = normalized.substring(i + 2, closeIdx).trim();
          if (inner.isNotEmpty) {
            flushText();
            segments.add(
              MathSegment(type: MathSegmentType.blockMath, content: inner),
            );
            i = closeIdx + 2;
            continue;
          }
        }
      }

      // 4. Inline math `\( ... \)`
      if (ch == r'\' && i + 1 < normalized.length && normalized[i + 1] == '(') {
        final closeIdx = _findClosingDelimiter(normalized, i + 2, r'\)');
        if (closeIdx != -1) {
          final inner = normalized.substring(i + 2, closeIdx).trim();
          if (inner.isNotEmpty) {
            flushText();
            segments.add(
              MathSegment(type: MathSegmentType.inlineMath, content: inner),
            );
            i = closeIdx + 2;
            continue;
          }
        }
      }

      // 5. Inline math `$ ... $` (currency-safe guard)
      if (ch == r'$') {
        final closeIdx = _findClosingSingleDollar(normalized, i + 1);
        if (closeIdx != -1) {
          final inner = normalized.substring(i + 1, closeIdx).trim();
          if (inner.isNotEmpty &&
              _isPlausibleInlineDollarMath(normalized, i, closeIdx, inner)) {
            flushText();
            segments.add(
              MathSegment(type: MathSegmentType.inlineMath, content: inner),
            );
            i = closeIdx + 1;
            continue;
          }
        }
      }

      // 6. Backtick math span `` `...` `` when contents look mathematical
      if (ch == '`') {
        final closeIdx = normalized.indexOf('`', i + 1);
        if (closeIdx != -1 && closeIdx > i + 1) {
          final inner = normalized.substring(i + 1, closeIdx).trim();
          if (_looksLikeCodeMath(inner)) {
            flushText();
            segments.add(
              MathSegment(type: MathSegmentType.inlineMath, content: inner),
            );
            i = closeIdx + 1;
            continue;
          }
        }
      }

      textBuffer.write(ch);
      i++;
    }

    flushText();
    return _mergeAdjacentTextSegments(segments);
  }

  static int _findClosingDelimiter(String s, int start, String delimiter) {
    int idx = start;
    while (idx < s.length) {
      if (s.startsWith(delimiter, idx) && (idx == 0 || s[idx - 1] != r'\')) {
        return idx;
      }
      idx++;
    }
    return -1;
  }

  static int _findClosingSingleDollar(String s, int start) {
    for (int idx = start; idx < s.length; idx++) {
      final ch = s[idx];
      if (ch == '\n') return -1;
      if (ch == r'$' && s[idx - 1] != r'\') {
        if (idx + 1 < s.length && s[idx + 1] == r'$') {
          return -1;
        }
        return idx;
      }
    }
    return -1;
  }

  /// Prevents treating currency like "$100 to $200" as math, while allowing "$10^{-14}$" or "$x = 5$".
  static bool _isPlausibleInlineDollarMath(
    String full,
    int openIdx,
    int closeIdx,
    String inner,
  ) {
    if (inner.contains('\n')) return false;
    // If preceded by a digit like "5$", ignore.
    if (openIdx > 0 && RegExp(r'[0-9]').hasMatch(full[openIdx - 1])) {
      return false;
    }
    // Pure standalone numeric LaTeX like `$54$`, `$-12$`, `$3.14$` should render as math.
    if (RegExp(r'^[+-]?\d[\d,.]*$').hasMatch(inner)) {
      return true;
    }
    // If starts with digits followed by prose words (e.g. "$100 or \$50"), require math markers inside.
    if (RegExp(r'^\d[\d,.]*\s+[a-zA-Z]{2,}').hasMatch(inner)) {
      return RegExp(r'\\[a-zA-Z]+').hasMatch(inner) ||
          inner.contains('^') ||
          inner.contains('_') ||
          inner.contains('=');
    }
    return true;
  }

  static bool _looksLikeCodeMath(String inner) {
    if (inner.length > 96) return false;
    if (_nakedLatexCommandRe.hasMatch(inner)) return true;
    if (inner.contains('^{') || inner.contains('_{')) return true;
    return RegExp(
      r'[=^]|±|∓|×|·|÷|≤|≥|≠|→|\b(?:sin|cos|tan|log)\s*\(',
    ).hasMatch(inner);
  }

  /// Scans plain prose for unwrapped equations (`v_av = ΔS / Δt = ...`),
  /// unwrapped LaTeX commands (`\frac{1}{2}`, `hat{i}`, `vec{A}`), or script tokens.
  static void _appendPlainAndNakedMath(String plain, List<MathSegment> out) {
    if (plain.isEmpty) return;

    int cursor = 0;
    while (cursor < plain.length) {
      final tail = plain.substring(cursor);
      final eqSpan = _findNextInlineEquation(plain, cursor);
      final cmdMatch = _nakedLatexCommandRe.firstMatch(tail);
      final scriptMatch = _bracedScriptTokenRe.firstMatch(tail);

      int? nextIdx;
      String kind = '';

      if (eqSpan != null) {
        nextIdx = eqSpan.$1;
        kind = 'eq';
      }
      if (cmdMatch != null) {
        final cIdx = cursor + cmdMatch.start;
        if (nextIdx == null || cIdx < nextIdx) {
          nextIdx = cIdx;
          kind = 'cmd';
        }
      }
      if (scriptMatch != null) {
        final sIdx = cursor + scriptMatch.start;
        if (nextIdx == null || sIdx < nextIdx) {
          nextIdx = sIdx;
          kind = 'script';
        }
      }

      if (nextIdx == null) {
        out.add(
          MathSegment(
            type: MathSegmentType.text,
            content: plain.substring(cursor),
          ),
        );
        break;
      }

      if (nextIdx > cursor) {
        out.add(
          MathSegment(
            type: MathSegmentType.text,
            content: plain.substring(cursor, nextIdx),
          ),
        );
      }

      if (kind == 'eq') {
        final token = plain.substring(eqSpan!.$1, eqSpan.$2).trim();
        out.add(MathSegment(type: MathSegmentType.inlineMath, content: token));
        cursor = eqSpan.$2;
      } else if (kind == 'cmd') {
        final end = _consumeLatexCommandSpan(plain, nextIdx);
        final token = plain.substring(nextIdx, end).trim();
        out.add(MathSegment(type: MathSegmentType.inlineMath, content: token));
        cursor = end;
      } else {
        final matchLen = scriptMatch!.end - scriptMatch.start;
        final rawToken = plain.substring(nextIdx, nextIdx + matchLen);
        out.add(MathSegment(type: MathSegmentType.inlineMath, content: rawToken));
        cursor = nextIdx + matchLen;
      }
    }
  }

  /// Finds the next plausible unwrapped inline `LHS = RHS` physics/math equation.
  static (int, int)? _findNextInlineEquation(String s, int fromIndex) {
    int searchIdx = fromIndex;
    while (searchIdx < s.length) {
      final eqIdx = s.indexOf('=', searchIdx);
      if (eqIdx == -1) return null;

      // Skip comparison operators `<=`, `>=`, `!=`, `==`, `=>`
      if (eqIdx > 0 &&
          (s[eqIdx - 1] == '<' ||
              s[eqIdx - 1] == '>' ||
              s[eqIdx - 1] == '!' ||
              s[eqIdx - 1] == '=')) {
        searchIdx = eqIdx + 1;
        continue;
      }
      if (eqIdx + 1 < s.length &&
          (s[eqIdx + 1] == '=' || s[eqIdx + 1] == '>')) {
        searchIdx = eqIdx + 2;
        continue;
      }

      // Walk backward token-by-token from `eqIdx` to find equation LHS start
      final lhsStart = _scanEquationLhsStart(s, eqIdx, fromIndex);
      final rhsEnd = _scanEquationRhsEnd(s, eqIdx + 1);

      final lhs = s.substring(lhsStart, eqIdx).trim();
      final rhs = s.substring(eqIdx + 1, rhsEnd).trim();
      final full = s.substring(lhsStart, rhsEnd).trim();

      if (lhs.isNotEmpty &&
          rhs.isNotEmpty &&
          _isPlausibleEquation(lhs, rhs, full)) {
        return (lhsStart, rhsEnd);
      }

      searchIdx = eqIdx + 1;
    }
    return null;
  }

  static int _scanEquationLhsStart(String s, int eqIdx, int minBound) {
    int pos = eqIdx;
    int braceDepth = 0;

    // First skip trailing spaces before `=`
    while (pos > minBound && s[pos - 1] == ' ') {
      pos--;
    }

    int candidateStart = pos;
    while (pos > minBound) {
      final ch = s[pos - 1];
      if (ch == ')' || ch == '}' || ch == ']') {
        braceDepth++;
        pos--;
        candidateStart = pos;
        continue;
      }
      if (ch == '(' || ch == '{' || ch == '[') {
        if (braceDepth > 0) {
          braceDepth--;
          pos--;
          candidateStart = pos;
          continue;
        }
        break;
      }
      if (braceDepth > 0) {
        pos--;
        candidateStart = pos;
        continue;
      }
      if (ch == ':' || ch == ';' || ch == ',' || ch == '\n') {
        break;
      }
      if (ch == ' ') {
        // Peek the word/token just before this space to see if it's part of LHS math
        int probe = pos - 1;
        while (probe > minBound && s[probe - 1] == ' ') {
          probe--;
        }
        int tokStart = probe;
        while (tokStart > minBound &&
            s[tokStart - 1] != ' ' &&
            s[tokStart - 1] != ':' &&
            s[tokStart - 1] != ';' &&
            s[tokStart - 1] != ',') {
          tokStart--;
        }
        final tok = s.substring(tokStart, probe);
        if (_isMathOperandOrOp(tok)) {
          pos = tokStart;
          candidateStart = pos;
          continue;
        }
        break;
      }
      pos--;
      candidateStart = pos;
    }

    while (candidateStart < eqIdx && s[candidateStart] == ' ') {
      candidateStart++;
    }
    return candidateStart;
  }

  static int _scanEquationRhsEnd(String s, int afterEq) {
    int pos = afterEq;
    int parenDepth = 0;
    int lastValidEnd = afterEq;

    while (pos < s.length) {
      final ch = s[pos];
      if (ch == '(' || ch == '[' || ch == '{') {
        parenDepth++;
        pos++;
        lastValidEnd = pos;
        continue;
      }
      if (ch == ')' || ch == ']' || ch == '}') {
        if (parenDepth > 0) {
          parenDepth--;
          pos++;
          lastValidEnd = pos;
          continue;
        }
        break;
      }
      if (parenDepth > 0) {
        pos++;
        lastValidEnd = pos;
        continue;
      }
      if (ch == ',' || ch == ';' || ch == '\n') {
        break;
      }
      if (ch == '.' && (pos + 1 >= s.length || s[pos + 1] == ' ')) {
        break;
      }
      if (ch == ' ') {
        int probe = pos + 1;
        while (probe < s.length && s[probe] == ' ') {
          probe++;
        }
        if (probe >= s.length) break;

        // Read next token up to whitespace or punctuation
        int tokEnd = probe;
        while (tokEnd < s.length &&
            s[tokEnd] != ' ' &&
            s[tokEnd] != ',' &&
            s[tokEnd] != ';') {
          if (s[tokEnd] == '.' &&
              (tokEnd + 1 >= s.length || s[tokEnd + 1] == ' ')) {
            break;
          }
          tokEnd++;
        }
        final nextTok = s.substring(probe, tokEnd);
        if (nextTok.isEmpty) break;

        // If nextTok ends in `)`, include balanced `)` or evaluate token root
        final nextClean = nextTok.replaceAll(RegExp(r'^[(\[]+|[)\]]+$'), '');
        if (_isMathOperandOrOp(nextTok) || _isMathOperandOrOp(nextClean)) {
          pos = tokEnd;
          // Track paren depth changes inside token
          for (int k = probe; k < tokEnd; k++) {
            if (s[k] == '(' || s[k] == '[' || s[k] == '{') parenDepth++;
            if ((s[k] == ')' || s[k] == ']' || s[k] == '}') && parenDepth > 0) {
              parenDepth--;
            }
          }
          lastValidEnd = pos;
          continue;
        }
        break;
      }
      pos++;
      lastValidEnd = pos;
    }

    while (lastValidEnd > afterEq && s[lastValidEnd - 1] == ' ') {
      lastValidEnd--;
    }
    return lastValidEnd;
  }

  static bool _isMathOperandOrOp(String tok) {
    if (tok.isEmpty) return false;
    if (const {'=', '+', '-', '*', '/', '·', '×', '÷', '±', '∓', '|'}.contains(tok)) {
      return true;
    }
    if (tok.contains('_') || tok.contains('^') || tok.contains('\\')) {
      return true;
    }
    if (RegExp(r'^[+-]?\d+(?:\.\d+)?$').hasMatch(tok)) {
      return true;
    }
    if (RegExp(r'^[+-]?[A-Za-zΔΦεθαβγλμρσωΩ][A-Za-z0-9ΔΦεθαβγλμρσωΩ′°]{0,2}$')
        .hasMatch(tok)) {
      // Reject common English 2-letter prepositions/conjunctions as standalone prose tokens
      final lower = tok.toLowerCase();
      if (const {'is', 'of', 'in', 'to', 'at', 'by', 'or', 'as', 'if', 'on', 'an', 'we', 'it'}
          .contains(lower)) {
        return false;
      }
      return true;
    }
    if (_mathWords.contains(tok.toLowerCase())) {
      return true;
    }
    if (tok.contains('/') || tok.contains('*') || tok.contains('·') || tok.contains('(')) {
      return !RegExp(r'\b(?:and|the|with|from|for|that|this)\b', caseSensitive: false)
          .hasMatch(tok);
    }
    return false;
  }

  static bool _isPlausibleEquation(String lhs, String rhs, String full) {
    final hasMathCue = full.contains('_') ||
        full.contains('^') ||
        full.contains('/') ||
        full.contains('*') ||
        full.contains('·') ||
        full.contains('×') ||
        full.contains('±') ||
        full.contains('(') ||
        full.contains(r'\') ||
        RegExp(r'[ΔΦεθαβγλμρσωΩ]').hasMatch(full) ||
        RegExp(r'\d').hasMatch(rhs);
    if (!hasMathCue) return false;

    // Avoid catching prose abbreviations like "e.g. = ..."
    if (lhs.length > 24 && !lhs.contains('_') && !lhs.contains('(')) {
      return false;
    }
    return true;
  }

  /// Consumes a TeX command and any chained `^{...}` / `_{...}` / `{...}` / `[...]` args,
  /// e.g. `\frac{a}{b}`, `\sum_{i=1}^{n}`, `\sqrt[3]{27}`, or `\theta_c`.
  static int _consumeLatexCommandSpan(String s, int start) {
    int idx = start + 1; // skip `\`
    while (idx < s.length && RegExp(r'[a-zA-Z]').hasMatch(s[idx])) {
      idx++;
    }

    // Consume optional spaces & chained `[...]`, `{...}`, `_{...}`, `^{...}`
    bool consumedArg = true;
    while (consumedArg && idx < s.length) {
      consumedArg = false;
      int probe = idx;
      while (probe < s.length && s[probe] == ' ') {
        probe++;
      }
      if (probe >= s.length) break;

      final ch = s[probe];
      if (ch == '{') {
        idx = _skipBalancedGroup(s, probe, '{', '}');
        consumedArg = true;
      } else if (ch == '[') {
        idx = _skipBalancedGroup(s, probe, '[', ']');
        consumedArg = true;
      } else if (ch == '^' || ch == '_') {
        idx = probe + 1;
        while (idx < s.length && s[idx] == ' ') {
          idx++;
        }
        if (idx < s.length && s[idx] == '{') {
          idx = _skipBalancedGroup(s, idx, '{', '}');
        } else if (idx < s.length && RegExp(r'[A-Za-z0-9]').hasMatch(s[idx])) {
          idx++;
        }
        consumedArg = true;
      }
    }

    return idx;
  }

  static int _skipBalancedGroup(
    String s,
    int openIdx,
    String openChar,
    String closeChar,
  ) {
    int depth = 0;
    for (int i = openIdx; i < s.length; i++) {
      if (s[i] == openChar && (i == 0 || s[i - 1] != r'\')) {
        depth++;
      } else if (s[i] == closeChar && (i == 0 || s[i - 1] != r'\')) {
        depth--;
        if (depth == 0) return i + 1;
      }
    }
    return openIdx + 1;
  }

  static List<MathSegment> _mergeAdjacentTextSegments(List<MathSegment> list) {
    if (list.isEmpty) return list;
    final merged = <MathSegment>[];
    for (final seg in list) {
      if (merged.isNotEmpty &&
          merged.last.type == MathSegmentType.text &&
          seg.type == MathSegmentType.text) {
        merged[merged.length - 1] = MathSegment(
          type: MathSegmentType.text,
          content: merged.last.content + seg.content,
        );
      } else {
        merged.add(seg);
      }
    }
    return merged;
  }
}
