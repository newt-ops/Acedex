import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';
import '../../../core/ui/display/flip_clock_tile.dart';
import '../../../core/ui/feedback/acedex_dialog.dart';
import '../../../core/widgets/countdown_widget_service.dart';

/// EUEE Remaining Study Time Flip Clock Countdown Card
///
/// Zero-glow split-flap design:
/// - Header: subtle live pulse dot + "STUDY TIME REMAINING" + EUEE target label
/// - Body: 3 mechanical 3D split-flap tiles (Days / Hours / Mins)
/// - Footer: honest readiness meter + formatted exam date
class HeroCountdownCard extends StatefulWidget {
  final int readinessScore;
  final DateTime? targetDate;

  const HeroCountdownCard({
    super.key,
    required this.readinessScore,
    this.targetDate,
  });

  @override
  State<HeroCountdownCard> createState() => _HeroCountdownCardState();
}

class _HeroCountdownCardState extends State<HeroCountdownCard> {
  static const List<String> _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  late DateTime _effectiveTarget;
  late Duration _remaining;
  bool _pulseOn = true;
  Timer? _tickTimer;

  void _recomputeCountdown() {
    DateTime target = widget.targetDate ?? DateTime(2026, 6, 8, 9, 0);
    final now = DateTime.now();
    if (target.isBefore(now)) {
      target = DateTime(now.year + 1, 6, 8, 9, 0);
    }
    _effectiveTarget = target;
    final diff = target.difference(now);
    _remaining = diff.isNegative ? Duration.zero : diff;
  }

  String _formatTargetDate(DateTime date) {
    return '${_months[date.month - 1]} ${date.day}, ${date.year}';
  }

  @override
  void initState() {
    super.initState();
    _recomputeCountdown();
    unawaited(CountdownWidgetService.instance.syncTargetDate(_effectiveTarget));
    _tickTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _pulseOn = !_pulseOn;
        _recomputeCountdown();
      });
    });
  }

  @override
  void didUpdateWidget(HeroCountdownCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetDate != widget.targetDate) {
      setState(_recomputeCountdown);
      unawaited(
        CountdownWidgetService.instance.syncTargetDate(_effectiveTarget),
      );
    }
  }

  Future<void> _onAddWidgetTap() async {
    HapticFeedback.selectionClick();
    await CountdownWidgetService.instance.syncTargetDate(_effectiveTarget);
    final accepted = await CountdownWidgetService.instance.requestPinWidget();
    if (!mounted || accepted) return;
    await showAcedexDialog<void>(
      context,
      title: 'Add Widget',
      message: 'Touch and hold your home screen, open Widgets, and pick Acedex.',
      confirmLabel: 'OK',
    );
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final primaryColor =
        isDark ? AppColors.accentDark : AppColors.accentLight;
    final surfaceColor = AppColors.cardBackground(context);
    final mutedBg = AppColors.mutedSurface(context);
    final lineBorder = AppColors.border(context);
    final textColor = AppColors.primaryText(context);
    final subtextColor = AppColors.secondaryText(context);

    final totalSeconds = _remaining.inSeconds;
    final days = totalSeconds ~/ 86400;
    final hours = (totalSeconds % 86400) ~/ 3600;
    final mins = (totalSeconds % 3600) ~/ 60;

    final progress = (widget.readinessScore / 100).clamp(0.0, 1.0);

    return AcedexBounceable(
      scaleFactor: 0.978,
      onTap: () {},
      child: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: lineBorder, width: 1),
        ),
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top row: live status indicator + title + EUEE target
          Row(
            children: [
              AnimatedOpacity(
                duration: const Duration(milliseconds: 320),
                opacity: _pulseOn ? 1.0 : 0.3,
                child: Container(
                  width: 6.5,
                  height: 6.5,
                  decoration: BoxDecoration(
                    color: primaryColor,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'STUDY TIME REMAINING',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.65,
                    color: subtextColor,
                  ),
                ),
              ),
              Tooltip(
                message: 'Until EUEE Exam',
                child: Semantics(
                  label: 'Until EUEE Exam',
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedTarget01,
                        color: subtextColor,
                        size: 12,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'EUEE',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.45,
                          color: subtextColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: 'Add home widget',
                child: Semantics(
                  button: true,
                  label: 'Add countdown widget to home screen',
                  child: AcedexBounceable(
                    key: const Key('add_countdown_widget_button'),
                    scaleFactor: 0.9,
                    onTap: _onAddWidgetTap,
                    child: Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        color: mutedBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: lineBorder, width: 1),
                      ),
                      alignment: Alignment.center,
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedPlusSignSquare,
                        color: primaryColor,
                        size: 14,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 13),

          // Middle row: 3-unit solid emerald split-flap clock
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _buildFlipUnit(
                  value: days.toString().padLeft(2, '0'),
                  label: 'DAYS',
                  subtextColor: subtextColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFlipUnit(
                  value: hours.toString().padLeft(2, '0'),
                  label: 'HOURS',
                  subtextColor: subtextColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildFlipUnit(
                  value: mins.toString().padLeft(2, '0'),
                  label: 'MINS',
                  subtextColor: subtextColor,
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // Bottom row: honest readiness bar + exam target date
          Container(
            padding: const EdgeInsets.only(top: 11),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: lineBorder, width: 1)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '${widget.readinessScore}% Ready',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.2,
                        color: textColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    Text(
                      _formatTargetDate(_effectiveTarget),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.1,
                        color: subtextColor,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 6,
                    color: mutedBg,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: TweenAnimationBuilder<double>(
                        duration: const Duration(milliseconds: 520),
                        curve: Curves.easeOutCubic,
                        tween: Tween<double>(begin: 0.0, end: progress),
                        builder: (context, animatedWidth, _) {
                          return FractionallySizedBox(
                            widthFactor: animatedWidth,
                            child: Container(
                              decoration: BoxDecoration(
                                color: primaryColor,
                                borderRadius: BorderRadius.circular(999),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildFlipUnit({
    required String value,
    required String label,
    required Color subtextColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FlipClockTile(
          value: value,
          height: 72,
          fontSize: 42,
        ),
        const SizedBox(height: 7),
        Text(
          label,
          maxLines: 1,
          style: TextStyle(
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
            color: subtextColor,
          ),
        ),
      ],
    );
  }
}
