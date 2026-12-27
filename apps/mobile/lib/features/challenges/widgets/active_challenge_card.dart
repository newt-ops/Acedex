import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../models/challenge_models.dart';

/// Compact active challenge summary card rendered on ProgressScreen.
class ActiveChallengeCard extends StatelessWidget {
  final StudyChallenge? challenge;
  final VoidCallback onOpen;
  final VoidCallback onCreate;

  const ActiveChallengeCard({
    super.key,
    required this.challenge,
    required this.onOpen,
    required this.onCreate,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = AppColors.cardBackground(context);
    final mutedBg = AppColors.mutedSurface(context);
    final lineColor = AppColors.border(context);
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
    final errorColor = isDark ? AppColors.darkError : AppColors.error;
    final errorSoft =
        isDark ? AppColors.darkErrorSoft : AppColors.lightErrorSoft;

    final active = challenge;
    if (active == null) {
      return AcedexBounceable(
        onTap: onCreate,
        scaleFactor: 0.978,
        child: Container(
          key: const Key('active_challenge_empty_card'),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: lineColor),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(19),
            child: Stack(
              children: [
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: 3.5,
                  child: ColoredBox(color: accent),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 13, 14, 13),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: accentSoft,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        alignment: Alignment.center,
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedCalendar03,
                          size: 19,
                          color: accent,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          '30 / 60 / 90-Day Challenge',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: const Text(
                          'Create',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final currentDay = active.currentDayNumber();
    final completedCount = active.completedDaysCount;
    final missedCount = active.missedDaysCount();
    final startIdx = (currentDay - 6).clamp(1, active.totalDays);
    final miniDays = <int>[];
    for (var d = startIdx; d < startIdx + 7 && d <= active.totalDays; d++) {
      miniDays.add(d);
    }

    return AcedexBounceable(
      onTap: onOpen,
      scaleFactor: 0.978,
      child: Container(
        key: const Key('active_challenge_card'),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: lineColor),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(19),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 3.5,
                child: ColoredBox(color: accent),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 14, 17),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: accentSoft,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          alignment: Alignment.center,
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedCalendar03,
                            size: 17,
                            color: accent,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Text(
                            active.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.25,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Day $currentDay/${active.totalDays}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: subtext,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 13),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: miniDays.map((dayNum) {
                            final done = active.entryForDay(dayNum).completed;
                            final isToday = active.isTodayDay(dayNum);
                            final isMissed = active.isMissedDay(dayNum);
                            return Container(
                              width: 27,
                              height: 27,
                              margin: const EdgeInsets.only(right: 5),
                              decoration: BoxDecoration(
                                color: done
                                    ? accent
                                    : (isMissed
                                        ? errorSoft
                                        : (isToday ? cardBg : mutedBg)),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: done
                                      ? accent
                                      : (isMissed
                                          ? errorColor
                                          : (isToday ? accent : lineColor)),
                                  width: isToday && !done
                                      ? 1.8
                                      : (isMissed ? 1.2 : 1.0),
                                ),
                              ),
                              alignment: Alignment.center,
                              child: done
                                  ? const Icon(
                                      Icons.check_rounded,
                                      size: 14,
                                      color: Colors.white,
                                    )
                                  : isMissed
                                      ? Icon(
                                          Icons.close_rounded,
                                          size: 13,
                                          color: errorColor,
                                        )
                                      : Text(
                                          '$dayNum',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: isToday
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                            color: isToday ? accent : subtext,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                          ),
                                        ),
                            );
                          }).toList(),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '$completedCount/${active.totalDays}',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.onSurface,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                            if (missedCount > 0)
                              Text(
                                '$missedCount missed',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: errorColor,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 3.5,
                child: ColoredBox(
                  color: mutedBg,
                  child: TweenAnimationBuilder<double>(
                    tween: Tween<double>(
                      end: active.progressFraction.clamp(0.0, 1.0),
                    ),
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: FractionallySizedBox(
                          widthFactor: value,
                          heightFactor: 1.0,
                          child: ColoredBox(color: accent),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
