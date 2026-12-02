import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

enum AcedexBadgeVariant {
  primary,
  success,
  warning,
  error,
  neutral,
}

/// Apple-Style Compact Pill Badge
class AcedexBadge extends StatelessWidget {
  final String label;
  final AcedexBadgeVariant variant;
  final Widget? icon;
  final VoidCallback? onTap;

  const AcedexBadge({
    super.key,
    required this.label,
    this.variant = AcedexBadgeVariant.primary,
    this.icon,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    Color backgroundColor;
    Color textColor;

    switch (variant) {
      case AcedexBadgeVariant.primary:
        backgroundColor = theme.colorScheme.primaryContainer;
        textColor = theme.colorScheme.onPrimaryContainer;
        break;
      case AcedexBadgeVariant.success:
        backgroundColor = isDark ? AppColors.darkSuccessSoft : AppColors.successContainer;
        textColor = isDark ? AppColors.darkSuccess : AppColors.success;
        break;
      case AcedexBadgeVariant.warning:
        backgroundColor = isDark ? AppColors.darkWarningSoft : AppColors.warningContainer;
        textColor = isDark ? AppColors.darkWarning : AppColors.warning;
        break;
      case AcedexBadgeVariant.error:
        backgroundColor = isDark ? AppColors.darkErrorSoft : AppColors.errorContainer;
        textColor = isDark ? AppColors.darkError : AppColors.error;
        break;
      case AcedexBadgeVariant.neutral:
        backgroundColor = isDark ? AppColors.darkRaised : AppColors.lightLine;
        textColor = theme.colorScheme.onSurfaceVariant;
        break;
    }

    Widget content = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 4.5),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            IconTheme(
              data: IconThemeData(color: textColor, size: 14),
              child: icon!,
            ),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: textColor,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );

    if (onTap != null) {
      return GestureDetector(
        onTap: onTap,
        child: content,
      );
    }

    return content;
  }
}
