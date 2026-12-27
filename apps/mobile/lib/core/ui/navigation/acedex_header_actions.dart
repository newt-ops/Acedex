import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../models/student_avatar.dart';
import '../../theme/app_colors.dart';
import '../animations/bounceable.dart';
import '../avatars/student_avatar_widget.dart';

/// Reusable circular avatar medallion with a crisp solid emerald ring.
///
/// Renders a soft emerald-tinted single initial when [avatar] is the default
/// preset, or cleanly clips custom photos and other presets inside the ring.
class AcedexAvatarMedallion extends StatelessWidget {
  final StudentAvatar avatar;
  final double size;
  final double ringWidth;
  final String? initial;
  final String? initials;
  final VoidCallback? onTap;
  final Key? buttonKey;
  final String semanticLabel;
  final bool showEditBadge;
  final Color? badgeBorderColor;

  const AcedexAvatarMedallion({
    super.key,
    required this.avatar,
    this.size = 42,
    this.ringWidth = 2,
    this.initial,
    this.initials,
    this.onTap,
    this.buttonKey,
    this.semanticLabel = 'Change profile photo',
    this.showEditBadge = false,
    this.badgeBorderColor,
  });

  bool get _isDefaultPreset =>
      avatar.type == StudentAvatarType.preset && avatar.presetId == 'default';

  String _resolvedInitial() {
    final trimmed = initial?.trim();
    if (trimmed != null && trimmed.isNotEmpty) {
      return trimmed.substring(0, 1).toUpperCase();
    }
    final fallback = initials?.trim();
    if (fallback != null && fallback.isNotEmpty) {
      return fallback.substring(0, 1).toUpperCase();
    }
    return 'S';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final ringColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final fillColor = isDark
        ? AppColors.accentSoftDark
        : AppColors.accentSoftLight;
    final initialColor = isDark
        ? AppColors.accentTextDark
        : AppColors.accentLight;
    final innerSize = size - (ringWidth * 2);

    final medallionCore = Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(ringWidth),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fillColor,
        border: Border.all(color: ringColor, width: ringWidth),
      ),
      child: ClipOval(
        child: _isDefaultPreset
            ? Center(
                child: Text(
                  _resolvedInitial(),
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: innerSize * 0.46,
                    fontWeight: FontWeight.w700,
                    height: 1.0,
                    letterSpacing: -0.3,
                    color: initialColor,
                  ),
                ),
              )
            : StudentAvatarWidget(
                avatar: avatar,
                size: innerSize,
                initials: initials,
              ),
      ),
    );

    final badgeSize = (size * 0.38).clamp(14.0, 18.0);
    final badgeCutoutColor =
        badgeBorderColor ?? AppColors.appBackground(context);

    final medallion = showEditBadge
        ? Stack(
            clipBehavior: Clip.none,
            children: [
              medallionCore,
              Positioned(
                bottom: -1,
                right: -1,
                child: Container(
                  width: badgeSize,
                  height: badgeSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: ringColor,
                    border: Border.all(
                      color: badgeCutoutColor,
                      width: 1.5,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: HugeIcon(
                    icon: HugeIcons.strokeRoundedCamera01,
                    color: Colors.white,
                    size: badgeSize * 0.56,
                  ),
                ),
              ),
            ],
          )
        : medallionCore;

    if (onTap == null) {
      return medallion;
    }

    return Semantics(
      button: true,
      label: semanticLabel,
      child: AcedexBounceable(
        key: buttonKey,
        scaleFactor: 0.92,
        onTap: onTap!,
        child: medallion,
      ),
    );
  }
}

/// Reusable borderless emerald-tinted Ace Coin capsule.
class AcedexCoinPill extends StatelessWidget {
  final int balance;
  final VoidCallback? onTap;
  final Key? buttonKey;
  final double height;
  final EdgeInsetsGeometry padding;
  final double iconSize;
  final double fontSize;

  const AcedexCoinPill({
    super.key,
    required this.balance,
    this.onTap,
    this.buttonKey,
    this.height = 34,
    this.padding = const EdgeInsets.symmetric(horizontal: 11),
    this.iconSize = 15,
    this.fontSize = 13.5,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final fillColor = isDark
        ? AppColors.accentSoftDark
        : AppColors.accentSoftLight;
    final iconColor = isDark ? AppColors.accentTextDark : AppColors.accentLight;
    final textColor = AppColors.primaryText(context);

    final pill = Container(
      height: height,
      padding: padding,
      decoration: BoxDecoration(
        color: fillColor,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          HugeIcon(
            icon: HugeIcons.strokeRoundedCoins01,
            color: iconColor,
            size: iconSize,
          ),
          const SizedBox(width: 5),
          Text(
            '$balance',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
              fontFeatures: const [FontFeature.tabularFigures()],
              color: textColor,
            ),
          ),
        ],
      ),
    );

    if (onTap == null) {
      return pill;
    }

    return Tooltip(
      message: 'Ace Coins Wallet ($balance AC)',
      child: Semantics(
        button: true,
        label: 'Ace Coins Wallet, $balance coins',
        child: AcedexBounceable(
          key: buttonKey,
          scaleFactor: 0.92,
          onTap: onTap!,
          child: pill,
        ),
      ),
    );
  }
}

/// Reusable circular theme mode toggle button with a neutral hairline border
/// and unified emerald icon.
class AcedexThemeCircleButton extends StatelessWidget {
  final ThemeMode currentMode;
  final VoidCallback onTap;
  final Key? buttonKey;
  final double size;
  final double iconSize;

  const AcedexThemeCircleButton({
    super.key,
    required this.currentMode,
    required this.onTap,
    this.buttonKey,
    this.size = 36,
    this.iconSize = 16,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final surfaceColor = AppColors.cardBackground(context);
    final borderColor = AppColors.border(context);
    final iconColor = isDark ? AppColors.accentTextDark : AppColors.accentLight;

    final (icon, tooltip) = switch (currentMode) {
      ThemeMode.light => (HugeIcons.strokeRoundedSun02, 'Light Mode'),
      ThemeMode.dark => (HugeIcons.strokeRoundedMoon02, 'Dark Mode'),
      ThemeMode.system => (HugeIcons.strokeRoundedLaptop, 'System Mode'),
    };

    return Tooltip(
      message: 'Appearance: $tooltip',
      child: Semantics(
        button: true,
        label: 'Appearance: $tooltip',
        child: AcedexBounceable(
          key: buttonKey,
          scaleFactor: 0.86,
          duration: const Duration(milliseconds: 140),
          reverseDuration: const Duration(milliseconds: 240),
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: surfaceColor,
              border: Border.all(color: borderColor, width: 1),
            ),
            alignment: Alignment.center,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutBack,
              switchOutCurve: Curves.easeInBack,
              transitionBuilder: (child, anim) {
                return RotationTransition(
                  turns: Tween<double>(begin: -0.14, end: 0.0).animate(anim),
                  child: ScaleTransition(
                    scale: Tween<double>(begin: 0.72, end: 1.0).animate(anim),
                    child: child,
                  ),
                );
              },
              child: HugeIcon(
                key: ValueKey(currentMode),
                icon: icon,
                color: iconColor,
                size: iconSize,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
