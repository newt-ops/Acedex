import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';

/// Tactile Apple-Style On-Screen Numeric Keypad
///
/// Ergonomic squircle 3x4 grid with balanced column/row gutters, crisp hairline
/// borders, and high-contrast Forest Emerald active/pressed states (zero glow).
class NumericKeypad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final VoidCallback? onClear;
  final double keyWidth;
  final double keyHeight;
  final double keyRadius;
  final double columnGap;
  final double rowGap;
  final double horizontalPadding;
  final double digitFontSize;
  final Widget? bottomLeftWidget;

  const NumericKeypad({
    super.key,
    required this.onDigit,
    required this.onDelete,
    this.onClear,
    this.keyWidth = 74.0,
    this.keyHeight = 64.0,
    this.keyRadius = 22.0,
    this.columnGap = 16.0,
    this.rowGap = 14.0,
    this.horizontalPadding = 16.0,
    this.digitFontSize = 26.0,
    this.bottomLeftWidget,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final keySurface = isDark ? AppColors.darkRaised : AppColors.lightRaised;
    final borderColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final accentSoft = isDark
        ? AppColors.darkAccentSoft
        : AppColors.lightAccentSoft;
    final accent = isDark ? AppColors.darkAccentText : AppColors.lightPrimary;

    final usableWidth =
        (MediaQuery.sizeOf(context).width - 40.0 - (horizontalPadding * 2))
            .clamp(180.0, double.infinity);
    final effectiveColGap = usableWidth < 260 ? 10.0 : columnGap;
    final maxKeyWidth = ((usableWidth - (effectiveColGap * 2)) / 3).clamp(
      54.0,
      keyWidth,
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildRow(
            ['1', '2', '3'],
            maxKeyWidth,
            effectiveColGap,
            keySurface,
            borderColor,
            textColor,
            accentSoft,
            accent,
          ),
          SizedBox(height: rowGap),
          _buildRow(
            ['4', '5', '6'],
            maxKeyWidth,
            effectiveColGap,
            keySurface,
            borderColor,
            textColor,
            accentSoft,
            accent,
          ),
          SizedBox(height: rowGap),
          _buildRow(
            ['7', '8', '9'],
            maxKeyWidth,
            effectiveColGap,
            keySurface,
            borderColor,
            textColor,
            accentSoft,
            accent,
          ),
          SizedBox(height: rowGap),
          _buildBottomRow(
            maxKeyWidth,
            effectiveColGap,
            keySurface,
            borderColor,
            textColor,
            accentSoft,
            accent,
          ),
        ],
      ),
    );
  }

  Widget _buildRow(
    List<String> digits,
    double effectiveWidth,
    double colGap,
    Color keySurface,
    Color borderColor,
    Color textColor,
    Color accentSoft,
    Color accent,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < digits.length; i++) ...[
          if (i > 0) SizedBox(width: colGap),
          _KeypadButton(
            label: digits[i],
            width: effectiveWidth,
            height: keyHeight,
            radius: keyRadius,
            fontSize: digitFontSize,
            surfaceColor: keySurface,
            borderColor: borderColor,
            textColor: textColor,
            activeFill: accentSoft,
            activeAccent: accent,
            onTap: () => onDigit(digits[i]),
          ),
        ],
      ],
    );
  }

  Widget _buildBottomRow(
    double effectiveWidth,
    double colGap,
    Color keySurface,
    Color borderColor,
    Color textColor,
    Color accentSoft,
    Color accent,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      mainAxisSize: MainAxisSize.min,
      children: [
        // Left Spacer / Custom Action Slot (e.g. Touch ID)
        SizedBox(
          width: effectiveWidth,
          height: keyHeight,
          child: bottomLeftWidget ?? const SizedBox.shrink(),
        ),
        SizedBox(width: colGap),

        // '0' Digit
        _KeypadButton(
          label: '0',
          width: effectiveWidth,
          height: keyHeight,
          radius: keyRadius,
          fontSize: digitFontSize,
          surfaceColor: keySurface,
          borderColor: borderColor,
          textColor: textColor,
          activeFill: accentSoft,
          activeAccent: accent,
          onTap: () => onDigit('0'),
        ),
        SizedBox(width: colGap),

        // Tactile Backspace Button (Tap to delete • Long press to clear)
        SizedBox(
          width: effectiveWidth,
          height: keyHeight,
          child: AcedexBounceable(
            scaleFactor: 0.92,
            onTap: onDelete,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(keyRadius),
              child: InkWell(
                borderRadius: BorderRadius.circular(keyRadius),
                splashColor: accentSoft,
                highlightColor: accentSoft.withValues(alpha: 0.65),
                onTap: () {
                  HapticFeedback.selectionClick();
                  onDelete();
                },
                onLongPress: onClear,
                child: Container(
                  alignment: Alignment.center,
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedDelete02,
                    color: textColor.withValues(alpha: 0.85),
                    size: 24,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _KeypadButton extends StatefulWidget {
  final String label;
  final double width;
  final double height;
  final double radius;
  final double fontSize;
  final Color surfaceColor;
  final Color borderColor;
  final Color textColor;
  final Color activeFill;
  final Color activeAccent;
  final VoidCallback onTap;

  const _KeypadButton({
    required this.label,
    required this.width,
    required this.height,
    required this.radius,
    required this.fontSize,
    required this.surfaceColor,
    required this.borderColor,
    required this.textColor,
    required this.activeFill,
    required this.activeAccent,
    required this.onTap,
  });

  @override
  State<_KeypadButton> createState() => _KeypadButtonState();
}

class _KeypadButtonState extends State<_KeypadButton> {
  bool _isPressed = false;

  void _setPressed(bool pressed) {
    if (_isPressed != pressed) {
      setState(() => _isPressed = pressed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = _isPressed ? widget.activeFill : widget.surfaceColor;
    final border = _isPressed ? widget.activeAccent : widget.borderColor;
    final fgColor = _isPressed ? widget.activeAccent : widget.textColor;

    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: AcedexBounceable(
        scaleFactor: 0.93,
        onTap: widget.onTap,
        child: Listener(
          onPointerDown: (_) => _setPressed(true),
          onPointerUp: (_) => _setPressed(false),
          onPointerCancel: (_) => _setPressed(false),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 90),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(widget.radius),
              border: Border.all(
                color: border,
                width: _isPressed ? 1.5 : 1.2,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              widget.label,
              style: TextStyle(
                fontSize: widget.fontSize,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: fgColor,
                letterSpacing: -0.4,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
