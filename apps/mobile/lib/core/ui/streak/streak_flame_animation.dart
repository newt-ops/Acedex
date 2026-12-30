import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';
import 'streak_flame_painter.dart';

/// Flagora-inspired animated Streak Flame with vertical odometer number roll
/// (zero glow, disciplined Acedex emerald palette).
///
/// Orchestrates:
/// 1. Spring scale ignition (`0.45 -> 1.0`, `Cubic(0.34, 1.56, 0.64, 1.0)`)
/// 2. Living continuous flame sway & gentle breathing stretch
/// 3. Staggered 5-star twinkle loop
/// 4. Vertical odometer roll (`previousStreakCount -> streakCount`)
/// 5. Celebration bounce (`1.0 -> 1.13 -> 0.96 -> 1.0`) on Continue tap
class StreakFlameAnimation extends StatefulWidget {
  final int streakCount;
  final int? previousStreakCount;
  final double size;
  final bool animate;
  final bool ignited;
  final bool odometerRolled;
  final bool celebrateBounce;

  const StreakFlameAnimation({
    super.key,
    required this.streakCount,
    this.previousStreakCount,
    this.size = 180,
    this.animate = true,
    this.ignited = true,
    this.odometerRolled = true,
    this.celebrateBounce = false,
  });

  @override
  State<StreakFlameAnimation> createState() => _StreakFlameAnimationState();
}

class _StreakFlameAnimationState extends State<StreakFlameAnimation>
    with TickerProviderStateMixin {
  late final AnimationController _igniteCtrl;
  late final AnimationController _idleCtrl;
  late final AnimationController _odometerCtrl;
  late final AnimationController _celebrateCtrl;

  @override
  void initState() {
    super.initState();
    _igniteCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
    _idleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2600),
    );
    _odometerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
    );
    _celebrateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 540),
    );

    if (!widget.animate) {
      _igniteCtrl.value = 1.0;
      _odometerCtrl.value = 1.0;
    } else {
      if (widget.ignited) _igniteCtrl.forward();
      if (widget.odometerRolled) _odometerCtrl.forward();
      _idleCtrl.repeat();
    }
  }

  @override
  void didUpdateWidget(covariant StreakFlameAnimation oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.animate) {
      _igniteCtrl.value = 1.0;
      _odometerCtrl.value = 1.0;
      return;
    }
    if (!oldWidget.ignited && widget.ignited) {
      _igniteCtrl.forward(from: 0);
    } else if (oldWidget.ignited && !widget.ignited) {
      _igniteCtrl.value = 0;
    }
    if (!oldWidget.odometerRolled && widget.odometerRolled) {
      _odometerCtrl.forward(from: 0);
    } else if (oldWidget.odometerRolled && !widget.odometerRolled) {
      _odometerCtrl.value = 0;
    }
    if (!oldWidget.celebrateBounce && widget.celebrateBounce) {
      _celebrateCtrl.forward(from: 0);
    }
    if (oldWidget.streakCount != widget.streakCount && widget.odometerRolled) {
      _odometerCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _igniteCtrl.dispose();
    _idleCtrl.dispose();
    _odometerCtrl.dispose();
    _celebrateCtrl.dispose();
    super.dispose();
  }

  double _celebrationScale(double t) {
    if (t <= 0.0 || t >= 1.0) return 1.0;
    if (t < 0.35) {
      return 1.0 + 0.13 * Curves.easeOut.transform(t / 0.35);
    } else if (t < 0.70) {
      return 1.13 - 0.17 * Curves.easeInOut.transform((t - 0.35) / 0.35);
    }
    return 0.96 + 0.04 * Curves.easeOut.transform((t - 0.70) / 0.30);
  }

  double _celebrationLiftY(double t) {
    if (t <= 0.0 || t >= 1.0) return 0.0;
    return -5.0 * math.sin(t * math.pi);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Disciplined Acedex theme palette (zero glow, crisp contrast)
    final outerColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final outerEdgeAccent = isDark
        ? const Color(0xFF10B981).withValues(alpha: 0.32)
        : const Color(0xFF024E2B).withValues(alpha: 0.22);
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
        ? Colors.black.withValues(alpha: 0.38)
        : Colors.black.withValues(alpha: 0.10);

    final prevCount = widget.previousStreakCount;
    final hasRoll = prevCount != null && prevCount != widget.streakCount;
    final digitHeight = widget.size * 0.26;
    final countStr = widget.streakCount.toString();
    final fontSize = countStr.length >= 3
        ? widget.size * 0.175
        : countStr.length == 2
            ? widget.size * 0.215
            : widget.size * 0.245;

    final textStyle = TextStyle(
      fontSize: fontSize,
      fontWeight: FontWeight.w900,
      height: 1.0,
      letterSpacing: -0.9,
      color: numberColor,
      fontFeatures: const [FontFeature.tabularFigures()],
    );

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: Listenable.merge([
          _igniteCtrl,
          _idleCtrl,
          _odometerCtrl,
          _celebrateCtrl,
        ]),
        builder: (context, _) {
          final igniteRaw = _igniteCtrl.value;
          final igniteScale = widget.animate
              ? (0.45 + 0.55 * const Cubic(0.34, 1.56, 0.64, 1.0).transform(igniteRaw))
              : 1.0;
          final igniteOpacity = (igniteRaw / 0.52).clamp(0.0, 1.0);
          final igniteLiftY = (1.0 - Curves.easeOutCubic.transform(igniteRaw)) * 14.0;

          final idle = _idleCtrl.value;
          final breath = widget.animate ? math.sin(idle * math.pi * 2) : 0.0;
          final sway = widget.animate
              ? math.sin((idle * math.pi * 2) - 0.7) * 0.028
              : 0.0;

          final celebScale = _celebrationScale(_celebrateCtrl.value);
          final celebY = _celebrationLiftY(_celebrateCtrl.value);

          final totalScaleX = (1.0 - breath * 0.015) * celebScale;
          final totalScaleY = (1.0 + breath * 0.022) * celebScale;

          final odomT = hasRoll
              ? const Cubic(0.22, 1.18, 0.36, 1.0).transform(_odometerCtrl.value)
              : 1.0;

          return Opacity(
            opacity: igniteOpacity,
            child: Transform.translate(
              offset: Offset(0, igniteLiftY + celebY),
              child: Transform.scale(
                scale: igniteScale,
                child: Stack(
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
                        flameOffsetY: 0,
                        sparklePhase: widget.animate ? idle : 0.18,
                        entranceProgress: igniteRaw,
                      ),
                    ),
                    // Vertical odometer track clipped cleanly inside the flame belly
                    Transform.translate(
                      offset: Offset(0, widget.size * 0.115),
                      child: Transform.rotate(
                        angle: sway * 0.4,
                        child: ClipRect(
                          child: SizedBox(
                            height: digitHeight,
                            width: widget.size * 0.65,
                            child: hasRoll
                                ? OverflowBox(
                                    minHeight: digitHeight * 2,
                                    maxHeight: digitHeight * 2,
                                    alignment: Alignment.topCenter,
                                    child: Transform.translate(
                                      offset: Offset(0, -digitHeight * odomT),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          SizedBox(
                                            height: digitHeight,
                                            child: Center(
                                              child: Text(
                                                '$prevCount',
                                                key: const Key('odometer_from'),
                                                style: textStyle,
                                              ),
                                            ),
                                          ),
                                          SizedBox(
                                            height: digitHeight,
                                            child: Center(
                                              child: Text(
                                                countStr,
                                                key: const Key('odometer_to'),
                                                style: textStyle,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  )
                                : Center(
                                    child: Text(
                                      countStr,
                                      key: ValueKey('streak_num_$countStr'),
                                      style: textStyle,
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
          );
        },
      ),
    );
  }
}
