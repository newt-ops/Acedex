import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

/// Shared zero-glow directional shimmer controller scope.
///
/// Wrap any screen skeleton in [AcedexShimmerScope] so all nested
/// [AcedexSkeletonBox] and [AcedexSkeletonCircle] bones sweep together in one
/// synchronized left-to-right wave using a single [AnimationController].
/// Automatically renders static neutral bones when `disableAnimations` is true.
class AcedexShimmerScope extends StatefulWidget {
  final Widget child;
  final Duration duration;

  const AcedexShimmerScope({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 1350),
  });

  /// Returns the enclosing shimmer animation listenable if present.
  static Animation<double>? maybeOf(BuildContext context) {
    return context
        .dependOnInheritedWidgetOfExactType<_AcedexShimmerInherited>()
        ?.animation;
  }

  @override
  State<AcedexShimmerScope> createState() => _AcedexShimmerScopeState();
}

class _AcedexShimmerScopeState extends State<AcedexShimmerScope>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    );
    _animation = Tween<double>(begin: -0.6, end: 1.6).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOutSine),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disable = MediaQuery.disableAnimationsOf(context);
    if (disable) {
      if (_controller.isAnimating) _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _AcedexShimmerInherited(
      animation: _animation,
      child: widget.child,
    );
  }
}

class _AcedexShimmerInherited extends InheritedWidget {
  final Animation<double> animation;

  const _AcedexShimmerInherited({
    required this.animation,
    required super.child,
  });

  @override
  bool updateShouldNotify(_AcedexShimmerInherited oldWidget) =>
      animation != oldWidget.animation;
}

class _SlidingGradientTransform extends GradientTransform {
  final double slidePercent;

  const _SlidingGradientTransform(this.slidePercent);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * slidePercent, 0.0, 0.0);
  }
}

/// Theme-adaptive neutral shimmer palette (strictly zero colored glow).
abstract class AcedexShimmerPalette {
  static Color base(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? AppColors.darkSkeletonBone : const Color(0xFFE6EBE8);
  }

  static Color highlight(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return isDark ? const Color(0xFF3A3733) : const Color(0xFFF4F7F5);
  }
}

/// Base directional shimmer bone (rounded rectangle).
///
/// Uses a native [LinearGradient] transform rather than `ShaderMask` so it
/// incurs zero offscreen saveLayer cost and never bleeds onto card backgrounds.
class AcedexSkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;
  final Color? color;

  const AcedexSkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.borderRadius = 8,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final baseColor = color ?? AcedexShimmerPalette.base(context);
    final highlightColor = AcedexShimmerPalette.highlight(context);
    final disable = MediaQuery.disableAnimationsOf(context);
    final animation = disable ? null : AcedexShimmerScope.maybeOf(context);

    if (animation == null) {
      return Container(
        width: width,
        height: height,
        decoration: BoxDecoration(
          color: baseColor,
          borderRadius: BorderRadius.circular(borderRadius),
        ),
      );
    }

    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        return Container(
          width: width,
          height: height,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(borderRadius),
            gradient: LinearGradient(
              begin: const Alignment(-1.0, -0.15),
              end: const Alignment(1.0, 0.15),
              colors: [baseColor, highlightColor, baseColor],
              stops: const [0.18, 0.5, 0.82],
              transform: _SlidingGradientTransform(animation.value),
            ),
          ),
        );
      },
    );
  }
}

/// Circular shimmer bone for avatars, icons, and progress rings.
class AcedexSkeletonCircle extends StatelessWidget {
  final double size;
  final Color? color;

  const AcedexSkeletonCircle({
    super.key,
    required this.size,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AcedexSkeletonBox(
      width: size,
      height: size,
      borderRadius: size / 2,
      color: color,
    );
  }
}

/// Text line placeholder skeleton.
class AcedexSkeletonText extends StatelessWidget {
  final double? width;
  final double height;
  final double borderRadius;

  const AcedexSkeletonText({
    super.key,
    this.width,
    this.height = 12,
    this.borderRadius = 4,
  });

  @override
  Widget build(BuildContext context) {
    return AcedexSkeletonBox(
      width: width,
      height: height,
      borderRadius: borderRadius,
    );
  }
}

/// Reusable flat card container matching Acedex's left-stripe surface language.
class AcedexSkeletonStripeCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final bool showLeftStripe;
  final double? height;

  const AcedexSkeletonStripeCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(17, 14, 14, 14),
    this.borderRadius = 20,
    this.showLeftStripe = true,
    this.height,
  });

  @override
  Widget build(BuildContext context) {
    final cardBg = AppColors.cardBackground(context);
    final border = AppColors.border(context);
    final stripeColor = AcedexShimmerPalette.base(context);

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius - 1),
        child: Stack(
          children: [
            if (showLeftStripe)
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 3.5,
                child: ColoredBox(color: stripeColor),
              ),
            Padding(
              padding: padding,
              child: child,
            ),
          ],
        ),
      ),
    );
  }
}

/// Smooth cross-fade transition between a screen's shimmer skeleton and its
/// fully hydrated content. Zero layout jump, accessible `liveRegion`.
class AcedexHydrationSwitcher extends StatelessWidget {
  final bool isLoading;
  final Widget skeleton;
  final Widget child;
  final Duration duration;

  const AcedexHydrationSwitcher({
    super.key,
    required this.isLoading,
    required this.skeleton,
    required this.child,
    this.duration = const Duration(milliseconds: 220),
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) {
        return Stack(
          alignment: Alignment.topCenter,
          children: [
            ...previousChildren,
            ?currentChild,
          ],
        );
      },
      child: isLoading
          ? Semantics(
              key: const ValueKey('acedex_hydration_skeleton'),
              label: 'Loading',
              liveRegion: true,
              excludeSemantics: true,
              child: skeleton,
            )
          : KeyedSubtree(
              key: const ValueKey('acedex_hydration_content'),
              child: child,
            ),
    );
  }
}
