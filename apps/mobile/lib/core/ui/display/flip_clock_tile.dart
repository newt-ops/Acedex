import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

/// Mechanical emerald split-flap countdown digit tile with smooth 3D X-axis fold.
///
/// Strictly zero-glow: uses solid Acedex emerald fills, crisp white numerals,
/// a razor-thin translucent center crease, and recessed side hinge tabs.
class FlipClockTile extends StatefulWidget {
  final String value;
  final double height;
  final double fontSize;
  final bool highlightText;
  final Duration duration;

  const FlipClockTile({
    super.key,
    required this.value,
    this.height = 68,
    this.fontSize = 40,
    this.highlightText = false,
    this.duration = const Duration(milliseconds: 520),
  });

  @override
  State<FlipClockTile> createState() => _FlipClockTileState();
}

class _FlipClockTileState extends State<FlipClockTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late String _previousValue;
  late String _currentValue;

  @override
  void initState() {
    super.initState();
    _previousValue = widget.value;
    _currentValue = widget.value;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1.0,
    );
  }

  @override
  void didUpdateWidget(FlipClockTile oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.duration != widget.duration) {
      _controller.duration = widget.duration;
    }
    if (oldWidget.value != widget.value) {
      _previousValue = _currentValue;
      _currentValue = widget.value;
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);

    final topBg = isDark ? const Color(0xFF0B9355) : const Color(0xFF047A45);
    final bottomBg = isDark ? AppColors.accentDark : AppColors.accentLight;
    final seamColor = Colors.black.withValues(alpha: isDark ? 0.34 : 0.24);
    final notchColor = Colors.black.withValues(alpha: isDark ? 0.32 : 0.22);
    const textColor = Colors.white;

    const radius = Radius.circular(14);
    final halfHeight = widget.height / 2;

    return Container(
      height: widget.height,
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(radius),
        color: bottomBg,
      ),
      clipBehavior: Clip.antiAlias,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          final t = _controller.value;
          final isFlipping = t < 1.0;

          // Phase 1 (0.0 -> 0.5): previous top flap folds down 0 -> -pi/2
          final topProgress = Curves.easeInCubic.transform(
            (t * 2).clamp(0.0, 1.0),
          );
          final topAngle = -topProgress * (math.pi / 2);

          // Phase 2 (0.5 -> 1.0): new bottom flap unfolds pi/2 -> 0
          final bottomProgress = Curves.easeOutCubic.transform(
            ((t - 0.5) * 2).clamp(0.0, 1.0),
          );
          final bottomAngle = (1.0 - bottomProgress) * (math.pi / 2);

          return Stack(
            fit: StackFit.expand,
            children: [
              // Static upper half (shows new value, revealed during Phase 1)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: halfHeight,
                child: _FlapHalf(
                  value: _currentValue,
                  isTop: true,
                  totalHeight: widget.height,
                  fontSize: widget.fontSize,
                  backgroundColor: topBg,
                  textColor: textColor,
                  shadeOpacity: isFlipping ? (1.0 - topProgress) * 0.16 : 0.0,
                ),
              ),

              // Static lower half (shows old value until Phase 2 covers it)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: halfHeight,
                child: _FlapHalf(
                  value: isFlipping ? _previousValue : _currentValue,
                  isTop: false,
                  totalHeight: widget.height,
                  fontSize: widget.fontSize,
                  backgroundColor: bottomBg,
                  textColor: textColor,
                  shadeOpacity: isFlipping ? bottomProgress * 0.14 : 0.0,
                ),
              ),

              // Animated Phase 1 top flap folding down
              if (isFlipping && t <= 0.5)
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: halfHeight,
                  child: Transform(
                    alignment: Alignment.bottomCenter,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0032)
                      ..rotateX(topAngle),
                    child: _FlapHalf(
                      value: _previousValue,
                      isTop: true,
                      totalHeight: widget.height,
                      fontSize: widget.fontSize,
                      backgroundColor: topBg,
                      textColor: textColor,
                      shadeOpacity: topProgress * 0.24,
                    ),
                  ),
                ),

              // Animated Phase 2 bottom flap unfolding into place
              if (isFlipping && t > 0.5)
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  height: halfHeight,
                  child: Transform(
                    alignment: Alignment.topCenter,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0032)
                      ..rotateX(bottomAngle),
                    child: _FlapHalf(
                      value: _currentValue,
                      isTop: false,
                      totalHeight: widget.height,
                      fontSize: widget.fontSize,
                      backgroundColor: bottomBg,
                      textColor: textColor,
                      shadeOpacity: (1.0 - bottomProgress) * 0.22,
                    ),
                  ),
                ),

              // Razor-thin center hinge crease
              Align(
                alignment: Alignment.center,
                child: IgnorePointer(
                  child: Container(height: 1.2, color: seamColor),
                ),
              ),

              // Recessed left/right hinge tabs
              Align(
                alignment: Alignment.centerLeft,
                child: IgnorePointer(
                  child: Container(
                    width: 4,
                    height: 9,
                    decoration: BoxDecoration(
                      color: notchColor,
                      borderRadius: const BorderRadius.horizontal(
                        right: Radius.circular(1.5),
                      ),
                    ),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: IgnorePointer(
                  child: Container(
                    width: 4,
                    height: 9,
                    decoration: BoxDecoration(
                      color: notchColor,
                      borderRadius: const BorderRadius.horizontal(
                        left: Radius.circular(1.5),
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

class _FlapHalf extends StatelessWidget {
  final String value;
  final bool isTop;
  final double totalHeight;
  final double fontSize;
  final Color backgroundColor;
  final Color textColor;
  final double shadeOpacity;

  const _FlapHalf({
    required this.value,
    required this.isTop,
    required this.totalHeight,
    required this.fontSize,
    required this.backgroundColor,
    required this.textColor,
    required this.shadeOpacity,
  });

  @override
  Widget build(BuildContext context) {
    final fullText = SizedBox(
      height: totalHeight,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(
              value,
              maxLines: 1,
              textAlign: TextAlign.center,
              textHeightBehavior: const TextHeightBehavior(
                applyHeightToFirstAscent: false,
                applyHeightToLastDescent: false,
              ),
              style: TextStyle(
                fontFamily: 'Oswald',
                fontSize: fontSize,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
                height: 1.0,
                color: textColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );

    return ClipRect(
      child: ColoredBox(
        color: backgroundColor,
        child: Stack(
          fit: StackFit.expand,
          children: [
            OverflowBox(
              alignment: isTop ? Alignment.topCenter : Alignment.bottomCenter,
              minHeight: totalHeight,
              maxHeight: totalHeight,
              child: fullText,
            ),
            if (shadeOpacity > 0.001)
              ColoredBox(color: Colors.black.withValues(alpha: shadeOpacity)),
          ],
        ),
      ),
    );
  }
}
