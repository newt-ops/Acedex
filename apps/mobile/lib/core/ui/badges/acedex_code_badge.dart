import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../theme/app_colors.dart';

/// Compact rounded code badge used uniformly across syllabus units (`U1`) and AI topic modules (`M1`).
class AcedexCodeBadge extends StatelessWidget {
  final String code;
  final bool isCompleted;
  final double size;
  final double borderRadius;
  final double fontSize;

  const AcedexCodeBadge({
    super.key,
    required this.code,
    this.isCompleted = false,
    this.size = 34,
    this.borderRadius = 10,
    this.fontSize = 11.5,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
    final accentText =
        isDark ? AppColors.darkAccentText : AppColors.lightPrimary;
    final successColor = isDark ? AppColors.darkSuccess : AppColors.success;
    final successSoft =
        isDark ? AppColors.darkSuccessSoft : AppColors.successContainer;

    final bgColor = isCompleted ? successSoft : accentSoft;
    final fgColor = isCompleted ? successColor : accentText;
    final bdColor = isCompleted
        ? successColor.withValues(alpha: 0.45)
        : accent.withValues(alpha: 0.25);

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: bdColor, width: 1.0),
      ),
      alignment: Alignment.center,
      child: Text(
        code,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: fgColor,
        ),
      ),
    );
  }
}

/// Consistent rounded icon tile used inside grouped settings & profile rows.
class AcedexIconTile extends StatelessWidget {
  final List<List<dynamic>> icon;
  final Color? iconColor;
  final Color? backgroundColor;
  final double size;
  final double iconSize;
  final double borderRadius;

  const AcedexIconTile({
    super.key,
    required this.icon,
    this.iconColor,
    this.backgroundColor,
    this.size = 32,
    this.iconSize = 16,
    this.borderRadius = 10,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor ?? AppColors.mutedSurface(context),
        borderRadius: BorderRadius.circular(borderRadius),
      ),
      alignment: Alignment.center,
      child: HugeIcon(
        icon: icon,
        color: iconColor ?? theme.colorScheme.onSurface,
        size: iconSize,
      ),
    );
  }
}
