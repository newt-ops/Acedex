import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../models/ai_study_models.dart';

/// Full-screen Subject Modules & Topics page pushed without the footer nav bar.
/// Listens to [revisionListenable] so async loads and inline progress updates
/// reflect immediately and stay synced with the Study Program parent screen.
class AiSubjectModulesScreen extends StatelessWidget {
  final ValueListenable<int> revisionListenable;
  final AiTopicProgramOverview Function() getOverview;
  final String subjectCode;
  final List<TopicModuleItem> Function() getModules;
  final bool Function() getIsLoadingModules;
  final String? Function() getModulesError;
  final VoidCallback onRetryLoadModules;
  final ValueChanged<TopicModuleItem> onOpenModule;
  final Future<TopicModuleItem?> Function(
    TopicModuleItem module,
    int stepNumber,
    bool completed,
  )? onToggleTopicStep;
  final Future<TopicModuleItem?> Function(
    TopicModuleItem module,
    bool completed,
  )? onToggleModuleMastered;
  final void Function(TopicModuleItem module, TopicReadingReference ref)?
      onOpenQuickNotes;

  const AiSubjectModulesScreen({
    super.key,
    required this.revisionListenable,
    required this.getOverview,
    required this.subjectCode,
    required this.getModules,
    required this.getIsLoadingModules,
    required this.getModulesError,
    required this.onRetryLoadModules,
    required this.onOpenModule,
    this.onToggleTopicStep,
    this.onToggleModuleMastered,
    this.onOpenQuickNotes,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: ValueListenableBuilder<int>(
        valueListenable: revisionListenable,
        builder: (ctx, _, _) {
          return AiTopicWorkspaceView(
            overview: getOverview(),
            selectedSubjectCode: subjectCode,
            isSubjectDetailOpen: true,
            isFullScreenSubjectRoute: true,
            modules: getModules(),
            isLoadingModules: getIsLoadingModules(),
            modulesError: getModulesError(),
            onSelectSubject: (_) {},
            onBackToProgram: () => Navigator.of(ctx).pop(),
            onRetryLoadModules: onRetryLoadModules,
            onOpenModule: onOpenModule,
            onToggleTopicStep: onToggleTopicStep,
            onToggleModuleMastered: onToggleModuleMastered,
            onOpenQuickNotes: onOpenQuickNotes,
            onRecalibrate: () {},
          );
        },
      ),
    );
  }
}

/// Hierarchical Study Program Workspace:
/// - Level 1 (!isSubjectDetailOpen): Main Countdown Study Program + Phase Timeline +
///   Today's Focus Tasks + Big Categorized Subject Cards.
/// - Level 2 (isSubjectDetailOpen): Subject Hero + Phase Filters + Categorized Module Cards
///   with expandable Topics (learning steps) and Quick Notes right underneath each module.
class AiTopicWorkspaceView extends StatefulWidget {
  final AiTopicProgramOverview overview;
  final String selectedSubjectCode;
  final bool isSubjectDetailOpen;
  final bool isFullScreenSubjectRoute;
  final List<TopicModuleItem> modules;
  final bool isLoadingModules;
  final String? modulesError;
  final ValueChanged<String> onSelectSubject;
  final VoidCallback? onBackToProgram;
  final VoidCallback? onRetryLoadModules;
  final ValueChanged<AiDailyTaskItem>? onOpenDailyTask;
  final ValueChanged<TopicModuleItem> onOpenModule;
  final Future<TopicModuleItem?> Function(
    TopicModuleItem module,
    int stepNumber,
    bool completed,
  )? onToggleTopicStep;
  final Future<TopicModuleItem?> Function(
    TopicModuleItem module,
    bool completed,
  )? onToggleModuleMastered;
  final void Function(TopicModuleItem module, TopicReadingReference ref)?
      onOpenQuickNotes;
  final VoidCallback onRecalibrate;

  const AiTopicWorkspaceView({
    super.key,
    required this.overview,
    required this.selectedSubjectCode,
    this.isSubjectDetailOpen = false,
    this.isFullScreenSubjectRoute = false,
    required this.modules,
    required this.isLoadingModules,
    this.modulesError,
    required this.onSelectSubject,
    this.onBackToProgram,
    this.onRetryLoadModules,
    this.onOpenDailyTask,
    required this.onOpenModule,
    this.onToggleTopicStep,
    this.onToggleModuleMastered,
    this.onOpenQuickNotes,
    required this.onRecalibrate,
  });

  @override
  State<AiTopicWorkspaceView> createState() => _AiTopicWorkspaceViewState();
}

class _AiTopicWorkspaceViewState extends State<AiTopicWorkspaceView> {
  final Set<String> _expandedModuleIds = {};
  final Set<String> _collapsedByUserIds = {};
  String? _selectedPhaseFilter;

  @override
  void didUpdateWidget(covariant AiTopicWorkspaceView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selectedSubjectCode != widget.selectedSubjectCode) {
      _selectedPhaseFilter = null;
      _expandedModuleIds.clear();
      _collapsedByUserIds.clear();
    }
  }

  void _toggleModuleExpanded(String moduleId, bool currentlyExpanded) {
    setState(() {
      if (currentlyExpanded) {
        _expandedModuleIds.remove(moduleId);
        _collapsedByUserIds.add(moduleId);
      } else {
        _collapsedByUserIds.remove(moduleId);
        _expandedModuleIds.add(moduleId);
      }
    });
  }

  AiSubjectAllocation? _allocationForSubject(
    AiStudyProgram? program,
    String subjectCode,
  ) {
    if (program == null) return null;
    for (final alloc in program.subjectAllocations) {
      if (alloc.subjectCode.toUpperCase() == subjectCode.toUpperCase()) {
        return alloc;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 240),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: widget.isSubjectDetailOpen
          ? KeyedSubtree(
              key: ValueKey('subject_detail_${widget.selectedSubjectCode}'),
              child: _buildSubjectDetailView(context),
            )
          : KeyedSubtree(
              key: const ValueKey('study_program_overview'),
              child: _buildProgramOverview(context),
            ),
    );
  }

  // ===========================================================================
  // LEVEL 1: MAIN COUNTDOWN STUDY PROGRAM + BIG SUBJECT CARDS
  // ===========================================================================
  Widget _buildProgramOverview(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentText = isDark ? AppColors.darkAccentText : AppColors.lightPrimary;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
    final onAccent = isDark ? AppColors.onAccentDark : AppColors.onAccentLight;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final raised = isDark ? AppColors.darkRaised : AppColors.lightRaised;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final program = widget.overview.program;
    final summaries = widget.overview.subjectSummaries;

    final totalProgramModules =
        summaries.fold<int>(0, (acc, s) => acc + s.totalModules);
    final doneProgramModules =
        summaries.fold<int>(0, (acc, s) => acc + s.completedModules);
    final overallPct = totalProgramModules > 0
        ? ((doneProgramModules / totalProgramModules) * 100).round().clamp(0, 100)
        : 0;

    final remainingDays = program?.effectiveRemainingDays ?? 180;
    final intensityLabel = program?.effectiveIntensityLabel ?? 'Balanced';
    final velocity = program?.recommendedModulesPerWeek ??
        (totalProgramModules > 0
            ? ((totalProgramModules - doneProgramModules) /
                    (remainingDays / 7).clamp(1, 52))
                .clamp(1.0, 20.0)
            : 2.0);
    final bufferDays = program?.revisionBufferDays ?? 14;
    final phases = program?.phaseTimeline ?? const <StudyProgramPhasePlan>[];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: MediaQuery.paddingOf(context).top + 14,
        bottom: 132,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Editorial Page Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: accentText,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'ADAPTIVE STUDY PROGRAM',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                            color: accentText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Study Program',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ],
                ),
              ),
              AcedexBounceable(
                onTap: widget.onRecalibrate,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: line),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      HugeIcon(
                        icon: widget.overview.canGenerateToday
                            ? HugeIcons.strokeRoundedRefresh
                            : HugeIcons.strokeRoundedClock01,
                        color: accentText,
                        size: 13,
                      ),
                      const SizedBox(width: 5),
                      Text(
                        widget.overview.canGenerateToday
                            ? 'Recalibrate'
                            : '1/Day Used',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: accentText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // 2. Main Countdown-Aware Study Program Hero Card
          if (program != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: isDark
                      ? AppColors.darkHeroGradient
                      : AppColors.lightHeroGradient,
                ),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: line),
                boxShadow: [
                  BoxShadow(
                    color: accent.withValues(alpha: isDark ? 0.22 : 0.10),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedClock01,
                              color: onAccent,
                              size: 11,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$remainingDays DAYS LEFT • ${intensityLabel.toUpperCase()}',
                              style: TextStyle(
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                                color: onAccent,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: raised,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: line),
                        ),
                        child: Text(
                          'GOAL ${program.calibration.targetScore}/600',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: accentText,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Countdown Pacing 3-Metric Row
                  Row(
                    children: [
                      Expanded(
                        child: _ProgramStatBox(
                          label: 'PACE REQUIRED',
                          value: '~${velocity.toStringAsFixed(1)}/wk',
                          sublabel: 'modules/week',
                          raised: raised,
                          line: line,
                          subtext: subtext,
                          valueColor: accentText,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ProgramStatBox(
                          label: 'DAILY BUDGET',
                          value: '${program.calibration.dailyMinutes}m',
                          sublabel: program.calibration.peakWindow,
                          raised: raised,
                          line: line,
                          subtext: subtext,
                          valueColor: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _ProgramStatBox(
                          label: 'MASTERED',
                          value: '$doneProgramModules/$totalProgramModules',
                          sublabel: '$overallPct% complete',
                          raised: raised,
                          line: line,
                          subtext: subtext,
                          valueColor: isDark
                              ? AppColors.darkSuccess
                              : AppColors.success,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  Text(
                    program.diagnosticSummary,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1.42,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),

          // 3. Countdown Phase Roadmap (if available)
          if (phases.isNotEmpty) ...[
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Countdown Timeline',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${bufferDays}d revision buffer',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: subtext,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: phases.length,
                separatorBuilder: (_, _) => const SizedBox(width: 9),
                itemBuilder: (context, idx) {
                  final phase = phases[idx];
                  final isFirst = idx == 0;
                  return Container(
                    width: 224,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isFirst ? accentSoft : surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isFirst
                            ? accent.withValues(alpha: 0.35)
                            : line,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'PHASE ${phase.phaseNumber}',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                                color: accentText,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: raised,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: line),
                              ),
                              child: Text(
                                'Day ${phase.startDay}–${phase.endDay}',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          phase.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        Text(
                          phase.summary,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10.5,
                            height: 1.3,
                            color: subtext,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],

          // 4. Today's Recommended Study Focus
          if (program != null && program.dailyFocusTasks.isNotEmpty) ...[
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    "Today's Study Focus",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    '${program.calibration.peakWindow} Session',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: accentText,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            ...program.dailyFocusTasks.take(3).map((task) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: AcedexBounceable(
                  onTap: widget.onOpenDailyTask != null
                      ? () => widget.onOpenDailyTask!(task)
                      : () => widget.onSelectSubject(task.subjectCode),
                  child: Container(
                    padding: const EdgeInsets.all(13),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: line),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: accentSoft,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          alignment: Alignment.center,
                          child: HugeIcon(
                            icon: AiStudyPresets.iconForSubjectCode(
                              task.subjectCode,
                            ),
                            color: accentText,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      '${task.subjectName} • ${task.priorityTag}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w800,
                                        color: accentText,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '${task.durationMinutes}m',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      color: subtext,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                task.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              if (task.whereToRead.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  task.whereToRead,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    color: subtext,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        HugeIcon(
                          icon: HugeIcons.strokeRoundedArrowRight01,
                          color: subtext,
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],

          // 5. Big Categorized Subject Cards
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  'Program Subjects',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.25,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  'Tap to open modules',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: subtext,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          ...summaries.map((summary) {
            final alloc = _allocationForSubject(program, summary.subjectCode);
            return _BigSubjectCard(
              summary: summary,
              allocation: alloc,
              accent: accent,
              accentText: accentText,
              accentSoft: accentSoft,
              surface: surface,
              raised: raised,
              line: line,
              subtext: subtext,
              onTap: () => widget.onSelectSubject(summary.subjectCode),
            );
          }),
        ],
      ),
    );
  }

  // ===========================================================================
  // LEVEL 2: SUBJECT DETAIL -> CATEGORIZED MODULE CARDS -> TOPICS
  // ===========================================================================
  Widget _buildSubjectDetailView(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final summaries = widget.overview.subjectSummaries;
    final selectedSummary = summaries.firstWhere(
      (s) =>
          s.subjectCode.toUpperCase() ==
          widget.selectedSubjectCode.toUpperCase(),
      orElse: () => summaries.isNotEmpty
          ? summaries.first
          : AiTopicSubjectSummary(
              subjectCode: widget.selectedSubjectCode,
              subjectName: widget.selectedSubjectCode,
              totalModules: widget.modules.length,
              completedModules: 0,
              masteryPercentage: 0,
              hasTopicBank: true,
            ),
    );

    if (!widget.isFullScreenSubjectRoute) {
      return _buildSubjectDetailScrollContent(context);
    }

    return SafeArea(
      bottom: false,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 16, 10),
            decoration: BoxDecoration(
              color: theme.scaffoldBackgroundColor,
              border: Border(bottom: BorderSide(color: line)),
            ),
            child: Row(
              children: [
                Tooltip(
                  message: 'Back to Study Program',
                  child: AcedexBounceable(
                    onTap: widget.onBackToProgram,
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: line),
                      ),
                      child: Center(
                        child: HugeIcon(
                          icon: HugeIcons.strokeRoundedArrowLeft01,
                          color: theme.colorScheme.onSurface,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        selectedSummary.subjectName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        'Study Program • ${selectedSummary.masteryPercentage}% mastered',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: subtext,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                const AcedexBadge(
                  label: 'G9–12 Modules',
                  variant: AcedexBadgeVariant.neutral,
                ),
              ],
            ),
          ),
          Expanded(
            child: _buildSubjectDetailScrollContent(context),
          ),
        ],
      ),
    );
  }

  Widget _buildSubjectDetailScrollContent(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentText = isDark ? AppColors.darkAccentText : AppColors.lightPrimary;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
    final onAccent = isDark ? AppColors.onAccentDark : AppColors.onAccentLight;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final raised = isDark ? AppColors.darkRaised : AppColors.lightRaised;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final program = widget.overview.program;
    final summaries = widget.overview.subjectSummaries;
    final selectedSummary = summaries.firstWhere(
      (s) =>
          s.subjectCode.toUpperCase() ==
          widget.selectedSubjectCode.toUpperCase(),
      orElse: () => summaries.isNotEmpty
          ? summaries.first
          : AiTopicSubjectSummary(
              subjectCode: widget.selectedSubjectCode,
              subjectName: widget.selectedSubjectCode,
              totalModules: widget.modules.length,
              completedModules: 0,
              masteryPercentage: 0,
              hasTopicBank: true,
            ),
    );
    final alloc = _allocationForSubject(program, selectedSummary.subjectCode);

    // Order modules sequentially by moduleNumber while tagging AI Focus modules
    final sortedModules = List<TopicModuleItem>.from(widget.modules)
      ..sort((a, b) => a.moduleNumber.compareTo(b.moduleNumber));

    final allPhases = <String>[];
    for (final mod in sortedModules) {
      if (!allPhases.contains(mod.phase)) {
        allPhases.add(mod.phase);
      }
    }

    final activePhase = (_selectedPhaseFilter != null &&
            allPhases.contains(_selectedPhaseFilter))
        ? _selectedPhaseFilter
        : null;

    final filteredModules = activePhase == null
        ? sortedModules
        : sortedModules.where((m) => m.phase == activePhase).toList();

    final phasesOrder = <String>[];
    final groupedByPhase = <String, List<TopicModuleItem>>{};
    for (final mod in filteredModules) {
      groupedByPhase.putIfAbsent(mod.phase, () {
        phasesOrder.add(mod.phase);
        return [];
      }).add(mod);
    }

    final recommendedModuleIds = <String>{
      if (program != null)
        ...program.dailyFocusTasks.map((t) => t.moduleId.toUpperCase()),
      if (program != null)
        ...(program.modulePriorityBySubject[
                    selectedSummary.subjectCode.toUpperCase()] ??
                const <String>[])
            .take(1)
            .map((id) => id.toUpperCase()),
    };

    // Determine auto-expanded default module (first incomplete focus module or first incomplete module)
    String? autoExpandId;
    for (final mod in filteredModules) {
      if (!mod.isCompleted &&
          recommendedModuleIds.contains(mod.moduleId.toUpperCase())) {
        autoExpandId = mod.moduleId;
        break;
      }
    }
    autoExpandId ??= filteredModules
        .where((m) => !m.isCompleted)
        .map((m) => m.moduleId)
        .firstOrNull;
    autoExpandId ??= filteredModules.isNotEmpty ? filteredModules.first.moduleId : null;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: widget.isFullScreenSubjectRoute
            ? 12
            : MediaQuery.paddingOf(context).top + 14,
        bottom: widget.isFullScreenSubjectRoute
            ? MediaQuery.paddingOf(context).bottom + 28
            : 132,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.isFullScreenSubjectRoute) ...[
            // 1. Back Navigation Row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                AcedexBounceable(
                  onTap: widget.onBackToProgram,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: line),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        HugeIcon(
                          icon: HugeIcons.strokeRoundedArrowLeft01,
                          color: theme.colorScheme.onSurface,
                          size: 14,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'Study Program',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: AcedexBadge(
                      label: 'G9–12 Modules',
                      variant: AcedexBadgeVariant.neutral,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),
          ],

          // 2. Subject Overview Hero Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: isDark
                    ? AppColors.darkHeroGradient
                    : AppColors.lightHeroGradient,
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: line),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: accentSoft,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.25),
                        ),
                      ),
                      alignment: Alignment.center,
                      child: HugeIcon(
                        icon: AiStudyPresets.iconForSubjectCode(
                          selectedSummary.subjectCode,
                        ),
                        color: accentText,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '${selectedSummary.subjectName} Modules',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: -0.3,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              if (selectedSummary.priorityRank != null) ...[
                                const SizedBox(width: 7),
                                AcedexBadge(
                                  label: 'Priority #${selectedSummary.priorityRank}',
                                  variant: AcedexBadgeVariant.primary,
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${selectedSummary.completedModules}/${selectedSummary.totalModules} modules mastered (${selectedSummary.masteryPercentage}%)',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: subtext,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (alloc != null) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _MetaChip(
                        text: '${alloc.formattedWeeklyHours}/week',
                        raised: raised,
                        line: line,
                        textColor: theme.colorScheme.onSurface,
                      ),
                      _MetaChip(
                        text: '${alloc.dailyMinutes}m/day',
                        raised: raised,
                        line: line,
                        textColor: theme.colorScheme.onSurface,
                      ),
                      if (alloc.targetModulesPerWeek > 0)
                        _MetaChip(
                          text:
                              'Target ~${alloc.targetModulesPerWeek.toStringAsFixed(1)} mod/wk',
                          raised: raised,
                          line: line,
                          textColor: accentText,
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    height: 6,
                    color: raised,
                    child: FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor:
                          (selectedSummary.masteryPercentage / 100).clamp(0.0, 1.0),
                      child: Container(
                        color: selectedSummary.masteryPercentage >= 100
                            ? (isDark ? AppColors.darkSuccess : AppColors.success)
                            : accent,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // 3. Phase Category Filter Pills
          if (allPhases.length > 1) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 36,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  _PhaseFilterChip(
                    label: 'All Phases (${sortedModules.length})',
                    active: activePhase == null,
                    accent: accent,
                    onAccent: onAccent,
                    surface: surface,
                    line: line,
                    onTap: () => setState(() => _selectedPhaseFilter = null),
                  ),
                  const SizedBox(width: 7),
                  ...allPhases.map((phase) {
                    final count =
                        sortedModules.where((m) => m.phase == phase).length;
                    final shortTitle = phase.contains(':')
                        ? phase.split(':').last.trim()
                        : phase;
                    return Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: _PhaseFilterChip(
                        label: '$shortTitle ($count)',
                        active: activePhase == phase,
                        accent: accent,
                        onAccent: onAccent,
                        surface: surface,
                        line: line,
                        onTap: () => setState(() => _selectedPhaseFilter = phase),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),

          // 4. Categorized Module Cards & Nested Topics
          if (widget.isLoadingModules && sortedModules.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: AcedexSkeletonList(itemCount: 4),
            )
          else if (widget.modulesError != null && sortedModules.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: line),
              ),
              child: Column(
                children: [
                  HugeIcon(
                    icon: HugeIcons.strokeRoundedWifiDisconnected01,
                    color: AppColors.error,
                    size: 28,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    widget.modulesError!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  if (widget.onRetryLoadModules != null) ...[
                    const SizedBox(height: 12),
                    AcedexButton(
                      label: 'Retry Loading Topics',
                      variant: AcedexButtonVariant.soft,
                      size: AcedexButtonSize.sm,
                      leadingIcon: HugeIcon(
                        icon: HugeIcons.strokeRoundedRefresh,
                        color: accentText,
                        size: 14,
                      ),
                      onPressed: widget.onRetryLoadModules,
                    ),
                  ],
                ],
              ),
            )
          else if (sortedModules.isEmpty)
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: line),
              ),
              child: Column(
                children: [
                  HugeIcon(
                    icon: HugeIcons.strokeRoundedBookOpen01,
                    color: subtext,
                    size: 28,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No topic modules found for ${selectedSummary.subjectName} yet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: subtext),
                  ),
                ],
              ),
            )
          else
            ...phasesOrder.map((phase) {
              final phaseModules = groupedByPhase[phase]!;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 6, bottom: 8),
                    child: Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            color: accentText,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            phase.toUpperCase(),
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.7,
                              color: accentText,
                            ),
                          ),
                        ),
                        Text(
                          '${phaseModules.length} Modules',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: subtext,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ...phaseModules.map((mod) {
                    final isExpanded = _expandedModuleIds.contains(mod.moduleId) ||
                        (mod.moduleId == autoExpandId &&
                            !_collapsedByUserIds.contains(mod.moduleId));

                    return _CategorizedModuleCard(
                      module: mod,
                      isFocus: recommendedModuleIds
                          .contains(mod.moduleId.toUpperCase()),
                      isTopicsExpanded: isExpanded,
                      accent: accent,
                      accentText: accentText,
                      accentSoft: accentSoft,
                      surface: surface,
                      raised: raised,
                      line: line,
                      subtext: subtext,
                      onOpenDetail: () => widget.onOpenModule(mod),
                      onToggleTopics: () =>
                          _toggleModuleExpanded(mod.moduleId, isExpanded),
                      onToggleTopicStep: widget.onToggleTopicStep != null
                          ? (stepNum, done) =>
                              widget.onToggleTopicStep!(mod, stepNum, done)
                          : null,
                      onOpenQuickNotes: widget.onOpenQuickNotes != null
                          ? (ref) => widget.onOpenQuickNotes!(mod, ref)
                          : null,
                    );
                  }),
                ],
              );
            }),
        ],
      ),
    );
  }
}

class _ProgramStatBox extends StatelessWidget {
  final String label;
  final String value;
  final String sublabel;
  final Color raised;
  final Color line;
  final Color subtext;
  final Color valueColor;

  const _ProgramStatBox({
    required this.label,
    required this.value,
    required this.sublabel,
    required this.raised,
    required this.line,
    required this.subtext,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: raised,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: line),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              color: subtext,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: valueColor,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 1),
          Text(
            sublabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w600,
              color: subtext,
            ),
          ),
        ],
      ),
    );
  }
}

class _BigSubjectCard extends StatelessWidget {
  final AiTopicSubjectSummary summary;
  final AiSubjectAllocation? allocation;
  final Color accent;
  final Color accentText;
  final Color accentSoft;
  final Color surface;
  final Color raised;
  final Color line;
  final Color subtext;
  final VoidCallback onTap;

  const _BigSubjectCard({
    required this.summary,
    this.allocation,
    required this.accent,
    required this.accentText,
    required this.accentSoft,
    required this.surface,
    required this.raised,
    required this.line,
    required this.subtext,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final successColor = isDark ? AppColors.darkSuccess : AppColors.success;
    final isComplete = summary.masteryPercentage >= 100 && summary.totalModules > 0;

    return Padding(
      padding: const EdgeInsets.only(bottom: 11),
      child: AcedexBounceable(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: summary.priorityRank != null
                  ? accent.withValues(alpha: 0.34)
                  : line,
              width: summary.priorityRank != null ? 1.2 : 1.0,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: isComplete
                          ? successColor.withValues(alpha: 0.16)
                          : accentSoft,
                      borderRadius: BorderRadius.circular(15),
                    ),
                    alignment: Alignment.center,
                    child: HugeIcon(
                      icon: AiStudyPresets.iconForSubjectCode(
                        summary.subjectCode,
                      ),
                      color: isComplete ? successColor : accentText,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                summary.subjectName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.25,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                            if (summary.priorityRank != null) ...[
                              const SizedBox(width: 7),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2.5,
                                ),
                                decoration: BoxDecoration(
                                  color: accentSoft,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  'Priority #${summary.priorityRank}',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: accentText,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${summary.completedModules}/${summary.totalModules} modules • ${summary.masteryPercentage}% mastered',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: isComplete ? successColor : subtext,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: raised,
                      shape: BoxShape.circle,
                      border: Border.all(color: line),
                    ),
                    alignment: Alignment.center,
                    child: HugeIcon(
                      icon: HugeIcons.strokeRoundedArrowRight01,
                      color: accentText,
                      size: 15,
                    ),
                  ),
                ],
              ),

              if (allocation != null) ...[
                const SizedBox(height: 11),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _MetaChip(
                      text: '${allocation!.formattedWeeklyHours}/wk',
                      raised: raised,
                      line: line,
                      textColor: theme.colorScheme.onSurface,
                    ),
                    _MetaChip(
                      text: '${allocation!.dailyMinutes}m/day',
                      raised: raised,
                      line: line,
                      textColor: theme.colorScheme.onSurface,
                    ),
                    if (allocation!.targetModulesPerWeek > 0)
                      _MetaChip(
                        text:
                            '~${allocation!.targetModulesPerWeek.toStringAsFixed(1)} mod/wk',
                        raised: raised,
                        line: line,
                        textColor: accentText,
                      ),
                  ],
                ),
              ],

              const SizedBox(height: 11),

              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  height: 6,
                  color: raised,
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: (summary.masteryPercentage / 100).clamp(0.0, 1.0),
                    child: Container(
                      color: isComplete ? successColor : accent,
                    ),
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

class _CategorizedModuleCard extends StatelessWidget {
  final TopicModuleItem module;
  final bool isFocus;
  final bool isTopicsExpanded;
  final Color accent;
  final Color accentText;
  final Color accentSoft;
  final Color surface;
  final Color raised;
  final Color line;
  final Color subtext;
  final VoidCallback onOpenDetail;
  final VoidCallback onToggleTopics;
  final Future<TopicModuleItem?> Function(int stepNumber, bool completed)?
      onToggleTopicStep;
  final void Function(TopicReadingReference ref)? onOpenQuickNotes;

  const _CategorizedModuleCard({
    required this.module,
    this.isFocus = false,
    required this.isTopicsExpanded,
    required this.accent,
    required this.accentText,
    required this.accentSoft,
    required this.surface,
    required this.raised,
    required this.line,
    required this.subtext,
    required this.onOpenDetail,
    required this.onToggleTopics,
    this.onToggleTopicStep,
    this.onOpenQuickNotes,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final successColor = isDark ? AppColors.darkSuccess : AppColors.success;
    final totalSteps = module.sequence.length;
    final doneSteps = module.completedSteps.length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: module.isCompleted
                ? successColor.withValues(alpha: 0.45)
                : (isTopicsExpanded ? accent.withValues(alpha: 0.35) : line),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Categorized Module Card Summary (Tap opens full Module Detail Sheet)
            AcedexBounceable(
              onTap: onOpenDetail,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: module.isCompleted
                                ? successColor.withValues(alpha: 0.16)
                                : accentSoft,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          alignment: Alignment.center,
                          child: module.isCompleted
                              ? HugeIcon(
                                  icon: HugeIcons.strokeRoundedTick02,
                                  color: successColor,
                                  size: 16,
                                )
                              : Text(
                                  'M${module.moduleNumber}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: accentText,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                module.title,
                                style: TextStyle(
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '$doneSteps/$totalSteps topics • ${module.progressPercentage}% mastered',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: module.isCompleted
                                      ? successColor
                                      : subtext,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        if (isFocus) ...[
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 3,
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
                                  icon: HugeIcons.strokeRoundedTarget01,
                                  color: accentText,
                                  size: 10,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  'Focus',
                                  style: TextStyle(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: accentText,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                        ],
                        HugeIcon(
                          icon: HugeIcons.strokeRoundedArrowRight01,
                          color: subtext,
                          size: 16,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        height: 5,
                        color: raised,
                        child: FractionallySizedBox(
                          alignment: Alignment.centerLeft,
                          widthFactor:
                              (module.progressPercentage / 100).clamp(0.0, 1.0),
                          child: Container(
                            color: module.isCompleted ? successColor : accent,
                          ),
                        ),
                      ),
                    ),
                    if (module.references.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: module.references.take(4).map((ref) {
                          return GestureDetector(
                            onTap: ref.hasQuickNotes && onOpenQuickNotes != null
                                ? () => onOpenQuickNotes!(ref)
                                : null,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: ref.isUnitCompleted
                                    ? successColor.withValues(alpha: 0.12)
                                    : raised,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: ref.isUnitCompleted
                                      ? successColor.withValues(alpha: 0.4)
                                      : line,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (ref.isUnitCompleted) ...[
                                    HugeIcon(
                                      icon: HugeIcons.strokeRoundedTick02,
                                      color: successColor,
                                      size: 11,
                                    ),
                                    const SizedBox(width: 4),
                                  ] else if (ref.hasQuickNotes) ...[
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        color: accentText,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                  ],
                                  Text(
                                    ref.shortChipLabel,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: ref.isUnitCompleted
                                          ? successColor
                                          : theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Topics Accordion Toggle Footer inside the Module Card
            if (module.sequence.isNotEmpty) ...[
              Container(height: 1, color: line),
              InkWell(
                onTap: onToggleTopics,
                borderRadius: isTopicsExpanded
                    ? BorderRadius.zero
                    : const BorderRadius.vertical(bottom: Radius.circular(20)),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  child: Row(
                    children: [
                      HugeIcon(
                        icon: HugeIcons.strokeRoundedBookOpen01,
                        color: accentText,
                        size: 13,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Topics under Module ${module.moduleNumber} ($totalSteps)',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: accentText,
                        ),
                      ),
                      const Spacer(),
                      AnimatedRotation(
                        turns: isTopicsExpanded ? 0.5 : 0.0,
                        duration: const Duration(milliseconds: 220),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 18,
                          color: subtext,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            // Categorized Topics List Rendered Under This Module Card
            AnimatedSize(
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutCubic,
              child: isTopicsExpanded && module.sequence.isNotEmpty
                  ? Container(
                      decoration: BoxDecoration(
                        color: raised,
                        borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(20),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ...module.sequence.map((step) {
                            final isDone =
                                module.completedSteps.contains(step.stepNumber);
                            final refBadge = step.grade != null &&
                                    step.unitNumber != null
                                ? 'G${step.grade} U${step.unitNumber}${step.pages != null && step.pages!.isNotEmpty ? ' • ${step.pages}' : ''}'
                                : null;

                            return InkWell(
                              onTap: onToggleTopicStep != null
                                  ? () => onToggleTopicStep!(
                                        step.stepNumber,
                                        !isDone,
                                      )
                                  : onOpenDetail,
                              borderRadius: BorderRadius.circular(12),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4,
                                  vertical: 7,
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      width: 21,
                                      height: 21,
                                      margin: const EdgeInsets.only(top: 1),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: isDone
                                            ? successColor
                                            : Colors.transparent,
                                        border: Border.all(
                                          color: isDone ? successColor : subtext,
                                          width: 1.5,
                                        ),
                                      ),
                                      alignment: Alignment.center,
                                      child: isDone
                                          ? const Icon(
                                              Icons.check_rounded,
                                              size: 13,
                                              color: Colors.white,
                                            )
                                          : Text(
                                              '${step.stepNumber}',
                                              style: TextStyle(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w800,
                                                color: subtext,
                                              ),
                                            ),
                                    ),
                                    const SizedBox(width: 9),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            step.text,
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w600,
                                              height: 1.35,
                                              color: isDone
                                                  ? subtext
                                                  : theme.colorScheme.onSurface,
                                              decoration: isDone
                                                  ? TextDecoration.lineThrough
                                                  : null,
                                            ),
                                          ),
                                          if (refBadge != null) ...[
                                            const SizedBox(height: 3),
                                            Text(
                                              refBadge,
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: accentText,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }),
                          const SizedBox(height: 6),
                          AcedexButton(
                            label: 'Open Module Guide & Checkpoint',
                            variant: AcedexButtonVariant.soft,
                            size: AcedexButtonSize.sm,
                            onPressed: onOpenDetail,
                          ),
                        ],
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  final String text;
  final Color raised;
  final Color line;
  final Color textColor;

  const _MetaChip({
    required this.text,
    required this.raised,
    required this.line,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: raised,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: line),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }
}

class _PhaseFilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final Color accent;
  final Color onAccent;
  final Color surface;
  final Color line;
  final VoidCallback onTap;

  const _PhaseFilterChip({
    required this.label,
    required this.active,
    required this.accent,
    required this.onAccent,
    required this.surface,
    required this.line,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AcedexBounceable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? accent : surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? accent : line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: active ? onAccent : theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
