import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/notifications/daily_reminder_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../models/challenge_models.dart';
import '../services/challenge_service.dart';
import '../widgets/challenge_started_modal.dart';
import '../widgets/create_challenge_sheet.dart';
import '../widgets/daily_card_sheet.dart';

/// Dedicated 30/60/90/Custom-Day Challenge Calendar Screen.
class ChallengeCalendarScreen extends StatefulWidget {
  final UserProfile? user;

  const ChallengeCalendarScreen({super.key, this.user});

  @override
  State<ChallengeCalendarScreen> createState() =>
      _ChallengeCalendarScreenState();
}

class _ChallengeCalendarScreenState extends State<ChallengeCalendarScreen>
    with WidgetsBindingObserver {
  ReminderReliabilityStatus _reliability = const ReminderReliabilityStatus();
  bool _isHydrating = true;

  String get _userKey {
    final id = widget.user?.id.trim() ?? '';
    if (id.isNotEmpty) return id;
    final acx = widget.user?.acedexId.trim() ?? '';
    if (acx.isNotEmpty) return acx;
    return 'guest';
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_init());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshReliability());
    }
  }

  Future<void> _refreshReliability() async {
    final status = await DailyReminderService.instance.getReliabilityStatus();
    if (mounted) {
      setState(() => _reliability = status);
    }
  }

  Future<void> _init() async {
    await Future.wait([
      ChallengeService.instance.loadCached(userKey: _userKey),
      ChallengeService.instance
          .refreshFromServer(userKey: _userKey)
          .timeout(const Duration(seconds: 7), onTimeout: () => const []),
      DailyReminderService.instance.getReliabilityStatus().then((status) {
        _reliability = status;
      }),
    ]);
    if (mounted) {
      setState(() => _isHydrating = false);
    }
  }

  Future<void> _openCreate({StudyChallenge? editing}) async {
    StudyChallenge? created;
    await CreateChallengeSheet.show(
      context,
      initial: editing,
      onSave: ({
        required title,
        required totalDays,
        required reminderEnabled,
        required reminderHour,
        required reminderMinute,
        required silentBypassEnabled,
        required dailyTasks,
      }) async {
        if (editing == null) {
          created = await ChallengeService.instance.createChallenge(
            title: title,
            totalDays: totalDays,
            startDateKey: StudyChallenge.todayKey(),
            reminderEnabled: reminderEnabled,
            reminderHour: reminderHour,
            reminderMinute: reminderMinute,
            silentBypassEnabled: silentBypassEnabled,
            dailyTasks: dailyTasks,
            userKey: _userKey,
          );
        } else {
          await ChallengeService.instance.updateChallenge(
            editing.id,
            title: title,
            totalDays: totalDays,
            reminderEnabled: reminderEnabled,
            reminderHour: reminderHour,
            reminderMinute: reminderMinute,
            silentBypassEnabled: silentBypassEnabled,
            dailyTasks: dailyTasks,
            userKey: _userKey,
          );
          if (mounted) {
            AcedexToast.show(
              context,
              message: 'Challenge updated',
              type: AcedexToastType.success,
            );
          }
        }
        final status =
            await DailyReminderService.instance.getReliabilityStatus();
        if (mounted) setState(() => _reliability = status);
      },
    );

    if (editing == null && created != null && mounted) {
      await ChallengeStartedModal.show(context, challenge: created!);
    }
  }

  void _openDayCard(StudyChallenge challenge, int dayNumber) {
    if (challenge.isFutureDay(dayNumber)) {
      HapticFeedback.lightImpact();
      return;
    }
    final isPast = challenge.isPastDay(dayNumber);
    if (isPast) {
      HapticFeedback.selectionClick();
    }
    DailyCardSheet.show(
      context,
      challenge: challenge,
      dayNumber: dayNumber,
      isReadOnly: isPast,
      onSave: ({
        required completed,
        required completedTaskIds,
        required note,
        mood,
      }) async {
        if (isPast) return;
        await ChallengeService.instance.upsertDay(
          challengeId: challenge.id,
          dayNumber: dayNumber,
          completed: completed,
          completedTaskIds: completedTaskIds,
          note: note,
          mood: mood,
          clearMood: mood == null,
          userKey: _userKey,
        );
        if (mounted && completed) {
          AcedexToast.show(
            context,
            message: 'Day $dayNumber done',
            type: AcedexToastType.success,
          );
        }
      },
    );
  }

  Future<void> _showChallengeActionsMenu(
    BuildContext context,
    StudyChallenge active,
  ) {
    final hostTheme = Theme.of(context);
    final isDark = hostTheme.brightness == Brightness.dark;

    return showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss Challenge Menu',
      barrierColor: Colors.black.withValues(alpha: isDark ? 0.56 : 0.24),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogContext, _, _) {
        final theme = Theme.of(context);
        final dark = theme.brightness == Brightness.dark;
        final popoverBg = dark ? AppColors.darkRaised : AppColors.lightSurface;
        final border = dark
            ? Colors.white.withValues(alpha: 0.14)
            : AppColors.lightLine;
        final mutedBg = dark
            ? AppColors.darkSurface
            : AppColors.lightMutedSurface;
        final dangerColor = dark
            ? const Color(0xFFF87171)
            : const Color(0xFFDC2626);
        final accentColor = dark
            ? AppColors.darkAccentText
            : AppColors.accentLight;

        Widget buildMenuRow({
          required Key key,
          required List<List<dynamic>> icon,
          required String label,
          required Color color,
          required Color iconBg,
          required VoidCallback onTap,
        }) {
          return InkWell(
            key: key,
            onTap: () {
              Navigator.of(dialogContext).pop();
              onTap();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: iconBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    alignment: Alignment.center,
                    child: HugeIcon(icon: icon, color: color, size: 15),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: Padding(
              padding: const EdgeInsets.only(top: 56, right: 16),
              child: Material(
                color: Colors.transparent,
                child: Container(
                  width: 196,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  decoration: BoxDecoration(
                    color: popoverBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: border, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: dark ? 0.55 : 0.12),
                        blurRadius: 22,
                        spreadRadius: 0,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      buildMenuRow(
                        key: const Key('challenge_action_edit'),
                        icon: HugeIcons.strokeRoundedEdit02,
                        label: 'Edit',
                        color: theme.colorScheme.onSurface,
                        iconBg: mutedBg,
                        onTap: () => _openCreate(editing: active),
                      ),
                      buildMenuRow(
                        key: const Key('challenge_action_new'),
                        icon: HugeIcons.strokeRoundedAdd01,
                        label: 'New challenge',
                        color: accentColor,
                        iconBg: accentColor.withValues(
                          alpha: dark ? 0.16 : 0.10,
                        ),
                        onTap: () => _openCreate(),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 4,
                        ),
                        child: Divider(height: 1, color: border),
                      ),
                      buildMenuRow(
                        key: const Key('challenge_action_delete'),
                        icon: HugeIcons.strokeRoundedDelete02,
                        label: 'Delete',
                        color: dangerColor,
                        iconBg: dangerColor.withValues(
                          alpha: dark ? 0.16 : 0.10,
                        ),
                        onTap: () => _confirmDelete(active),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, anim, _, child) {
        final curved = CurvedAnimation(
          parent: anim,
          curve: Curves.easeOutBack,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
          child: ScaleTransition(
            scale: Tween<double>(begin: 0.84, end: 1.0).animate(curved),
            alignment: const Alignment(0.86, -0.88),
            child: child,
          ),
        );
      },
    );
  }

  Future<void> _confirmDelete(StudyChallenge challenge) async {
    await showAcedexDialog(
      context,
      title: 'Delete challenge?',
      message: 'This removes "${challenge.title}" and its daily check-ins.',
      confirmLabel: 'Delete',
      cancelLabel: 'Cancel',
      isDestructive: true,
      onConfirm: () async {
        await ChallengeService.instance.deleteChallenge(
          challenge.id,
          userKey: _userKey,
        );
        if (mounted) {
          AcedexToast.show(
            context,
            message: 'Challenge deleted',
            type: AcedexToastType.info,
          );
        }
      },
    );
  }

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

    return AcedexAppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedArrowLeft01,
              color: theme.colorScheme.onSurface,
              size: 20,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: ValueListenableBuilder<List<StudyChallenge>>(
            valueListenable: ChallengeService.instance.challengesNotifier,
            builder: (_, _, _) {
              final active = ChallengeService.instance.activeChallenge;
              return Text(
                active?.title ?? 'Challenges',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: theme.colorScheme.onSurface,
                ),
              );
            },
          ),
          actions: [
            ValueListenableBuilder<List<StudyChallenge>>(
              valueListenable: ChallengeService.instance.challengesNotifier,
              builder: (ctx, _, _) {
                final active = ChallengeService.instance.activeChallenge;
                if (active == null) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Semantics(
                    label: 'Challenge actions',
                    button: true,
                    child: AcedexBounceable(
                      key: const Key('challenge_actions_menu_button'),
                      onTap: () => _showChallengeActionsMenu(ctx, active),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: AppColors.cardBackground(ctx),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: AppColors.border(ctx),
                            width: 1,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedMoreVertical,
                          color: theme.colorScheme.onSurface,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        body: AcedexHydrationSwitcher(
          isLoading: _isHydrating,
          skeleton: const AcedexChallengeCalendarSkeleton(),
          child: ValueListenableBuilder<List<StudyChallenge>>(
          valueListenable: ChallengeService.instance.challengesNotifier,
          builder: (context, challenges, _) {
            StudyChallenge? active;
            for (final c in challenges) {
              if (c.status == ChallengeStatus.active) {
                active = c;
                break;
              }
            }

            if (active == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 28,
                      vertical: 32,
                    ),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: lineColor),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: accentSoft,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          alignment: Alignment.center,
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedCalendar03,
                            size: 28,
                            color: accent,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No challenge yet',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 18),
                        AcedexButton(
                          key: const Key('challenge_empty_create_btn'),
                          label: 'Create Challenge',
                          isFullWidth: false,
                          onPressed: () => _openCreate(),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            final currentDay = active.currentDayNumber();
            final doneCount = active.completedDaysCount;
            final missedCount = active.missedDaysCount();
            final leftCount = active.remainingDaysCount;
            final history =
                challenges.where((c) => c.id != active!.id).toList();

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Hero Progress Card (Stats Strip + Flush 3.5px bottom bar)
                  Container(
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: lineColor),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(19),
                      child: Stack(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Day $currentDay / ${active.totalDays}',
                                      style: TextStyle(
                                        fontSize: 21,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: -0.45,
                                        color: theme.colorScheme.onSurface,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: accentSoft,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      child: Text(
                                        '${active.progressPercent}%',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w800,
                                          color: isDark
                                              ? AppColors.darkAccentText
                                              : accent,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Divider(height: 1, color: lineColor),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    _StatCell(
                                      label: 'Done',
                                      value: '$doneCount',
                                      valueColor: isDark
                                          ? AppColors.darkAccentText
                                          : accent,
                                      labelColor: subtext,
                                    ),
                                    Container(
                                      width: 1,
                                      height: 28,
                                      color: lineColor,
                                    ),
                                    _StatCell(
                                      label: 'Missed',
                                      value: '$missedCount',
                                      valueColor: missedCount > 0
                                          ? errorColor
                                          : theme.colorScheme.onSurface,
                                      labelColor: subtext,
                                    ),
                                    Container(
                                      width: 1,
                                      height: 28,
                                      color: lineColor,
                                    ),
                                    _StatCell(
                                      label: 'Left',
                                      value: '$leftCount',
                                      valueColor: theme.colorScheme.onSurface,
                                      labelColor: subtext,
                                    ),
                                  ],
                                ),
                                if (active.reminderEnabled) ...[
                                  const SizedBox(height: 12),
                                  Divider(height: 1, color: lineColor),
                                  const SizedBox(height: 10),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Row(
                                        children: [
                                          HugeIcon(
                                            icon: HugeIcons
                                                .strokeRoundedNotification01,
                                            size: 14,
                                            color: subtext,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            active.formattedReminderTime,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: subtext,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      if (_reliability.needsReliabilityAction)
                                        GestureDetector(
                                          onTap: () async {
                                            if (!_reliability
                                                .notificationsEnabled) {
                                              await DailyReminderService
                                                  .instance
                                                  .requestPermission();
                                            } else if (!_reliability
                                                .exactAlarmsAllowed) {
                                              await DailyReminderService
                                                  .instance
                                                  .openExactAlarmSettings();
                                            } else if (!_reliability
                                                .batteryUnrestricted) {
                                              await DailyReminderService
                                                  .instance
                                                  .requestBatteryUnrestricted();
                                            }
                                            final next =
                                                await DailyReminderService
                                                    .instance
                                                    .getReliabilityStatus();
                                            if (mounted) {
                                              setState(
                                                () => _reliability = next,
                                              );
                                            }
                                          },
                                          child: Text(
                                            'Fix alerts',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w700,
                                              color: accent,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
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

                  const SizedBox(height: 14),

                  // Quick Today Action Card
                  AcedexBounceable(
                    onTap: () => _openDayCard(active!, currentDay),
                    scaleFactor: 0.98,
                    child: Container(
                      decoration: BoxDecoration(
                        color: active.isDoneToday() ? cardBg : accent,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: active.isDoneToday() ? lineColor : accent,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(15),
                        child: Stack(
                          children: [
                            if (active.isDoneToday())
                              Positioned(
                                left: 0,
                                top: 0,
                                bottom: 0,
                                width: 3.5,
                                child: ColoredBox(color: accent),
                              ),
                            Padding(
                              padding: EdgeInsets.fromLTRB(
                                active.isDoneToday() ? 16 : 14,
                                13,
                                14,
                                13,
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        active.isDoneToday()
                                            ? Icons.check_circle_rounded
                                            : Icons
                                                .radio_button_unchecked_rounded,
                                        size: 19,
                                        color: active.isDoneToday()
                                            ? accent
                                            : Colors.white,
                                      ),
                                      const SizedBox(width: 10),
                                      Text(
                                        active.isDoneToday()
                                            ? 'Day $currentDay complete'
                                            : 'Check off Day $currentDay',
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          color: active.isDoneToday()
                                              ? theme.colorScheme.onSurface
                                              : Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Icon(
                                    Icons.chevron_right_rounded,
                                    size: 19,
                                    color: active.isDoneToday()
                                        ? subtext
                                        : Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Calendar Grid wrapped in crisp surface card
                  Container(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                    decoration: BoxDecoration(
                      color: cardBg,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: lineColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            crossAxisSpacing: 6,
                            mainAxisSpacing: 6,
                            childAspectRatio: 1.0,
                          ),
                          itemCount: active.totalDays,
                          itemBuilder: (context, index) {
                            final dayNum = index + 1;
                            final entry = active!.entryForDay(dayNum);
                            final isToday = active.isTodayDay(dayNum);
                            final isFuture = active.isFutureDay(dayNum);
                            final isMissed = active.isMissedDay(dayNum);
                            final hasNote =
                                (entry.note ?? '').trim().isNotEmpty;

                            final Color tileBg;
                            final Color tileBorder;
                            final double borderW;
                            if (entry.completed) {
                              tileBg = accent;
                              tileBorder = accent;
                              borderW = 1.0;
                            } else if (isMissed) {
                              tileBg = errorSoft;
                              tileBorder = errorColor;
                              borderW = 1.25;
                            } else if (isToday) {
                              tileBg = cardBg;
                              tileBorder = accent;
                              borderW = 1.9;
                            } else if (isFuture) {
                              tileBg = Colors.transparent;
                              tileBorder = lineColor.withValues(alpha: 0.6);
                              borderW = 1.0;
                            } else {
                              tileBg = mutedBg;
                              tileBorder = lineColor;
                              borderW = 1.0;
                            }

                            return AcedexBounceable(
                              onTap: isFuture
                                  ? null
                                  : () => _openDayCard(active!, dayNum),
                              scaleFactor: 0.92,
                              child: Container(
                                key: Key('challenge_day_tile_$dayNum'),
                                decoration: BoxDecoration(
                                  color: tileBg,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: tileBorder,
                                    width: borderW,
                                  ),
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    if (entry.completed)
                                      const Icon(
                                        Icons.check_rounded,
                                        size: 18,
                                        color: Colors.white,
                                      )
                                    else if (isMissed)
                                      Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            '$dayNum',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w800,
                                              height: 1.0,
                                              color: errorColor,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 1),
                                          Icon(
                                            Icons.close_rounded,
                                            size: 10,
                                            color: errorColor,
                                          ),
                                        ],
                                      )
                                    else
                                      Text(
                                        '$dayNum',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: isToday
                                              ? FontWeight.w800
                                              : FontWeight.w600,
                                          color: isFuture
                                              ? subtext.withValues(alpha: 0.5)
                                              : (isToday
                                                  ? accent
                                                  : theme.colorScheme
                                                      .onSurface),
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    if (hasNote &&
                                        !entry.completed &&
                                        !isMissed)
                                      Positioned(
                                        bottom: 5,
                                        child: Container(
                                          width: 4.5,
                                          height: 4.5,
                                          decoration: BoxDecoration(
                                            color: accent,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        Divider(height: 1, color: lineColor),
                        const SizedBox(height: 9),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _LegendDot(
                              color: accent,
                              label: 'Done',
                              subtext: subtext,
                            ),
                            const SizedBox(width: 14),
                            _LegendDot(
                              color: cardBg,
                              borderColor: accent,
                              label: 'Today',
                              subtext: subtext,
                            ),
                            const SizedBox(width: 14),
                            _LegendDot(
                              color: errorSoft,
                              borderColor: errorColor,
                              label: 'Missed',
                              subtext: subtext,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Past Challenges History
                  if (history.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    Text(
                      'History',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 10),
                    for (final item in history) ...[
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Container(
                          decoration: BoxDecoration(
                            color: cardBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: lineColor),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(13),
                            child: Stack(
                              children: [
                                Positioned(
                                  left: 0,
                                  top: 0,
                                  bottom: 0,
                                  width: 3.5,
                                  child: ColoredBox(
                                    color: accent.withValues(alpha: 0.55),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    12,
                                    14,
                                    12,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.title,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${item.completedDaysCount}/${item.totalDays}',
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: subtext,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ],
              ),
            );
          },
        ),
        ),
      ),
    );
  }
}

class _StatCell extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;
  final Color labelColor;

  const _StatCell({
    required this.label,
    required this.value,
    required this.valueColor,
    required this.labelColor,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 1),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: labelColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  final Color color;
  final Color? borderColor;
  final String label;
  final Color subtext;

  const _LegendDot({
    required this.color,
    this.borderColor,
    required this.label,
    required this.subtext,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3.5),
            border: borderColor != null
                ? Border.all(color: borderColor!, width: 1.4)
                : null,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w600,
            color: subtext,
          ),
        ),
      ],
    );
  }
}
