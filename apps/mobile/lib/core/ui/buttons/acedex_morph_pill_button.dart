import 'package:flutter/material.dart';
import '../animations/bounceable.dart';
import '../progress/acedex_dots_loader.dart';

/// Smoothly morphing action pill button (zero glow).
/// Uses [AnimatedSize] + [AnimatedSwitcher] so transitioning between text and
/// loading dots glides cleanly instead of snapping/shrinking in 1 frame.
class AcedexMorphPillButton extends StatelessWidget {
  final bool loading;
  final Widget child;
  final Color color;
  final double height;
  final double minWidth;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double dotSize;
  final double dotGap;

  const AcedexMorphPillButton({
    super.key,
    required this.loading,
    required this.child,
    required this.color,
    this.height = 32,
    this.minWidth = 88,
    this.padding = const EdgeInsets.symmetric(horizontal: 12),
    this.onTap,
    this.dotSize = 3.5,
    this.dotGap = 2.5,
  });

  @override
  Widget build(BuildContext context) {
    return AcedexBounceable(
      onTap: loading ? null : onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        height: height,
        constraints: BoxConstraints(minWidth: minWidth),
        padding: loading ? const EdgeInsets.symmetric(horizontal: 14) : padding,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(999),
        ),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: const Cubic(0.32, 0.72, 0, 1),
          alignment: Alignment.center,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (widget, anim) => FadeTransition(
              opacity: anim,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.86, end: 1.0).animate(anim),
                child: widget,
              ),
            ),
            child: loading
                ? KeyedSubtree(
                    key: const ValueKey('morph_loading'),
                    child: Center(
                      widthFactor: 1.0,
                      child: AcedexDotsLoader(
                        color: Colors.white,
                        dotSize: dotSize,
                        gap: dotGap,
                      ),
                    ),
                  )
                : KeyedSubtree(
                    key: const ValueKey('morph_idle'),
                    child: Center(
                      widthFactor: 1.0,
                      child: child,
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
