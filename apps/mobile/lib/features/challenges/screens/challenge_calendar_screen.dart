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
    await ChallengeService.instance.loadCached(userKey: _userKey);
    final status = await DailyReminderService.instance.getReliabilityStatus();
    if (mounted) {
      setState(() => _reliability = status);
    }
    unawaited(ChallengeService.instance.refreshFromServer(userKey: _userKey));
  }

  void _openCreate({StudyChallenge? editing}) {
    CreateChallengeSheet.show(
      context,
      initial: editing,
      onSave:
          ({
            required title,
            required totalDays,
            required reminderEnabled,
            required reminderHour,
            required reminderMinute,
            required silentBypassEnabled,
            required dailyTasks,
          }) async {
            if (editing == null) {
              await ChallengeService.instance.createChallenge(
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
              if (mounted) {
                AcedexToast.show(
                  context,
                  message: 'Challenge started',
                  type: AcedexToastType.success,
                );
              }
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
            final status = await DailyReminderService.instance
                .getReliabilityStatus();
            if (mounted) setState(() => _reliability = status);
          },
    );
  }

  void _openDayCard(StudyChallenge challenge, int dayNumber) {
    if (challenge.isFutureDay(dayNumber)) {
      HapticFeedback.lightImpact();
      return;
    }
    DailyCardSheet.show(
      context,
      challenge: challenge,
      dayNumber: dayNumber,
      onSave:
          ({
            required completed,
            required completedTaskIds,
            required note,
            mood,
          }) async {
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
    final bgColor = AppColors.appBackground(context);
    final cardBg = AppColors.cardBackground(context);
    final mutedBg = AppColors.mutedSurface(context);
    final lineColor = AppColors.border(context);
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentSoft = isDark
        ? AppColors.accentSoftDark
        : AppColors.accentSoftLight;

    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        backgroundColor: bgColor,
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
            builder: (_, _, _) {
              final active = ChallengeService.instance.activeChallenge;
              if (active == null) return const SizedBox.shrink();
              return PopupMenuButton<String>(
                icon: HugeIcon(
                  icon: HugeIcons.strokeRoundedMoreVertical,
                  color: theme.colorScheme.onSurface,
                  size: 20,
                ),
                onSelected: (value) {
                  if (value == 'edit') _openCreate(editing: active);
                  if (value == 'new') _openCreate();
                  if (value == 'delete') _confirmDelete(active);
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'new', child: Text('New challenge')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              );
            },
          ),
        ],
      ),
      body: ValueListenableBuilder<List<StudyChallenge>>(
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
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: accentSoft,
                        shape: BoxShape.circle,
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
            );
          }

          final currentDay = active.currentDayNumber();
          final doneCount = active.completedDaysCount;
          final history = challenges.where((c) => c.id != active!.id).toList();

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Compact Progress Header Card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: cardBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: lineColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Day $currentDay / ${active.totalDays}',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.4,
                              color: theme.colorScheme.onSurface,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                          Text(
                            '$doneCount done · ${active.progressPercent}%',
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
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: active.progressFraction,
                          minHeight: 7,
                          backgroundColor: mutedBg,
                          valueColor: AlwaysStoppedAnimation<Color>(accent),
                        ),
                      ),
                      if (active.reminderEnabled) ...[
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                HugeIcon(
                                  icon: HugeIcons.strokeRoundedNotification01,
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
                                  if (!_reliability.notificationsEnabled) {
                                    await DailyReminderService.instance
                                        .requestPermission();
                                  } else if (!_reliability.exactAlarmsAllowed) {
                                    await DailyReminderService.instance
                                        .openExactAlarmSettings();
                                  } else if (!_reliability
                                      .batteryUnrestricted) {
                                    await DailyReminderService.instance
                                        .requestBatteryUnrestricted();
                                  }
                                  final next = await DailyReminderService
                                      .instance
                                      .getReliabilityStatus();
                                  if (mounted) {
                                    setState(() => _reliability = next);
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

                const SizedBox(height: 14),

                // Quick Today Card
                AcedexBounceable(
                  onTap: () => _openDayCard(active!, currentDay),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: active.isDoneToday() ? cardBg : accent,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: active.isDoneToday() ? lineColor : accent,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              active.isDoneToday()
                                  ? Icons.check_circle_rounded
                                  : Icons.radio_button_unchecked_rounded,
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
                          color: active.isDoneToday() ? subtext : Colors.white,
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Checkable Calendar Grid (7 columns)
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 7,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1.0,
                  ),
                  itemCount: active.totalDays,
                  itemBuilder: (context, index) {
                    final dayNum = index + 1;
                    final entry = active!.entryForDay(dayNum);
                    final isToday = active.isTodayDay(dayNum);
                    final isFuture = active.isFutureDay(dayNum);
                    final hasNote = (entry.note ?? '').trim().isNotEmpty;

                    return AcedexBounceable(
                      onTap: isFuture
                          ? null
                          : () => _openDayCard(active!, dayNum),
                      child: Container(
                        key: Key('challenge_day_tile_$dayNum'),
                        decoration: BoxDecoration(
                          color: entry.completed
                              ? accent
                              : (isFuture ? Colors.transparent : cardBg),
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: entry.completed
                                ? accent
                                : (isToday
                                      ? accent
                                      : (isFuture
                                            ? lineColor.withValues(alpha: 0.6)
                                            : lineColor)),
                            width: isToday && !entry.completed ? 1.8 : 1.0,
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
                            else
                              Text(
                                '$dayNum',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: isToday
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: isFuture
                                      ? subtext.withValues(alpha: 0.55)
                                      : (isToday
                                            ? accent
                                            : theme.colorScheme.onSurface),
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            if (hasNote && !entry.completed)
                              Positioned(
                                bottom: 5,
                                child: Container(
                                  width: 4,
                                  height: 4,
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

                // Past Challenges History
                if (history.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  Text(
                    'History',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final item in history)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: cardBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: lineColor),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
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
                    ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
