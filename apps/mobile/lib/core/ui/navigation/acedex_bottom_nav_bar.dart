import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:solar_icons/solar_icons.dart';
import '../../theme/app_colors.dart';
import '../display/acedex_icon.dart';
import '../progress/acedex_dots_loader.dart';

/// Navigation item model for [AcedexBottomNavBar]
class AcedexNavItem {
  final dynamic icon;
  final dynamic activeIcon;
  final String label;
  final Widget Function(BuildContext context, Color color, double size)?
  customIconBuilder;

  const AcedexNavItem({
    required this.label,
    this.icon,
    this.activeIcon,
    this.customIconBuilder,
  });
}

/// Acedex Canonical Apple iOS Floating Concave Notch Bottom Navigation Bar
///
/// Features:
/// - 348px x 68px floating rounded pill with corner radius 22px
/// - Traveling cubic-bezier concave valley (notch) cradling the elevated brand circle
/// - 50px x 50px elevated Forest Emerald active circle centered 4px above bar top
/// - 6px x 6px active indicator dot at y=51px directly beneath the notch
/// - Real-time smoothstep icon elevation (-38px into the circle) and color interpolation
/// - Interactive tap selection and smooth horizontal drag scrubbing
/// - 3-Dots wave loader action inside the elevated active circle with expanding pulse ring
/// - Pure minimalist floating bar with zero redundant gesture mockup lines or floating labels
class AcedexBottomNavBar extends StatefulWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AcedexNavItem>? items;
  final VoidCallback? onActiveCircleTap;
  final bool showReadout;
  final bool showHomeIndicator;
  final bool autoTriggerActionOnCircleTap;

  const AcedexBottomNavBar({
    super.key,
    required this.currentIndex,
    required this.onTap,
    this.items,
    this.onActiveCircleTap,
    this.showReadout = false,
    this.showHomeIndicator = false,
    this.autoTriggerActionOnCircleTap = true,
  });

  /// Canonical 5 study navigation items for Acedex platform
  /// 0: Home (Dashboard & daily streak)
  /// 1: Study (Curriculum units & notes)
  /// 2: AI Study (Elevated center action: AI cross-grade topic roadmap)
  /// 3: Progress (Performance analytics & mastery)
  /// 4: Profile (Verified Student ID pass & settings)
  static List<AcedexNavItem> get defaultItems => [
    const AcedexNavItem(
      label: 'Home',
      icon: HugeIcons.strokeRoundedHome01,
      activeIcon: SolarIconsBold.home2,
    ),
    const AcedexNavItem(
      label: 'Study',
      icon: HugeIcons.strokeRoundedBookOpen01,
      activeIcon: SolarIconsBold.bookBookmark,
    ),
    const AcedexNavItem(
      label: 'AI Study',
      icon: HugeIcons.strokeRoundedAiBrain03,
      activeIcon: SolarIconsBold.magicStick_3,
    ),
    const AcedexNavItem(
      label: 'Progress',
      icon: HugeIcons.strokeRoundedAnalytics01,
      activeIcon: SolarIconsBold.chart_2,
    ),
    const AcedexNavItem(
      label: 'Profile',
      icon: HugeIcons.strokeRoundedUserCircle,
      activeIcon: SolarIconsBold.userCircle,
    ),
  ];

  @override
  State<AcedexBottomNavBar> createState() => AcedexBottomNavBarState();
}

class AcedexBottomNavBarState extends State<AcedexBottomNavBar>
    with TickerProviderStateMixin {
  static const double barWidth = 364.0;
  static const double barHeight = 68.0;
  static const double cornerRadius = 18.0;
  static const double circleDiameter = 50.0;
  static const double influenceRadius = 46.0;

  // 5 slot centers inside 364px bar (32px horizontal padding, 60px slot width)
  static const List<double> slotCenters = [62.0, 122.0, 182.0, 242.0, 302.0];

  late AnimationController _positionController;
  late Animation<double> _positionAnimation;

  late AnimationController _pulseController;
  late Animation<double> _pulseScaleAnimation;
  late Animation<double> _pulseOpacityAnimation;

  late AnimationController _bounceController;
  late Animation<double> _bounceScaleAnimation;

  double _currentX = slotCenters[0];
  bool _isScrubbing = false;
  double _scrubStartX = 0.0;
  bool _hasDraggedFar = false;
  bool _isLoadingAction = false;

  List<AcedexNavItem> get _items =>
      widget.items ?? AcedexBottomNavBar.defaultItems;

  @override
  void initState() {
    super.initState();
    final initialIndex = widget.currentIndex.clamp(0, slotCenters.length - 1);
    _currentX = slotCenters[initialIndex];

    _positionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 360),
    );
    _positionAnimation =
        Tween<double>(begin: _currentX, end: _currentX).animate(
          CurvedAnimation(
            parent: _positionController,
            curve: Curves.easeOutCubic,
          ),
        )..addListener(() {
          setState(() {
            _currentX = _positionAnimation.value;
          });
        });

    // Expanding pulse ring for 3-dot action
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    _pulseScaleAnimation = Tween<double>(begin: 0.92, end: 1.56).animate(
      CurvedAnimation(
        parent: _pulseController,
        curve: const Interval(0.0, 0.9, curve: Curves.easeOutQuad),
      ),
    );
    _pulseOpacityAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.72, end: 0.35),
        weight: 30,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.35, end: 0.0),
        weight: 70,
      ),
    ]).animate(_pulseController);

    // Elastic action bounce on circle
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _bounceScaleAnimation =
        TweenSequence<double>([
          TweenSequenceItem(
            tween: Tween<double>(begin: 1.0, end: 0.88),
            weight: 20,
          ),
          TweenSequenceItem(
            tween: Tween<double>(begin: 0.88, end: 1.10),
            weight: 35,
          ),
          TweenSequenceItem(
            tween: Tween<double>(begin: 1.10, end: 0.97),
            weight: 25,
          ),
          TweenSequenceItem(
            tween: Tween<double>(begin: 0.97, end: 1.0),
            weight: 20,
          ),
        ]).animate(
          CurvedAnimation(parent: _bounceController, curve: Curves.easeInOut),
        );
  }

  @override
  void didUpdateWidget(AcedexBottomNavBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.currentIndex != widget.currentIndex && !_isScrubbing) {
      _animateToSlot(widget.currentIndex.clamp(0, slotCenters.length - 1));
    }
  }

  @override
  void dispose() {
    _positionController.dispose();
    _pulseController.dispose();
    _bounceController.dispose();
    super.dispose();
  }

  void _animateToSlot(int index) {
    final targetX = slotCenters[index];
    _positionAnimation = Tween<double>(begin: _currentX, end: targetX).animate(
      CurvedAnimation(parent: _positionController, curve: Curves.easeOutCubic),
    );
    _positionController.forward(from: 0.0);
  }

  /// Triggers the canonical 3-Dots Action Wave Loader and expanding pulse ring
  void triggerThreeDotAction() {
    if (_isLoadingAction) return;

    setState(() {
      _isLoadingAction = true;
    });

    _pulseController.forward(from: 0.0);
    _bounceController.forward(from: 0.0);

    Future.delayed(const Duration(milliseconds: 1100), () {
      if (mounted) {
        setState(() {
          _isLoadingAction = false;
        });
        _bounceController.forward(from: 0.0);
      }
    });
  }

  int _findNearestSlot(double x) {
    int bestIdx = 0;
    double bestDist = double.infinity;
    for (int i = 0; i < slotCenters.length; i++) {
      final d = (x - slotCenters[i]).abs();
      if (d < bestDist) {
        bestDist = d;
        bestIdx = i;
      }
    }
    return bestIdx;
  }

  void _handleHorizontalDragStart(DragStartDetails details) {
    final localX = details.localPosition.dx;
    _isScrubbing = true;
    _hasDraggedFar = false;
    _scrubStartX = localX;
    _bounceController.animateTo(
      0.2,
      duration: const Duration(milliseconds: 120),
    );
  }

  void _handleHorizontalDragUpdate(DragUpdateDetails details) {
    if (!_isScrubbing) return;
    final localX = details.localPosition.dx;
    if ((localX - _scrubStartX).abs() > 7.0) {
      _hasDraggedFar = true;
      final clampedX = localX.clamp(slotCenters.first, slotCenters.last);
      setState(() {
        _currentX = clampedX;
      });
      final nearest = _findNearestSlot(clampedX);
      if (nearest != widget.currentIndex) {
        widget.onTap(nearest);
      }
    }
  }

  void _handleHorizontalDragEnd(DragEndDetails details) {
    if (!_isScrubbing) return;
    _isScrubbing = false;
    _bounceController.reverse();

    final nearest = _findNearestSlot(_currentX);
    if (_hasDraggedFar) {
      _animateToSlot(nearest);
      if (nearest != widget.currentIndex) {
        widget.onTap(nearest);
      }
    } else {
      if (nearest == widget.currentIndex) {
        _onSlotTapped(nearest);
      } else {
        widget.onTap(nearest);
        _animateToSlot(nearest);
      }
    }
  }

  void _onSlotTapped(int index) {
    if (index == widget.currentIndex) {
      if (widget.autoTriggerActionOnCircleTap) {
        triggerThreeDotAction();
      }
      widget.onActiveCircleTap?.call();
    } else {
      if (_isLoadingAction) {
        setState(() {
          _isLoadingAction = false;
        });
      }
      widget.onTap(index);
      _animateToSlot(index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final primaryAccent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final primaryAccentSoft = isDark
        ? AppColors.accentSoftDark
        : AppColors.accentSoftLight;
    final onAccentColor = isDark
        ? AppColors.onAccentDark
        : AppColors.onAccentLight;
    final barSurfaceColor = AppColors.cardBackground(context);
    final borderColor = AppColors.border(context);
    final inactiveIconColor = isDark
        ? AppColors.darkMutedIcon
        : const Color(0xFFA8BAC0);

    final shadowColor1 = Colors.black.withValues(alpha: isDark ? 0.38 : 0.08);
    final shadowColor2 = Colors.black.withValues(alpha: isDark ? 0.24 : 0.04);

    final fabShadows = [
      BoxShadow(
        color: Colors.black.withValues(alpha: isDark ? 0.38 : 0.14),
        offset: const Offset(0, 6),
        blurRadius: 14,
      ),
    ];

    return Semantics(
      container: true,
      label: 'Acedex Bottom Navigation Bar',
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: SizedBox(
          width: barWidth,
          height:
              barHeight + 35.0, // 103px total height: 35px above bar + 68px bar
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.bottomCenter,
            children: [
              // A. Concave Notch SVG Path Painter
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                height: barHeight,
                child: CustomPaint(
                  size: const Size(barWidth, barHeight),
                  painter: _ConcavePillPainter(
                    cx: _currentX,
                    surfaceColor: barSurfaceColor,
                    borderColor: borderColor,
                    shadowColor1: shadowColor1,
                    shadowColor2: shadowColor2,
                  ),
                ),
              ),

              // B. Expanding Pulse Ring Behind Elevated Circle (Active during 3-dot action)
              if (_isLoadingAction)
                AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, _) {
                    final ringSize =
                        circleDiameter * _pulseScaleAnimation.value;
                    return Positioned(
                      top: 31.0 - (ringSize / 2),
                      left: _currentX - (ringSize / 2),
                      width: ringSize,
                      height: ringSize,
                      child: Opacity(
                        opacity: _pulseOpacityAnimation.value.clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: primaryAccentSoft.withValues(alpha: 0.35),
                            border: Border.all(
                              color: primaryAccent,
                              width: 2.5,
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),

              // C. Elevated 50px x 50px Forest Emerald Active Brand Circle
              // Center is at y=31px (4px above bar top, delta from bar center = -38px)
              Positioned(
                top: 6.0,
                left: _currentX - (circleDiameter / 2),
                width: circleDiameter,
                height: circleDiameter,
                child: AnimatedBuilder(
                  animation: _bounceController,
                  builder: (context, child) {
                    return Transform.scale(
                      scale: _bounceScaleAnimation.value,
                      child: child,
                    );
                  },
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _onSlotTapped(widget.currentIndex),
                    child: Container(
                      width: circleDiameter,
                      height: circleDiameter,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: primaryAccent,
                        boxShadow: fabShadows,
                      ),
                      child: Center(
                        child: _isLoadingAction
                            ? AcedexDotsLoader(
                                dotSize: 6.0,
                                gap: 4.5,
                                color: onAccentColor,
                                duration: const Duration(milliseconds: 820),
                              )
                            : const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ),

              // E. Five Evenly Spaced Icon Slots with Dynamic Smoothstep Lift
              Positioned(
                bottom: 0,
                left: 0,
                width: barWidth,
                height: barHeight,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onHorizontalDragStart: _handleHorizontalDragStart,
                  onHorizontalDragUpdate: _handleHorizontalDragUpdate,
                  onHorizontalDragEnd: _handleHorizontalDragEnd,
                  child: Row(
                    children: [
                      const SizedBox(width: 32.0), // Horizontal padding
                      for (int i = 0; i < _items.length && i < 5; i++) ...[
                        _buildSlotButton(
                          context: context,
                          index: i,
                          item: _items[i],
                          isDark: isDark,
                          primaryAccent: primaryAccent,
                          onAccentColor: onAccentColor,
                          inactiveColor: inactiveIconColor,
                        ),
                      ],
                      const SizedBox(width: 32.0),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSlotButton({
    required BuildContext context,
    required int index,
    required AcedexNavItem item,
    required bool isDark,
    required Color primaryAccent,
    required Color onAccentColor,
    required Color inactiveColor,
  }) {
    final slotCenterX = slotCenters[index];
    final dist = (_currentX - slotCenterX).abs();
    final raw = (1.0 - dist / influenceRadius).clamp(0.0, 1.0);
    // Apple cubic smoothstep easing
    final p = raw * raw * (3.0 - 2.0 * raw);

    // Delta between bar center (y=34) and elevated circle center (y=-4) = -38px
    final liftY = -38.0 * p;
    final scale = 1.0 + 0.08 * p;

    // If 3-dots action is running on this active tab, smoothly hide the active icon
    final activeIconOpacity = (_isLoadingAction && index == widget.currentIndex)
        ? 0.0
        : p;
    final inactiveIconOpacity = (1.0 - p).clamp(0.0, 1.0);

    return SizedBox(
      key: Key('nav-slot-$index'),
      width: 60.0,
      height: barHeight,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _onSlotTapped(index),
        child: Center(
          child: Transform.translate(
            offset: Offset(0, liftY),
            child: Transform.scale(
              scale: scale,
              child: SizedBox(
                width: 24,
                height: 24,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // Inactive Icon Layer
                    Opacity(
                      opacity: inactiveIconOpacity,
                      child: _renderItemIcon(
                        context,
                        item,
                        inactiveColor,
                        22.0,
                      ),
                    ),
                    // Active Icon Layer (inside circle)
                    Opacity(
                      opacity: activeIconOpacity,
                      child: _renderItemIcon(
                        context,
                        item,
                        onAccentColor,
                        22.0,
                        isActive: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _renderItemIcon(
    BuildContext context,
    AcedexNavItem item,
    Color color,
    double size, {
    bool isActive = false,
  }) {
    if (item.customIconBuilder != null) {
      return item.customIconBuilder!(context, color, size);
    }
    final iconToRender = isActive ? (item.activeIcon ?? item.icon) : item.icon;
    if (iconToRender is List<List<dynamic>> || iconToRender is IconData) {
      return AcedexIcon(
        icon: iconToRender,
        color: color,
        size: size,
      );
    }
    return Icon(Icons.star, color: color, size: size);
  }
}

/// Custom painter generating the G1-tangent-continuous circular concave notch
class _ConcavePillPainter extends CustomPainter {
  final double cx;
  final Color surfaceColor;
  final Color borderColor;
  final Color shadowColor1;
  final Color shadowColor2;

  _ConcavePillPainter({
    required this.cx,
    required this.surfaceColor,
    required this.borderColor,
    required this.shadowColor1,
    required this.shadowColor2,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const r = 18.0;
    const circleRadius = 25.0; // Matches 50px elevated circle
    const cradleGap = 5.0;
    const cradleR = circleRadius + cradleGap; // 30.0
    const circleCenterY = -4.0; // Circle center rests 4px above bar top
    const preferredFillet = 8.0;

    final dy = preferredFillet - circleCenterY; // 12.0
    final idealShoulder = math.sqrt(
      math.pow(cradleR + preferredFillet, 2) - math.pow(dy, 2),
    );

    // Clamp shoulder cleanly inside top corner tangents [r, w - r]
    final maxLeftAvailable = math.max(cradleR + 1.0, cx - r);
    final maxRightAvailable = math.max(cradleR + 1.0, (w - r) - cx);
    final shoulderHalf = math.min(
      idealShoulder,
      math.min(maxLeftAvailable, maxRightAvailable),
    );

    // Solve exact tangent fillet radius so cradle meets top edge without kinks
    final filletR = math.max(
      1.0,
      (shoulderHalf * shoulderHalf +
              circleCenterY * circleCenterY -
              cradleR * cradleR) /
          (2.0 * (cradleR + circleCenterY)),
    );

    final effectiveDy = filletR - circleCenterY;
    final ratio = cradleR / (cradleR + filletR);
    final txOffset = shoulderHalf * ratio;
    final tyOffset = circleCenterY + effectiveDy * ratio;

    final xL = math.max(r, cx - shoulderHalf);
    final xR = math.min(w - r, cx + shoulderHalf);
    final leftTangent = Offset(cx - txOffset, tyOffset);
    final rightTangent = Offset(cx + txOffset, tyOffset);

    final path = Path()
      ..moveTo(r, 0)
      ..lineTo(xL, 0)
      ..arcToPoint(
        leftTangent,
        radius: Radius.circular(filletR),
        clockwise: true,
      )
      ..arcToPoint(
        rightTangent,
        radius: Radius.circular(cradleR),
        clockwise: false,
      )
      ..arcToPoint(
        Offset(xR, 0),
        radius: Radius.circular(filletR),
        clockwise: true,
      )
      ..lineTo(w - r, 0)
      ..arcToPoint(Offset(w, r), radius: const Radius.circular(r))
      ..lineTo(w, h - r)
      ..arcToPoint(Offset(w - r, h), radius: const Radius.circular(r))
      ..lineTo(r, h)
      ..arcToPoint(Offset(0, h - r), radius: const Radius.circular(r))
      ..lineTo(0, r)
      ..arcToPoint(Offset(r, 0), radius: const Radius.circular(r))
      ..close();

    // Drop Shadow 1 (Neutral ambient elevation)
    final shadowPaint1 = Paint()
      ..color = shadowColor1
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12.0);
    canvas.save();
    canvas.translate(0, 8);
    canvas.drawPath(path, shadowPaint1);
    canvas.restore();

    // Drop Shadow 2 (Tight edge definition)
    final shadowPaint2 = Paint()
      ..color = shadowColor2
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0);
    canvas.save();
    canvas.translate(0, 2);
    canvas.drawPath(path, shadowPaint2);
    canvas.restore();

    // Surface Fill
    final fillPaint = Paint()
      ..color = surfaceColor
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    // Crisp 1px Hairline Border along contour
    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _ConcavePillPainter oldDelegate) {
    return oldDelegate.cx != cx ||
        oldDelegate.surfaceColor != surfaceColor ||
        oldDelegate.borderColor != borderColor ||
        oldDelegate.shadowColor1 != shadowColor1 ||
        oldDelegate.shadowColor2 != shadowColor2;
  }
}

/// Custom vector icon for the AI Scan viewfinder matching the prototype SVG
class AcedexAiScanIcon extends StatelessWidget {
  final Color color;
  final double size;

  const AcedexAiScanIcon({super.key, required this.color, this.size = 22.0});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _AiScanIconPainter(color: color),
    );
  }
}

class _AiScanIconPainter extends CustomPainter {
  final Color color;

  _AiScanIconPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24.0;
    canvas.save();
    canvas.scale(scale, scale);

    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Viewfinder brackets:
    // Top Left
    final tlPath = Path()
      ..moveTo(4.5, 9.0)
      ..lineTo(4.5, 6.8)
      ..arcToPoint(const Offset(6.8, 4.5), radius: const Radius.circular(2.3))
      ..lineTo(9.0, 4.5);
    canvas.drawPath(tlPath, strokePaint);

    // Top Right
    final trPath = Path()
      ..moveTo(15.0, 4.5)
      ..lineTo(17.2, 4.5)
      ..arcToPoint(const Offset(19.5, 6.8), radius: const Radius.circular(2.3))
      ..lineTo(19.5, 9.0);
    canvas.drawPath(trPath, strokePaint);

    // Bottom Right
    final brPath = Path()
      ..moveTo(19.5, 15.0)
      ..lineTo(19.5, 17.2)
      ..arcToPoint(const Offset(17.2, 19.5), radius: const Radius.circular(2.3))
      ..lineTo(15.0, 19.5);
    canvas.drawPath(brPath, strokePaint);

    // Bottom Left
    final blPath = Path()
      ..moveTo(9.0, 19.5)
      ..lineTo(6.8, 19.5)
      ..arcToPoint(const Offset(4.5, 17.2), radius: const Radius.circular(2.3))
      ..lineTo(4.5, 15.0);
    canvas.drawPath(blPath, strokePaint);

    // Centered rounded formula / pill bar: rect at x=7.5, y=9.8, w=9, h=4.4, r=2.2
    final pillRRect = RRect.fromRectAndRadius(
      const Rect.fromLTWH(7.5, 9.8, 9.0, 4.4),
      const Radius.circular(2.2),
    );
    canvas.drawRRect(pillRRect, strokePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _AiScanIconPainter oldDelegate) {
    return oldDelegate.color != color;
  }
}
