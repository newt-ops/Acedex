import { describe, it, expect } from 'vitest';
import {
  escapeInvalidBackslashesInJsonStrings,
  recoverLatexControlChars,
} from '../src/common/utils/latex-json-repair';
import { JsonSanitizerService } from '../src/modules/collector/services/sanitizer.service';
import { NoteSanitizerService } from '../src/modules/notes-collector/services/note-sanitizer.service';

describe('LaTeX JSON Escape & Control-Char Recovery', () => {
  it('escapes unescaped LaTeX commands before JSON.parse', () => {
    const raw = String.raw`{"expr": "x = \sqrt{a^2 + b^2} + \sin(\lambda)"}`;
    const { repaired, changed } = escapeInvalidBackslashesInJsonStrings(raw);
    expect(changed).toBe(true);
    const parsed = JSON.parse(repaired);
    expect(parsed.expr).toBe('x = \\sqrt{a^2 + b^2} + \\sin(\\lambda)');
  });

  it('recovers control characters created by \\frac, \\theta, \\rho, \\beta, \\neq in JSON', () => {
    const mangled = '\x0crac{1}{2} + \x09heta - \x0dho + \x08eta + \x0aeq';
    const res = recoverLatexControlChars(mangled);
    expect(res.changed).toBe(true);
    expect(res.text).toBe('\\frac{1}{2} + \\theta - \\rho + \\beta + \\neq');
  });

  it('JsonSanitizerService parses and repairs raw LLM question JSON with LaTeX', () => {
    const items = Array.from({ length: 15 }, (_, idx) => {
      const qNum = String(idx + 1).padStart(2, '0');
      return String.raw`{
        "id": "PHY-G12-U02-Q${qNum}",
        "difficulty": "medium",
        "question": "Calculate range #${idx + 1} when $\theta = 45^{\circ}$ and $R = \frac{v_0^2}{g}$ and $\sqrt{2}$ appears.",
        "options": [
          {"id": "A", "text": "$\frac{v_0^2}{g}$"},
          {"id": "B", "text": "$\sqrt{g}$"},
          {"id": "C", "text": "$2v_0$"},
          {"id": "D", "text": "$0$"}
        ],
        "correctOptionId": "A",
        "explanation": "Since $\sin(2\theta) = \sin(90^{\circ}) = 1$, $R = \frac{v_0^2}{g}$."
      }`;
    });
    const rawQuestionJson = `\`\`\`json\n[\n${items.join(',\n')}\n]\n\`\`\``;

    const result = JsonSanitizerService.sanitize(rawQuestionJson, 'PHY-G12-U02');
    expect(result.success).toBe(true);
    expect(result.parsedQuestions?.length).toBe(15);
    const q = result.parsedQuestions![0];
    expect(q.question).toContain('\\theta');
    expect(q.question).toContain('\\frac{v_0^2}{g}');
    expect(q.question).toContain('\\sqrt{2}');
    expect(q.explanation).toContain('\\sin(2\\theta)');
  });

  it('NoteSanitizerService parses and repairs unit notes with single-backslash LaTeX formulas', () => {
    const rawNote = String.raw`{
      "grade": 12,
      "subject": "Physics",
      "subjectCode": "PHY",
      "unitNumber": 1,
      "unitCode": "PHY-G12-U01",
      "unitTitle": "Optics & Radar",
      "examWeight": "14% EUEE",
      "summaryPoints": [
        "Critical angle satisfies $\sin(\theta_c) = \frac{n_2}{n_1}$.",
        "Radar range distance uses $R = \frac{c \cdot t}{2}$."
      ],
      "formulas": [
        {
          "label": "Radar Range",
          "expr": "R = \frac{c \cdot t}{2}"
        }
      ],
      "examTip": "Remember $\theta_c$ requires $n_1 > n_2$."
    }`;

    const result = NoteSanitizerService.sanitize(rawNote, 'PHY-G12-U01');
    expect(result.success).toBe(true);
    expect(result.note?.summaryPoints[0]).toContain('\\frac{n_2}{n_1}');
    expect(result.note?.formulas[0].expr).toBe('R = \\frac{c \\cdot t}{2}');
    expect(result.note?.examTip).toContain('\\theta_c');
  });
});
