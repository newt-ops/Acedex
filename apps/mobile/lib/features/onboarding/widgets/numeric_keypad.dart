import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';

/// Tactile Apple-Style On-Screen Numeric Keypad
///
/// 3x4 grid for seamless, distraction-free PIN input with spring depression physics.
class NumericKeypad extends StatelessWidget {
  final ValueChanged<String> onDigit;
  final VoidCallback onDelete;
  final VoidCallback? onClear;
  final double keyWidth;
  final double keyHeight;
  final double keyRadius;
  final double rowGap;
  final double horizontalPadding;
  final double digitFontSize;
  final Widget? bottomLeftWidget;

  const NumericKeypad({
    super.key,
    required this.onDigit,
    required this.onDelete,
    this.onClear,
    this.keyWidth = 76.0,
    this.keyHeight = 60.0,
    this.keyRadius = 20.0,
    this.rowGap = 12.0,
    this.horizontalPadding = 24.0,
    this.digitFontSize = 24.0,
    this.bottomLeftWidget,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surfaceColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final borderColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final accentSoft =
        isDark ? AppColors.darkAccentSoft : AppColors.lightAccentSoft;
    final accent = isDark ? AppColors.darkAccentText : AppColors.lightPrimary;

    final availWidth =
        MediaQuery.sizeOf(context).width - (horizontalPadding * 2) - 48.0;
    final maxW = availWidth.isFinite
        ? (availWidth / 3).clamp(62.0, keyWidth)
        : keyWidth;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildRow(
            ['1', '2', '3'],
            maxW,
            surfaceColor,
            borderColor,
            textColor,
            accentSoft,
            accent,
          ),
          SizedBox(height: rowGap),
          _buildRow(
            ['4', '5', '6'],
            maxW,
            surfaceColor,
            borderColor,
            textColor,
            accentSoft,
            accent,
          ),
          SizedBox(height: rowGap),
          _buildRow(
            ['7', '8', '9'],
            maxW,
            surfaceColor,
            borderColor,
            textColor,
            accentSoft,
            accent,
          ),
          SizedBox(height: rowGap),
          _buildBottomRow(
            maxW,
            surfaceColor,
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
    Color surfaceColor,
    Color borderColor,
    Color textColor,
    Color accentSoft,
    Color accent,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: digits.map((digit) {
        return _KeypadButton(
          label: digit,
          width: effectiveWidth,
          height: keyHeight,
          radius: keyRadius,
          fontSize: digitFontSize,
          surfaceColor: surfaceColor,
          borderColor: borderColor,
          textColor: textColor,
          splashColor: accentSoft,
          onTap: () => onDigit(digit),
        );
      }).toList(),
    );
  }

  Widget _buildBottomRow(
    double effectiveWidth,
    Color surfaceColor,
    Color borderColor,
    Color textColor,
    Color accentSoft,
    Color accent,
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // Left Spacer / Custom Action Slot
        SizedBox(
          width: effectiveWidth,
          height: keyHeight,
          child: bottomLeftWidget ?? const SizedBox.shrink(),
        ),

        // '0' Digit
        _KeypadButton(
          label: '0',
          width: effectiveWidth,
          height: keyHeight,
          radius: keyRadius,
          fontSize: digitFontSize,
          surfaceColor: surfaceColor,
          borderColor: borderColor,
          textColor: textColor,
          splashColor: accentSoft,
          onTap: () => onDigit('0'),
        ),

        // Tactile Backspace Button (Tap to delete • Long press to clear)
        SizedBox(
          width: effectiveWidth,
          height: keyHeight,
          child: AcedexBounceable(
            scaleFactor: 0.90,
            onTap: onDelete,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(keyRadius),
              child: InkWell(
                borderRadius: BorderRadius.circular(keyRadius),
                splashColor: accentSoft,
                highlightColor: accentSoft.withValues(alpha: 0.55),
                onTap: onDelete,
                onLongPress: onClear,
                child: Container(
                  alignment: Alignment.center,
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedDelete02,
                    color: textColor.withValues(alpha: 0.85),
                    size: 25,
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

class _KeypadButton extends StatelessWidget {
  final String label;
  final double width;
  final double height;
  final double radius;
  final double fontSize;
  final Color surfaceColor;
  final Color borderColor;
  final Color textColor;
  final Color splashColor;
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
    required this.splashColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: AcedexBounceable(
        scaleFactor: 0.92,
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(
              color: borderColor,
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: onTap,
              splashFactory: InkRipple.splashFactory,
              splashColor: splashColor.withValues(alpha: 0.75),
              highlightColor: splashColor.withValues(alpha: 0.35),
              child: Center(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: textColor,
                    letterSpacing: -0.5,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
