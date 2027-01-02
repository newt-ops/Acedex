import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:solar_icons/solar_icons.dart';
import '../../models/student_avatar.dart';
import '../../models/user_profile.dart';
import '../../economy/economy.dart';
import '../../storage/auth_storage.dart';
import '../../theme/app_colors.dart';
import '../display/acedex_icon.dart';
import '../feedback/acedex_toast.dart';
import '../../../features/profile/widgets/candidate_avatar_picker_sheet.dart';
import '../../../main.dart';
import 'acedex_header_actions.dart';

/// Unified Reusable App Header Bar (Default 64px Height)
///
/// Flat, zero-glow layout:
/// - Left: 42px [AcedexAvatarMedallion] with solid emerald ring + camera edit badge + greeting stack
/// - Right: Borderless emerald-tinted [AcedexCoinPill] + hairline [AcedexThemeCircleButton]
///   (or custom [trailing] widgets when reused on secondary screens).
class AcedexHeaderBar extends StatefulWidget implements PreferredSizeWidget {
  final UserProfile? user;
  final int initialStreak;
  final VoidCallback? onProfileTap;
  final VoidCallback? onStreakTap;
  final String? greeting;
  final String? title;
  final List<Widget>? trailing;
  final Color? backgroundColor;
  final bool showBottomBorder;
  final BorderRadius? borderRadius;
  final double height;

  const AcedexHeaderBar({
    super.key,
    this.user,
    this.initialStreak = 12,
    this.onProfileTap,
    this.onStreakTap,
    this.greeting,
    this.title,
    this.trailing,
    this.backgroundColor,
    this.showBottomBorder = false,
    this.borderRadius,
    this.height = 64,
  });

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  State<AcedexHeaderBar> createState() => _AcedexHeaderBarState();
}

class _AcedexHeaderBarState extends State<AcedexHeaderBar> {
  @override
  void initState() {
    super.initState();
    // Initialize avatar from AuthStorage and sync live Ace Coins balance silently
    AuthStorage.instance.getAvatar();
    EconomyService.instance.syncWalletSilent();
  }

  String _getTimeGreeting() {
    final override = widget.greeting?.trim();
    if (override != null && override.isNotEmpty) {
      return override;
    }
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Good morning';
    } else if (hour < 17) {
      return 'Good afternoon';
    } else {
      return 'Good evening';
    }
  }

  String _getFirstName() {
    final displayName = widget.user?.displayName.trim();
    if (displayName != null && displayName.isNotEmpty) {
      return displayName.split(RegExp(r'\s+')).first;
    }
    return 'Student';
  }

  String _getTitleText() {
    final override = widget.title?.trim();
    if (override != null && override.isNotEmpty) {
      return override;
    }
    return 'Hi, ${_getFirstName()}';
  }

  String _getSingleInitial() {
    final firstName = _getFirstName();
    return firstName.substring(0, 1).toUpperCase();
  }

  String _getInitials() {
    final name = widget.user?.displayName.trim();
    if (name == null || name.isEmpty) return 'S';
    final parts = name.split(RegExp(r'\s+'));
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return name.substring(0, name.length >= 2 ? 2 : 1).toUpperCase();
  }

  void _showThemeModePopover(BuildContext context) {
    HapticFeedback.selectionClick();
    final hostTheme = Theme.of(context);
    final isDark = hostTheme.brightness == Brightness.dark;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss Appearance Menu',
      barrierColor: Colors.black.withValues(alpha: isDark ? 0.56 : 0.24),
      transitionDuration: const Duration(milliseconds: 240),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        final theme = Theme.of(context);
        final dark = theme.brightness == Brightness.dark;
        final popoverBg = dark ? AppColors.darkRaised : AppColors.lightSurface;
        final border = dark
            ? Colors.white.withValues(alpha: 0.14)
            : AppColors.lightLine;
        final primaryColor =
            dark ? AppColors.darkAccentText : AppColors.accentLight;
        final unselectedIconColor =
            dark ? AppColors.darkText : AppColors.lightText;

        final modes = [
          (
            ThemeMode.system,
            HugeIcons.strokeRoundedLaptop,
            SolarIconsBold.laptop,
            'System',
          ),
          (
            ThemeMode.light,
            HugeIcons.strokeRoundedSun02,
            SolarIconsBold.sun,
            'Light',
          ),
          (
            ThemeMode.dark,
            HugeIcons.strokeRoundedMoon02,
            SolarIconsBold.moon,
            'Dark',
          ),
        ];

        return SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: EdgeInsets.only(top: widget.height - 4, right: 16),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: 164,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: popoverBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: border, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: dark ? 0.55 : 0.12),
                        blurRadius: 22,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: ValueListenableBuilder<ThemeMode>(
                    valueListenable: AcedexApp.themeModeNotifier,
                    builder: (context, currentMode, _) {
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: modes.map((item) {
                          final mode = item.$1;
                          final outlineIcon = item.$2;
                          final filledIcon = item.$3;
                          final label = item.$4;
                          final isSelected = currentMode == mode;

                          return Semantics(
                            selected: isSelected,
                            button: true,
                            label: '$label appearance mode',
                            child: InkWell(
                              key: Key('theme_option_${mode.name}'),
                              onTap: () {
                                HapticFeedback.selectionClick();
                                AcedexApp.setThemeMode(mode);
                                Navigator.of(dialogContext).pop();
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 10,
                                ),
                                color: isSelected
                                    ? primaryColor.withValues(
                                        alpha: dark ? 0.14 : 0.08,
                                      )
                                    : Colors.transparent,
                                child: Row(
                                  children: [
                                    Container(
                                      width: 28,
                                      height: 28,
                                      decoration: BoxDecoration(
                                        color: isSelected
                                            ? primaryColor.withValues(
                                                alpha: dark ? 0.18 : 0.12,
                                              )
                                            : (dark
                                                ? AppColors.darkSurface
                                                : AppColors.lightMutedSurface),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      alignment: Alignment.center,
                                      child: AcedexIcon(
                                        icon: isSelected
                                            ? filledIcon
                                            : outlineIcon,
                                        color: isSelected
                                            ? primaryColor
                                            : unselectedIconColor.withValues(
                                                alpha: 0.72,
                                              ),
                                        size: 15,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        label,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: isSelected
                                              ? FontWeight.w700
                                              : FontWeight.w600,
                                          color: isSelected
                                              ? primaryColor
                                              : theme.colorScheme.onSurface,
                                        ),
                                      ),
                                    ),
                                    if (isSelected)
                                      Icon(
                                        Icons.check_rounded,
                                        size: 16,
                                        color: primaryColor,
                                      ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, anim, secondaryAnim, child) {
        final bounceCurved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.84, end: 1.0).animate(bounceCurved),
            alignment: const Alignment(0.86, -0.88),
            child: child,
          ),
        );
      },
    );
  }

  void _openProfileModal() {
    HapticFeedback.selectionClick();
    if (widget.onProfileTap != null) {
      widget.onProfileTap!();
    } else {
      CandidateAvatarPickerSheet.show(
        context,
        studentName: widget.user?.displayName ?? 'Student',
        gender: widget.user?.gender,
        onShowToast: (msg) {
          AcedexToast.show(
            context,
            message: msg,
            type: AcedexToastType.success,
          );
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.paddingOf(context).top;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = widget.backgroundColor ?? AppColors.appBackground(context);
    final badgeRingColor = bgColor == Colors.transparent
        ? AppColors.appBackground(context)
        : bgColor;
    final lineColor = AppColors.border(context);
    final textColor = AppColors.primaryText(context);
    final subtextColor = AppColors.secondaryText(context);

    final rightActions = widget.trailing ??
        [
          ValueListenableBuilder<int>(
            valueListenable: EconomyService.instance.coinBalanceNotifier,
            builder: (context, balance, _) {
              return AcedexCoinPill(
                buttonKey: const Key('header_coin_wallet_button'),
                balance: balance,
                onTap: () => AcedexWalletSheet.show(context),
              );
            },
          ),
          const SizedBox(width: 8),
          ValueListenableBuilder<ThemeMode>(
            valueListenable: AcedexApp.themeModeNotifier,
            builder: (context, currentMode, _) {
              return AcedexThemeCircleButton(
                buttonKey: const Key('header_theme_toggle_button'),
                currentMode: currentMode,
                onTap: () {
                  if (widget.onStreakTap != null) {
                    widget.onStreakTap!();
                  }
                  _showThemeModePopover(context);
                },
              );
            },
          ),
        ];

    final hasRadius = widget.borderRadius != null;

    return Container(
      height: widget.height + topPadding,
      padding: EdgeInsets.only(top: topPadding, left: 16, right: 16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: widget.borderRadius,
        border: widget.showBottomBorder && !hasRadius
            ? Border(bottom: BorderSide(color: lineColor, width: 1))
            : null,
        boxShadow: hasRadius
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: isDark ? 0.30 : 0.06),
                  blurRadius: 12,
                  spreadRadius: 0,
                  offset: const Offset(0, 3),
                ),
              ]
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Left: Avatar Medallion + Greeting Stack
          Expanded(
            child: Row(
              children: [
                ValueListenableBuilder<StudentAvatar>(
                  valueListenable: AuthStorage.instance.avatarNotifier,
                  builder: (context, avatar, _) {
                    return AcedexAvatarMedallion(
                      buttonKey: const Key('header_avatar_button'),
                      avatar: avatar,
                      size: 42,
                      initial: _getSingleInitial(),
                      initials: _getInitials(),
                      showEditBadge: true,
                      badgeBorderColor: badgeRingColor,
                      onTap: _openProfileModal,
                    );
                  },
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _getTimeGreeting(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          letterSpacing: -0.1,
                          height: 1.15,
                          color: subtextColor,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        _getTitleText(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 17.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.35,
                          height: 1.15,
                          color: textColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 10),

          // Right: Action Cluster
          Row(
            mainAxisSize: MainAxisSize.min,
            children: rightActions,
          ),
        ],
      ),
    );
  }
}
