import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';
import '../../../core/ui/progress/acedex_dots_loader.dart';
import '../models/study_models.dart';

/// Compact single-row Next Action bar ("Up Next · U2 Two-dimensional Motion" + "Explore ->").
class CurriculumHeroCard extends StatefulWidget {
  final SubjectCurriculum subject;
  final String lastTopicLabel;
  final FutureOr<void> Function() onResumeNote;
  final String? ctaLabel;
  final int grade;

  const CurriculumHeroCard({
    super.key,
    required this.subject,
    required this.lastTopicLabel,
    required this.onResumeNote,
    this.ctaLabel,
    this.grade = 12,
  });

  @override
  State<CurriculumHeroCard> createState() => _CurriculumHeroCardState();
}

class _CurriculumHeroCardState extends State<CurriculumHeroCard> {
  bool _isLoadingAction = false;

  Future<void> _handleActionTap() async {
    if (_isLoadingAction) return;
    setState(() => _isLoadingAction = true);

    try {
      await widget.onResumeNote();
    } finally {
      if (mounted) {
        setState(() => _isLoadingAction = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;
    final surfaceColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final lineBorder = isDark ? AppColors.darkLine : AppColors.lightLine;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    StudyUnit? upNextUnit;
    for (final unit in widget.subject.units) {
      if (!unit.isCompleted) {
        upNextUnit = unit;
        break;
      }
    }
    upNextUnit ??=
        widget.subject.units.isNotEmpty ? widget.subject.units.first : null;

    final upNextTitle = upNextUnit != null
        ? '${upNextUnit.code} ${upNextUnit.title}'
        : widget.lastTopicLabel;

    final ctaText = widget.ctaLabel ?? 'Explore';

    return AcedexBounceable(
      scaleFactor: 0.985,
      onTap: _handleActionTap,
      child: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: lineBorder),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 3.5, color: primaryColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: RichText(
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: 13,
                              letterSpacing: -0.15,
                              color: theme.colorScheme.onSurface,
                            ),
                            children: [
                              TextSpan(
                                text: 'Up Next · ',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: subtextColor,
                                ),
                              ),
                              TextSpan(
                                text: upNextTitle,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        height: 32,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        decoration: BoxDecoration(
                          color: primaryColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        alignment: Alignment.center,
                        child: _isLoadingAction
                            ? const AcedexDotsLoader(
                                color: Colors.white,
                                dotSize: 4.0,
                                gap: 3.0,
                              )
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    ctaText,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      letterSpacing: -0.1,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
