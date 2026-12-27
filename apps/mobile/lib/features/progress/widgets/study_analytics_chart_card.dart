import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/ui.dart';
import '../models/progress_models.dart';

/// Card 4: Interactive Study & Accuracy Analytics Chart (Tap & Scrub)
///
/// - Hours mode: tall rounded column bars with muted track rails & highlighted active bar
/// - Accuracy mode: smooth cubic-bezier area curve with gradient fill & vertical scrub line
/// - Strictly zero-glow: crisp solid floating callout pill tooltip & no translucent dot halos
class StudyAnalyticsChartCard extends StatefulWidget {
  final TimeframeData data;

  const StudyAnalyticsChartCard({super.key, required this.data});

  @override
  State<StudyAnalyticsChartCard> createState() =>
      _StudyAnalyticsChartCardState();
}

class _StudyAnalyticsChartCardState extends State<StudyAnalyticsChartCard> {
  ChartMetricType _metric = ChartMetricType.hours;
  late int _activeIdx;

  @override
  void initState() {
    super.initState();
    _activeIdx = widget.data.points.isEmpty ? 0 : widget.data.points.length - 1;
  }

  @override
  void didUpdateWidget(covariant StudyAnalyticsChartCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.data != widget.data) {
      _activeIdx =
          widget.data.points.isEmpty ? 0 : widget.data.points.length - 1;
    }
  }

  void _selectColumnFromDx(double dx, double width) {
    final count = widget.data.points.length;
    if (width <= 0 || count == 0) return;
    final slotW = width / count;
    final idx = (dx / slotW).floor().clamp(0, count - 1);
    if (idx != _activeIdx) {
      setState(() => _activeIdx = idx);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final inactiveBarColor =
        isDark ? const Color(0xFF164A30) : const Color(0xFFB7E0C7);
    final trackColor =
        isDark ? AppColors.darkRaised : AppColors.lightMutedSurface;
    final subtextColor = isDark
        ? AppColors.darkSubtext
        : AppColors.lightSubtext;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surfaceColor = AppColors.cardBackground(context);
    final cardBg = isDark ? AppColors.darkRaised : AppColors.lightRaised;

    final points = widget.data.points;
    final activeIdx =
        points.isEmpty ? 0 : _activeIdx.clamp(0, points.length - 1);
    final activePt = points.isEmpty
        ? const TimeframePoint(
            short: '-',
            label: 'No Activity',
            hours: 0,
            qs: 0,
            acc: 0,
          )
        : points[activeIdx];
    final dailyTargetHours =
        (widget.data.dailyGoalMinutes / 60).clamp(0.5, 8.0);
    final goalLabel = dailyTargetHours == dailyTargetHours.roundToDouble()
        ? '${dailyTargetHours.toInt()}h'
        : '${dailyTargetHours.toStringAsFixed(1)}h';

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: lineColor),
      ),
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Title + Compact 2-Tab Segmented Control
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Activity Trend',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.25,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      _metric == ChartMetricType.hours
                          ? 'Target: $goalLabel/day'
                          : 'Target: 80%',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: subtextColor,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                height: 30,
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: trackColor,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(color: lineColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _ChartMetricTab(
                      label: 'Hours',
                      isSelected: _metric == ChartMetricType.hours,
                      activeBg: surfaceColor,
                      lineColor: lineColor,
                      subtextColor: subtextColor,
                      onTap: () =>
                          setState(() => _metric = ChartMetricType.hours),
                    ),
                    _ChartMetricTab(
                      label: 'Accuracy',
                      isSelected: _metric == ChartMetricType.accuracy,
                      activeBg: surfaceColor,
                      lineColor: lineColor,
                      subtextColor: subtextColor,
                      onTap: () =>
                          setState(() => _metric = ChartMetricType.accuracy),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Open Inline Readout Strip
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  activePt.label,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                Text(
                  '${activePt.hours.toStringAsFixed(1)}h · ${activePt.qs} Qs · ${activePt.acc}%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: subtextColor,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          // Interactive Scrubbable Chart Area
          LayoutBuilder(
            builder: (context, constraints) {
              final chartW = constraints.maxWidth;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (details) =>
                    _selectColumnFromDx(details.localPosition.dx, chartW),
                onHorizontalDragUpdate: (details) =>
                    _selectColumnFromDx(details.localPosition.dx, chartW),
                child: SizedBox(
                  height: 168,
                  width: chartW,
                  child: CustomPaint(
                    size: Size(chartW, 168),
                    painter: _StudyAnalyticsChartPainter(
                      points: points,
                      activeIdx: activeIdx,
                      metric: _metric,
                      isDark: isDark,
                      dailyTargetHours: dailyTargetHours,
                      accentColor: accentColor,
                      inactiveBarColor: inactiveBarColor,
                      trackColor: trackColor,
                      lineColor: lineColor,
                      subtextColor: subtextColor,
                      cardBg: cardBg,
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 10),

          // Open 3-Column Footer Totals Strip
          Container(
            padding: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: lineColor)),
            ),
            child: Row(
              children: [
                _FooterStat(
                  label: 'Total',
                  value: widget.data.footerHours,
                  subtextColor: subtextColor,
                ),
                Container(width: 1, height: 28, color: lineColor),
                _FooterStat(
                  label: 'Accuracy',
                  value: widget.data.footerAcc,
                  subtextColor: subtextColor,
                ),
                Container(width: 1, height: 28, color: lineColor),
                _FooterStat(
                  label: 'Questions',
                  value: widget.data.footerQs,
                  subtextColor: subtextColor,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _FooterStat extends StatelessWidget {
  final String label;
  final String value;
  final Color subtextColor;

  const _FooterStat({
    required this.label,
    required this.value,
    required this.subtextColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: subtextColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChartMetricTab extends StatelessWidget {
  final String label;
  final bool isSelected;
  final Color activeBg;
  final Color lineColor;
  final Color subtextColor;
  final VoidCallback onTap;

  const _ChartMetricTab({
    required this.label,
    required this.isSelected,
    required this.activeBg,
    required this.lineColor,
    required this.subtextColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AcedexBounceable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
          color: isSelected ? activeBg : Colors.transparent,
          borderRadius: BorderRadius.circular(7),
          border: isSelected ? Border.all(color: lineColor, width: 1) : null,
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: isSelected ? theme.colorScheme.onSurface : subtextColor,
          ),
        ),
      ),
    );
  }
}

class _StudyAnalyticsChartPainter extends CustomPainter {
  final List<TimeframePoint> points;
  final int activeIdx;
  final ChartMetricType metric;
  final bool isDark;
  final double dailyTargetHours;
  final Color accentColor;
  final Color inactiveBarColor;
  final Color trackColor;
  final Color lineColor;
  final Color subtextColor;
  final Color cardBg;

  _StudyAnalyticsChartPainter({
    required this.points,
    required this.activeIdx,
    required this.metric,
    required this.isDark,
    required this.dailyTargetHours,
    required this.accentColor,
    required this.inactiveBarColor,
    required this.trackColor,
    required this.lineColor,
    required this.subtextColor,
    required this.cardBg,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    final chartBottom = size.height - 26;
    const chartTop = 32.0; // Headroom for floating callout pill tooltip
    final chartH = chartBottom - chartTop;
    final count = points.length;
    final colSlotW = size.width / count;
    final barW = math.min(22.0, colSlotW * 0.48).clamp(8.0, 22.0);
    final isHours = metric == ChartMetricType.hours;

    double highestHour = dailyTargetHours;
    if (isHours) {
      for (final p in points) {
        if (p.hours > highestHour) highestHour = p.hours;
      }
    }
    final maxVal = isHours ? (highestHour * 1.25).clamp(2.0, 12.0) : 100.0;
    final targetVal = isHours ? dailyTargetHours : 80.0;

    double getY(double val) {
      final norm = (val / maxVal).clamp(0.0, 1.0);
      return chartBottom - norm * chartH;
    }

    final coords = <Offset>[
      for (int i = 0; i < count; i++)
        Offset(
          i * colSlotW + colSlotW / 2,
          getY(isHours ? points[i].hours : points[i].acc.toDouble()),
        ),
    ];

    // 1. Subtle baseline
    canvas.drawLine(
      Offset(4, chartBottom),
      Offset(size.width - 4, chartBottom),
      Paint()
        ..color = lineColor
        ..strokeWidth = 1.0,
    );

    if (isHours) {
      // 2a. Full-height muted track rails behind every column
      final trackPaint = Paint()..color = trackColor;
      for (int i = 0; i < count; i++) {
        final c = coords[i];
        final trackRect = Rect.fromLTWH(
          c.dx - barW / 2,
          chartTop,
          barW,
          chartH,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(trackRect, const Radius.circular(7)),
          trackPaint,
        );
      }

      // 2b. Horizontal dashed daily target line
      _drawDashedLine(
        canvas,
        Offset(4, getY(targetVal)),
        Offset(size.width - 4, getY(targetVal)),
        Paint()
          ..color = accentColor.withValues(alpha: 0.45)
          ..strokeWidth = 1.1,
      );

      // 2c. Value bars (clean two-tone emerald)
      for (int i = 0; i < count; i++) {
        final c = coords[i];
        final val = points[i].hours;
        if (val <= 0) continue;
        final isSelected = i == activeIdx;
        final barH = (chartBottom - c.dy).clamp(5.0, chartH);
        final barRect = Rect.fromLTWH(
          c.dx - barW / 2,
          chartBottom - barH,
          barW,
          barH,
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(barRect, const Radius.circular(7)),
          Paint()..color = isSelected ? accentColor : inactiveBarColor,
        );
      }
    } else {
      // 2d. Horizontal dashed 80% accuracy target line
      _drawDashedLine(
        canvas,
        Offset(4, getY(targetVal)),
        Offset(size.width - 4, getY(targetVal)),
        Paint()
          ..color = accentColor.withValues(alpha: 0.42)
          ..strokeWidth = 1.1,
      );

      // 2e. Smooth cubic-bezier curve & soft vertical gradient area fill
      if (coords.length > 1) {
        final curvePath = Path()..moveTo(coords[0].dx, coords[0].dy);
        for (int i = 0; i < coords.length - 1; i++) {
          final p0 = coords[i];
          final p1 = coords[i + 1];
          final midX = (p0.dx + p1.dx) / 2;
          curvePath.cubicTo(midX, p0.dy, midX, p1.dy, p1.dx, p1.dy);
        }

        final areaPath = Path.from(curvePath)
          ..lineTo(coords.last.dx, chartBottom)
          ..lineTo(coords.first.dx, chartBottom)
          ..close();

        final areaPaint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              accentColor.withValues(alpha: isDark ? 0.28 : 0.22),
              accentColor.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTWH(0, chartTop, size.width, chartH));
        canvas.drawPath(areaPath, areaPaint);

        // 2f. Vertical dashed scrub cursor line at active point
        final activeC = coords[activeIdx.clamp(0, coords.length - 1)];
        _drawDashedLine(
          canvas,
          Offset(activeC.dx, chartTop + 2),
          Offset(activeC.dx, chartBottom),
          Paint()
            ..color = accentColor.withValues(alpha: 0.5)
            ..strokeWidth = 1.1,
          dashWidth: 3.5,
          dashSpace: 3.5,
        );

        canvas.drawPath(
          curvePath,
          Paint()
            ..color = accentColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.2
            ..strokeCap = StrokeCap.round
            ..strokeJoin = StrokeJoin.round,
        );
      }

      // 2g. Crisp dot markers (strictly zero translucent halo / glow)
      for (int i = 0; i < count; i++) {
        final c = coords[i];
        final isSelected = i == activeIdx;
        if (isSelected) {
          canvas.drawCircle(c, 4.6, Paint()..color = cardBg);
          canvas.drawCircle(
            c,
            4.6,
            Paint()
              ..color = accentColor
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2.5,
          );
        } else {
          canvas.drawCircle(c, 2.5, Paint()..color = cardBg);
          canvas.drawCircle(
            c,
            2.5,
            Paint()
              ..color = accentColor.withValues(alpha: 0.78)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1.6,
          );
        }
      }
    }

    // 3. Floating Callout Pill Tooltip above active bar/point (zero glow)
    final safeIdx = activeIdx.clamp(0, count - 1);
    final activePoint = points[safeIdx];
    final activeCoord = coords[safeIdx];
    final tooltipText = isHours
        ? (activePoint.hours == 0
            ? '0h'
            : '${activePoint.hours.toStringAsFixed(1)}h')
        : '${activePoint.acc}%';
    final anchorY = isHours
        ? (activePoint.hours <= 0
            ? chartBottom - 6
            : activeCoord.dy.clamp(chartTop, chartBottom))
        : activeCoord.dy.clamp(chartTop, chartBottom);
    _drawCalloutPill(
      canvas,
      size,
      anchor: Offset(activeCoord.dx, anchorY),
      text: tooltipText,
      bgColor: accentColor,
    );

    // 4. X-axis labels (thin out automatically if > 10 points)
    final labelStep = count <= 10 ? 1 : (count / 6).ceil();
    for (int i = 0; i < count; i++) {
      final isSelected = i == safeIdx;
      final showLabel = isSelected ||
          i == 0 ||
          i == count - 1 ||
          (i % labelStep == 0 && (i - safeIdx).abs() >= 1);
      if (!showLabel) continue;

      final textPainter = TextPainter(
        text: TextSpan(
          text: points[i].short,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
            color: isSelected ? accentColor : subtextColor,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final x = (coords[i].dx - textPainter.width / 2)
          .clamp(0.0, size.width - textPainter.width);
      textPainter.paint(canvas, Offset(x, chartBottom + 8));
    }
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset start,
    Offset end,
    Paint paint, {
    double dashWidth = 4.0,
    double dashSpace = 4.0,
  }) {
    final dx = end.dx - start.dx;
    final dy = end.dy - start.dy;
    final distance = math.sqrt(dx * dx + dy * dy);
    if (distance <= 0) return;
    final ux = dx / distance;
    final uy = dy / distance;
    double traveled = 0;
    while (traveled < distance) {
      final segEnd = math.min(traveled + dashWidth, distance);
      canvas.drawLine(
        Offset(start.dx + ux * traveled, start.dy + uy * traveled),
        Offset(start.dx + ux * segEnd, start.dy + uy * segEnd),
        paint,
      );
      traveled += dashWidth + dashSpace;
    }
  }

  void _drawCalloutPill(
    Canvas canvas,
    Size size, {
    required Offset anchor,
    required String text,
    required Color bgColor,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          color: Colors.white,
          fontFeatures: [FontFeature.tabularFigures()],
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    final pillW = tp.width + 14;
    const pillH = 20.0;
    const pointerH = 4.0;
    const gap = 6.0;

    final left = (anchor.dx - pillW / 2).clamp(2.0, size.width - pillW - 2.0);
    final top = (anchor.dy - gap - pointerH - pillH).clamp(0.0, size.height);
    final rect = Rect.fromLTWH(left, top, pillW, pillH);

    final pillPaint = Paint()..color = bgColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(999)),
      pillPaint,
    );

    final px = anchor.dx.clamp(left + 7, left + pillW - 7);
    final pointer = Path()
      ..moveTo(px - 3.5, top + pillH - 0.5)
      ..lineTo(px + 3.5, top + pillH - 0.5)
      ..lineTo(px, top + pillH + pointerH)
      ..close();
    canvas.drawPath(pointer, pillPaint);

    tp.paint(
      canvas,
      Offset(left + (pillW - tp.width) / 2, top + (pillH - tp.height) / 2),
    );
  }

  @override
  bool shouldRepaint(covariant _StudyAnalyticsChartPainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.activeIdx != activeIdx ||
        oldDelegate.metric != metric ||
        oldDelegate.isDark != isDark ||
        oldDelegate.dailyTargetHours != dailyTargetHours ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.inactiveBarColor != inactiveBarColor ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.lineColor != lineColor;
  }
}
