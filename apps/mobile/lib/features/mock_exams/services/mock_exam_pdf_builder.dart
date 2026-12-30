import 'dart:convert';
import '../models/mock_exam_models.dart';

/// Generates an ink-saving, print-ready 2-column A4 Ethiopian EUEE booklet HTML
/// document embedding:
/// - The dark transparent Acedex Leaf-'A' logo (`acedex_logo_mark_dark.png`)
/// - Offline bundled KaTeX math rendering (`assets/katex/`)
/// - Clean `break-inside: avoid` rules so questions never split awkwardly
/// - Full-width reading passages (`column-span: all`)
/// - Optional Answer Key & Quick Explanations back section
class MockExamPdfBuilder {
  MockExamPdfBuilder._();

  static const _htmlEscape = HtmlEscape(HtmlEscapeMode.element);

  static String _esc(String raw) => _htmlEscape.convert(raw);

  static String _formatDuration(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '$m minutes';
    if (m == 0) return h == 1 ? '1 hour' : '$h hours';
    return '${h}h ${m}m';
  }

  static String buildHtml(
    MockExamPaper paper, {
    required MockExamPdfMode mode,
  }) {
    final includePaper = mode == MockExamPdfMode.paperOnly ||
        mode == MockExamPdfMode.paperWithKey;
    final includeKey = mode == MockExamPdfMode.paperWithKey ||
        mode == MockExamPdfMode.answerKeyOnly;

    final buf = StringBuffer();
    buf.writeln('<!DOCTYPE html>');
    buf.writeln('<html lang="en"><head><meta charset="utf-8" />');
    buf.writeln('<title>${_esc(paper.examCode)} — ${_esc(paper.title)}</title>');
    buf.writeln('<link rel="stylesheet" href="assets/katex/katex.min.css" />');
    buf.writeln('<style>');
    buf.writeln(_css(paper.examCode));
    buf.writeln('</style>');
    buf.writeln('</head><body>');

    if (includePaper) {
      buf.writeln(_buildHeader(paper, subtitle: 'MOCK EXAM BOOKLET'));
      buf.writeln(_buildStudentBox());
      if (paper.instructions.isNotEmpty) {
        buf.writeln('<div class="directions"><strong>Directions:</strong> ');
        buf.writeln(paper.instructions.map(_esc).join(' '));
        buf.writeln('</div>');
      }
      buf.writeln('<div class="exam-body">');

      String? activeSectionId;
      for (final q in paper.questions) {
        if (q.sectionId != null && q.sectionId != activeSectionId) {
          activeSectionId = q.sectionId;
          final sec = paper.sectionById(activeSectionId);
          if (sec != null) {
            buf.writeln('<div class="section-block">');
            buf.writeln('<div class="section-title">${_esc(sec.title)}</div>');
            if (sec.directions.trim().isNotEmpty) {
              buf.writeln(
                '<div class="section-dir">${_esc(sec.directions)}</div>',
              );
            }
            if (sec.passage != null && sec.passage!.trim().isNotEmpty) {
              buf.writeln(
                '<div class="passage">${_esc(sec.passage!).replaceAll('\n', '<br/>')}</div>',
              );
            }
            buf.writeln('</div>');
          }
        }

        buf.writeln('<div class="q-item">');
        buf.writeln(
          '<div class="q-stem"><span class="q-num">${q.number}.</span> '
          '${_esc(q.question)}</div>',
        );
        buf.writeln('<div class="options">');
        for (final opt in q.options) {
          buf.writeln(
            '<div class="opt"><span class="opt-id">${_esc(opt.id)}.</span> '
            '<span>${_esc(opt.text)}</span></div>',
          );
        }
        buf.writeln('</div></div>');
      }
      buf.writeln('</div>');
    }

    if (includeKey) {
      final keyClass = includePaper ? 'answer-key page-break' : 'answer-key';
      buf.writeln('<div class="$keyClass">');
      buf.writeln(_buildHeader(paper, subtitle: 'ANSWER KEY & EXPLANATIONS'));
      buf.writeln('<div class="key-grid">');
      for (final q in paper.questions) {
        buf.writeln(
          '<div class="key-cell"><strong>${q.number}.</strong> ${_esc(q.correctOptionId)}</div>',
        );
      }
      buf.writeln('</div>');

      buf.writeln('<div class="explanations">');
      for (final q in paper.questions) {
        if (q.explanation.trim().isEmpty) continue;
        buf.writeln(
          '<div class="exp-item"><strong>${q.number}. (${_esc(q.correctOptionId)})</strong> '
          '${_esc(q.explanation)}</div>',
        );
      }
      buf.writeln('</div></div>');
    }

    // Offline KaTeX auto-render + callback notifying native PrintManager
    buf.writeln('<script src="assets/katex/katex.min.js"></script>');
    buf.writeln('<script src="assets/katex/auto-render.min.js"></script>');
    buf.writeln('<script>');
    buf.writeln('''
      (function () {
        try {
          if (window.renderMathInElement) {
            renderMathInElement(document.body, {
              delimiters: [
                { left: '\$\$', right: '\$\$', display: true },
                { left: '\$', right: '\$', display: false },
                { left: '\\\\(', right: '\\\\)', display: false },
                { left: '\\\\[', right: '\\\\]', display: true }
              ],
              throwOnError: false
            });
          }
        } catch (e) {}
        if (window.AcedexPdf && window.AcedexPdf.onReady) {
          window.AcedexPdf.onReady();
        }
      })();
    ''');
    buf.writeln('</script>');
    buf.writeln('</body></html>');
    return buf.toString();
  }

  static String _buildHeader(MockExamPaper paper, {required String subtitle}) {
    final versionLabel = 'Version ${paper.versionNumber}';
    return '''
<header class="booklet-header">
  <div class="brand-row">
    <img class="brand-logo" src="assets/images/acedex_logo_mark_dark.png" alt="Acedex" />
    <div class="brand-text">
      <div class="brand-name">ACEDEX</div>
      <div class="brand-sub">${_esc(subtitle)}</div>
    </div>
    <div class="meta-right">
      <div class="meta-code">${_esc(paper.examCode)}</div>
      <div class="meta-detail">${paper.totalQuestions} Items &middot; ${_esc(_formatDuration(paper.durationMinutes))}</div>
    </div>
  </div>
  <div class="exam-title-bar">
    <span>${_esc(paper.subjectName.toUpperCase())}</span>
    <span>&middot;</span>
    <span>${_esc(versionLabel)}</span>
  </div>
</header>''';
  }

  static String _buildStudentBox() {
    return '''
<div class="student-box">
  <div><strong>Name:</strong> <span class="line wide"></span></div>
  <div><strong>ID:</strong> <span class="line short"></span></div>
  <div><strong>Date:</strong> <span class="line short"></span></div>
</div>''';
  }

  static String _css(String examCode) {
    final safeCode = _esc(examCode);
    return '''
@page {
  size: A4 portrait;
  margin: 13mm 12mm 14mm 12mm;
  @bottom-left {
    content: "Acedex · $safeCode";
    font-size: 7.5pt;
    color: #555;
    font-family: "Helvetica Neue", Arial, sans-serif;
  }
  @bottom-right {
    content: "Page " counter(page) " of " counter(pages);
    font-size: 7.5pt;
    color: #555;
    font-family: "Helvetica Neue", Arial, sans-serif;
  }
}
* { box-sizing: border-box; }
body {
  margin: 0;
  padding: 0;
  background: #fff;
  color: #111;
  font-family: "Helvetica Neue", Arial, sans-serif;
  font-size: 9pt;
  line-height: 1.38;
}
.booklet-header {
  border-top: 2.2pt solid #111;
  border-bottom: 1.2pt solid #111;
  padding: 2.5mm 0 2mm 0;
  margin-bottom: 3mm;
}
.brand-row {
  display: flex;
  align-items: center;
  gap: 3mm;
}
.brand-logo {
  width: 9.5mm;
  height: 9.5mm;
  object-fit: contain;
  background: transparent;
}
.brand-text { flex: 1; }
.brand-name {
  font-size: 13pt;
  font-weight: 800;
  letter-spacing: 0.08em;
  line-height: 1.05;
}
.brand-sub {
  font-size: 7pt;
  font-weight: 700;
  letter-spacing: 0.14em;
  color: #444;
  margin-top: 0.5mm;
}
.meta-right { text-align: right; }
.meta-code {
  font-size: 9.5pt;
  font-weight: 800;
  font-family: monospace;
}
.meta-detail {
  font-size: 7.5pt;
  color: #333;
}
.exam-title-bar {
  margin-top: 1.8mm;
  padding-top: 1.5mm;
  border-top: 0.5pt solid #bbb;
  display: flex;
  gap: 2mm;
  font-size: 9.5pt;
  font-weight: 800;
  letter-spacing: 0.04em;
}
.student-box {
  display: flex;
  gap: 4mm;
  align-items: flex-end;
  border: 0.7pt solid #444;
  padding: 2mm 3mm;
  margin-bottom: 2.5mm;
  font-size: 8pt;
}
.student-box .line {
  display: inline-block;
  border-bottom: 0.6pt solid #333;
  height: 3mm;
  margin-left: 1mm;
}
.student-box .wide { width: 64mm; }
.student-box .short { width: 32mm; }
.directions {
  font-size: 8pt;
  color: #222;
  margin-bottom: 3mm;
  padding-bottom: 2mm;
  border-bottom: 0.6pt dashed #888;
}
.exam-body {
  column-count: 2;
  column-gap: 7mm;
  column-rule: 0.5pt solid #bbb;
}
.section-block {
  column-span: all;
  margin: 3mm 0 2.5mm 0;
  padding: 2mm 2.5mm;
  border: 0.7pt solid #333;
  background: #fafafa;
  break-inside: avoid;
}
.section-title {
  font-size: 9pt;
  font-weight: 800;
  text-transform: uppercase;
  letter-spacing: 0.04em;
}
.section-dir {
  font-size: 7.8pt;
  font-style: italic;
  color: #333;
  margin-top: 0.8mm;
}
.passage {
  font-size: 8.3pt;
  line-height: 1.42;
  margin-top: 1.5mm;
  padding-top: 1.5mm;
  border-top: 0.4pt solid #ccc;
}
.q-item {
  break-inside: avoid;
  page-break-inside: avoid;
  margin-bottom: 3.2mm;
}
.q-stem {
  font-weight: 600;
  margin-bottom: 1.1mm;
}
.q-num {
  font-weight: 800;
}
.options {
  padding-left: 3.2mm;
}
.opt {
  display: flex;
  gap: 1.4mm;
  margin-bottom: 0.5mm;
}
.opt-id {
  font-weight: 700;
  min-width: 3.6mm;
}
.page-break {
  page-break-before: always;
  break-before: page;
}
.key-grid {
  display: grid;
  grid-template-columns: repeat(5, 1fr);
  gap: 1.4mm;
  margin: 3mm 0 4mm 0;
}
.key-cell {
  border: 0.6pt solid #888;
  padding: 1.1mm 2mm;
  font-size: 8.2pt;
  text-align: center;
}
.explanations {
  column-count: 2;
  column-gap: 6mm;
  column-rule: 0.5pt solid #ccc;
}
.exp-item {
  break-inside: avoid;
  font-size: 7.8pt;
  line-height: 1.32;
  margin-bottom: 1.8mm;
}
.katex { font-size: 1em; }
''';
  }
}
