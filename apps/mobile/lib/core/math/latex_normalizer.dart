/// Utilities for recovering corrupted LaTeX strings, translating ASCII/Unicode
/// scientific notation to valid TeX, and formatting readable plain-text fallbacks.
class LatexNormalizer {
  LatexNormalizer._();

  static const Map<String, String> _subscriptDigits = {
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

  static const Map<String, String> _superscriptChars = {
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
    'ᵃ': 'a',
    'ᵇ': 'b',
    'ᶜ': 'c',
    'ᵈ': 'd',
    'ᵉ': 'e',
    'ᶠ': 'f',
    'ᵍ': 'g',
    'ʰ': 'h',
    'ʲ': 'j',
    'ᵏ': 'k',
    'ˡ': 'l',
    'ᵐ': 'm',
    'ᵒ': 'o',
    'ᵖ': 'p',
    'ʳ': 'r',
    'ˢ': 's',
    'ᵗ': 't',
    'ᵘ': 'u',
    'ᵛ': 'v',
    'ʷ': 'w',
    'ˣ': 'x',
    'ʸ': 'y',
    'ᶻ': 'z',
  };

  static const Map<String, String> _unicodeToTex = {
    '−': '-',
    '–': '-',
    '—': '-',
    '′': "'",
    '″': "''",
    '±': r' \pm ',
    '∓': r' \mp ',
    '×': r' \times ',
    '·': r' \cdot ',
    '÷': r' \div ',
    '≤': r' \le ',
    '≥': r' \ge ',
    '≠': r' \neq ',
    '≈': r' \approx ',
    '≡': r' \equiv ',
    '∝': r' \propto ',
    '→': r' \to ',
    '⟶': r' \longrightarrow ',
    '←': r' \leftarrow ',
    '↔': r' \leftrightarrow ',
    '⇌': r' \rightleftharpoons ',
    '⇒': r' \Rightarrow ',
    '⇔': r' \Leftrightarrow ',
    '∞': r'\infty',
    '¬': r'\neg ',
    '∩': r' \cap ',
    '∪': r' \cup ',
    '∈': r' \in ',
    '∉': r' \notin ',
    '⊂': r' \subset ',
    '⊆': r' \subseteq ',
    '∀': r'\forall ',
    '∃': r'\exists ',
    '∂': r'\partial ',
    '∇': r'\nabla ',
    '∑': r'\sum ',
    'Σ': r'\sum ',
    '∫': r'\int ',
    '√': r'\sqrt',
    '°': r'^{\circ}',
    'α': r'\alpha',
    'β': r'\beta',
    'γ': r'\gamma',
    'δ': r'\delta',
    'Δ': r'\Delta',
    'ε': r'\varepsilon',
    'ζ': r'\zeta',
    'η': r'\eta',
    'θ': r'\theta',
    'ι': r'\iota',
    'κ': r'\kappa',
    'λ': r'\lambda',
    'μ': r'\mu',
    'ν': r'\nu',
    'ξ': r'\xi',
    'π': r'\pi',
    'ρ': r'\rho',
    'σ': r'\sigma',
    'τ': r'\tau',
    'υ': r'\upsilon',
    'φ': r'\phi',
    'Φ': r'\Phi',
    'χ': r'\chi',
    'ψ': r'\psi',
    'ω': r'\omega',
    'Ω': r'\Omega',
    '½': r'\frac{1}{2}',
    '⅓': r'\frac{1}{3}',
    '¼': r'\frac{1}{4}',
    '¾': r'\frac{3}{4}',
    'ℏ': r'\hbar',
    'ℓ': r'\ell',
  };

  static const Map<String, String> _texSymbolToUnicode = {
    'alpha': 'α',
    'beta': 'β',
    'gamma': 'γ',
    'delta': 'δ',
    'Delta': 'Δ',
    'epsilon': 'ε',
    'varepsilon': 'ε',
    'zeta': 'ζ',
    'eta': 'η',
    'theta': 'θ',
    'Theta': 'Θ',
    'kappa': 'κ',
    'lambda': 'λ',
    'Lambda': 'Λ',
    'mu': 'μ',
    'nu': 'ν',
    'xi': 'ξ',
    'pi': 'π',
    'Pi': 'Π',
    'rho': 'ρ',
    'sigma': 'σ',
    'Sigma': 'Σ',
    'tau': 'τ',
    'phi': 'φ',
    'Phi': 'Φ',
    'varphi': 'φ',
    'chi': 'χ',
    'psi': 'ψ',
    'omega': 'ω',
    'Omega': 'Ω',
    'times': '×',
    'cdot': '·',
    'div': '÷',
    'pm': '±',
    'mp': '∓',
    'le': '≤',
    'leq': '≤',
    'ge': '≥',
    'geq': '≥',
    'neq': '≠',
    'ne': '≠',
    'approx': '≈',
    'equiv': '≡',
    'propto': '∝',
    'to': '→',
    'rightarrow': '→',
    'leftarrow': '←',
    'leftrightarrow': '↔',
    'rightleftharpoons': '⇌',
    'Rightarrow': '⇒',
    'Leftrightarrow': '⇔',
    'infty': '∞',
    'neg': '¬',
    'partial': '∂',
    'nabla': '∇',
    'sum': 'Σ',
    'int': '∫',
    'prod': '∏',
    'cap': '∩',
    'cup': '∪',
    'in': '∈',
    'notin': '∉',
    'subset': '⊂',
    'subseteq': '⊆',
    'forall': '∀',
    'exists': '∃',
    'circ': '°',
    'degree': '°',
    'sin': 'sin',
    'cos': 'cos',
    'tan': 'tan',
    'csc': 'csc',
    'sec': 'sec',
    'cot': 'cot',
    'log': 'log',
    'ln': 'ln',
    'lim': 'lim',
    'quad': ' ',
    'qquad': '  ',
  };

  /// Repairs ASCII control characters left behind when JSON parsers interpret
  /// unescaped `\f`, `\t`, `\r`, `\b`, or `\n` inside LLM-generated LaTeX strings.
  static String recoverCorruptedEscapes(String raw) {
    if (raw.isEmpty) return raw;
    var out = raw;
    out = out.replaceAllMapped(RegExp(r'\x0c(?=(rac|orall)(?![a-zA-Z]))'), (_) => r'\f');
    out = out.replaceAllMapped(
      RegExp(r'\x09(?=(heta|an|imes|extbf|ext|au|o|riangle|herefore)(?![a-zA-Z]))'),
      (_) => r'\t',
    );
    out = out.replaceAllMapped(
      RegExp(r'\x0d(?=(ho|ightarrow|ight|angle)(?![a-zA-Z]))', caseSensitive: false),
      (_) => r'\r',
    );
    out = out.replaceAllMapped(
      RegExp(r'\x08(?=(eta|ar|inom|egin|igcap|igcup|ot)(?![a-zA-Z]))'),
      (_) => r'\b',
    );
    out = out.replaceAllMapped(
      RegExp(r'\x0a(?=(eq|abla|u|ot|atural)(?![a-zA-Z]))'),
      (_) => r'\n',
    );
    return out;
  }

  /// Collapses literal double backslashes (`\\frac` -> `\frac`) without
  /// breaking TeX line breaks `\\ ` inside multi-line environments.
  static String collapseDoubleEscapes(String raw) {
    if (!raw.contains(r'\\')) return raw;
    return raw
        .replaceAllMapped(RegExp(r'\\\\([a-zA-Z]+)'), (m) => '\\${m[1]}')
        .replaceAllMapped(
          RegExp(r'\\\\([\{\}\(\)\[\],\.|&%$#_])'),
          (m) => '\\${m[1]}',
        );
  }

  /// Strips outer `$`, `$$`, `\( ... \)`, `\[ ... \]`, or backticks around a math expression.
  static String stripMathDelimiters(String raw) {
    var trimmed = raw.trim();
    if (trimmed.length >= 4 &&
        trimmed.startsWith(r'$$') &&
        trimmed.endsWith(r'$$')) {
      return trimmed.substring(2, trimmed.length - 2).trim();
    }
    if (trimmed.length >= 4 &&
        trimmed.startsWith(r'\[') &&
        trimmed.endsWith(r'\]')) {
      return trimmed.substring(2, trimmed.length - 2).trim();
    }
    if (trimmed.length >= 4 &&
        trimmed.startsWith(r'\(') &&
        trimmed.endsWith(r'\)')) {
      return trimmed.substring(2, trimmed.length - 2).trim();
    }
    if (trimmed.length >= 2 &&
        trimmed.startsWith(r'$') &&
        trimmed.endsWith(r'$')) {
      return trimmed.substring(1, trimmed.length - 1).trim();
    }
    if (trimmed.length >= 2 &&
        trimmed.startsWith('`') &&
        trimmed.endsWith('`')) {
      return trimmed.substring(1, trimmed.length - 1).trim();
    }
    return trimmed;
  }

  /// Normalizes any LaTeX or Unicode/ASCII equation string into valid KaTeX/TeX
  /// suitable for rendering inside `Math.tex(...)`.
  static String toTex(String raw, {bool isStandaloneFormula = false}) {
    var s = recoverCorruptedEscapes(raw);
    s = collapseDoubleEscapes(s).trim();
    if (isStandaloneFormula) {
      s = stripMathDelimiters(s);
    }
    if (s.isEmpty) return s;

    // Promote unbackslashed TeX-like calls (`vec{A}`, `hat{i}`, `bar{x}`, `sqrt{2}`, `frac{a}{b}`)
    s = s.replaceAllMapped(
      RegExp(r'(?<!\\)\b(d?frac|sqrt|vec|hat|bar|binom)\{'),
      (m) => '\\${m[1]}{',
    );
    // Dotless i/j under hat (`\hat{i}` -> `\hat{\imath}`, `\hat{j}` -> `\hat{\jmath}`)
    s = s
        .replaceAll(r'\hat{i}', r'\hat{\imath}')
        .replaceAll(r'\hat{j}', r'\hat{\jmath}');

    // Promote parenthesized exponents: `10^(12)` -> `10^{12}`, `10^(-12)` -> `10^{-12}`
    s = s.replaceAllMapped(
      RegExp(r'\^\(([^()]+)\)'),
      (m) => '^{${m[1]}}',
    );

    // Handle combining macron (e.g. x̄ -> \bar{x}) before character map
    s = s.replaceAllMapped(
      RegExp(r'([A-Za-z0-9])\u0304'),
      (m) => '\\bar{${m[1]}}',
    );

    // Convert contiguous Unicode subscript runs: x₁₂ -> x_{12}
    s = _replaceScriptRuns(s, _subscriptDigits, '_');
    // Convert contiguous Unicode superscript runs: v₀² or 10⁻¹⁴ -> ^{...}
    s = _replaceScriptRuns(s, _superscriptChars, '^');

    // Known compound science tokens in standalone formulas
    if (isStandaloneFormula) {
      s = s
          .replaceAll('DNA Copies', r'\text{DNA Copies}')
          .replaceAll('constant', r'\text{constant}')
          .replaceAll('Metric_Output', r'\text{Metric Output}')
          .replaceAll('Standard_Input', r'\text{Standard Input}')
          .replaceAll('E°cell', r'E^{\circ}_{\text{cell}}')
          .replaceAll('E°cathode', r'E^{\circ}_{\text{cathode}}')
          .replaceAll('E°anode', r'E^{\circ}_{\text{anode}}')
          .replaceAll('pKa', r'\text{p}K_{a}')
          .replaceAll(RegExp(r'\bpH\b'), r'\text{pH}')
          .replaceAll(RegExp(r'\btheta_c\b'), r'\theta_{c}')
          .replaceAll(RegExp(r'\bIC\b'), 'I_{C}')
          .replaceAll(RegExp(r'\bIB\b'), 'I_{B}')
          .replaceAll(RegExp(r'\bIE\b'), 'I_{E}')
          .replaceAll(RegExp(r'\bnCr\b'), '{}_{n}C_{r}')
          .replaceAll(RegExp(r'\bnPr\b'), '{}_{n}P_{r}');
    }

    // Replace remaining Unicode symbols outside already-formed commands
    final buffer = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final ch = s[i];
      final replacement = _unicodeToTex[ch];
      if (replacement != null) {
        final needsTrailingSpace =
            replacement.startsWith(r'\') &&
            !replacement.endsWith(' ') &&
            !replacement.endsWith('}') &&
            i + 1 < s.length &&
            (RegExp(r'[A-Za-z0-9]').hasMatch(s[i + 1]) ||
                _unicodeToTex.containsKey(s[i + 1]));
        buffer.write(needsTrailingSpace ? '$replacement ' : replacement);
      } else {
        buffer.write(ch);
      }
    }
    s = buffer.toString();

    // ASCII operators inside formulas/math segments
    s = s
        .replaceAll('+-', r' \pm ')
        .replaceAll('-+', r' \mp ')
        .replaceAll('<=', r' \le ')
        .replaceAll('>=', r' \ge ')
        .replaceAll('!=', r' \neq ')
        .replaceAll('<=>', r' \Leftrightarrow ')
        .replaceAll('->', r' \to ')
        .replaceAll('=>', r' \Rightarrow ');

    // Format bare asterisk multiplication nicely
    s = s.replaceAllMapped(RegExp(r'\s*\*\s*'), (_) => r' \cdot ');

    // Format standard trig/log operators and bare Greek names when not already prefixed by backslash
    s = s.replaceAllMapped(
      RegExp(r'(?<!\\)\b(sin|cos|tan|csc|sec|cot|log|ln|lim|theta|alpha|beta|gamma|lambda|mu|omega|sigma|rho|phi|pi)\b'),
      (m) => '\\${m[1]}',
    );

    // Multi-letter descriptive subscripts -> upright \text{...} (e.g. v_av -> v_{\text{av}})
    s = s.replaceAllMapped(
      RegExp(r'_(?:\{)?(av|max|min|net|eff|rms|tot|cell|cathode|anode|int|ext|obs)(?:\})?(?![A-Za-z0-9])'),
      (m) => '_{\\text{${m[1]}}}',
    );

    // Normalize remaining single-token subscripts & superscripts without braces: n_1 -> n_{1}, 10^-14 -> 10^{-14}
    s = s.replaceAllMapped(
      RegExp(r'([_^])(-?[A-Za-z0-9]{2,})'),
      (m) => '${m[1]}{${m[2]}}',
    );
    s = s.replaceAllMapped(
      RegExp(r'([_^])([A-Za-z0-9])(?![A-Za-z0-9{])'),
      (m) => '${m[1]}{${m[2]}}',
    );

    if (isStandaloneFormula) {
      s = _formatStandaloneConditionSuffix(s);
    }
    if (isStandaloneFormula || s.contains('=')) {
      s = _promoteAsciiFractionsIfNeeded(s);
    }

    return s.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
  }

  /// Replaces contiguous Unicode subscript/superscript runs with TeX `_{...}` / `^{...}`.
  static String _replaceScriptRuns(
    String input,
    Map<String, String> glyphMap,
    String prefix,
  ) {
    final out = StringBuffer();
    int i = 0;
    while (i < input.length) {
      final ch = input[i];
      if (glyphMap.containsKey(ch)) {
        final run = StringBuffer();
        while (i < input.length && glyphMap.containsKey(input[i])) {
          run.write(glyphMap[input[i]]);
          i++;
        }
        out.write('$prefix{${run.toString()}}');
      } else {
        out.write(ch);
        i++;
      }
    }
    return out.toString();
  }

  /// Formats trailing prose conditions inside standalone formulas like
  /// `Z = c₁x + c₂y  (evaluated at corner vertices)` -> readable `\;\text{...}`.
  static String _formatStandaloneConditionSuffix(String tex) {
    final suffixMatch = RegExp(
      r'\s{2,}(\([^()]*(?:[a-zA-Z]{3,}\s+[a-zA-Z]{2,})[^()]*\))$',
    ).firstMatch(tex);
    if (suffixMatch != null) {
      final prefix = tex.substring(0, suffixMatch.start).trimRight();
      final cond = suffixMatch.group(1)!;
      return '$prefix \\; \\text{$cond}';
    }
    return tex;
  }

  /// Promotes unambiguous `/` divisions in standalone formulas without existing `\frac`
  /// into stacked `\frac{num}{den}` fractions.
  static String _promoteAsciiFractionsIfNeeded(String tex) {
    if (tex.contains(r'\frac') || !tex.contains('/')) {
      return tex;
    }

    // Split on top-level condition separators (e.g. `,` or `|`) and lift per clause
    final clauses = _splitTopLevel(tex, const {',', '|'});
    if (clauses.length > 1) {
      return clauses
          .map((c) {
            final sep = c.separator;
            final body = _promoteClauseFraction(c.text.trim());
            return sep == '|' ? ' \\;\\mid\\; $body' : '$sep $body';
          })
          .join()
          .replaceFirst(RegExp(r'^[\s,\\;|]+'), '');
    }

    return _promoteClauseFraction(tex);
  }

  static String _promoteClauseFraction(String clause) {
    // Handle `lhs = rhs` or standalone expression
    final eqIdx = clause.indexOf('=');
    if (eqIdx != -1) {
      final lhs = _promotePartFractions(clause.substring(0, eqIdx).trim());
      final rhs = clause.substring(eqIdx + 1).trim();
      final rhsChains = _splitTopLevel(rhs, const {'='});
      if (rhsChains.length > 1) {
        final converted = rhsChains
            .map((part) => _promotePartFractions(part.text.trim()))
            .join(' = ');
        return '$lhs = $converted';
      }
      return '$lhs = ${_promotePartFractions(rhs)}';
    }
    return _promotePartFractions(clause);
  }

  /// Promotes both top-level divisions (`a / b`) and parenthesized divisions
  /// like `-N (\Delta \Phi_{B} / \Delta t)` into stacked `\frac{...}{...}`.
  static String _promotePartFractions(String expr) {
    final top = _replaceSingleTopLevelSlash(expr);
    if (top != expr) return top;

    // Inspect balanced parenthesized groups that contain a single `/`
    final out = StringBuffer();
    int i = 0;
    while (i < expr.length) {
      if (expr[i] == '(') {
        final closeIdx = _findMatchingParen(expr, i);
        if (closeIdx != -1) {
          final inner = expr.substring(i + 1, closeIdx);
          final promoted = _replaceSingleTopLevelSlash(inner);
          if (promoted != inner) {
            out.write('\\left($promoted\\right)');
            i = closeIdx + 1;
            continue;
          }
        }
      }
      out.write(expr[i]);
      i++;
    }
    return out.toString();
  }

  static int _findMatchingParen(String s, int openIdx) {
    int depth = 0;
    for (int i = openIdx; i < s.length; i++) {
      if (s[i] == '(') depth++;
      if (s[i] == ')') {
        depth--;
        if (depth == 0) return i;
      }
    }
    return -1;
  }

  static String _replaceSingleTopLevelSlash(String expr) {
    // Do not transform bracketed expressions or expressions with multiple slashes unless simple `A / B`
    int depth = 0;
    int slashIdx = -1;
    int slashCount = 0;

    for (int i = 0; i < expr.length; i++) {
      final ch = expr[i];
      if (ch == '(' || ch == '[' || ch == '{') {
        depth++;
      } else if (ch == ')' || ch == ']' || ch == '}') {
        if (depth > 0) depth--;
      } else if (ch == '/' && depth == 0) {
        slashIdx = i;
        slashCount++;
      }
    }

    if (slashCount != 1 || slashIdx <= 0 || slashIdx >= expr.length - 1) {
      return expr;
    }

    // Split around `+`, `-`, `±`, `∓` only if `/` isn't mixed loosely unless wrapped in parens
    final leftRaw = expr.substring(0, slashIdx).trim();
    final rightRaw = expr.substring(slashIdx + 1).trim();

    // Check if there's an additive prefix before the numerator, e.g. `pKa + log([A-]/[HA])` or `A / B + C`
    if (_hasTopLevelAdditiveOp(leftRaw) || _hasTopLevelAdditiveOp(rightRaw)) {
      return expr;
    }

    final numClean = _unwrapOuterParens(leftRaw);
    final denClean = _unwrapOuterParens(rightRaw);

    if (numClean.isEmpty || denClean.isEmpty) return expr;
    return '\\frac{$numClean}{$denClean}';
  }

  static bool _hasTopLevelAdditiveOp(String s) {
    int depth = 0;
    for (int i = 0; i < s.length; i++) {
      final ch = s[i];
      if (ch == '(' || ch == '[' || ch == '{') {
        depth++;
      } else if (ch == ')' || ch == ']' || ch == '}') {
        if (depth > 0) depth--;
      } else if (depth == 0 && (ch == '+' || ch == '-')) {
        if (i > 0 && s[i - 1] != '^' && s[i - 1] != '_') {
          return true;
        }
      }
    }
    return false;
  }

  static String _unwrapOuterParens(String s) {
    final trimmed = s.trim();
    if (trimmed.length >= 2 &&
        trimmed.startsWith('(') &&
        trimmed.endsWith(')')) {
      int depth = 0;
      for (int i = 0; i < trimmed.length; i++) {
        if (trimmed[i] == '(') depth++;
        if (trimmed[i] == ')') depth--;
        if (depth == 0 && i < trimmed.length - 1) {
          return trimmed;
        }
      }
      return trimmed.substring(1, trimmed.length - 1).trim();
    }
    return trimmed;
  }

  static List<_SplitPart> _splitTopLevel(String s, Set<String> delimiters) {
    final result = <_SplitPart>[];
    int depth = 0;
    int start = 0;
    String prevSep = '';

    for (int i = 0; i < s.length; i++) {
      final ch = s[i];
      if (ch == '(' || ch == '[' || ch == '{') {
        depth++;
      } else if (ch == ')' || ch == ']' || ch == '}') {
        if (depth > 0) depth--;
      } else if (depth == 0 && delimiters.contains(ch)) {
        result.add(_SplitPart(prevSep, s.substring(start, i)));
        prevSep = ch;
        start = i + 1;
      }
    }
    result.add(_SplitPart(prevSep, s.substring(start)));
    return result;
  }

  /// Converts raw LaTeX or ASCII expressions into readable Unicode math text
  /// for clipboard export, accessibility labels, and fallback rendering.
  static String toReadableFallback(String raw) {
    var out = recoverCorruptedEscapes(raw);
    out = collapseDoubleEscapes(out).trim();

    // Unwrap delimiters in readable fallback
    out = out
        .replaceAll(r'$$', '')
        .replaceAll(r'\[', '')
        .replaceAll(r'\]', '')
        .replaceAll(r'\(', '')
        .replaceAll(r'\)', '');
    out = out.replaceAllMapped(
      RegExp(r'(?<!\\)\$([^\$]+?)\$'),
      (m) => m[1] ?? '',
    );
    out = out.replaceAll(r'\$', r'$');

    // Strip \left / \right and accent helpers
    out = out
        .replaceAllMapped(
          RegExp(r'(?<!\\)\b(d?frac|sqrt|vec|hat|bar)\{'),
          (m) => '\\${m[1]}{',
        )
        .replaceAll(r'\left', '')
        .replaceAll(r'\right', '')
        .replaceAllMapped(RegExp(r'\\text\{([^{}]*)\}'), (m) => m[1] ?? '')
        .replaceAllMapped(RegExp(r'\\mathrm\{([^{}]*)\}'), (m) => m[1] ?? '')
        .replaceAllMapped(
          RegExp(r'\\vec\{([^{}]*)\}'),
          (m) => '${m[1]}\u20D7',
        )
        .replaceAllMapped(
          RegExp(r'\\hat\{(?:\\imath|i)\}'),
          (_) => 'î',
        )
        .replaceAllMapped(
          RegExp(r'\\hat\{(?:\\jmath|j)\}'),
          (_) => 'ĵ',
        )
        .replaceAllMapped(
          RegExp(r'\\hat\{([^{}]*)\}'),
          (m) => '${m[1]}\u0302',
        )
        .replaceAllMapped(RegExp(r'\\bar\{([^{}]*)\}'), (m) => '${m[1]}\u0304');

    // Convert \frac{a}{b} (iteratively for simple nesting)
    final fracRe = RegExp(r'\\d?frac\{([^{}]+)\}\{([^{}]+)\}');
    for (int i = 0; i < 3 && fracRe.hasMatch(out); i++) {
      out = out.replaceAllMapped(fracRe, (m) => '${m[1]} / ${m[2]}');
    }

    // Convert \sqrt{a} -> √(a) or √a
    out = out.replaceAllMapped(
      RegExp(r'\\sqrt\{([^{}]+)\}'),
      (m) => (m[1]!.length <= 2) ? '√${m[1]}' : '√(${m[1]})',
    );

    // Replace named TeX commands
    out = out.replaceAllMapped(
      RegExp(r'\\([a-zA-Z]+)'),
      (m) => _texSymbolToUnicode[m[1]] ?? m[1]!,
    );

    out = out
        .replaceAll("f'", 'f′')
        .replaceAll('+-', '±')
        .replaceAll('-+', '∓')
        .replaceAll('theta_c', 'θ꜀')
        .replaceAll('θc', 'θ꜀')
        .replaceAll('sin(θ꜀)', 'sin θ꜀')
        .replaceAll('sin(θc)', 'sin θ꜀')
        .replaceAll('f_0', 'f₀')
        .replaceAll('v_0', 'v₀')
        .replaceAll('v_r', 'vᵣ')
        .replaceAll('v_s', 'vₛ')
        .replaceAll('n_1', 'n₁')
        .replaceAll('n_2', 'n₂')
        .replaceAll('A_1', 'A₁')
        .replaceAll('A_2', 'A₂')
        .replaceAll('v_1', 'v₁')
        .replaceAll('v_2', 'v₂')
        .replaceAll('a_c', 'a꜀')
        .replaceAll('P_0', 'P₀')
        .replaceAll('^2', '²')
        .replaceAll('^{2}', '²')
        .replaceAll('^{-14}', '⁻¹⁴')
        .replaceAll(
          RegExp(r'\s*\([^)]*cladding[^)]*\)', caseSensitive: false),
          '',
        )
        .replaceAll(
          RegExp(r'\s*\(for\s+n₁\s*>\s*n₂\)', caseSensitive: false),
          '',
        )
        .replaceAllMapped(
          RegExp(r'\b([a-zA-Z])\s*\*\s*([a-zA-Z])\b'),
          (match) => '${match[1]}${match[2]}',
        )
        .replaceAll(RegExp(r'\s*\*\s*'), ' · ')
        .replaceAll(RegExp(r'\s*·\s*\('), ' (')
        .replaceAll(RegExp(r'[{}]'), '')
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .trim();
    return out;
  }
}

class _SplitPart {
  final String separator;
  final String text;
  const _SplitPart(this.separator, this.text);
}
