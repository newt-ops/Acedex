part of '../ai_topic_workspace_view.dart';

class _HeroInlineStat extends StatelessWidget {
  final String text;
  final Color color;

  const _HeroInlineStat({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: color,
      ),
    );
  }
}

class _VerticalDividerLine extends StatelessWidget {
  final Color color;

  const _VerticalDividerLine({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      color: color,
    );
  }
}

Color _subjectTintColor(String subjectCode, bool isDark) {
  switch (subjectCode.toUpperCase().trim()) {
    case 'PHY':
      return isDark ? const Color(0xFF9E9CF8) : AppColors.lavenderPastel;
    case 'MAT':
      return isDark ? AppColors.darkInfo : AppColors.info;
    case 'CHE':
      return isDark ? const Color(0xFF2DD4BF) : const Color(0xFF0D9488);
    case 'BIO':
      return isDark ? AppColors.darkSuccess : const Color(0xFF15803D);
    case 'ECO':
      return isDark ? AppColors.darkWarning : AppColors.peachPastel;
    case 'GEO':
      return isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7);
    case 'HIS':
      return isDark ? const Color(0xFFF59E0B) : const Color(0xFFB45309);
    case 'ENG':
      return isDark ? const Color(0xFFF472B6) : const Color(0xFFBE185D);
    default:
      return isDark ? AppColors.accentTextDark : AppColors.accentLight;
  }
}

class _SubjectGridCard extends StatelessWidget {
  final AiTopicSubjectSummary summary;
  final AiSubjectAllocation? allocation;
  final bool isPriority;
  final Color accent;
  final Color accentText;
  final Color accentSoft;
  final Color surface;
  final Color raised;
  final Color line;
  final Color subtext;
  final VoidCallback onTap;

  const _SubjectGridCard({
    required this.summary,
    this.allocation,
    this.isPriority = false,
    required this.accent,
    required this.accentText,
    required this.accentSoft,
    required this.surface,
    required this.raised,
    required this.line,
    required this.subtext,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final successColor = isDark ? AppColors.darkSuccess : AppColors.success;
    final isComplete =
        summary.masteryPercentage >= 100 && summary.totalModules > 0;
    final tint = isComplete
        ? successColor
        : _subjectTintColor(summary.subjectCode, isDark);

    return AcedexBounceable(
      scaleFactor: 0.96,
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isPriority
                ? accent.withValues(alpha: isDark ? 0.42 : 0.32)
                : line,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(13, 13, 13, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AcedexIconTile(
                        size: 34,
                        iconSize: 17,
                        icon: AiStudyPresets.iconForSubjectCode(
                          summary.subjectCode,
                        ),
                        iconColor: tint,
                        backgroundColor:
                            tint.withValues(alpha: isDark ? 0.18 : 0.11),
                      ),
                      Text(
                        '${summary.masteryPercentage}%',
                        style: TextStyle(
                          fontSize: 16.5,
                          fontWeight: FontWeight.w800,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          color: isComplete
                              ? successColor
                              : theme.colorScheme.onSurface,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    summary.subjectName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    allocation != null
                        ? '${summary.completedModules}/${summary.totalModules} · ${allocation!.dailyMinutes}m/day'
                        : '${summary.completedModules}/${summary.totalModules} modules',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: subtext,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 3.5,
              color: raised,
              alignment: Alignment.centerLeft,
              child: TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 480),
                curve: Curves.easeOutCubic,
                tween: Tween<double>(
                  begin: 0.0,
                  end: (summary.masteryPercentage / 100).clamp(0.0, 1.0),
                ),
                builder: (context, factor, _) {
                  return FractionallySizedBox(
                    widthFactor: factor,
                    child: Container(color: tint),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategorizedModuleCard extends StatelessWidget {
  final TopicModuleItem module;
  final Color accent;
  final Color subjectTint;
  final Color accentText;
  final Color accentSoft;
  final Color surface;
  final Color raised;
  final Color line;
  final Color subtext;
  final VoidCallback onOpenDetail;

  const _CategorizedModuleCard({
    required this.module,
    required this.accent,
    required this.subjectTint,
    required this.accentText,
    required this.accentSoft,
    required this.surface,
    required this.raised,
    required this.line,
    required this.subtext,
    required this.onOpenDetail,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final successColor = isDark ? AppColors.darkSuccess : AppColors.success;
    final totalUnits = module.references.length;
    final masteredUnits = module.references
        .where((r) => r.isUnitCompleted)
        .length;
    final stripeColor = module.isCompleted ? successColor : subjectTint;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AcedexBounceable(
        scaleFactor: 0.985,
        onTap: onOpenDetail,
        child: Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: module.isCompleted
                  ? successColor.withValues(alpha: 0.45)
                  : line,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 3.5),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 13, 12, 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          module.isCompleted
                              ? AcedexIconTile(
                                  size: 34,
                                  iconSize: 15,
                                  icon: HugeIcons.strokeRoundedTick02,
                                  iconColor: successColor,
                                  backgroundColor:
                                      successColor.withValues(alpha: 0.16),
                                )
                              : AcedexCodeBadge(
                                  code: 'M${module.moduleNumber}',
                                  fontSize: 12,
                                ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                AcedexMathText(
                                  module.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    height: 1.25,
                                    letterSpacing: -0.2,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                if (totalUnits > 0) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    '$masteredUnits/$totalUnits units',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: module.isCompleted
                                          ? successColor
                                          : subtext,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedArrowRight01,
                            size: 16,
                            color: subtext,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      height: 3.5,
                      color: raised,
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor:
                            (module.progressPercentage / 100).clamp(0.0, 1.0),
                        child: Container(color: stripeColor),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 3.5,
                child: ColoredBox(color: stripeColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
