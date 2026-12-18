import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';

/// 2x2 Live Curriculum Bento Grid (Section 2)
///
/// Features:
/// - Card 1: Units Mastered (18 / 24 with 75% progress bar)
/// - Card 2: EUEE Accuracy (83.4% with +2.8% green badge & "Last 120 questions")
/// - Card 3: Daily Focus (Interactive "+15m" quick-log with bounce & dynamic progress)
/// - Card 4: Stream Standing (Tappable toggle between Weekly "Top 5%" / "2,480 XP"
///   and All-Time "Top 3%" / "18,940 XP")
class CurriculumBentoGrid extends StatefulWidget {
  final int unitsMastered;
  final int totalUnits;
  final double accuracyPercentage;
  final int focusMinutes;
  final int focusGoalMinutes;
  final VoidCallback? onQuickLogFocus;
  final bool standingIsAllTime;
  final VoidCallback onToggleStanding;
  final int standingXp;

  const CurriculumBentoGrid({
    super.key,
    this.unitsMastered = 0,
    this.totalUnits = 237,
    this.accuracyPercentage = 0.0,
    required this.focusMinutes,
    this.focusGoalMinutes = 0,
    this.onQuickLogFocus,
    required this.standingIsAllTime,
    required this.onToggleStanding,
    this.standingXp = 2480,
  });

  @override
  State<CurriculumBentoGrid> createState() => _CurriculumBentoGridState();
}

class _CurriculumBentoGridState extends State<CurriculumBentoGrid>
    with TickerProviderStateMixin {
  late final AnimationController _focusBounceController;
  late final Animation<double> _focusScaleAnimation;

  late final AnimationController _standingBounceController;
  late final Animation<double> _standingScaleAnimation;

  @override
  void initState() {
    super.initState();
    _focusBounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _focusScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 1.0, end: 1.04), weight: 40),
      TweenSequenceItem(tween: Tween<double>(begin: 1.04, end: 0.98), weight: 35),
      TweenSequenceItem(tween: Tween<double>(begin: 0.98, end: 1.0), weight: 25),
    ]).animate(CurvedAnimation(
      parent: _focusBounceController,
      curve: Curves.easeInOut,
    ));

    _standingBounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _standingScaleAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 1.0, end: 1.04), weight: 40),
      TweenSequenceItem(tween: Tween<double>(begin: 1.04, end: 0.98), weight: 35),
      TweenSequenceItem(tween: Tween<double>(begin: 0.98, end: 1.0), weight: 25),
    ]).animate(CurvedAnimation(
      parent: _standingBounceController,
      curve: Curves.easeInOut,
    ));
  }

  @override
  void dispose() {
    _focusBounceController.dispose();
    _standingBounceController.dispose();
    super.dispose();
  }

  void _triggerStandingToggle() {
    widget.onToggleStanding();
    _standingBounceController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = theme.colorScheme.primary;
    final surfaceColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final lineBorder = isDark ? AppColors.darkLine : AppColors.lightLine;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Section Header
        Text(
          'Curriculum Pulse',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: theme.colorScheme.onSurface,
          ),
        ),

        const SizedBox(height: 10),

        // 2x2 Bento Grid
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            // Card 1: Units Mastered
            Expanded(
              child: _buildBentoCard(
                surfaceColor: surfaceColor,
                lineBorder: lineBorder,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Units Mastered',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: subtextColor,
                          ),
                        ),
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: primaryColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedBookOpen01,
                            color: primaryColor,
                            size: 13.5,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      '${widget.unitsMastered} / ${widget.totalUnits}',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: theme.colorScheme.onSurface,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        height: 6,
                        color: lineBorder,
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FractionallySizedBox(
                            widthFactor: widget.totalUnits > 0
                                ? (widget.unitsMastered / widget.totalUnits).clamp(0.0, 1.0)
                                : 0.0,
                            child: Container(
                              decoration: BoxDecoration(
                                color: primaryColor,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(width: 10),

            // Card 2: EUEE Accuracy
            Expanded(
              child: Tooltip(
                message: 'Accuracy across last 120 questions',
                child: _buildBentoCard(
                  surfaceColor: surfaceColor,
                  lineBorder: lineBorder,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'EUEE Accuracy',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: subtextColor,
                            ),
                          ),
                          Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: primaryColor.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            alignment: Alignment.center,
                            child: HugeIcon(
                              icon: HugeIcons.strokeRoundedTarget01,
                              color: primaryColor,
                              size: 13.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '${widget.accuracyPercentage.toStringAsFixed(1)}%',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.4,
                              color: theme.colorScheme.onSurface,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                          if (widget.accuracyPercentage > 0) ...[
                            const SizedBox(width: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                              decoration: BoxDecoration(
                                color: (isDark ? AppColors.darkSuccess : AppColors.success)
                                    .withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                '+2.8%',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w800,
                                  color: isDark ? AppColors.darkSuccess : AppColors.success,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          height: 6,
                          color: lineBorder,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor:
                                  (widget.accuracyPercentage / 100).clamp(0.0, 1.0),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: primaryColor,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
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
              child: AnimatedBuilder(
                animation: _focusScaleAnimation,
                builder: (context, child) => Transform.scale(
                  scale: _focusScaleAnimation.value,
                  child: child,
                ),
                child: _buildBentoCard(
                  surfaceColor: surfaceColor,
                  lineBorder: lineBorder,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Daily Focus',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: subtextColor,
                            ),
                          ),
                          Tooltip(
                            message: 'Daily focus target',
                            child: Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: primaryColor.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              alignment: Alignment.center,
                              child: HugeIcon(
                                icon: HugeIcons.strokeRoundedClock01,
                                color: primaryColor,
                                size: 13.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '${widget.focusMinutes} / ${widget.focusGoalMinutes}m',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.4,
                          color: theme.colorScheme.onSurface,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          height: 6,
                          color: lineBorder,
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: widget.focusGoalMinutes > 0
                                  ? (widget.focusMinutes / widget.focusGoalMinutes)
                                      .clamp(0.0, 1.0)
                                  : 0.0,
                              child: Container(
                                decoration: BoxDecoration(
                                  color: widget.focusGoalMinutes > 0 &&
                                          widget.focusMinutes >= widget.focusGoalMinutes
                                      ? (isDark ? AppColors.darkSuccess : AppColors.success)
                                      : primaryColor,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(width: 10),

            // Card 4: Stream Standing (Tappable Weekly / All-Time Toggle)
            Expanded(
              child: AnimatedBuilder(
                animation: _standingScaleAnimation,
                builder: (context, child) => Transform.scale(
                  scale: _standingScaleAnimation.value,
                  child: child,
                ),
                child: AcedexBounceable(
                  onTap: _triggerStandingToggle,
                  child: _buildBentoCard(
                    surfaceColor: surfaceColor,
                    lineBorder: lineBorder,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Stream Standing',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: subtextColor,
                              ),
                            ),
                            Tooltip(
                              message: widget.standingIsAllTime
                                  ? 'All-Time Standing'
                                  : 'Weekly Standing',
                              child: Semantics(
                                label: widget.standingIsAllTime
                                    ? 'All-Time Standing'
                                    : 'Weekly Standing',
                                child: Container(
                                  width: 24,
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: primaryColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  alignment: Alignment.center,
                                  child: HugeIcon(
                                    icon: widget.standingIsAllTime
                                        ? HugeIcons.strokeRoundedAward01
                                        : HugeIcons.strokeRoundedCalendar03,
                                    color: primaryColor,
                                    size: 13.5,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          widget.standingIsAllTime ? 'Top 3%' : 'Top 5%',
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: theme.colorScheme.onSurface,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.standingIsAllTime ? '18,940 XP' : '2,480 XP',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: primaryColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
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

  Widget _buildBentoCard({
    required Color surfaceColor,
    required Color lineBorder,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: lineBorder),
      ),
      child: child,
    );
  }
}
