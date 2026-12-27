import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/ui.dart';
import '../models/progress_models.dart';

/// Card 2: EUEE Aimed Score Simulator & Current App-Activity Standing
class EueeTargetCard extends StatelessWidget {
  final TimeframeData data;
  final int? aimedScore;
  final VoidCallback onOpenSimulator;

  const EueeTargetCard({
    super.key,
    required this.data,
    required this.aimedScore,
    required this.onOpenSimulator,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentTextColor =
        isDark ? AppColors.darkAccentText : AppColors.lightPrimary;
    final accentSoftColor =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
    final successColor = isDark ? AppColors.darkSuccess : AppColors.success;
    final subtextColor = AppColors.secondaryText(context);
    final lineColor = AppColors.border(context);
    final surfaceColor = AppColors.cardBackground(context);
    final mutedBg = AppColors.mutedSurface(context);

    final currentScore = data.projectedScore.clamp(0, 600);
    final hasAim = aimedScore != null && aimedScore! > 0;
    final targetMax = hasAim ? aimedScore!.clamp(1, 600) : 600;
    final progressRatio = (currentScore / targetMax).clamp(0.0, 1.0);
    final gapPts = hasAim ? (aimedScore! - currentScore) : 0;
    final isGoalMet = hasAim && gapPts <= 0;
    final barColor = isGoalMet ? successColor : accentColor;

    return AcedexBounceable(
      onTap: onOpenSimulator,
      scaleFactor: 0.982,
      child: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: lineColor),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: Stack(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 15, 16, 19),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'EUEE Goal',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.25,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: accentSoftColor,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              HugeIcon(
                                icon: HugeIcons.strokeRoundedSlidersHorizontal,
                                color: accentTextColor,
                                size: 13,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                hasAim ? 'Simulate' : 'Set Aim',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: accentTextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    // Open Side-by-Side Comparison (no nested bordered box)
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Current Standing',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: subtextColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '$currentScore / 600',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '${data.percentile} · ${data.accuracyPct}% acc · ${data.footerHours}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: subtextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          width: 1,
                          height: 48,
                          margin: const EdgeInsets.symmetric(horizontal: 14),
                          color: lineColor,
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Aimed Score',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: subtextColor,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                hasAim ? '$aimedScore / 600' : 'Not set',
                                style: TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: hasAim ? accentTextColor : subtextColor,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                hasAim
                                    ? (isGoalMet
                                        ? 'Goal reached'
                                        : '+$gapPts pts needed')
                                    : 'Tap Set Aim',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: isGoalMet ? successColor : subtextColor,
                                ),
                              ),
                            ],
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
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(end: progressRatio),
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: value.clamp(0.0, 1.0),
                          heightFactor: 1.0,
                          child: ColoredBox(color: barColor),
                        ),
                      );
                    },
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
