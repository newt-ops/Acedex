import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/display/acedex_metric_card.dart';

/// 2x2 Curriculum Pulse KPI Grid (Section 2)
///
/// Unified zero-glow design powered by [AcedexMetricCard]:
/// - Units Mastered (Emerald + flush progress bar + mini sparkline)
/// - EUEE Accuracy (Info Blue + flush progress bar + mini sparkline + optional real delta)
/// - Daily Focus (Warm Amber -> Emerald when goal met + flush progress bar + mini sparkline)
/// - Stream Standing (Lavender + tappable Weekly / All-Time toggle + XP readout)
class CurriculumBentoGrid extends StatelessWidget {
  final int unitsMastered;
  final int totalUnits;
  final double accuracyPercentage;
  final double? accuracyDeltaPct;
  final int focusMinutes;
  final int focusGoalMinutes;
  final VoidCallback? onQuickLogFocus;
  final bool standingIsAllTime;
  final VoidCallback onToggleStanding;
  final int standingXp;
  final List<double>? unitsSparkline;
  final List<double>? accuracySparkline;
  final List<double>? focusSparkline;

  const CurriculumBentoGrid({
    super.key,
    this.unitsMastered = 0,
    this.totalUnits = 237,
    this.accuracyPercentage = 0.0,
    this.accuracyDeltaPct,
    required this.focusMinutes,
    this.focusGoalMinutes = 0,
    this.onQuickLogFocus,
    required this.standingIsAllTime,
    required this.onToggleStanding,
    this.standingXp = 2480,
    this.unitsSparkline,
    this.accuracySparkline,
    this.focusSparkline,
  });

  List<double> _resolveSeries(List<double>? provided, double progress) {
    if (provided != null && provided.isNotEmpty) return provided;
    if (progress <= 0.0) return const [];
    final p = progress.clamp(0.0, 1.0);
    return [0.0, p * 0.28, p * 0.22, p * 0.62, p * 0.54, p];
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final textColor = AppColors.primaryText(context);
    final subtextColor = AppColors.secondaryText(context);

    final emeraldAccent =
        isDark ? AppColors.accentTextDark : AppColors.accentLight;
    final infoAccent = isDark ? AppColors.darkInfo : AppColors.info;
    final focusGoalMet = focusGoalMinutes > 0 &&
        focusMinutes >= focusGoalMinutes;
    final focusAccent = focusGoalMet
        ? emeraldAccent
        : (isDark ? AppColors.darkWarning : AppColors.peachPastel);
    final standingAccent =
        isDark ? const Color(0xFF9E9CF8) : AppColors.lavenderPastel;

    final unitsProgress = totalUnits > 0
        ? (unitsMastered / totalUnits).clamp(0.0, 1.0)
        : 0.0;
    final accuracyProgress = (accuracyPercentage / 100).clamp(0.0, 1.0);
    final focusProgress = focusGoalMinutes > 0
        ? (focusMinutes / focusGoalMinutes).clamp(0.0, 1.0)
        : 0.0;

    final delta = accuracyDeltaPct;
    final deltaText = delta == null || delta == 0
        ? null
        : '${delta > 0 ? '+' : ''}${delta.toStringAsFixed(1)}%';

    final standingXpLabel = standingIsAllTime ? '18,940 XP' : '2,480 XP';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Curriculum Pulse',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: textColor,
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Card 1: Units Mastered
              Expanded(
                child: AcedexMetricCard(
                  icon: HugeIcons.strokeRoundedBookOpen01,
                  label: 'Units Mastered',
                  value: '$unitsMastered / $totalUnits',
                  accentColor: emeraldAccent,
                  progress: unitsProgress,
                  sparklinePoints: _resolveSeries(unitsSparkline, unitsProgress),
                ),
              ),
              const SizedBox(width: 10),
              // Card 2: EUEE Accuracy
              Expanded(
                child: AcedexMetricCard(
                  icon: HugeIcons.strokeRoundedTarget01,
                  label: 'EUEE Accuracy',
                  value: '${accuracyPercentage.toStringAsFixed(1)}%',
                  accentColor: infoAccent,
                  progress: accuracyProgress,
                  sparklinePoints:
                      _resolveSeries(accuracySparkline, accuracyProgress),
                  deltaText: deltaText,
                  deltaPositive: (delta ?? 0) >= 0,
                  tooltip: 'Accuracy across last 120 questions',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Card 3: Daily Focus
              Expanded(
                child: AcedexMetricCard(
                  icon: HugeIcons.strokeRoundedClock01,
                  label: 'Daily Focus',
                  value: '$focusMinutes / ${focusGoalMinutes}m',
                  accentColor: focusAccent,
                  progress: focusProgress,
                  sparklinePoints: _resolveSeries(focusSparkline, focusProgress),
                  tooltip: 'Daily focus target',
                ),
              ),
              const SizedBox(width: 10),
              // Card 4: Stream Standing (Tappable Weekly / All-Time Toggle)
              Expanded(
                child: AcedexMetricCard(
                  icon: standingIsAllTime
                      ? HugeIcons.strokeRoundedAward01
                      : HugeIcons.strokeRoundedCalendar03,
                  label: 'Stream Standing',
                  value: standingIsAllTime ? 'Top 3%' : 'Top 5%',
                  accentColor: standingAccent,
                  fullAccentBar: true,
                  onTap: onToggleStanding,
                  tooltip: standingIsAllTime
                      ? 'All-Time Standing'
                      : 'Weekly Standing',
                  semanticLabel: standingIsAllTime
                      ? 'All-Time Standing'
                      : 'Weekly Standing',
                  trailing: Text(
                    standingXpLabel,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.1,
                      color: subtextColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
