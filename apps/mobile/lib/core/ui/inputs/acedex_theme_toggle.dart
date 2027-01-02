import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:solar_icons/solar_icons.dart';
import '../../../main.dart';
import '../../theme/app_colors.dart';
import '../animations/bounceable.dart';
import '../display/acedex_icon.dart';

/// The 3 canonical Acedex Theme Toggle variants:
/// - [capsule]: Compact 3-way icon capsule (System / Light / Dark) for headers
/// - [labeled]: Expanding 3-way labeled segmented pill (Auto / Light / Dark) for profile/settings
/// - [orbit]: Single-tap binary Light <-> Dark switch with opposing track icons
enum AcedexThemeToggleStyle {
  capsule,
  labeled,
  orbit,
}

/// Custom 3-Style Forest Emerald Theme Selector (Mobile)
///
/// Built with border-safe inner sizing so `Container` borders never compress
/// thumb geometry, fluid spring-eased sliding indicators, subtle icon micro-
/// rotations, and strictly zero colored glow effects.
class AcedexThemeToggle extends StatelessWidget {
  final AcedexThemeToggleStyle style;
  final bool compact;
  final bool onDarkHeader;

  const AcedexThemeToggle({
    super.key,
    this.style = AcedexThemeToggleStyle.capsule,
    this.compact = false,
    this.onDarkHeader = false,
  });

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: AcedexApp.themeModeNotifier,
      builder: (context, currentMode, _) {
        switch (style) {
          case AcedexThemeToggleStyle.capsule:
            return _CapsuleThemeToggle(
              currentMode: currentMode,
              compact: compact,
              onDarkHeader: onDarkHeader,
            );
          case AcedexThemeToggleStyle.labeled:
            return _LabeledThemeToggle(currentMode: currentMode);
          case AcedexThemeToggleStyle.orbit:
            return _OrbitThemeToggle(currentMode: currentMode);
        }
      },
    );
  }
}

/// Style 01: Signature 3-Way Icon Capsule (System / Light / Dark)
class _CapsuleThemeToggle extends StatelessWidget {
  final ThemeMode currentMode;
  final bool compact;
  final bool onDarkHeader;

  const _CapsuleThemeToggle({
    required this.currentMode,
    required this.compact,
    required this.onDarkHeader,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final trackBg = onDarkHeader
        ? Colors.white.withValues(alpha: isDark ? 0.08 : 0.12)
        : (isDark ? AppColors.darkSurface : AppColors.lightSurface);

    final trackBorder = onDarkHeader
        ? (isDark
            ? AppColors.darkAccentText.withValues(alpha: 0.28)
            : Colors.white.withValues(alpha: 0.22))
        : (isDark ? AppColors.darkLine : AppColors.lightLine);

    final thumbGradient = onDarkHeader
        ? null
        : LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [AppColors.darkAccent, AppColors.emeraldDeep]
                : const [AppColors.emerald, AppColors.emeraldDeep],
          );

    final thumbColor = onDarkHeader ? AppColors.onAccentLight : null;
    final thumbBorderColor = onDarkHeader
        ? AppColors.leafHighlight
        : AppColors.leafHighlight.withValues(alpha: 0.55);

    final activeIconColor =
        onDarkHeader ? AppColors.emerald : AppColors.onAccentLight;
    final inactiveIconColor = onDarkHeader
        ? AppColors.onAccentLight.withValues(alpha: 0.72)
        : (isDark ? AppColors.darkSubtext : AppColors.lightSubtext);

    const modes = [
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

    final idx = modes.indexWhere((m) => m.$1 == currentMode);
    final activeIndex = idx >= 0 ? idx : 0;

    final slotWidth = compact ? 34.0 : 36.0;
    final slotHeight = compact ? 28.0 : 32.0;
    const trackPadding = 3.0;
    const borderWidth = 1.2;

    // SizedBox sits inside border + padding so the inner 3-slot grid never clips.
    return DecoratedBox(
      decoration: BoxDecoration(
        color: trackBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: trackBorder, width: borderWidth),
      ),
      child: Padding(
        padding: const EdgeInsets.all(trackPadding),
        child: SizedBox(
          width: slotWidth * modes.length,
          height: slotHeight,
          child: Stack(
            children: [
              AnimatedPositioned(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOutCubic,
                left: activeIndex * slotWidth,
                top: 0,
                width: slotWidth,
                height: slotHeight,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: thumbColor,
                    gradient: thumbGradient,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: thumbBorderColor, width: 1.2),
                  ),
                ),
              ),
              Row(
                children: List.generate(modes.length, (i) {
                  final mode = modes[i].$1;
                  final outlineIcon = modes[i].$2;
                  final filledIcon = modes[i].$3;
                  final tooltip = modes[i].$4;
                  final isSelected = activeIndex == i;

                  final double targetAngle = switch (mode) {
                    ThemeMode.light when isSelected => math.pi / 4,
                    ThemeMode.dark when isSelected => -math.pi / 11,
                    _ => 0.0,
                  };

                  return Tooltip(
                    message: tooltip,
                    child: AcedexBounceable(
                      scaleFactor: 0.88,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        AcedexApp.setThemeMode(mode);
                      },
                      child: SizedBox(
                        width: slotWidth,
                        height: slotHeight,
                        child: Center(
                          child: AnimatedScale(
                            duration: const Duration(milliseconds: 260),
                            curve: Curves.easeOutCubic,
                            scale: isSelected ? 1.08 : 1.0,
                            child: TweenAnimationBuilder<double>(
                              tween: Tween<double>(end: targetAngle),
                              duration: const Duration(milliseconds: 280),
                              curve: Curves.easeOutCubic,
                              builder: (_, angle, child) => Transform.rotate(
                                angle: angle,
                                child: child,
                              ),
                              child: AcedexIcon(
                                icon: isSelected ? filledIcon : outlineIcon,
                                size: compact ? 14.5 : 15.5,
                                color: isSelected
                                    ? activeIconColor
                                    : inactiveIconColor,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Style 02: Expanding Labeled Segment Pill (Auto / Light / Dark)
class _LabeledThemeToggle extends StatelessWidget {
  final ThemeMode currentMode;

  const _LabeledThemeToggle({required this.currentMode});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackBg = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final trackBorder = isDark ? AppColors.darkLine : AppColors.lightLine;
    final raisedPillBg = isDark ? AppColors.darkRaised : AppColors.lightRaised;
    final pillBorder = isDark ? AppColors.leafHighlight : AppColors.emerald;
    final activeText = isDark ? AppColors.darkAccentText : AppColors.emerald;
    final inactiveText = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    const modes = [
      (
        ThemeMode.system,
        HugeIcons.strokeRoundedLaptop,
        SolarIconsBold.laptop,
        'Auto',
        'System',
      ),
      (
        ThemeMode.light,
        HugeIcons.strokeRoundedSun02,
        SolarIconsBold.sun,
        'Light',
        'Light',
      ),
      (
        ThemeMode.dark,
        HugeIcons.strokeRoundedMoon02,
        SolarIconsBold.moon,
        'Dark',
        'Dark',
      ),
    ];

    final idx = modes.indexWhere((m) => m.$1 == currentMode);
    final activeIndex = idx >= 0 ? idx : 0;

    const slotHeight = 36.0;
    const trackPadding = 4.0;
    const borderWidth = 1.2;

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxAvailable = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : 292.0;
        final totalWidth = maxAvailable.clamp(210.0, 310.0);
        final innerWidth = totalWidth - (trackPadding * 2) - (borderWidth * 2);
        final slotWidth = innerWidth / modes.length;

        return SizedBox(
          width: totalWidth,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: trackBg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: trackBorder, width: borderWidth),
            ),
            child: Padding(
              padding: const EdgeInsets.all(trackPadding),
              child: SizedBox(
                width: innerWidth,
                height: slotHeight,
                child: Stack(
                  children: [
                    AnimatedPositioned(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOutCubic,
                      left: activeIndex * slotWidth,
                      top: 0,
                      width: slotWidth,
                      height: slotHeight,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: raisedPillBg,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: pillBorder, width: 1.4),
                        ),
                      ),
                    ),
                    Row(
                      children: List.generate(modes.length, (i) {
                        final mode = modes[i].$1;
                        final outlineIcon = modes[i].$2;
                        final filledIcon = modes[i].$3;
                        final label = modes[i].$4;
                        final tooltip = modes[i].$5;
                        final isSelected = activeIndex == i;

                        return Tooltip(
                          message: tooltip,
                          child: AcedexBounceable(
                            scaleFactor: 0.94,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              AcedexApp.setThemeMode(mode);
                            },
                            child: SizedBox(
                              width: slotWidth,
                              height: slotHeight,
                              child: Center(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        AcedexIcon(
                                          icon: isSelected
                                              ? filledIcon
                                              : outlineIcon,
                                          size: 14,
                                          color: isSelected
                                              ? activeText
                                              : inactiveText,
                                        ),
                                        const SizedBox(width: 5),
                                        Text(
                                          label,
                                          style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: -0.1,
                                            color: isSelected
                                                ? activeText
                                                : inactiveText,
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
                      }),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Style 03: Single-Tap Binary Orbit Switch (Light <-> Dark)
class _OrbitThemeToggle extends StatelessWidget {
  final ThemeMode currentMode;

  const _OrbitThemeToggle({required this.currentMode});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeThemeDark = switch (currentMode) {
      ThemeMode.dark => true,
      ThemeMode.light => false,
      ThemeMode.system => isDark,
    };

    final trackBg = isDark ? AppColors.darkAccentSoft : AppColors.lightAccentSoft;
    final trackBorder = isDark ? AppColors.darkLine : AppColors.lightLine;
    final trackIconColor =
        isDark ? AppColors.darkAccentText : AppColors.emerald;

    const innerWidth = 68.0;
    const knobSize = 32.0;
    const trackPadding = 3.0;
    const borderWidth = 1.4;

    return Tooltip(
      message: activeThemeDark ? 'Switch to Light Mode' : 'Switch to Dark Mode',
      child: AcedexBounceable(
        scaleFactor: 0.93,
        onTap: () {
          HapticFeedback.lightImpact();
          AcedexApp.setThemeMode(
            activeThemeDark ? ThemeMode.light : ThemeMode.dark,
          );
        },
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: trackBg,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: trackBorder, width: borderWidth),
          ),
          child: Padding(
            padding: const EdgeInsets.all(trackPadding),
            child: SizedBox(
              width: innerWidth,
              height: knobSize,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      SizedBox(
                        width: 30,
                        height: 30,
                        child: Center(
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedSun02,
                            size: 14,
                            color: trackIconColor.withValues(alpha: 0.55),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 30,
                        height: 30,
                        child: Center(
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedMoon02,
                            size: 13.5,
                            color: trackIconColor.withValues(alpha: 0.55),
                          ),
                        ),
                      ),
                    ],
                  ),
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOutCubic,
                    left: activeThemeDark ? innerWidth - knobSize : 0.0,
                    top: 0,
                    width: knobSize,
                    height: knobSize,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: isDark
                              ? const [
                                  AppColors.darkAccent,
                                  AppColors.emeraldDeep,
                                ]
                              : const [
                                  AppColors.emerald,
                                  AppColors.emeraldDeep,
                                ],
                        ),
                        border: Border.all(
                          color: AppColors.leafHighlight,
                          width: 1.2,
                        ),
                      ),
                      child: Center(
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 220),
                          child: Icon(
                            activeThemeDark
                                ? SolarIconsBold.moon
                                : SolarIconsBold.sun,
                            key: ValueKey<bool>(activeThemeDark),
                            size: 15,
                            color: AppColors.onAccentLight,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
