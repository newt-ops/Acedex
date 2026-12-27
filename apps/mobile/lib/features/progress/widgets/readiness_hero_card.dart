import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/ui.dart';
import '../models/progress_models.dart';

/// Card 1: Stream-Scoped Unit Coverage Card across 7 Days, 30 Days, and All Time.
class ReadinessHeroCard extends StatefulWidget {
  final TimeframeData data;
  final ProgressTimeframe timeframe;
  final String stream;

  const ReadinessHeroCard({
    super.key,
    required this.data,
    required this.timeframe,
    required this.stream,
  });

  @override
  State<ReadinessHeroCard> createState() => _ReadinessHeroCardState();
}

class _ReadinessHeroCardState extends State<ReadinessHeroCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _animCtrl;
  late Animation<double> _gaugeAnimation;

  double get _coverageFraction {
    if (widget.data.totalUnits <= 0) return 0.0;
    return (widget.data.completedUnits / widget.data.totalUnits).clamp(0.0, 1.0);
  }

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _gaugeAnimation = Tween<double>(
      begin: 0,
      end: _coverageFraction,
    ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
    _animCtrl.forward();
  }

  @override
  void didUpdateWidget(covariant ReadinessHeroCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldFraction = oldWidget.data.totalUnits > 0
        ? (oldWidget.data.completedUnits / oldWidget.data.totalUnits)
            .clamp(0.0, 1.0)
        : 0.0;
    if (oldFraction != _coverageFraction) {
      _gaugeAnimation = Tween<double>(
        begin: _gaugeAnimation.value,
        end: _coverageFraction,
      ).animate(CurvedAnimation(parent: _animCtrl, curve: Curves.easeOutCubic));
      _animCtrl
        ..reset()
        ..forward();
    }
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentSoftColor =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surfaceColor = AppColors.cardBackground(context);
    final mutedBg = AppColors.mutedSurface(context);

    final isSocial = widget.stream.toLowerCase() == 'social';
    final streamLabel = isSocial ? 'Social Science' : 'Natural Science';
    final totalUnits = widget.data.totalUnits > 0
        ? widget.data.totalUnits
        : ProgressAnalyticsData.defaultTotalUnitsForStream(widget.stream);

    return AcedexBounceable(
      scaleFactor: 0.98,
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
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 19),
                child: Row(
                  children: [
                    SizedBox(
                      width: 72,
                      height: 72,
                      child: AnimatedBuilder(
                        animation: _gaugeAnimation,
                        builder: (context, _) {
                          final pct = (_gaugeAnimation.value * 100).round();
                          return Stack(
                            alignment: Alignment.center,
                            children: [
                              CustomPaint(
                                size: const Size(72, 72),
                                painter: _UnitGaugePainter(
                                  progress: _gaugeAnimation.value,
                                  trackColor: accentSoftColor,
                                  progressColor: accentColor,
                                ),
                              ),
                              Text(
                                '$pct%',
                                style: TextStyle(
                                  fontSize: 17.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Units Covered',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: subtextColor,
                                ),
                              ),
                              Text(
                                streamLabel,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: subtextColor,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          Text(
                            '${widget.data.completedUnits} / $totalUnits units',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.45,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${widget.timeframe.label} · ${widget.data.activeDays} active days',
                            style: TextStyle(
                              fontSize: 11.5,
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
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 3.5,
                child: AnimatedBuilder(
                  animation: _gaugeAnimation,
                  builder: (context, _) {
                    return ColoredBox(
                      color: mutedBg,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: _gaugeAnimation.value.clamp(0.0, 1.0),
                          heightFactor: 1.0,
                          child: ColoredBox(color: accentColor),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UnitGaugePainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color progressColor;

  _UnitGaugePainter({
    required this.progress,
    required this.trackColor,
    required this.progressColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - 13) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final progressPaint = Paint()
      ..color = progressColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * progress.clamp(0.0, 1.0);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      progressPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _UnitGaugePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.progressColor != progressColor;
  }
}
