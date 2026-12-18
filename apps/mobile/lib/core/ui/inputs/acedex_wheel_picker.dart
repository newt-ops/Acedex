import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../theme/app_colors.dart';

/// Shared Apple-style vertical wheel column with optional haptic selection.
class AcedexWheelColumn extends StatelessWidget {
  final Key? wheelKey;
  final FixedExtentScrollController controller;
  final int itemCount;
  final String Function(int index) labelBuilder;
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  final Color? selectedColor;
  final Color? unselectedColor;
  final double? width;
  final double height;
  final double itemExtent;
  final double selectedFontSize;
  final double unselectedFontSize;
  final double? perspective;
  final bool enableHaptics;

  const AcedexWheelColumn({
    super.key,
    this.wheelKey,
    required this.controller,
    required this.itemCount,
    required this.labelBuilder,
    required this.selectedIndex,
    required this.onChanged,
    this.selectedColor,
    this.unselectedColor,
    this.width = 78,
    this.height = 112,
    this.itemExtent = 36,
    this.selectedFontSize = 16,
    this.unselectedFontSize = 13.5,
    this.perspective,
    this.enableHaptics = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final activeColor =
        selectedColor ?? (isDark ? AppColors.accentDark : AppColors.accentLight);
    final mutedColor =
        unselectedColor ?? (isDark ? AppColors.darkSubtext : AppColors.lightSubtext);

    final wheel = ListWheelScrollView.useDelegate(
      key: wheelKey,
      controller: controller,
      itemExtent: itemExtent,
      perspective: perspective ?? 0.003,
      diameterRatio: 1.5,
      physics: const FixedExtentScrollPhysics(),
      onSelectedItemChanged: (idx) {
        if (enableHaptics) {
          HapticFeedback.selectionClick();
        }
        onChanged(idx);
      },
      childDelegate: ListWheelChildBuilderDelegate(
        childCount: itemCount,
        builder: (context, index) {
          final isSelected = index == selectedIndex;
          return Center(
            child: Text(
              labelBuilder(index),
              style: TextStyle(
                fontSize: isSelected ? selectedFontSize : unselectedFontSize,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: isSelected
                    ? activeColor
                    : mutedColor.withValues(alpha: 0.72),
              ),
            ),
          );
        },
      ),
    );

    if (width != null) {
      return SizedBox(width: width, height: height, child: wheel);
    }
    return SizedBox(height: height, child: wheel);
  }
}

/// Framed wheel picker container with a crisp hairline highlight band behind the active row.
class AcedexWheelPickerBox extends StatelessWidget {
  final Widget child;
  final double bandHeight;
  final Color? backgroundColor;
  final Color? bandColor;
  final Color? borderColor;
  final double borderRadius;
  final EdgeInsetsGeometry padding;

  const AcedexWheelPickerBox({
    super.key,
    required this.child,
    this.bandHeight = 36,
    this.backgroundColor,
    this.bandColor,
    this.borderColor,
    this.borderRadius = 16,
    this.padding = const EdgeInsets.symmetric(vertical: 8),
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final lineColor = borderColor ?? (isDark ? AppColors.darkLine : AppColors.lightLine);
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.cardBackground(context),
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: lineColor),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          IgnorePointer(
            child: Container(
              height: bandHeight,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: bandColor ?? accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}
