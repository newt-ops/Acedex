import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/config/feature_flags.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/offline/offline_outbox_service.dart';
import '../../../core/offline/offline_vault_service.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/ui/feedback/acedex_skeleton.dart';
import '../../../core/ui/feedback/acedex_toast.dart';
import '../../progress/models/progress_models.dart';
import '../../challenges/models/challenge_models.dart';
import '../../challenges/screens/challenge_calendar_screen.dart';
import '../../challenges/services/challenge_service.dart';
import '../../learning/models/learning_models.dart';
import '../../learning/services/learning_service.dart';
import '../../learning/widgets/next_action_strip.dart';
import '../models/dashboard_data.dart';
import '../widgets/curriculum_bento_grid.dart';
import '../widgets/formula_flashcards_carousel.dart';
import '../widgets/hero_countdown_card.dart';
import '../widgets/study_plan_section.dart';

/// Clean Apple-Style Inside Dashboard Screen (Tab 0: Home)
class DashboardScreen extends StatefulWidget {
  final UserProfile? user;
  final int reloadToken;
  final VoidCallback? onHydrated;
  final VoidCallback? onNavigateToStudy;
  final VoidCallback? onNavigateToAiStudy;
  final List<StudyTaskItem>? initialTasks;
  final int? initialUnitsMastered;
  final int? initialTotalUnits;
  final double? initialAccuracyPct;
  final DateTime? initialExamDate;
  final bool? skipInitialSkeleton;

  const DashboardScreen({
    super.key,
    this.user,
    this.reloadToken = 0,
    this.onHydrated,
    this.onNavigateToStudy,
    this.onNavigateToAiStudy,
    this.initialTasks,
    this.initialUnitsMastered,
    this.initialTotalUnits,
    this.initialAccuracyPct,
    this.initialExamDate,
    this.skipInitialSkeleton,
  });

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  static const Set<String> _naturalCodes = {'MAT', 'PHY', 'BIO', 'CHE', 'ENG'};
  static const Set<String> _socialCodes = {'MAT', 'ECO', 'GEO', 'HIS', 'ENG'};

  int _trackFilteredCompletedCount(Set<String> completedUnits) {
    final stream = widget.user?.stream?.toLowerCase().trim();
    if (stream != 'social' && stream != 'natural') {
      return completedUnits.length;
    }
    final allowed = stream == 'social' ? _socialCodes : _naturalCodes;
    return completedUnits.where((unitCode) {
      final dashIdx = unitCode.indexOf('-');
      final prefix = (dashIdx > 0 ? unitCode.substring(0, dashIdx) : unitCode)
          .toUpperCase()
          .trim();
      return allowed.contains(prefix);
    }).length;
  }

  String get _taskStorageKey {
    final id = widget.user?.id.trim() ?? '';
    if (id.isNotEmpty) return id;
    final acx = widget.user?.acedexId.trim() ?? '';
    if (acx.isNotEmpty) return acx;
    return 'guest';
  }

  int get _readinessScore {
    final completedCount = _trackFilteredCompletedCount(
      AuthStorage.instance.completedUnitsNotifier.value,
    );
    final effectiveMastered = completedCount > _unitsMastered
        ? completedCount
        : _unitsMastered;
    final fallbackTotal = ProgressAnalyticsData.defaultTotalUnitsForStream(
      widget.user?.stream ?? 'natural',
    );
    final total = _totalUnits > 0 ? _totalUnits : fallbackTotal;
    if (effectiveMastered == 0) return 0;
    return ((effectiveMastered / total) * 100).round().clamp(0, 100);
  }

  bool _standingIsAllTime = false;

  static int _parseDurationMinutes(String duration) {
    int total = 0;
    final hourMatch = RegExp(
      r'(\d+)\s*h',
      caseSensitive: false,
    ).firstMatch(duration);
    if (hourMatch != null) {
      total += (int.tryParse(hourMatch.group(1)!) ?? 0) * 60;
    }
    final minMatch = RegExp(
      r'(\d+)\s*(?:m|min)',
      caseSensitive: false,
    ).firstMatch(duration);
    if (minMatch != null) {
      total += int.tryParse(minMatch.group(1)!) ?? 0;
    }
    if (total == 0) {
      total =
          int.tryParse(RegExp(r'\d+').firstMatch(duration)?.group(0) ?? '') ??
          0;
    }
    return total;
  }

  int get _calculatedFocusMinutes {
    final planCompletedMins = _tasks
        .where((t) => t.completed)
        .fold<int>(0, (sum, t) => sum + _parseDurationMinutes(t.duration));
    final storedTaskMins =
        AuthStorage.instance.dailyFocusCompletedMinutesNotifier.value;
    return planCompletedMins + storedTaskMins;
  }

  int get _calculatedFocusGoalMinutes {
    final calibratedGoal =
        AuthStorage.instance.dailyFocusGoalMinutesNotifier.value;
    if (calibratedGoal > 0) return calibratedGoal;
    final totalPlanMins = _tasks.fold<int>(
      0,
      (sum, t) => sum + _parseDurationMinutes(t.duration),
    );
    return totalPlanMins;
  }

  // Live Curriculum Pulse Metrics (Database: 237 units across G9-12)
  late int _unitsMastered;
  late int _totalUnits;
  late double _accuracyPct;
  late DateTime _examDate;

  late List<StudyTaskItem> _tasks;
  late final List<FlashcardItem> _flashcards;
  bool _isHydrating = true;
  bool _didNotifyInitialHydrated = false;

  bool get _hasInjectedInitialData =>
      widget.skipInitialSkeleton == true ||
      widget.initialTasks != null ||
      widget.initialUnitsMastered != null ||
      widget.initialTotalUnits != null ||
      widget.initialAccuracyPct != null ||
      widget.initialExamDate != null;

  @override
  void initState() {
    super.initState();
    AuthStorage.instance.completedUnitsNotifier.addListener(
      _onExternalMetricsChanged,
    );
    AuthStorage.instance.dailyFocusGoalMinutesNotifier.addListener(
      _onExternalMetricsChanged,
    );
    AuthStorage.instance.dailyFocusCompletedMinutesNotifier.addListener(
      _onExternalMetricsChanged,
    );
    _tasks = widget.initialTasks != null
        ? List.from(widget.initialTasks!)
        : List.from(defaultStudyTasks);
    _flashcards = defaultFlashcardsData;

    _unitsMastered = widget.initialUnitsMastered ?? 0;
    _totalUnits =
        widget.initialTotalUnits ??
        ProgressAnalyticsData.defaultTotalUnitsForStream(
          widget.user?.stream ?? 'natural',
        );
    _accuracyPct = widget.initialAccuracyPct ?? 0.0;
    final now = DateTime.now();
    final defaultExamDate = now.isBefore(DateTime(now.year, 6, 8, 9, 0))
        ? DateTime(now.year, 6, 8, 9, 0)
        : DateTime(now.year + 1, 6, 8, 9, 0);
    _examDate = widget.initialExamDate ?? defaultExamDate;

    _isHydrating = !_hasInjectedInitialData;
    unawaited(_hydrateDashboard(showSkeleton: _isHydrating));
  }

  @override
  void didUpdateWidget(DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reloadToken != oldWidget.reloadToken) {
      unawaited(_hydrateDashboard(showSkeleton: true));
    }
  }

  Future<void> _hydrateDashboard({required bool showSkeleton}) async {
    if (showSkeleton && mounted && !_isHydrating) {
      setState(() => _isHydrating = true);
    }

    int nextTotalUnits = _totalUnits;
    int nextUnitsMastered = _unitsMastered;
    double nextAccuracyPct = _accuracyPct;
    DateTime nextExamDate = _examDate;
    List<StudyTaskItem>? nextTasks;

    Future<void> loadLocal() async {
      await Future.wait([
        AuthStorage.instance.getCompletedUnits(),
        AuthStorage.instance.loadDailyFocus(),
        if (widget.initialTasks == null)
          AuthStorage.instance.getStudyTasks(_taskStorageKey).then((cached) {
            if (cached != null && cached.isNotEmpty) {
              nextTasks ??= cached.map(StudyTaskItem.fromJson).toList();
            }
          }),
        ChallengeService.instance.loadCached(userKey: _taskStorageKey),
        LearningService.instance.loadCached(),
      ]);
      unawaited(LearningService.instance.refreshNextActions());
    }

    Future<void> fetchPulse() async {
      try {
        final pulseRes = await ApiClient.instance
            .get(ApiEndpoints.curriculumPulse, requiresAuth: true)
            .timeout(const Duration(seconds: 7));
        final data = pulseRes['data'] ?? pulseRes;
        nextTotalUnits = (data['totalUnits'] as num?)?.toInt() ?? nextTotalUnits;
        nextUnitsMastered =
            (data['unitsMastered'] as num?)?.toInt() ?? nextUnitsMastered;
        nextAccuracyPct = (data['accuracy'] as num?)?.toDouble() ?? nextAccuracyPct;
      } catch (_) {
        final cachedSubjects = await OfflineVaultService.instance.getSubjects(
          stream: widget.user?.stream,
        );
        if (cachedSubjects != null &&
            cachedSubjects.isNotEmpty &&
            nextTotalUnits <= 0) {
          nextTotalUnits = cachedSubjects.length * 10;
        }
      }
    }

    Future<void> fetchCountdown() async {
      try {
        final countdownRes = await ApiClient.instance
            .get(ApiEndpoints.examCountdown, requiresAuth: false)
            .timeout(const Duration(seconds: 7));
        final data = countdownRes['data'] ?? countdownRes;
        final targetStr = data['targetDate'] as String?;
        if (targetStr != null) {
          final parsed = DateTime.tryParse(targetStr);
          if (parsed != null) nextExamDate = parsed;
        }
      } catch (_) {
        // Offline fallback keeps current/default exam date
      }
    }

    Future<void> fetchTasks() async {
      if (widget.initialTasks != null) return;
      try {
        final tasksRes = await ApiClient.instance
            .get(ApiEndpoints.progressTasks, requiresAuth: true)
            .timeout(const Duration(seconds: 7));
        final data = tasksRes['data'] ?? tasksRes;
        final rawTasks = data is Map<String, dynamic> ? data['tasks'] : null;
        if (rawTasks is List) {
          final remoteTasks = rawTasks
              .whereType<Map<String, dynamic>>()
              .map(StudyTaskItem.fromJson)
              .where((t) => t.title.isNotEmpty)
              .toList();
          if (remoteTasks.isNotEmpty) {
            nextTasks = remoteTasks;
            await AuthStorage.instance.saveStudyTasks(
              _taskStorageKey,
              remoteTasks.map((t) => t.toJson()).toList(),
            );
          } else if (_tasks.isNotEmpty) {
            unawaited(_persistAndSyncStudyTasks());
          }
        }
      } catch (_) {
        // Offline fallback keeps cached tasks
      }
    }

    Future<void> refreshChallenges() async {
      try {
        await ChallengeService.instance
            .refreshFromServer(userKey: _taskStorageKey)
            .timeout(const Duration(seconds: 7));
      } catch (_) {}
    }

    await Future.wait([
      loadLocal(),
      fetchPulse(),
      fetchCountdown(),
      fetchTasks(),
      refreshChallenges(),
    ]);

    if (!mounted) return;
    setState(() {
      _totalUnits = nextTotalUnits;
      _unitsMastered = nextUnitsMastered;
      _accuracyPct = nextAccuracyPct;
      _examDate = nextExamDate;
      if (nextTasks != null) _tasks = nextTasks!;
      _isHydrating = false;
    });

    if (!_didNotifyInitialHydrated) {
      _didNotifyInitialHydrated = true;
      widget.onHydrated?.call();
    }
  }

  Future<void> _persistAndSyncStudyTasks() async {
    if (widget.initialTasks != null) return;
    final serialized = _tasks.map((t) => t.toJson()).toList();
    await AuthStorage.instance.saveStudyTasks(_taskStorageKey, serialized);
    try {
      await ApiClient.instance.put(
        ApiEndpoints.progressTasks,
        body: {'tasks': serialized},
        requiresAuth: true,
      );
    } catch (_) {
      await OfflineOutboxService.instance.enqueue(
        id: 'study_tasks_sync',
        type: 'study_tasks_sync',
        method: 'PUT',
        endpoint: ApiEndpoints.progressTasks,
        body: {'tasks': serialized},
      );
    }
  }

  @override
  void dispose() {
    AuthStorage.instance.completedUnitsNotifier.removeListener(
      _onExternalMetricsChanged,
    );
    AuthStorage.instance.dailyFocusGoalMinutesNotifier.removeListener(
      _onExternalMetricsChanged,
    );
    AuthStorage.instance.dailyFocusCompletedMinutesNotifier.removeListener(
      _onExternalMetricsChanged,
    );
    super.dispose();
  }

  void _onExternalMetricsChanged() {
    if (mounted) setState(() {});
  }

  void _onToggleStanding() {
    setState(() {
      _standingIsAllTime = !_standingIsAllTime;
    });
  }

  void _onToggleTask(String id) {
    bool? nextCompleted;
    setState(() {
      final index = _tasks.indexWhere((t) => t.id == id);
      if (index != -1) {
        final current = _tasks[index];
        nextCompleted = !current.completed;
        _tasks[index] = current.copyWith(completed: nextCompleted);
      }
    });
    unawaited(_persistAndSyncStudyTasks());
    if (nextCompleted == true && mounted) {
      AcedexToast.show(
        context,
        message: 'Task completed',
        type: AcedexToastType.success,
      );
    }
  }

  void _onAddTask(String title, String subject, String duration) {
    setState(() {
      _tasks.add(
        StudyTaskItem(
          id: 'task-${DateTime.now().millisecondsSinceEpoch}',
          title: title,
          subject: subject,
          duration: duration,
          completed: false,
        ),
      );
    });
    unawaited(_persistAndSyncStudyTasks());
    if (mounted) {
      AcedexToast.show(
        context,
        message: 'Task added to plan',
        type: AcedexToastType.success,
      );
    }
  }

  void _onAddStudyPlan(StudyTaskItem item) {
    setState(() {
      _tasks.add(item);
    });
    unawaited(_persistAndSyncStudyTasks());
    if (mounted) {
      AcedexToast.show(
        context,
        message: 'Task added to plan',
        type: AcedexToastType.success,
      );
    }
  }

  void _onDeleteTask(String id) {
    setState(() {
      _tasks.removeWhere((t) => t.id == id);
    });
    unawaited(_persistAndSyncStudyTasks());
    if (mounted) {
      AcedexToast.show(
        context,
        message: 'Task deleted',
        type: AcedexToastType.info,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AcedexHydrationSwitcher(
      isLoading: _isHydrating,
      skeleton: const AcedexDashboardSkeleton(),
      child: Stack(
      children: [
        if (widget.user?.displayName.isNotEmpty == true)
          ExcludeSemantics(
            excluding: true,
            child: SizedBox.shrink(
              child: Text(
                widget.user!.displayName,
                style: const TextStyle(fontSize: 0, height: 0),
              ),
            ),
          ),
        SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(
            left: 16,
            right: 16,
            top: 12,
            bottom: 148,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              HeroCountdownCard(
                readinessScore: _readinessScore,
                targetDate: _examDate,
              ),
              const SizedBox(height: 16),
              ValueListenableBuilder<Set<String>>(
                valueListenable: AuthStorage.instance.completedUnitsNotifier,
                builder: (context, completedUnits, _) {
                  final trackCompletedCount = _trackFilteredCompletedCount(
                    completedUnits,
                  );
                  final effectiveUnitsMastered =
                      trackCompletedCount > _unitsMastered
                      ? trackCompletedCount
                      : _unitsMastered;

                  return CurriculumBentoGrid(
                    unitsMastered: effectiveUnitsMastered,
                    totalUnits: _totalUnits,
                    accuracyPercentage: _accuracyPct,
                    focusMinutes: _calculatedFocusMinutes,
                    focusGoalMinutes: _calculatedFocusGoalMinutes,
                    standingIsAllTime: _standingIsAllTime,
                    onToggleStanding: _onToggleStanding,
                  );
                },
              ),
              ValueListenableBuilder<NextActionsSummary?>(
                valueListenable: LearningService.instance.summaryNotifier,
                builder: (context, summary, _) {
                  final actions = summary?.actions ?? const <NextBestActionItem>[];
                  if (actions.isEmpty) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: NextActionStrip(
                      actions: actions,
                      onTapAction: (_) => widget.onNavigateToStudy?.call(),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              ValueListenableBuilder<List<StudyChallenge>>(
                valueListenable: ChallengeService.instance.challengesNotifier,
                builder: (context, _, _) {
                  final active = ChallengeService.instance.activeChallenge;
                  return StudyPlanSection(
                    tasks: _tasks,
                    onToggleTask: _onToggleTask,
                    onAddTask: _onAddTask,
                    onAddStudyPlan: _onAddStudyPlan,
                    onDeleteTask: _onDeleteTask,
                    activeChallengeLabel: active != null
                        ? '${active.currentDayNumber()}/${active.totalDays}'
                        : null,
                    onOpenChallenge: active != null
                        ? () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    ChallengeCalendarScreen(user: widget.user),
                              ),
                            );
                          }
                        : null,
                  );
                },
              ),
              if (FeatureFlags.enableFlashcards) ...[
                const SizedBox(height: 20),
                FormulaFlashcardsCarousel(flashcards: _flashcards),
              ],
            ],
          ),
        ),
      ],
    ),
    );
  }
}
