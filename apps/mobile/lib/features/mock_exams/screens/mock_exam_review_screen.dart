import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../models/mock_exam_models.dart';
import '../services/mock_exam_pdf_service.dart';
import '../widgets/mock_exam_pdf_sheet.dart';
import 'mock_exam_simulator_screen.dart';

/// Post-exam graded summary & explanation review screen with direct PDF export.
class MockExamReviewScreen extends StatefulWidget {
  final MockExamPaper paper;
  final MockExamResult result;
  final Set<int> flaggedNumbers;

  const MockExamReviewScreen({
    super.key,
    required this.paper,
    required this.result,
    this.flaggedNumbers = const {},
  });

  @override
  State<MockExamReviewScreen> createState() => _MockExamReviewScreenState();
}

class _MockExamReviewScreenState extends State<MockExamReviewScreen> {
  String _filter = 'all'; // 'all' | 'wrong' | 'flagged'

  Future<void> _printPdf() async {
    final mode = await MockExamPdfSheet.show(
      context,
      examTitle: widget.paper.title,
    );
    if (mode == null || !mounted) return;
    final ok =
        await MockExamPdfService.instance.printExam(widget.paper, mode: mode);
    if (!ok && mounted) {
      AcedexToast.show(
        context,
        message: 'Print service unavailable on this device',
        type: AcedexToastType.warning,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = AppColors.cardBackground(context);
    final mutedBg = AppColors.mutedSurface(context);
    final lineColor = AppColors.border(context);
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
    final errorColor = isDark ? AppColors.darkError : AppColors.error;
    final errorSoft =
        isDark ? AppColors.darkErrorSoft : AppColors.lightErrorSoft;

    final gradedMap = {for (final a in widget.result.answers) a.externalId: a};
    final visible = widget.paper.questions.where((q) {
      final g = gradedMap[q.externalId];
      if (_filter == 'wrong') return g?.isCorrect != true;
      if (_filter == 'flagged') return widget.flaggedNumbers.contains(q.number);
      return true;
    }).toList();

    final barColor = widget.result.passed ? accent : errorColor;

    return AcedexAppBackground(
      subtle: true,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          title: Text(
            'Results',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
            ),
          ),
          actions: [
            IconButton(
              tooltip: 'Print PDF',
              icon: HugeIcon(
                icon: HugeIcons.strokeRoundedPrinter,
                color: theme.colorScheme.onSurface,
                size: 19,
              ),
              onPressed: _printPdf,
            ),
          ],
        ),
        body: ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
          children: [
            // Score Summary Hero Card
            Container(
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: lineColor),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(19),
                child: Stack(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
                      child: Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${widget.result.percentage.toStringAsFixed(1)}%',
                                    style: TextStyle(
                                      fontSize: 32,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -0.8,
                                      color: barColor,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${widget.result.score} / ${widget.result.totalQuestions} correct',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: subtext,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (widget.result.coinsAwarded > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accentSoft,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '+${widget.result.coinsAwarded} AC',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      color: accent,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: AcedexButton(
                                  label: 'Retake',
                                  variant: AcedexButtonVariant.surface,
                                  size: AcedexButtonSize.sm,
                                  onPressed: () {
                                    Navigator.of(context).pushReplacement(
                                      MaterialPageRoute<void>(
                                        builder: (_) => MockExamSimulatorScreen(
                                          paper: widget.paper,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: AcedexButton(
                                  label: 'Print PDF',
                                  size: AcedexButtonSize.sm,
                                  onPressed: _printPdf,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: 3.5,
                      child: ColoredBox(
                        color: mutedBg,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor:
                                (widget.result.percentage / 100).clamp(0.0, 1.0),
                            heightFactor: 1.0,
                            child: ColoredBox(color: barColor),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 14),

            // Compact Filter Switcher
            Container(
              height: 34,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: cardBg,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(color: lineColor),
              ),
              child: Row(
                children: [
                  for (final f in const [
                    ('all', 'All'),
                    ('wrong', 'Wrong'),
                    ('flagged', 'Flagged'),
                  ])
                    Expanded(
                      child: AcedexBounceable(
                        onTap: () => setState(() => _filter = f.$1),
                        child: Container(
                          decoration: BoxDecoration(
                            color:
                                _filter == f.$1 ? mutedBg : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            f.$2,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: _filter == f.$1
                                  ? theme.colorScheme.onSurface
                                  : subtext,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Review Items
            for (final q in visible) ...[
              Builder(
                builder: (_) {
                  final g = gradedMap[q.externalId];
                  final ok = g?.isCorrect == true;
                  final stripe = ok ? accent : errorColor;
                  final pillBg = ok ? accentSoft : errorSoft;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: cardBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: lineColor),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Stack(
                          children: [
                            Positioned(
                              left: 0,
                              top: 0,
                              bottom: 0,
                              width: 3.5,
                              child: ColoredBox(color: stripe),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                16,
                                12,
                                14,
                                12,
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Q${q.number}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: subtext,
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: pillBg,
                                          borderRadius:
                                              BorderRadius.circular(999),
                                        ),
                                        child: Text(
                                          ok
                                              ? g?.correctOptionId ?? ''
                                              : '${g?.selectedOptionId ?? '—'} → ${g?.correctOptionId ?? q.correctOptionId}',
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.w800,
                                            color: stripe,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  AcedexMathText(
                                    q.question,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  if ((g?.explanation ?? q.explanation)
                                      .trim()
                                      .isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Divider(height: 1, color: lineColor),
                                    const SizedBox(height: 8),
                                    AcedexMathText(
                                      g?.explanation ?? q.explanation,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        height: 1.4,
                                        color: subtext,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}
