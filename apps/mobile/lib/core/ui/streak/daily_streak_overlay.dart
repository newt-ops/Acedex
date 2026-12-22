import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../theme/app_colors.dart';
import '../buttons/acedex_button.dart';
import 'streak_flame_animation.dart';

/// Duolingo-inspired daily streak celebration overlay (zero glow, minimal copy).
///
/// Shown once per calendar day when entering the real Home page.
class DailyStreakOverlay extends StatelessWidget {
  final int currentStreak;
  final int coinsAwarded;
  final List<bool> weekDays; // 7 entries Mon..Sun (or rolling 7 ending today)
  final List<String> weekLabels;

  const DailyStreakOverlay({
    super.key,
    required this.currentStreak,
    this.coinsAwarded = 5,
    this.weekDays = const [false, false, false, false, false, false, true],
    this.weekLabels = const ['M', 'T', 'W', 'T', 'F', 'S', 'S'],
  });

  static Future<void> show(
    BuildContext context, {
    required int currentStreak,
    int coinsAwarded = 5,
    List<bool>? weekDays,
    List<String>? weekLabels,
  }) {
    HapticFeedback.mediumImpact();
    final safeWeek = (weekDays != null && weekDays.length == 7)
        ? weekDays
        : List<bool>.generate(7, (i) => i == 6);
    final safeLabels = (weekLabels != null && weekLabels.length == 7)
        ? weekLabels
        : _buildRollingWeekLabels();

    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: 'Daily Streak',
      barrierColor: Colors.black.withValues(alpha: 0.45),
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (ctx, _, _) => DailyStreakOverlay(
        currentStreak: currentStreak,
        coinsAwarded: coinsAwarded,
        weekDays: safeWeek,
        weekLabels: safeLabels,
      ),
      transitionBuilder: (ctx, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.96, end: 1.0).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  static List<String> _buildRollingWeekLabels() {
    const names = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    final todayIdx = DateTime.now().weekday - 1; // 0=Mon..6=Sun
    return List<String>.generate(7, (i) => names[(todayIdx - (6 - i) + 7) % 7]);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = AppColors.appBackground(context);
    final cardBg = AppColors.cardBackground(context);
    final mutedBg = AppColors.mutedSurface(context);
    final lineColor = AppColors.border(context);
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentSoft = isDark
        ? AppColors.accentSoftDark
        : AppColors.accentSoftLight;

    final prevStreak = currentStreak > 1 ? currentStreak - 1 : null;

    return PopScope(
      canPop: false,
      child: Material(
        color: bgColor,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Spacer(flex: 2),

                // Dedicated animated flame centerpiece (no glow)
                Center(
                  child: StreakFlameAnimation(
                    streakCount: currentStreak,
                    previousStreakCount: prevStreak,
                    size: 196,
                  ),
                ),

                const SizedBox(height: 16),

                // Headline
                Text(
                  currentStreak == 1
                      ? '1-Day Streak'
                      : '$currentStreak-Day Streak',
                  key: const Key('daily_streak_title'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.8,
                    color: theme.colorScheme.onSurface,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),

                if (coinsAwarded > 0) ...[
                  const SizedBox(height: 12),
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        color: accentSoft,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedCoins01,
                            size: 16,
                            color: accent,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '+$coinsAwarded AC',
                            key: const Key('daily_streak_reward'),
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? AppColors.accentTextDark
                                  : AppColors.accentLight,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],

                const SizedBox(height: 28),

                // Minimal 7-day rolling check strip
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 16,
                  ),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: lineColor),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: List.generate(7, (idx) {
                      final active = weekDays[idx];
                      final isToday = idx == 6;
                      return Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            weekLabels[idx],
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: isToday
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: isToday ? accent : subtext,
                            ),
                          ),
                          const SizedBox(height: 8),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeOutCubic,
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: active ? accent : mutedBg,
                              border: Border.all(
                                color: active
                                    ? accent
                                    : (isToday
                                          ? accent.withValues(alpha: 0.45)
                                          : lineColor),
                                width: isToday && !active ? 1.5 : 1.0,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: active
                                ? const Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ],
                      );
                    }),
                  ),
                ),

                const Spacer(flex: 3),

                AcedexButton(
                  key: const Key('daily_streak_continue'),
                  label: 'Continue',
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    Navigator.of(context).pop();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
