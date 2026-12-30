import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

enum PinVisualState { idle, verifying, error, verified }

/// High-contrast 6-tile PIN display inspired by `minimalist_otp_verification_screen.html`
/// strictly using Acedex theme colors and zero glow effects.
///
/// States:
/// - **Idle / Active:** crisp border, subtle `-1.5px` lift, blinking vertical caret cursor.
/// - **Typing:** spring pop-in digit peek morphing cleanly into a solid dot.
/// - **Verifying:** staggered left-to-right tile wave (`80ms` offset per tile).
/// - **Error:** red border + soft error fill + crisp damped horizontal shake.
/// - **Verified:** tiles collapse/fade into a stroke-drawn emerald checkmark + `'Verified'`.
class PinCodeTiles extends StatefulWidget {
  final String pin;
  final int peekIndex;
  final PinVisualState visualState;
  final double availableWidth;

  const PinCodeTiles({
    super.key,
    required this.pin,
    required this.peekIndex,
    required this.visualState,
    required this.availableWidth,
  });

  @override
  State<PinCodeTiles> createState() => _PinCodeTilesState();
}

class _PinCodeTilesState extends State<PinCodeTiles>
    with TickerProviderStateMixin {
  late final AnimationController _caretCtrl;
  late final AnimationController _waveCtrl;
  late final AnimationController _shakeCtrl;
  late final AnimationController _checkCtrl;

  @override
  void initState() {
    super.initState();
    _caretCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    )..repeat();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1120),
    );
    _shakeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 460),
    );
    _checkCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );

    _syncControllers(widget.visualState, prev: null);
  }

  @override
  void didUpdateWidget(covariant PinCodeTiles oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.visualState != widget.visualState) {
      _syncControllers(widget.visualState, prev: oldWidget.visualState);
    }
  }

  void _syncControllers(PinVisualState next, {PinVisualState? prev}) {
    if (next == PinVisualState.verifying) {
      _waveCtrl.repeat();
    } else {
      _waveCtrl.stop();
      _waveCtrl.value = 0.0;
    }

    if (next == PinVisualState.error && prev != PinVisualState.error) {
      _shakeCtrl.forward(from: 0.0);
    }

    if (next == PinVisualState.verified && prev != PinVisualState.verified) {
      _checkCtrl.forward(from: 0.0);
    } else if (next != PinVisualState.verified) {
      _checkCtrl.value = 0.0;
    }
  }

  @override
  void dispose() {
    _caretCtrl.dispose();
    _waveCtrl.dispose();
    _shakeCtrl.dispose();
    _checkCtrl.dispose();
    super.dispose();
  }

  /// Crisp damped horizontal shake matching HTML `@keyframes shakeX`
  double _shakeOffset(double t) {
    if (t <= 0.0 || t >= 1.0) return 0.0;
    if (t < 0.14) return -8.0 * (t / 0.14);
    if (t < 0.30) return -8.0 + 15.0 * ((t - 0.14) / 0.16);
    if (t < 0.46) return 7.0 - 13.0 * ((t - 0.30) / 0.16);
    if (t < 0.62) return -6.0 + 10.0 * ((t - 0.46) / 0.16);
    if (t < 0.78) return 4.0 - 6.0 * ((t - 0.62) / 0.16);
    return -2.0 * (1.0 - (t - 0.78) / 0.22);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentFill = isDark ? AppColors.darkAccent : AppColors.lightAccent;
    final accentText =
        isDark ? AppColors.darkAccentText : AppColors.lightPrimary;
    final errorColor = isDark ? AppColors.darkError : AppColors.error;
    final errorSoft =
        isDark ? AppColors.darkErrorSoft : AppColors.lightErrorSoft;
    final idleBg = isDark ? const Color(0xFF2B2825) : Colors.white;
    final filledBg = isDark ? const Color(0xFF312E2A) : Colors.white;
    final idleBorder =
        isDark ? const Color(0xFF47423C) : const Color(0xFFCBD2CE);
    final filledBorder =
        isDark ? const Color(0xFF5D5750) : const Color(0xFFB4BEB9);
    final digitColor = isDark ? AppColors.darkText : AppColors.lightText;

    const gap = 8.0;
    final slotWidth =
        ((widget.availableWidth - (gap * 5)) / 6).clamp(42.0, 52.0);
    final slotHeight = (slotWidth * 1.24).clamp(52.0, 64.0);
    final totalWidth = (slotWidth * 6) + (gap * 5);
    final activeIdx = widget.pin.length.clamp(0, 5);
    final isVerified = widget.visualState == PinVisualState.verified;
    final isError = widget.visualState == PinVisualState.error;
    final isVerifying = widget.visualState == PinVisualState.verifying;

    return SizedBox(
      width: totalWidth,
      height: slotHeight + 16,
      child: Stack(
        alignment: Alignment.center,
        clipBehavior: Clip.none,
        children: [
          // 6 High-Contrast Animated Tiles
          AnimatedOpacity(
            duration: const Duration(milliseconds: 280),
            curve: Curves.easeOutCubic,
            opacity: isVerified ? 0.0 : 1.0,
            child: AnimatedScale(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOutCubic,
              scale: isVerified ? 0.92 : 1.0,
              child: AnimatedBuilder(
                animation: Listenable.merge([_shakeCtrl, _waveCtrl, _caretCtrl]),
                builder: (context, _) {
                  final shakeDx = _shakeOffset(_shakeCtrl.value);
                  final showCaret = _caretCtrl.value < 0.48;

                  return Transform.translate(
                    offset: Offset(shakeDx, 0),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(6, (index) {
                        final isFilled = index < widget.pin.length;
                        final isActive = widget.visualState == PinVisualState.idle &&
                            index == activeIdx;
                        final showDigit = isFilled && widget.peekIndex == index;

                        double waveY = 0.0;
                        double waveOpacity = 1.0;
                        if (isVerifying) {
                          final shifted = (_waveCtrl.value - index * 0.075) % 1.0;
                          final lift = math.sin(shifted * math.pi);
                          waveY = -3.0 * lift;
                          waveOpacity = 1.0 - 0.42 * lift;
                        }

                        final tileBg = isError
                            ? errorSoft
                            : (isActive || isFilled ? filledBg : idleBg);
                        final borderColor = isError
                            ? errorColor
                            : isActive
                                ? accentText
                                : (isFilled ? filledBorder : idleBorder);
                        final borderWidth = isActive || isError ? 2.0 : 1.5;

                        return Padding(
                          padding: EdgeInsets.only(right: index < 5 ? gap : 0),
                          child: Opacity(
                            opacity: waveOpacity,
                            child: Transform.translate(
                              offset: Offset(0, waveY + (isActive ? -1.5 : 0.0)),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOutCubic,
                                width: slotWidth,
                                height: slotHeight,
                                decoration: BoxDecoration(
                                  color: tileBg,
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(
                                    color: borderColor,
                                    width: borderWidth,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: isFilled
                                    ? AnimatedSwitcher(
                                        duration:
                                            const Duration(milliseconds: 170),
                                        transitionBuilder: (child, anim) {
                                          return ScaleTransition(
                                            scale: CurvedAnimation(
                                              parent: anim,
                                              curve: const Cubic(
                                                0.34,
                                                1.56,
                                                0.64,
                                                1.0,
                                              ),
                                            ),
                                            child: FadeTransition(
                                              opacity: anim,
                                              child: child,
                                            ),
                                          );
                                        },
                                        child: showDigit
                                            ? Text(
                                                widget.pin[index],
                                                key: ValueKey(
                                                  'digit_${index}_${widget.pin[index]}',
                                                ),
                                                style: TextStyle(
                                                  fontSize: 23,
                                                  fontWeight: FontWeight.w800,
                                                  fontFeatures: const [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                  color: isError
                                                      ? errorColor
                                                      : digitColor,
                                                ),
                                              )
                                            : Container(
                                                key: ValueKey('dot_$index'),
                                                width: 12,
                                                height: 12,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: isError
                                                      ? errorColor
                                                      : (isDark
                                                          ? AppColors.darkText
                                                          : accentFill),
                                                ),
                                              ),
                                      )
                                    : (isActive
                                        ? AnimatedOpacity(
                                            duration: const Duration(
                                              milliseconds: 110,
                                            ),
                                            opacity: showCaret ? 1.0 : 0.0,
                                            child: Container(
                                              width: 2.2,
                                              height: 22,
                                              decoration: BoxDecoration(
                                                color: accentText,
                                                borderRadius:
                                                    BorderRadius.circular(2),
                                              ),
                                            ),
                                          )
                                        : null),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  );
                },
              ),
            ),
          ),

          // Verified Stroke-Drawn Checkmark Overlay
          IgnorePointer(
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 280),
              curve: Curves.easeOutCubic,
              opacity: isVerified ? 1.0 : 0.0,
              child: AnimatedScale(
                duration: const Duration(milliseconds: 360),
                curve: const Cubic(0.34, 1.56, 0.64, 1.0),
                scale: isVerified ? 1.0 : 0.84,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AnimatedBuilder(
                      animation: _checkCtrl,
                      builder: (_, _) => CustomPaint(
                        size: const Size(48, 48),
                        painter: _VerifiedCheckPainter(
                          progress: Curves.easeOutCubic.transform(
                            _checkCtrl.value,
                          ),
                          color: accentText,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Verified',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: accentText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _VerifiedCheckPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _VerifiedCheckPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final path = Path()
      ..moveTo(size.width * 0.18, size.height * 0.53)
      ..lineTo(size.width * 0.40, size.height * 0.74)
      ..lineTo(size.width * 0.82, size.height * 0.28);

    final metric = path.computeMetrics().first;
    final extracted = metric.extractPath(0, metric.length * progress);

    canvas.drawPath(
      extracted,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _VerifiedCheckPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
