import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Individual 4-point sparkle placement around the outer flame rim,
/// normalized to a 0..1 square canvas matching the reference flame silhouette.
class FlameSparkleSpec {
  final Offset center;
  final double radius;
  final double phaseOffset;

  const FlameSparkleSpec({
    required this.center,
    required this.radius,
    required this.phaseOffset,
  });
}

/// CustomPainter for Acedex's flat, two-tone streak flame icon (zero glow).
///
/// Faithfully models the uploaded reference silhouette:
/// - Flat elliptical ground shadow beneath the flame base
/// - Asymmetric double-tipped outer flame body in Acedex accent emerald
/// - Soft emerald-cream inner teardrop core for high contrast numeral legibility
/// - 5 crisp 4-point concave diamond sparkles orbiting the perimeter
class StreakFlamePainter extends CustomPainter {
  final Color outerColor;
  final Color innerColor;
  final Color sparkleColor;
  final Color shadowColor;
  final Color outerEdgeAccent;
  final double flameScaleX;
  final double flameScaleY;
  final double flameTiltRadians;
  final double flameOffsetY;
  final double sparklePhase;
  final double entranceProgress;

  const StreakFlamePainter({
    required this.outerColor,
    required this.innerColor,
    required this.sparkleColor,
    required this.shadowColor,
    required this.outerEdgeAccent,
    this.flameScaleX = 1.0,
    this.flameScaleY = 1.0,
    this.flameTiltRadians = 0.0,
    this.flameOffsetY = 0.0,
    this.sparklePhase = 0.0,
    this.entranceProgress = 1.0,
  });

  static const List<FlameSparkleSpec> sparkles = [
    // Top-right large sparkle tucked beside right peak
    FlameSparkleSpec(
      center: Offset(0.675, 0.355),
      radius: 0.068,
      phaseOffset: 0.00,
    ),
    // Mid-right sparkle
    FlameSparkleSpec(
      center: Offset(0.750, 0.610),
      radius: 0.072,
      phaseOffset: 0.22,
    ),
    // Bottom-center sparkle between base and ground shadow
    FlameSparkleSpec(
      center: Offset(0.495, 0.855),
      radius: 0.056,
      phaseOffset: 0.44,
    ),
    // Bottom-left sparkle sitting on lower belly edge
    FlameSparkleSpec(
      center: Offset(0.355, 0.745),
      radius: 0.052,
      phaseOffset: 0.66,
    ),
    // Mid-left sparkle along outer left curve
    FlameSparkleSpec(
      center: Offset(0.255, 0.545),
      radius: 0.062,
      phaseOffset: 0.82,
    ),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // 1. Flat oval ground shadow (zero blur / zero glow)
    final shadowFactor =
        (1.0 - (flameOffsetY.abs() / (h * 0.25))).clamp(0.45, 1.0) *
        entranceProgress.clamp(0.0, 1.0);
    final shadowW = w * 0.42 * shadowFactor;
    final shadowH = h * 0.052 * shadowFactor;
    final shadowRect = Rect.fromCenter(
      center: Offset(w * 0.50, h * 0.905),
      width: shadowW,
      height: shadowH,
    );
    final shadowPaint = Paint()
      ..color = shadowColor
      ..style = PaintingStyle.fill;
    canvas.drawOval(shadowRect, shadowPaint);

    // 2. Transform canvas around flame base pivot for juicy squash-and-stretch + sway
    canvas.save();
    final pivot = Offset(w * 0.50, h * 0.805 + flameOffsetY);
    canvas.translate(pivot.dx, pivot.dy);
    canvas.rotate(flameTiltRadians);
    canvas.scale(flameScaleX, flameScaleY);
    canvas.translate(-w * 0.50, -h * 0.805);

    // 3. Asymmetric double-tipped outer flame path
    final outerPath = _buildOuterFlamePath(w, h);
    final outerPaint = Paint()
      ..color = outerColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(outerPath, outerPaint);

    // Crisp hairline contour on outer flame for sharp definition in both themes
    final strokePaint = Paint()
      ..color = outerEdgeAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, w * 0.008)
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(outerPath, strokePaint);

    // 4. Inner lighter teardrop core
    final innerPath = _buildInnerCorePath(w, h);
    final innerPaint = Paint()
      ..color = innerColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(innerPath, innerPaint);

    canvas.restore();

    // 5. Crisp 4-point concave diamond sparkles orbiting the flame rim
    final spPaint = Paint()
      ..color = sparkleColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    for (final s in sparkles) {
      final localT = (sparklePhase + s.phaseOffset) % 1.0;
      // Smooth twinkle wave (0.65 -> 1.15) modulated by entrance progress
      final wave = 0.72 + 0.36 * math.sin(localT * math.pi * 2);
      final pop = (entranceProgress * 1.35 - s.phaseOffset * 0.35).clamp(
        0.0,
        1.0,
      );
      final radius = w * s.radius * wave * _easeOutBack(pop);
      if (radius <= 0.5) continue;

      final center = Offset(
        w * s.center.dx,
        h * s.center.dy + flameOffsetY * 0.35,
      );
      final angle = 0.14 * math.sin(localT * math.pi * 2);

      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      final star = _buildFourPointSparkle(radius);
      canvas.drawPath(star, spPaint);
      canvas.restore();
    }
  }

  /// Outer silhouette matching the plump asymmetric 2-tip flame.
  Path _buildOuterFlamePath(double w, double h) {
    final p = Path();
    // Start at bottom center of plump belly
    p.moveTo(w * 0.50, h * 0.805);

    // Sweep up left plump belly toward tall primary peak
    p.cubicTo(w * 0.30, h * 0.805, w * 0.215, h * 0.665, w * 0.245, h * 0.495);
    p.cubicTo(w * 0.268, h * 0.365, w * 0.345, h * 0.250, w * 0.405, h * 0.145);

    // Rounded primary left peak tip
    p.cubicTo(w * 0.425, h * 0.108, w * 0.468, h * 0.108, w * 0.488, h * 0.150);

    // Descend into smooth notch valley between the two flame tongues
    p.cubicTo(w * 0.515, h * 0.205, w * 0.530, h * 0.295, w * 0.558, h * 0.302);
    p.cubicTo(w * 0.585, h * 0.308, w * 0.598, h * 0.235, w * 0.635, h * 0.228);

    // Secondary rounded right peak tip
    p.cubicTo(w * 0.672, h * 0.222, w * 0.692, h * 0.268, w * 0.708, h * 0.340);

    // Sweep down plump right belly back to bottom center
    p.cubicTo(w * 0.752, h * 0.515, w * 0.768, h * 0.665, w * 0.688, h * 0.748);
    p.cubicTo(w * 0.638, h * 0.798, w * 0.578, h * 0.805, w * 0.50, h * 0.805);

    p.close();
    return p;
  }

  /// Inner teardrop core centered to frame the streak numeral.
  Path _buildInnerCorePath(double w, double h) {
    final p = Path();
    // Bottom center of inner teardrop
    p.moveTo(w * 0.505, h * 0.762);

    // Left curve up to rounded inner apex
    p.cubicTo(w * 0.395, h * 0.762, w * 0.342, h * 0.665, w * 0.365, h * 0.552);
    p.cubicTo(w * 0.382, h * 0.468, w * 0.425, h * 0.392, w * 0.456, h * 0.335);

    // Smooth inner peak
    p.cubicTo(w * 0.472, h * 0.304, w * 0.502, h * 0.308, w * 0.520, h * 0.344);

    // Slight soft shoulder on right curve of inner core
    p.cubicTo(w * 0.548, h * 0.400, w * 0.570, h * 0.445, w * 0.605, h * 0.495);
    p.cubicTo(w * 0.652, h * 0.562, w * 0.665, h * 0.665, w * 0.605, h * 0.728);
    p.cubicTo(w * 0.575, h * 0.758, w * 0.542, h * 0.762, w * 0.505, h * 0.762);

    p.close();
    return p;
  }

  /// Crisp rounded 4-point concave diamond sparkle matching the reference.
  Path _buildFourPointSparkle(double r) {
    final p = Path();
    final inner = r * 0.28;
    final tipCurve = r * 0.14;

    // Top tip
    p.moveTo(-tipCurve, -r * 0.88);
    p.quadraticBezierTo(0, -r, tipCurve, -r * 0.88);
    // Right curve & tip
    p.quadraticBezierTo(inner, -inner, r * 0.88, -tipCurve);
    p.quadraticBezierTo(r, 0, r * 0.88, tipCurve);
    // Bottom curve & tip
    p.quadraticBezierTo(inner, inner, tipCurve, r * 0.88);
    p.quadraticBezierTo(0, r, -tipCurve, r * 0.88);
    // Left curve & tip
    p.quadraticBezierTo(-inner, inner, -r * 0.88, tipCurve);
    p.quadraticBezierTo(-r, 0, -r * 0.88, -tipCurve);
    // Back to top
    p.quadraticBezierTo(-inner, -inner, -tipCurve, -r * 0.88);
    p.close();
    return p;
  }

  double _easeOutBack(double x) {
    if (x <= 0) return 0;
    if (x >= 1) return 1;
    const c1 = 1.70158;
    const c3 = c1 + 1;
    return 1 + c3 * math.pow(x - 1, 3) + c1 * math.pow(x - 1, 2);
  }

  @override
  bool shouldRepaint(covariant StreakFlamePainter oldDelegate) {
    return oldDelegate.outerColor != outerColor ||
        oldDelegate.innerColor != innerColor ||
        oldDelegate.sparkleColor != sparkleColor ||
        oldDelegate.shadowColor != shadowColor ||
        oldDelegate.outerEdgeAccent != outerEdgeAccent ||
        oldDelegate.flameScaleX != flameScaleX ||
        oldDelegate.flameScaleY != flameScaleY ||
        oldDelegate.flameTiltRadians != flameTiltRadians ||
        oldDelegate.flameOffsetY != flameOffsetY ||
        oldDelegate.sparklePhase != sparklePhase ||
        oldDelegate.entranceProgress != entranceProgress;
  }
}
