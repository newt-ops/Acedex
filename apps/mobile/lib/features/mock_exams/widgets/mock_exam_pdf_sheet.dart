import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../models/mock_exam_models.dart';

/// Minimalist bottom sheet letting students pick which print-ready A4 PDF
/// booklet variant to export.
class MockExamPdfSheet extends StatelessWidget {
  final String examTitle;
  final ValueChanged<MockExamPdfMode> onSelect;

  const MockExamPdfSheet({
    super.key,
    required this.examTitle,
    required this.onSelect,
  });

  static Future<MockExamPdfMode?> show(
    BuildContext context, {
    required String examTitle,
  }) {
    return showModalBottomSheet<MockExamPdfMode>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (sheetCtx) => MockExamPdfSheet(
        examTitle: examTitle,
        onSelect: (mode) => Navigator.of(sheetCtx).pop(mode),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sheetBg = AppColors.cardBackground(context);
    final lineColor = AppColors.border(context);
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;

    final options = const [
      (
        MockExamPdfMode.paperOnly,
        'Exam Paper',
        HugeIcons.strokeRoundedFile02,
      ),
      (
        MockExamPdfMode.paperWithKey,
        'Paper + Answer Key',
        HugeIcons.strokeRoundedBooks02,
      ),
      (
        MockExamPdfMode.answerKeyOnly,
        'Answer Key Only',
        HugeIcons.strokeRoundedCheckList,
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: lineColor)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  decoration: BoxDecoration(
                    color: lineColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Print PDF',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                examTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: subtext,
                ),
              ),
              const SizedBox(height: 14),
              AcedexGroupedSection(
                children: [
                  for (final item in options)
                    AcedexBounceable(
                      onTap: () => onSelect(item.$1),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 13,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: accentSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: HugeIcon(
                                icon: item.$2 == 'Paper + Answer Key'
                                    ? HugeIcons.strokeRoundedBooks02
                                    : item.$3,
                                color: accent,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                item.$2,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedPrinter,
                              color: subtext,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
