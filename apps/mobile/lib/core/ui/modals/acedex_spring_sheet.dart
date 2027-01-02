import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart';

/// Velocity-aware, rubber-band spring bottom sheet modal (zero glow).
///
/// - Open settle & drag snap-back use an underdamped [SpringSimulation]
///   (`mass: 1, stiffness: 260, damping: 21`) with finger flick velocity transfer.
/// - Full dismiss uses a cushioned, non-bouncy fall (`easeOutCubic`, `280ms`,
///   subtle scale `1.0 -> 0.97`) with a faster scrim fade (`220ms`).
/// - Pulling upward past max height applies `0.35x` rubber-band resistance.
class AcedexSpringSheet {
  AcedexSpringSheet._();

  static Future<T?> show<T>(
    BuildContext context, {
    required WidgetBuilder builder,
    double maxHeightFactor = 0.92,
    Color? barrierColor,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    return Navigator.of(context, rootNavigator: true).push<T>(
      _AcedexSpringSheetRoute<T>(
        builder: builder,
        maxHeightFactor: maxHeightFactor,
        barrierColor: barrierColor ?? Colors.black.withValues(alpha: 0.56),
        isDismissible: isDismissible,
        enableDrag: enableDrag,
      ),
    );
  }
}

class _AcedexSpringSheetRoute<T> extends PageRoute<T> {
  final WidgetBuilder builder;
  final double maxHeightFactor;
  final Color _barrierColor;
  final bool isDismissible;
  final bool enableDrag;

  _AcedexSpringSheetRoute({
    required this.builder,
    required this.maxHeightFactor,
    required Color barrierColor,
    required this.isDismissible,
    required this.enableDrag,
  }) : _barrierColor = barrierColor;

  @override
  bool get opaque => false;

  @override
  bool get barrierDismissible => false; // Handled manually inside container

  @override
  Color? get barrierColor => null; // Custom animated scrim inside widget

  @override
  String? get barrierLabel => 'Dismiss';

  @override
  bool get maintainState => true;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 360);

  @override
  Duration get reverseTransitionDuration => Duration.zero;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return _AcedexSpringSheetHost(
      maxHeightFactor: maxHeightFactor,
      barrierColor: _barrierColor,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      child: builder(context),
    );
  }
}

class _AcedexSpringSheetHost extends StatefulWidget {
  final Widget child;
  final double maxHeightFactor;
  final Color barrierColor;
  final bool isDismissible;
  final bool enableDrag;

  const _AcedexSpringSheetHost({
    required this.child,
    required this.maxHeightFactor,
    required this.barrierColor,
    required this.isDismissible,
    required this.enableDrag,
  });

  @override
  State<_AcedexSpringSheetHost> createState() => _AcedexSpringSheetHostState();
}

class _AcedexSpringSheetHostState extends State<_AcedexSpringSheetHost>
    with TickerProviderStateMixin {
  static const SpringDescription _openSpring = SpringDescription(
    mass: 1.0,
    stiffness: 240.0,
    damping: 22.0,
  );
  static const SpringDescription _snapBackSpring = SpringDescription(
    mass: 1.0,
    stiffness: 260.0,
    damping: 21.0,
  );

  // Normalized sheet position: 0.0 = open at rest, 1.0 = off-screen bottom.
  late final AnimationController _sheetController;
  late final AnimationController _scrimController;

  double _sheetHeight = 600.0;
  bool _isDismissing = false;
  bool _crossedDismissThreshold = false;

  @override
  void initState() {
    super.initState();
    _sheetController = AnimationController.unbounded(
      vsync: this,
      value: 1.0,
    );
    _scrimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
      value: 0.0,
    );

    _scrimController.forward();
    _sheetController.animateWith(
      SpringSimulation(_openSpring, 1.0, 0.0, 0.0),
    );
  }

  @override
  void dispose() {
    _sheetController.dispose();
    _scrimController.dispose();
    super.dispose();
  }

  Future<void> _dismiss({double velocity = 0.0}) async {
    if (_isDismissing || !mounted) return;
    _isDismissing = true;
    final scrimFuture = _scrimController.animateTo(
      0.0,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
    final fallDurationMs = velocity > 900 ? 220 : 280;
    await _sheetController.animateTo(
      1.0,
      duration: Duration(milliseconds: fallDurationMs),
      curve: Curves.easeOutCubic,
    );
    await scrimFuture;
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_isDismissing || _sheetHeight <= 0) return;
    final deltaNormalized = details.primaryDelta! / _sheetHeight;
    final nextRaw = _sheetController.value + deltaNormalized;

    if (nextRaw < 0.0) {
      // Rubber-band resistance when pulling upward past max height
      final damped = nextRaw * 0.35;
      _sheetController.value = damped.clamp(-0.14, 0.0);
    } else {
      _sheetController.value = nextRaw.clamp(0.0, 1.05);
    }

    // Subtle scrim fade tracks downward drag
    _scrimController.value = (1.0 - _sheetController.value * 1.1).clamp(0.0, 1.0);

    final crossed = _sheetController.value >= 0.28;
    if (crossed != _crossedDismissThreshold) {
      _crossedDismissThreshold = crossed;
      if (widget.isDismissible) {
        HapticFeedback.lightImpact();
      }
    }
  }

  void _onDragEnd(DragEndDetails details) {
    if (_isDismissing) return;
    final velocityPx = details.primaryVelocity ?? 0.0;
    final normalizedVelocity = _sheetHeight > 0 ? velocityPx / _sheetHeight : 0.0;

    final shouldClose = widget.isDismissible &&
        (velocityPx > 700 || _sheetController.value >= 0.28);

    if (shouldClose) {
      _dismiss(velocity: velocityPx);
      return;
    }

    if (_crossedDismissThreshold) {
      HapticFeedback.lightImpact();
      _crossedDismissThreshold = false;
    }
    _scrimController.animateTo(
      1.0,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
    );
    _sheetController.animateWith(
      SpringSimulation(
        _snapBackSpring,
        _sheetController.value,
        0.0,
        normalizedVelocity,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenHeight = MediaQuery.of(context).size.height;
    final maxHeight = screenHeight * widget.maxHeightFactor;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && widget.isDismissible) {
          _dismiss();
        }
      },
      child: Material(
        type: MaterialType.transparency,
        child: Stack(
          children: [
            // Animated scrim backdrop
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: widget.isDismissible ? _dismiss : null,
                child: AnimatedBuilder(
                  animation: _scrimController,
                  builder: (_, _) => ColoredBox(
                    color: widget.barrierColor.withValues(
                      alpha: widget.barrierColor.a *
                          _scrimController.value.clamp(0.0, 1.0),
                    ),
                  ),
                ),
              ),
            ),

            // Spring-animated sheet body
            Align(
              alignment: Alignment.bottomCenter,
              child: AnimatedBuilder(
                animation: _sheetController,
                builder: (context, child) {
                  final progress = _sheetController.value;
                  final dy = progress * _sheetHeight;
                  final dragFactor = progress.clamp(0.0, 1.0);
                  final scale = 1.0 - (dragFactor * 0.03);
                  final contentOpacity = (1.0 - (dragFactor * 0.22)).clamp(0.72, 1.0);

                  return Transform.translate(
                    offset: Offset(0, dy),
                    child: Transform.scale(
                      scale: scale,
                      alignment: Alignment.bottomCenter,
                      child: Opacity(
                        opacity: contentOpacity,
                        child: child,
                      ),
                    ),
                  );
                },
                child: Semantics(
                  explicitChildNodes: true,
                  child: NotificationListener<_DismissSheetNotification>(
                    onNotification: (_) {
                      _dismiss();
                      return true;
                    },
                    child: GestureDetector(
                      excludeFromSemantics: true,
                      onVerticalDragUpdate:
                          widget.enableDrag ? _onDragUpdate : null,
                      onVerticalDragEnd: widget.enableDrag ? _onDragEnd : null,
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          return _MeasureHeightBox(
                            onHeight: (h) {
                              if (h > 0 && (h - _sheetHeight).abs() > 1) {
                                _sheetHeight = h;
                              }
                            },
                            child: ConstrainedBox(
                              constraints: BoxConstraints(maxHeight: maxHeight),
                              child: widget.child,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DismissSheetNotification extends Notification {}

/// Optional helper for close buttons inside [AcedexSpringSheet] to trigger
/// the cushioned exit animation instead of an abrupt route pop.
void closeAcedexSpringSheet(BuildContext context) {
  _DismissSheetNotification().dispatch(context);
}

class _MeasureHeightBox extends StatefulWidget {
  final Widget child;
  final ValueChanged<double> onHeight;

  const _MeasureHeightBox({
    required this.child,
    required this.onHeight,
  });

  @override
  State<_MeasureHeightBox> createState() => _MeasureHeightBoxState();
}

class _MeasureHeightBoxState extends State<_MeasureHeightBox> {
  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ro = context.findRenderObject();
      if (ro is RenderBox && ro.hasSize) {
        widget.onHeight(ro.size.height);
      }
    });
    return widget.child;
  }
}
