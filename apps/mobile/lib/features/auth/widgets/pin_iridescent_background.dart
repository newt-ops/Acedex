import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// Slow-drifting zero-glow iridescent satin ribbon background tailored to the
/// Acedex emerald & neutral theme palette (zero `MaskFilter.blur`, zero halos).
///
/// Respects `MediaQuery.disableAnimations` by rendering a static soft ribbon
/// composition when reduced motion is enabled.
class PinIridescentBackground extends StatefulWidget {
  final Widget child;

  const PinIridescentBackground({
    super.key,
    required this.child,
  });

  @override
  State<PinIridescentBackground> createState() =>
      _PinIridescentBackgroundState();
}

class _PinIridescentBackgroundState extends State<PinIridescentBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.disableAnimationsOf(context);
    if (disable) {
      if (_controller.isAnimating) _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final baseBg =
        isDark ? AppColors.darkBackground : AppColors.lightBackground;

    return ColoredBox(
      color: baseBg,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (_, _) => CustomPaint(
                    painter: _IridescentRibbonPainter(
                      t: _controller.value,
                      isDark: isDark,
                    ),
                  ),
                ),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _IridescentRibbonPainter extends CustomPainter {
  final double t;
  final bool isDark;

  const _IridescentRibbonPainter({
    required this.t,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final wave = math.sin(t * math.pi);

    // 1. Subtle pearl/obsidian sheen wash across the whole sheet
    final bgShader = LinearGradient(
      begin: Alignment(-0.8 + wave * 0.35, -1.0),
      end: Alignment(0.9 - wave * 0.35, 1.0),
      colors: isDark
          ? const [
              Color(0xFF1A1F1C),
              Color(0xFF161412),
              Color(0xFF15201B),
              Color(0xFF161412),
            ]
          : const [
              Color(0xFFF0F6F3),
              Color(0xFFF6F7F8),
              Color(0xFFECF4F0),
              Color(0xFFF7F7F9),
            ],
      stops: const [0.0, 0.36, 0.72, 1.0],
    ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, Paint()..shader = bgShader);

    // 2. Top-right drifting emerald-pearl satin ribbon (no blur, soft edge alpha)
    _drawRibbon(
      canvas: canvas,
      center: Offset(w * (0.86 - 0.08 * wave), h * (0.10 + 0.04 * wave)),
      width: w * 0.92,
      height: h * 0.34,
      angle: 0.34 - 0.10 * wave,
      colors: isDark
          ? [
              const Color(0xFF0A874E).withValues(alpha: 0.0),
              const Color(0xFF0A874E).withValues(alpha: 0.16),
              const Color(0xFF34D399).withValues(alpha: 0.09),
              const Color(0xFF1E2D26).withValues(alpha: 0.0),
            ]
          : [
              const Color(0xFFC8EBD9).withValues(alpha: 0.0),
              const Color(0xFFBCE6D1).withValues(alpha: 0.48),
              const Color(0xFFDDF3E8).withValues(alpha: 0.40),
              const Color(0xFFFFFFFF).withValues(alpha: 0.0),
            ],
    );

    // 3. Lower-left counter-drifting iridescent mint-sage ribbon
    _drawRibbon(
      canvas: canvas,
      center: Offset(w * (0.16 + 0.10 * wave), h * (0.78 - 0.05 * wave)),
      width: w * 1.02,
      height: h * 0.36,
      angle: -0.26 + 0.10 * wave,
      colors: isDark
          ? [
              const Color(0xFF163024).withValues(alpha: 0.0),
              const Color(0xFF10B981).withValues(alpha: 0.12),
              const Color(0xFF2B2825).withValues(alpha: 0.22),
              const Color(0xFF161412).withValues(alpha: 0.0),
            ]
          : [
              const Color(0xFFFFFFFF).withValues(alpha: 0.0),
              const Color(0xFFD3EDE0).withValues(alpha: 0.44),
              const Color(0xFFE7F2EE).withValues(alpha: 0.42),
              const Color(0xFFFFFFFF).withValues(alpha: 0.0),
            ],
    );

    // 4. Center subtle diagonal pearl band right behind the PIN tiles
    _drawRibbon(
      canvas: canvas,
      center: Offset(w * (0.50 + 0.05 * (t - 0.5)), h * (0.34 + 0.02 * wave)),
      width: w * 1.18,
      height: h * 0.16,
      angle: -0.18 + 0.05 * wave,
      colors: isDark
          ? [
              Colors.transparent,
              const Color(0xFF34D399).withValues(alpha: 0.06),
              const Color(0xFF252321).withValues(alpha: 0.18),
              Colors.transparent,
            ]
          : [
              Colors.transparent,
              const Color(0xFFFFFFFF).withValues(alpha: 0.62),
              const Color(0xFFE2F2EA).withValues(alpha: 0.34),
              Colors.transparent,
            ],
    );
  }

  void _drawRibbon({
    required Canvas canvas,
    required Offset center,
    required double width,
    required double height,
    required double angle,
    required List<Color> colors,
  }) {
    final rect = Rect.fromCenter(center: Offset.zero, width: width, height: height);
    final shader = RadialGradient(
      center: Alignment.center,
      radius: 0.52,
      colors: colors,
      stops: const [0.0, 0.36, 0.68, 1.0],
    ).createShader(rect);

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(angle);
    canvas.scale(1.0, height / width);
    canvas.drawCircle(
      Offset.zero,
      width * 0.5,
      Paint()..shader = shader,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _IridescentRibbonPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.isDark != isDark;
}
