import 'dart:ui' show PointMode;
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

/// Zero-glow woven diamond dot-matrix background for Acedex screens.
///
/// Renders a matte neutral canvas (`AppColors.darkBackground` /
/// `AppColors.lightBackground`) topped by a repeating staggered diamond
/// dot-matrix pattern painted via 4 opacity-bucketed [PointMode.points] calls
/// inside a [RepaintBoundary] so scrolling stays locked at 60/120 fps.
class AcedexAppBackground extends StatelessWidget {
  final Widget child;
  final bool subtle;

  const AcedexAppBackground({
    super.key,
    required this.child,
    this.subtle = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor =
        isDark ? AppColors.darkBackground : AppColors.lightBackground;

    return ColoredBox(
      color: bgColor,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: AcedexDotPatternLayer(
              subtle: subtle,
              forceLightDots: isDark,
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// Reusable zero-glow woven diamond dot-matrix pattern layer.
///
/// Can be layered directly over solid/gradient headers (with [forceLightDots]
/// set to `true` for dark or emerald surfaces) or full-screen neutral canvases.
class AcedexDotPatternLayer extends StatelessWidget {
  final bool subtle;
  final bool? forceLightDots;

  const AcedexDotPatternLayer({
    super.key,
    this.subtle = false,
    this.forceLightDots,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final useLightDots = forceLightDots ?? isDark;

    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          isComplex: true,
          willChange: false,
          painter: _WovenDiamondDotPainter(
            isDark: useLightDots,
            subtle: subtle,
          ),
        ),
      ),
    );
  }
}

class _WovenDiamondDotPainter extends CustomPainter {
  final bool isDark;
  final bool subtle;

  const _WovenDiamondDotPainter({
    required this.isDark,
    required this.subtle,
  });

  static const double _pitch = 10.5;
  static const int _period = 14;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final cols = (size.width / _pitch).ceil() + 1;
    final rows = (size.height / _pitch).ceil() + 1;

    final buckets = List<List<Offset>>.generate(4, (_) => <Offset>[]);
    final half = _period / 2.0;

    for (var gy = 0; gy < rows; gy++) {
      final y = gy * _pitch;
      // Normalized [-0.5, 0.5) inside primary and staggered cells
      final vy = ((gy % _period) / _period) - 0.5;
      final vy2 = (((gy + half) % _period) / _period) - 0.5;
      final absV = vy.abs();
      final absV2 = vy2.abs();

      for (var gx = 0; gx < cols; gx++) {
        final x = gx * _pitch;
        final vx = ((gx % _period) / _period) - 0.5;
        final vx2 = (((gx + half) % _period) / _period) - 0.5;

        // Primary upright diamond + staggered secondary diamond weave
        final d1 = vx.abs() + absV;
        final d2 = vx2.abs() + absV2;

        // Vertical corridor rib connecting diamond peaks cleanly
        final inCorridor = vx.abs() <= 0.145 && absV >= 0.25;

        double strength = 0.0;
        if (d1 <= 0.41) {
          final norm = 1.0 - (d1 / 0.41);
          // Slight hollow eye in diamond core for crisp woven texture
          final coreCarve = d1 < 0.08 ? 0.55 : 1.0;
          strength = (0.35 + norm * 0.65) * coreCarve;
        }
        if (d2 <= 0.34) {
          final norm2 = 1.0 - (d2 / 0.34);
          final s2 = 0.30 + norm2 * 0.58;
          if (s2 > strength) strength = s2;
        }
        if (inCorridor) {
          final rib = 0.42 + (0.145 - vx.abs()) * 2.0;
          if (rib > strength) strength = rib.clamp(0.0, 0.72);
        }

        // Skip completely empty cells for clean negative space
        if (strength < 0.20) continue;

        final bucketIdx = strength >= 0.80
            ? 3
            : strength >= 0.60
                ? 2
                : strength >= 0.40
                    ? 1
                    : 0;
        buckets[bucketIdx].add(Offset(x, y));
      }
    }

    final baseColor =
        isDark ? const Color(0xFFFFFFFF) : const Color(0xFF1A1D1B);
    final scale = subtle ? 0.65 : 1.0;
    final alphas = isDark
        ? const [0.048, 0.088, 0.132, 0.175]
        : const [0.060, 0.105, 0.155, 0.210];

    final paint = Paint()
      ..strokeWidth = isDark ? 1.75 : 1.85
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    for (var i = 0; i < 4; i++) {
      final pts = buckets[i];
      if (pts.isEmpty) continue;
      paint.color = baseColor.withValues(alpha: alphas[i] * scale);
      canvas.drawPoints(PointMode.points, pts, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _WovenDiamondDotPainter oldDelegate) {
    return oldDelegate.isDark != isDark || oldDelegate.subtle != subtle;
  }
}
