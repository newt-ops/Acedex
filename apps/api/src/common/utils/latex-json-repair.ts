/**
 * Utilities for preserving and repairing LaTeX sequences inside pasted NotebookLM / LLM JSON payloads.
 *
 * When LLMs output LaTeX inside JSON strings with single backslashes (e.g. "\frac", "\theta", "\sqrt"),
 * valid JSON escapes like \f, \t, \r, \b, \n silently turn into ASCII control characters, while invalid
 * JSON escapes like \s (\sqrt, \sin, \sum), \c (\cdot), \l (\lambda) cause JSON.parse() to throw.
 */

const INVALID_JSON_ESCAPE_RE = /\\([^"\\/bfnrtu]|u(?![0-9a-fA-F]{4}))/g;

/**
 * Escapes unrecognized backslashes inside JSON string literals before JSON.parse() is called,
 * preserving already-valid escapes (\", \\, \/, \b, \f, \n, \r, \t, \uXXXX).
 */
export function escapeInvalidBackslashesInJsonStrings(rawJson: string): {
  repaired: string;
  changed: boolean;
} {
  let out = '';
  let inString = false;
  let escaped = false;
  let changed = false;

  for (let i = 0; i < rawJson.length; i++) {
    const ch = rawJson[i];

    if (!inString) {
      out += ch;
      if (ch === '"') {
        inString = true;
      }
      continue;
    }

    if (escaped) {
      // Previous char was a backslash inside a string literal.
      if (ch === '"' || ch === '\\' || ch === '/' || ch === 'b' || ch === 'f' || ch === 'n' || ch === 'r' || ch === 't') {
        out += '\\' + ch;
      } else if (ch === 'u' && /^[0-9a-fA-F]{4}/.test(rawJson.slice(i + 1, i + 5))) {
        out += '\\u';
      } else {
        // Invalid JSON escape (e.g. \sqrt, \sin, \cdot, \lambda, \Delta, \pi, \pm, \omega).
        out += '\\\\' + ch;
        changed = true;
      }
      escaped = false;
      continue;
    }

    if (ch === '\\') {
      escaped = true;
      continue;
    }

    if (ch === '"') {
      inString = false;
    }

    out += ch;
  }

  if (escaped) {
    out += '\\\\';
    changed = true;
  }

  return { repaired: out, changed };
}

/**
 * Recovers LaTeX commands corrupted when JSON.parse interpreted \f, \t, \r, \b, or \n as control chars
 * (e.g. \x0crac -> \frac, \x09heta -> \theta, \x0dho -> \rho, \x08eta -> \beta, \x0aeq -> \neq).
 */
export function recoverLatexControlChars(input: string): {
  text: string;
  changed: boolean;
} {
  if (!input || !/[\x08\x09\x0a\x0c\x0d]/.test(input)) {
    return { text: input, changed: false };
  }

  let next = input;
  // \f (0x0C) -> \frac, \forall
  next = next.replace(/\x0c(?=(rac|orall)(?![a-zA-Z]))/g, '\\f');
  // \t (0x09) -> \theta, \tan, \times, \text, \textbf, \tau, \to, \triangle, \therefore
  next = next.replace(/\x09(?=(heta|an|imes|extbf|ext|au|o|riangle|herefore)(?![a-zA-Z]))/g, '\\t');
  // \r (0x0D) -> \rho, \right, \rightarrow, \Rightarrow, \rangle
  next = next.replace(/\x0d(?=(ho|ightarrow|ight|angle)(?![a-zA-Z]))/g, '\\r');
  next = next.replace(/\x0d(?=(ightarrow)(?![a-zA-Z]))/gi, '\\r');
  // \b (0x08) -> \beta, \bar, \binom, \begin, \bigcap, \bigcup, \bot
  next = next.replace(/\x08(?=(eta|ar|inom|egin|igcap|igcup|ot)(?![a-zA-Z]))/g, '\\b');
  // \n (0x0A) -> \neq, \nabla, \nu, \not, \natural
  next = next.replace(/\x0a(?=(eq|abla|u|ot|atural)(?![a-zA-Z]))/g, '\\n');

  // Guard unused invalid-escape pattern ref unused warning
  void INVALID_JSON_ESCAPE_RE;

  return { text: next, changed: next !== input };
}
