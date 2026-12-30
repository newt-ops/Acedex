import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

/// Flat, zero-glow emerald confetti burst launched from the Continue button.
/// Inspired by Flagora's `spawnCelebrationParticles` without colored shadows.
class StreakBurstOverlay extends StatelessWidget {
  final Animation<double> progress;
  final Offset origin;

  const StreakBurstOverlay({
    super.key,
    required this.progress,
    required this.origin,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = isDark
        ? const [
            AppColors.accentDark,
            AppColors.leafHighlight,
            AppColors.accentTextDark,
            Color(0xFF6EE7B7),
            Color(0xFFA7F3D0),
          ]
        : const [
            AppColors.accentLight,
            AppColors.accentDark,
            AppColors.leafHighlight,
            Color(0xFF34D399),
            Color(0xFF6EE7B7),
          ];

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: progress,
        builder: (context, _) {
          if (progress.value <= 0.0 || progress.value >= 1.0) {
            return const SizedBox.shrink();
          }
          return CustomPaint(
            size: Size.infinite,
            painter: _StreakBurstPainter(
              progress: progress.value,
              origin: origin,
              palette: palette,
            ),
          );
        },
      ),
    );
  }
}

class _StreakBurstPainter extends CustomPainter {
  final double progress;
  final Offset origin;
  final List<Color> palette;

  const _StreakBurstPainter({
    required this.progress,
    required this.origin,
    required this.palette,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const count = 26;
    final eased = const Cubic(0.16, 1.0, 0.3, 1.0).transform(progress);
    final fade = (1.0 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);
    final paint = Paint()..style = PaintingStyle.fill;

    for (int i = 0; i < count; i++) {
      // Deterministic pseudo-random spread per particle index (no jitter per frame)
      final seed = (i * 1.6180339) % 1.0;
      final angle = (math.pi * 2 * i) / count + (seed - 0.5) * 0.42;
      final distance = 58.0 + seed * 108.0;
      final gravityY = 46.0 * progress * progress;

      final x = origin.dx + math.cos(angle) * distance * eased;
      final y = origin.dy + math.sin(angle) * distance * eased - 34.0 * eased + gravityY;
      final rot = (seed - 0.5) * math.pi * 3.0 * eased;
      final radius = 4.6 + (seed * 3.2);
      final isCircle = i.isEven;

      paint.color = palette[i % palette.length].withValues(alpha: fade);

      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(rot);
      if (isCircle) {
        canvas.drawCircle(Offset.zero, radius * 0.58, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset.zero,
              width: radius * 1.25,
              height: radius * 0.72,
            ),
            const Radius.circular(1.8),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _StreakBurstPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.origin != origin;
}
