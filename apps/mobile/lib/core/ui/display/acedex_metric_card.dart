import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../theme/app_colors.dart';
import '../animations/bounceable.dart';

/// Reusable zero-glow analytics KPI card with a tinted icon badge,
/// optional top-right mini sparkline or trailing slot, bold tabular metric
/// above its label, and a flush animated bottom progress/accent bar.
class AcedexMetricCard extends StatelessWidget {
  final List<List<dynamic>> icon;
  final String label;
  final String value;
  final Color accentColor;
  final double? progress;
  final bool fullAccentBar;
  final List<double>? sparklinePoints;
  final String? deltaText;
  final bool deltaPositive;
  final Widget? trailing;
  final VoidCallback? onTap;
  final String? tooltip;
  final String? semanticLabel;

  const AcedexMetricCard({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.accentColor,
    this.progress,
    this.fullAccentBar = false,
    this.sparklinePoints,
    this.deltaText,
    this.deltaPositive = true,
    this.trailing,
    this.onTap,
    this.tooltip,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final surfaceColor = AppColors.cardBackground(context);
    final borderColor = AppColors.border(context);
    final trackColor = AppColors.mutedSurface(context);
    final textColor = AppColors.primaryText(context);
    final subtextColor = AppColors.secondaryText(context);
    final iconTint = accentColor.withValues(alpha: isDark ? 0.16 : 0.11);
    final clampedProgress = (progress ?? 0.0).clamp(0.0, 1.0);
    final barColor = fullAccentBar
        ? accentColor.withValues(alpha: isDark ? 0.55 : 0.45)
        : accentColor;
    final barFactor = fullAccentBar ? 1.0 : clampedProgress;

    final cardContent = Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 1),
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
                // Top row: rounded icon badge + sparkline / trailing slot
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                        color: iconTint,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      alignment: Alignment.center,
                      child: HugeIcon(
                        icon: icon,
                        color: accentColor,
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: trailing ??
                            (sparklinePoints != null
                                ? MiniSparkline(
                                    points: sparklinePoints!,
                                    color: accentColor,
                                    width: 56,
                                    height: 22,
                                  )
                                : const SizedBox.shrink()),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // Primary tabular metric + optional inline delta
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          value,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.5,
                            height: 1.1,
                            color: textColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    if (deltaText != null && deltaText!.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Text(
                        deltaText!,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: deltaPositive
                              ? (isDark ? AppColors.darkSuccess : AppColors.success)
                              : (isDark ? AppColors.darkError : AppColors.error),
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ],
                ),

                const SizedBox(height: 3),

                // Single muted primary label
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.1,
                    color: subtextColor,
                  ),
                ),
              ],
            ),
          ),

          // Flush 3.5px bottom progress / accent bar
          Container(
            height: 3.5,
            color: trackColor,
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 520),
              curve: Curves.easeOutCubic,
              tween: Tween<double>(begin: 0.0, end: barFactor),
              builder: (context, animatedFactor, _) {
                return FractionallySizedBox(
                  widthFactor: animatedFactor,
                  child: Container(
                    color: barColor,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );

    Widget result = AcedexBounceable(
      scaleFactor: 0.955,
      onTap: onTap ?? () {},
      enableHaptics: true,
      child: cardContent,
    );
    if (semanticLabel != null) {
      result = Semantics(
        button: onTap != null,
        label: semanticLabel,
        child: result,
      );
    }
    if (tooltip != null) {
      result = Tooltip(
        message: tooltip!,
        child: result,
      );
    }
    return result;
  }
}

/// Minimalist horizontal-fade mini sparkline (strictly zero glow).
///
/// Draws a calm subtle flat baseline when [points] is empty or all-equal,
/// and a smooth cubic bezier curve with an endpoint dot when series data varies.
class MiniSparkline extends StatelessWidget {
  final List<double> points;
  final Color color;
  final double width;
  final double height;

  const MiniSparkline({
    super.key,
    required this.points,
    required this.color,
    this.width = 56,
    this.height = 22,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _MiniSparklinePainter(
          points: points,
          color: color,
        ),
      ),
    );
  }
}

class _MiniSparklinePainter extends CustomPainter {
  final List<double> points;
  final Color color;

  const _MiniSparklinePainter({
    required this.points,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const padX = 2.0;
    const padY = 4.0;
    final drawW = size.width - padX * 2;
    final drawH = size.height - padY * 2;

    if (drawW <= 0 || drawH <= 0) return;

    final hasVariance = points.length >= 2 &&
        points.any((p) => (p - points.first).abs() > 0.001);

    if (!hasVariance) {
      final y = size.height - padY - 1;
      final paint = Paint()
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: 0.08),
            color.withValues(alpha: 0.35),
          ],
        ).createShader(Rect.fromLTWH(padX, 0, drawW, size.height))
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;

      canvas.drawLine(Offset(padX, y), Offset(size.width - padX, y), paint);
      return;
    }

    double minVal = points.first;
    double maxVal = points.first;
    for (final p in points) {
      if (p < minVal) minVal = p;
      if (p > maxVal) maxVal = p;
    }
    final span = (maxVal - minVal).abs();

    final coords = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final x = padX + (drawW * (i / (points.length - 1)));
      final norm = span > 0 ? (points[i] - minVal) / span : 0.5;
      final y = padY + drawH * (1.0 - norm);
      coords.add(Offset(x, y));
    }

    final path = Path()..moveTo(coords.first.dx, coords.first.dy);
    for (var i = 1; i < coords.length; i++) {
      final prev = coords[i - 1];
      final curr = coords[i];
      final midX = (prev.dx + curr.dx) / 2;
      path.cubicTo(midX, prev.dy, midX, curr.dy, curr.dx, curr.dy);
    }

    final strokePaint = Paint()
      ..shader = LinearGradient(
        colors: [
          color.withValues(alpha: 0.14),
          color.withValues(alpha: 0.92),
        ],
      ).createShader(Rect.fromLTWH(padX, 0, drawW, size.height))
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;

    canvas.drawPath(path, strokePaint);

    // Subtle crisp endpoint dot (zero glow)
    final endPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawCircle(coords.last, 2.3, endPaint);
  }

  @override
  bool shouldRepaint(_MiniSparklinePainter oldDelegate) {
    if (oldDelegate.color != color) return true;
    if (oldDelegate.points.length != points.length) return true;
    for (var i = 0; i < points.length; i++) {
      if (oldDelegate.points[i] != points[i]) return true;
    }
    return false;
  }
}
