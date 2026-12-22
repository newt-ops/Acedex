import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../models/student_avatar.dart';
import '../../models/user_profile.dart';
import '../../economy/economy.dart';
import '../../storage/auth_storage.dart';
import '../../theme/app_colors.dart';
import '../animations/bounceable.dart';
import '../avatars/student_avatar_widget.dart';
import '../feedback/acedex_toast.dart';
import '../../../features/profile/widgets/candidate_avatar_picker_sheet.dart';
import '../../../main.dart';

/// Single Unified Apple iOS Header Bar (68px Height)
///
/// Features:
/// - Exact 68px Apple iOS header bar with frosted glass blur and thin border
/// - Left: 44x44px Circular Profile Avatar with Forest Emerald gradient ring,
///   live green status dot, and camera edit micro-badge. Tapping opens ProfilePhotoModal.
/// - Left: Apple Greeting Stack ("Good morning/afternoon/evening" + "Hi, {Student First Name}")
/// - Right: Tactile Streak Pill ("12") with flame icon, spring bounce & floating "+1" pill badge
/// - Right: 38x38px Circular Theme Toggle button
class AcedexHeaderBar extends StatefulWidget implements PreferredSizeWidget {
  final UserProfile? user;
  final int initialStreak;
  final VoidCallback? onProfileTap;
  final VoidCallback? onStreakTap;

  const AcedexHeaderBar({
    super.key,
    this.user,
    this.initialStreak = 12,
    this.onProfileTap,
    this.onStreakTap,
  });

  @override
  Size get preferredSize => const Size.fromHeight(68);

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

  String _getInitials() {
    final name = widget.user?.displayName.trim();
    if (name == null || name.isEmpty) return 'AM';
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
      transitionDuration: const Duration(milliseconds: 260),
      pageBuilder: (dialogContext, animation, secondaryAnimation) {
        final theme = Theme.of(context);
        final dark = theme.brightness == Brightness.dark;
        final popoverBg = dark ? AppColors.darkRaised : Colors.white;
        final border = dark
            ? Colors.white.withValues(alpha: 0.14)
            : AppColors.lightLine;
        final primaryColor =
            dark ? AppColors.darkAccentText : theme.colorScheme.primary;

        final modes = [
          (
            ThemeMode.system,
            HugeIcons.strokeRoundedLaptop,
            'System',
            dark ? Colors.white70 : const Color(0xFF4B5563),
          ),
          (
            ThemeMode.light,
            HugeIcons.strokeRoundedSun02,
            'Light',
            const Color(0xFFF59E0B),
          ),
          (
            ThemeMode.dark,
            HugeIcons.strokeRoundedMoon02,
            'Dark',
            const Color(0xFF38BDF8),
          ),
        ];

        return SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 66, right: 16),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: 172,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: popoverBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: border, width: 1.2),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: dark ? 0.65 : 0.14),
                        blurRadius: 24,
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
                          final icon = item.$2;
                          final title = item.$3;
                          final iconColor = item.$4;
                          final isSelected = currentMode == mode;

                          return Semantics(
                            selected: isSelected,
                            button: true,
                            label: '$title appearance mode',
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
                                            ? iconColor.withValues(alpha: 0.16)
                                            : (dark
                                                ? AppColors.darkSurface
                                                : AppColors.lightSurface),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      alignment: Alignment.center,
                                      child: HugeIcon(
                                        icon: icon,
                                        color: iconColor,
                                        size: 15,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        title,
                                        style: TextStyle(
                                          fontSize: 13,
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
            scale: Tween<double>(begin: 0.80, end: 1.0).animate(bounceCurved),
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topPadding = MediaQuery.paddingOf(context).top;

    final bgGlass = isDark
        ? AppColors.darkBackground.withValues(alpha: 0.88)
        : Colors.white.withValues(alpha: 0.88);
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surfaceColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    return ClipRect(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          height: 68 + topPadding,
          padding: EdgeInsets.only(top: topPadding, left: 16, right: 16),
          decoration: BoxDecoration(
            color: bgGlass,
            border: Border(
              bottom: BorderSide(
                color: lineColor,
                width: 1,
              ),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // ===============================================================
              // LEFT GROUP: 44x44 Avatar Button + Greeting Stack
              // ===============================================================
              Expanded(
                child: Row(
                  children: [
                    // 44x44 Circular Profile Avatar Button
                    AcedexBounceable(
                      onTap: _openProfileModal,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          // Forest Emerald Gradient Ring
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: isDark
                                    ? const [
                                        AppColors.darkPrimary,
                                        AppColors.darkAccentText,
                                      ]
                                    : const [
                                        AppColors.emerald,
                                        AppColors.accentDark,
                                      ],
                              ),
                            ),
                            padding: const EdgeInsets.all(2),
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isDark ? AppColors.darkBackground : Colors.white,
                                  width: 1.5,
                                ),
                              ),
                              child: ValueListenableBuilder<StudentAvatar>(
                                valueListenable: AuthStorage.instance.avatarNotifier,
                                builder: (context, avatar, _) {
                                  return StudentAvatarWidget(
                                    avatar: avatar,
                                    size: 38,
                                    initials: _getInitials(),
                                  );
                                },
                              ),
                            ),
                          ),

                          // Camera Edit Micro-Badge (Bottom-Right)
                          Positioned(
                            bottom: -1,
                            right: -1,
                            child: Container(
                              width: 17,
                              height: 17,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isDark
                                    ? AppColors.darkPrimary
                                    : AppColors.emerald,
                                border: Border.all(
                                  color: isDark ? AppColors.darkBackground : Colors.white,
                                  width: 1.5,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.22),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              alignment: Alignment.center,
                              child: const HugeIcon(
                                icon: HugeIcons.strokeRoundedCamera01,
                                color: Colors.white,
                                size: 9.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(width: 12),

                    // Authentic Apple iOS Greeting Stack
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
                              color: subtextColor,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            'Hi, ${_getFirstName()}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // ===============================================================
              // RIGHT GROUP: Ace Coin Pill + Theme Toggle + Notification Bell
              // ===============================================================
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ValueListenableBuilder<int>(
                    valueListenable: EconomyService.instance.coinBalanceNotifier,
                    builder: (context, balance, _) {
                      const coinGold = Color(0xFFF59E0B);
                      return Tooltip(
                        message: 'Ace Coins Wallet ($balance AC)',
                        child: AcedexBounceable(
                          key: const Key('header_coin_wallet_button'),
                          scaleFactor: 0.90,
                          onTap: () => AcedexWalletSheet.show(context),
                          child: Container(
                            height: 36,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            decoration: BoxDecoration(
                              color: surfaceColor,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: coinGold.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const HugeIcon(
                                  icon: HugeIcons.strokeRoundedCoins01,
                                  color: coinGold,
                                  size: 15,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  '$balance',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),

                  const SizedBox(width: 7),

                  // 3-Mode Appearance / Theme Toggle Button (System, Light, Dark)
                  ValueListenableBuilder<ThemeMode>(
                    valueListenable: AcedexApp.themeModeNotifier,
                    builder: (context, currentMode, _) {
                      final (icon, iconColor, tooltip) = switch (currentMode) {
                        ThemeMode.light => (
                            HugeIcons.strokeRoundedSun02,
                            const Color(0xFFF59E0B),
                            'Light Mode'
                          ),
                        ThemeMode.dark => (
                            HugeIcons.strokeRoundedMoon02,
                            const Color(0xFF38BDF8),
                            'Dark Mode'
                          ),
                        ThemeMode.system => (
                            HugeIcons.strokeRoundedLaptop,
                            isDark ? Colors.white70 : const Color(0xFF4B5563),
                            'System Mode'
                          ),
                      };

                      return Tooltip(
                        message: 'Appearance: $tooltip',
                        child: AcedexBounceable(
                          key: const Key('header_theme_toggle_button'),
                          scaleFactor: 0.82,
                          duration: const Duration(milliseconds: 140),
                          reverseDuration: const Duration(milliseconds: 240),
                          onTap: () {
                            if (widget.onStreakTap != null) {
                              widget.onStreakTap!();
                            }
                            _showThemeModePopover(context);
                          },
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: surfaceColor,
                              border: Border.all(color: lineColor),
                            ),
                            alignment: Alignment.center,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 320),
                              switchInCurve: Curves.easeOutBack,
                              switchOutCurve: Curves.easeInBack,
                              transitionBuilder: (child, anim) {
                                return RotationTransition(
                                  turns: Tween<double>(begin: -0.15, end: 0.0).animate(anim),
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
                                size: 17,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
