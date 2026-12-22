import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import 'streak_flame_painter.dart';

/// Duolingo-inspired animated Streak Flame widget (zero glow, Acedex theme colors).
///
/// Orchestrates:
/// 1. Juicy squash-and-stretch entrance drop with spring settle
/// 2. Living continuous flame sway & gentle breathing stretch
/// 3. Staggered 4-point diamond sparkle pop & twinkle loop
/// 4. Crisp number roll/pop centered inside the inner flame core
class StreakFlameAnimation extends StatefulWidget {
  final int streakCount;
  final int? previousStreakCount;
  final double size;
  final bool animate;

  const StreakFlameAnimation({
    super.key,
    required this.streakCount,
    this.previousStreakCount,
    this.size = 180,
    this.animate = true,
  });

  @override
  State<StreakFlameAnimation> createState() => _StreakFlameAnimationState();
}

class _StreakFlameAnimationState extends State<StreakFlameAnimation>
    with TickerProviderStateMixin {
  late final AnimationController _entranceCtrl;
  late final AnimationController _idleCtrl;
  bool _showNewNumber = false;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 950),
    );
    _idleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );

    _showNewNumber = widget.previousStreakCount == null || !widget.animate;

    if (widget.animate) {
      _entranceCtrl.addListener(_handleEntranceTick);
      _entranceCtrl.forward();
      _idleCtrl.repeat();
    } else {
      _entranceCtrl.value = 1.0;
    }
  }

  void _handleEntranceTick() {
    if (!_showNewNumber && _entranceCtrl.value >= 0.56) {
      setState(() => _showNewNumber = true);
    }
  }

  @override
  void didUpdateWidget(covariant StreakFlameAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.streakCount != widget.streakCount && widget.animate) {
      _showNewNumber = false;
      _entranceCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _entranceCtrl.removeListener(_handleEntranceTick);
    _entranceCtrl.dispose();
    _idleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Disciplined Acedex theme palette (zero glow, crisp contrast)
    final outerColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final outerEdgeAccent = isDark
        ? const Color(0xFF10B981).withValues(alpha: 0.35)
        : const Color(0xFF024E2B).withValues(alpha: 0.25);
    final innerColor = isDark
        ? const Color(0xFFC8F0DD)
        : const Color(0xFFD7F2E5);
    final numberColor = isDark
        ? const Color(0xFF024D2B)
        : const Color(0xFF036D3D);
    final sparkleColor = isDark
        ? const Color(0xFF6EE7B7)
        : const Color(0xFF10B981);
    final shadowColor = isDark
        ? Colors.black.withValues(alpha: 0.42)
        : Colors.black.withValues(alpha: 0.10);

    final displayedNumber = _showNewNumber
        ? widget.streakCount
        : (widget.previousStreakCount ?? widget.streakCount);

    final countStr = displayedNumber.toString();
    final fontSize = countStr.length >= 3
        ? widget.size * 0.19
        : countStr.length == 2
        ? widget.size * 0.24
        : widget.size * 0.28;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: Listenable.merge([_entranceCtrl, _idleCtrl]),
        builder: (context, _) {
          final e = _entranceCtrl.value;
          final idle = _idleCtrl.value;

          // 1. Entrance drop + Duolingo-style squash-and-stretch curve
          double offsetY = 0;
          double sx = 1.0;
          double sy = 1.0;

          if (e < 0.38) {
            // Rise/drop in slightly from below while stretching tall
            final t = Curves.easeOut.transform(e / 0.38);
            offsetY = (1.0 - t) * widget.size * 0.14;
            sx = 0.65 + 0.27 * t;
            sy = 0.55 + 0.62 * t;
          } else if (e < 0.62) {
            // Juicy squash on impact
            final t = math.sin(((e - 0.38) / 0.24) * math.pi);
            offsetY = 0;
            sx = 0.92 + 0.22 * t;
            sy = 1.17 - 0.30 * t;
          } else if (e < 1.0) {
            // Crisp spring rebound to rest
            final t = (e - 0.62) / 0.38;
            final damp = math.sin(t * math.pi * 1.5) * (1.0 - t);
            offsetY = -widget.size * 0.025 * math.max(0.0, damp);
            sx = 1.0 - 0.08 * damp;
            sy = 1.0 + 0.10 * damp;
          }

          // 2. Living continuous flame sway & breathing stretch
          final breath = widget.animate ? math.sin(idle * math.pi * 2) : 0.0;
          final sway = widget.animate
              ? math.sin((idle * math.pi * 2) - 0.7) * 0.032
              : 0.0;

          final totalScaleX = sx * (1.0 - breath * 0.018);
          final totalScaleY = sy * (1.0 + breath * 0.026);

          return Stack(
            alignment: Alignment.center,
            children: [
              CustomPaint(
                size: Size(widget.size, widget.size),
                painter: StreakFlamePainter(
                  outerColor: outerColor,
                  innerColor: innerColor,
                  sparkleColor: sparkleColor,
                  shadowColor: shadowColor,
                  outerEdgeAccent: outerEdgeAccent,
                  flameScaleX: totalScaleX,
                  flameScaleY: totalScaleY,
                  flameTiltRadians: sway,
                  flameOffsetY: offsetY,
                  sparklePhase: widget.animate ? idle : 0.18,
                  entranceProgress: e,
                ),
              ),
              // Centered streak numeral anchored smoothly inside inner flame belly
              Transform.translate(
                offset: Offset(0, widget.size * 0.115 + offsetY * 0.75),
                child: Transform.rotate(
                  angle: sway * 0.45,
                  child: Transform.scale(
                    scale: totalScaleX.clamp(0.6, 1.2),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 240),
                      transitionBuilder: (child, anim) {
                        final curved = CurvedAnimation(
                          parent: anim,
                          curve: Curves.easeOutBack,
                        );
                        return ScaleTransition(
                          scale: curved,
                          child: FadeTransition(opacity: anim, child: child),
                        );
                      },
                      child: Text(
                        countStr,
                        key: ValueKey('streak_num_$countStr'),
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: fontSize,
                          fontWeight: FontWeight.w900,
                          height: 1.0,
                          letterSpacing: -0.8,
                          color: numberColor,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
