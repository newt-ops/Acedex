import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../../challenges/models/challenge_models.dart';
import '../../challenges/screens/challenge_calendar_screen.dart';
import '../../challenges/services/challenge_service.dart';
import '../../challenges/widgets/active_challenge_card.dart';
import '../../challenges/widgets/challenge_started_modal.dart';
import '../../challenges/widgets/create_challenge_sheet.dart';
import '../models/progress_models.dart';
import '../services/progress_analytics_service.dart';
import '../widgets/consistency_heatmap_card.dart';
import '../widgets/euee_target_card.dart';
import '../widgets/readiness_hero_card.dart';
import '../widgets/score_simulator_sheet.dart';
import '../widgets/study_analytics_chart_card.dart';

/// Clean Apple-Style Progress & Performance Analytics Inside Screen (Tab 3: Progress)
///
/// Features:
/// - Timeframe Switcher ("7 Days" | "30 Days" | "All Time")
/// - Card 1: Stream-Scoped Units Covered Card across selected timeframe
/// - Card 2: EUEE Goal (Aimed EUEE Score vs Current App Activity Standing)
/// - Card 3: Interactive Live Study & Accuracy Chart with horizontal scrubbing
/// - Card 4: Live 28-Day Study Consistency Heatmap (4×7 grid)
class ProgressScreen extends StatefulWidget {
  final UserProfile? user;
  final int reloadToken;
  final ProgressAnalyticsRepository? analyticsRepository;

  const ProgressScreen({
    super.key,
    this.user,
    this.reloadToken = 0,
    this.analyticsRepository,
  });

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  ProgressTimeframe _activeTimeframe = ProgressTimeframe.sevenDays;

  late ProgressAnalyticsData _analytics;
  bool _hasServerData = false;
  bool _isHydrating = true;

  int? _aimedTotalScore;
  Map<String, int>? _aimedSubjectScores;

  ProgressAnalyticsRepository get _repository =>
      widget.analyticsRepository ?? ProgressAnalyticsService.instance;

  String get _aimStorageKey =>
      'acedex_euee_aimed_scores_${widget.user?.id ?? 'guest'}';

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
    _analytics = _buildLocalBaseline();
    AuthStorage.instance.completedUnitsNotifier.addListener(_onLocalActivityChanged);
    AuthStorage.instance.dailyFocusCompletedMinutesNotifier.addListener(_onLocalActivityChanged);
    AuthStorage.instance.dailyFocusGoalMinutesNotifier.addListener(_onLocalActivityChanged);
    unawaited(_hydrate(showSkeleton: true));
  }

  @override
  void didUpdateWidget(ProgressScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reloadToken != oldWidget.reloadToken) {
      unawaited(_hydrate(showSkeleton: true));
    }
  }

  Future<void> _hydrate({required bool showSkeleton}) async {
    if (showSkeleton && mounted && !_isHydrating) {
      setState(() => _isHydrating = true);
    }

    await Future.wait([
      _loadSavedAim(),
      _loadAnalytics(),
      ChallengeService.instance.loadCached(userKey: _userKey),
      ChallengeService.instance
          .refreshFromServer(userKey: _userKey)
          .timeout(const Duration(seconds: 7), onTimeout: () => const []),
    ]);

    if (mounted) {
      setState(() => _isHydrating = false);
    }
  }

  @override
  void dispose() {
    AuthStorage.instance.completedUnitsNotifier.removeListener(_onLocalActivityChanged);
    AuthStorage.instance.dailyFocusCompletedMinutesNotifier.removeListener(_onLocalActivityChanged);
    AuthStorage.instance.dailyFocusGoalMinutesNotifier.removeListener(_onLocalActivityChanged);
    super.dispose();
  }

  ProgressAnalyticsData _buildLocalBaseline() {
    return ProgressAnalyticsData.emptyBaseline(
      stream: widget.user?.stream ?? 'natural',
      dailyGoalMinutes: AuthStorage.instance.dailyFocusGoalMinutesNotifier.value,
      completedUnitsCount: AuthStorage.instance.completedUnitsNotifier.value.length,
      todayCompletedMinutes: AuthStorage.instance.dailyFocusCompletedMinutesNotifier.value,
    );
  }

  void _onLocalActivityChanged() {
    if (!mounted) return;
    if (!_hasServerData) {
      setState(() {
        _analytics = _buildLocalBaseline();
      });
    } else {
      unawaited(_fetchRemoteAnalytics());
    }
  }

  Future<void> _loadSavedAim() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_aimStorageKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final total = (decoded['total'] as num?)?.toInt();
      final rawSubjects = decoded['subjects'] as Map<String, dynamic>? ?? {};
      final subjMap = <String, int>{
        for (final e in rawSubjects.entries)
          e.key: (e.value as num?)?.toInt() ?? 0,
      };
      if (!mounted) return;
      setState(() {
        _aimedTotalScore = total;
        _aimedSubjectScores = subjMap;
      });
    } catch (_) {
      // Ignore invalid persisted aim payload
    }
  }

  Future<void> _persistAim(int total, Map<String, int> subjects) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _aimStorageKey,
        jsonEncode({'total': total, 'subjects': subjects}),
      );
    } catch (_) {
      // Ignore persistence write error
    }
  }

  Future<void> _loadAnalytics() async {
    try {
      final cached = await _repository.getCachedAnalytics();
      if (cached != null) {
        _analytics = cached;
        _hasServerData = true;
      }
    } catch (_) {
      // Ignore cache read failures
    }

    await _fetchRemoteAnalytics();
  }

  Future<void> _fetchRemoteAnalytics() async {
    try {
      final live = await _repository
          .fetchAnalytics()
          .timeout(const Duration(seconds: 7));
      if (mounted) {
        _analytics = live;
        _hasServerData = true;
        if (!_isHydrating) {
          setState(() {});
        }
      }
    } catch (_) {
      // Offline / unauthenticated fallback keeps real 0-baseline or cached server analytics
    }
  }

  void _openScoreSimulator() {
    final subjects = _analytics.simulatorSubjects.isNotEmpty
        ? _analytics.simulatorSubjects
        : ProgressAnalyticsData.defaultSimulatorSubjects(
            widget.user?.stream ?? 'natural',
          );

    ScoreSimulatorSheet.show(
      context,
      subjects: subjects,
      initialAimedScores: _aimedSubjectScores,
      onApplyTarget: (newTotalScore, _, _, subjectScores) {
        setState(() {
          _aimedTotalScore = newTotalScore;
          _aimedSubjectScores = subjectScores;
        });
        unawaited(_persistAim(newTotalScore, subjectScores));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surfaceColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final cardBg = isDark ? AppColors.darkRaised : AppColors.lightRaised;

    final currentData = _analytics.timeframes[_activeTimeframe] ??
        _buildLocalBaseline().timeframes[_activeTimeframe]!;
    final effectiveStream = _analytics.stream.isNotEmpty
        ? _analytics.stream
        : (widget.user?.stream ?? 'natural');

    return AcedexHydrationSwitcher(
      isLoading: _isHydrating,
      skeleton: const AcedexProgressSkeleton(),
      child: SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: MediaQuery.paddingOf(context).top + 12,
        bottom: MediaQuery.paddingOf(context).bottom + 96,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Title
          Text(
            'Progress',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              height: 1.1,
              color: theme.colorScheme.onSurface,
            ),
          ),

          const SizedBox(height: 12),

          // Compact 3-Tab Segmented Timeframe Switcher
          Container(
            height: 34,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: lineColor),
            ),
            child: Row(
              children: [
                for (final tf in ProgressTimeframe.values)
                  Expanded(
                    child: AcedexBounceable(
                      onTap: () {
                        if (_activeTimeframe != tf) {
                          setState(() {
                            _activeTimeframe = tf;
                          });
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        decoration: BoxDecoration(
                          color: _activeTimeframe == tf ? cardBg : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: _activeTimeframe == tf
                              ? Border.all(color: lineColor)
                              : null,
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          tf.label,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: _activeTimeframe == tf
                                ? theme.colorScheme.onSurface
                                : subtextColor,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // ==================================================================
          // CARD 1: UNITS COVERED (STREAM-SCOPED + TIMEFRAME DRIVEN)
          // ==================================================================
          ReadinessHeroCard(
            data: currentData,
            timeframe: _activeTimeframe,
            stream: effectiveStream,
          ),

          const SizedBox(height: 14),

          // ==================================================================
          // CARD 2: EUEE GOAL & CURRENT STANDING (SIMULATE / SET AIM)
          // ==================================================================
          EueeTargetCard(
            data: currentData,
            aimedScore: _aimedTotalScore,
            onOpenSimulator: _openScoreSimulator,
          ),

          const SizedBox(height: 14),

          // ==================================================================
          // CARD 3: 30 / 60 / 90-DAY STUDY CHALLENGE CALENDAR
          // ==================================================================
          ValueListenableBuilder<List<StudyChallenge>>(
            valueListenable: ChallengeService.instance.challengesNotifier,
            builder: (context, _, _) {
              final active = ChallengeService.instance.activeChallenge;
              return ActiveChallengeCard(
                challenge: active,
                onOpen: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ChallengeCalendarScreen(user: widget.user),
                    ),
                  );
                },
                onCreate: () async {
                  StudyChallenge? created;
                  await CreateChallengeSheet.show(
                    context,
                    onSave: ({
                      required title,
                      required totalDays,
                      required reminderEnabled,
                      required reminderHour,
                      required reminderMinute,
                      required silentBypassEnabled,
                      required dailyTasks,
                    }) async {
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
                    },
                  );
                  if (!context.mounted || created == null) return;
                  await ChallengeStartedModal.show(
                    context,
                    challenge: created!,
                  );
                  if (!context.mounted) return;
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          ChallengeCalendarScreen(user: widget.user),
                    ),
                  );
                },
              );
            },
          ),

          const SizedBox(height: 14),

          // ==================================================================
          // CARD 4: INTERACTIVE STUDY & ACCURACY ANALYTICS CHART
          // ==================================================================
          StudyAnalyticsChartCard(data: currentData),

          const SizedBox(height: 14),

          // ==================================================================
          // CARD 5: 28-DAY STUDY CONSISTENCY HEATMAP
          // ==================================================================
          ConsistencyHeatmapCard(
            days: _analytics.heatmapDays,
            currentStreak: _analytics.currentStreak,
            longestStreak: _analytics.longestStreak,
          ),
        ],
      ),
    ),
    );
  }
}
