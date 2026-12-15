import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../models/ai_study_models.dart';

enum _ProgramOverviewTab { subjects, timeline }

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
/// - Level 1: Primary Hero (Countdown + Overall Mastery + Next Up action) ->
///   Subjects / Timeline segmented view -> Featured Priority bento cards + Grouped subject rows.
/// - Level 2: Subject Progress Strip -> Phase Filters -> Streamlined Module Cards
///   with expandable topic steps.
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
  _ProgramOverviewTab _overviewTab = _ProgramOverviewTab.subjects;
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
  // LEVEL 1: PRIMARY HERO -> SCOPED SUBJECTS / TIMELINE HIERARCHY
  // ===========================================================================
  Widget _buildProgramOverview(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentText = isDark ? AppColors.darkAccentText : AppColors.lightPrimary;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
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
    final dailyTasks = program?.dailyFocusTasks ?? const <AiDailyTaskItem>[];
    final topFocusTask = dailyTasks.isNotEmpty ? dailyTasks.first : null;
    final hasTimelineContent = phases.isNotEmpty || dailyTasks.isNotEmpty;

    final prioritySubjects =
        summaries.where((s) => s.priorityRank != null).toList();
    final otherSubjects =
        summaries.where((s) => s.priorityRank == null).toList();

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
          // 1. Clean Editorial Page Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  'Study Program',
                  style: TextStyle(
                    fontSize: 25,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.5,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              Tooltip(
                message: widget.overview.canGenerateToday
                    ? 'Recalibrate program'
                    : 'Used today',
                child: AcedexBounceable(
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
                              : 'Used today',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: accentText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          // 2. Primary Focus Hero Card (Mastery + Countdown + Single Next Up Action)
          if (program != null) ...[
            Container(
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
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 15, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                HugeIcon(
                                  icon: HugeIcons.strokeRoundedClock01,
                                  color: accentText,
                                  size: 13,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  '$remainingDays days left',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: accentText,
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              'Target ${program.calibration.targetScore}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: subtext,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Text(
                              '$overallPct%',
                              style: TextStyle(
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.8,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '$doneProgramModules/$totalProgramModules modules',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: subtext,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: Container(
                            height: 6,
                            color: raised,
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: (overallPct / 100).clamp(0.0, 1.0),
                              child: Container(color: accent),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        IntrinsicHeight(
                          child: Row(
                            children: [
                              _HeroInlineStat(
                                text: '~${velocity.toStringAsFixed(1)}/wk',
                                color: subtext,
                              ),
                              _VerticalDividerLine(color: line),
                              _HeroInlineStat(
                                text: '${program.calibration.dailyMinutes}m/day',
                                color: subtext,
                              ),
                              _VerticalDividerLine(color: line),
                              Expanded(
                                child: Text(
                                  phases.isNotEmpty
                                      ? phases.first.title
                                      : intensityLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.right,
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Single integrated Up Next row instead of repeating cards
                  if (topFocusTask != null) ...[
                    Divider(height: 1, thickness: 1, color: line),
                    InkWell(
                      onTap: widget.onOpenDailyTask != null
                          ? () => widget.onOpenDailyTask!(topFocusTask)
                          : () => widget.onSelectSubject(topFocusTask.subjectCode),
                      borderRadius: const BorderRadius.vertical(
                        bottom: Radius.circular(22),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                color: accentSoft,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              alignment: Alignment.center,
                              child: HugeIcon(
                                icon: AiStudyPresets.iconForSubjectCode(
                                  topFocusTask.subjectCode,
                                ),
                                color: accentText,
                                size: 15,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Up next · ${topFocusTask.durationMinutes}m',
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: accentText,
                                    ),
                                  ),
                                  Text(
                                    topFocusTask.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedArrowRight01,
                              color: accentText,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // 3. View Switcher (Separates Subjects vs Timeline cleanly)
          if (hasTimelineContent) ...[
            Container(
              height: 38,
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: line),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _OverviewTabButton(
                      label: 'Subjects',
                      selected: _overviewTab == _ProgramOverviewTab.subjects,
                      raised: raised,
                      line: line,
                      subtext: subtext,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(
                          () => _overviewTab = _ProgramOverviewTab.subjects,
                        );
                      },
                    ),
                  ),
                  Expanded(
                    child: _OverviewTabButton(
                      label: 'Timeline',
                      selected: _overviewTab == _ProgramOverviewTab.timeline,
                      raised: raised,
                      line: line,
                      subtext: subtext,
                      onTap: () {
                        HapticFeedback.selectionClick();
                        setState(
                          () => _overviewTab = _ProgramOverviewTab.timeline,
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // 4. Scoped Body Content
          if (_overviewTab == _ProgramOverviewTab.subjects || !hasTimelineContent)
            _buildSubjectsHierarchy(
              context: context,
              program: program,
              prioritySubjects: prioritySubjects,
              otherSubjects: otherSubjects,
              allSubjects: summaries,
              accent: accent,
              accentText: accentText,
              accentSoft: accentSoft,
              surface: surface,
              raised: raised,
              line: line,
              subtext: subtext,
            )
          else
            _buildTimelineHierarchy(
              context: context,
              phases: phases,
              dailyTasks: dailyTasks,
              bufferDays: bufferDays,
              peakWindow: program?.calibration.peakWindow,
              accent: accent,
              accentText: accentText,
              accentSoft: accentSoft,
              surface: surface,
              raised: raised,
              line: line,
              subtext: subtext,
            ),
        ],
      ),
    );
  }

  Widget _buildSubjectsHierarchy({
    required BuildContext context,
    required AiStudyProgram? program,
    required List<AiTopicSubjectSummary> prioritySubjects,
    required List<AiTopicSubjectSummary> otherSubjects,
    required List<AiTopicSubjectSummary> allSubjects,
    required Color accent,
    required Color accentText,
    required Color accentSoft,
    required Color surface,
    required Color raised,
    required Color line,
    required Color subtext,
  }) {
    final theme = Theme.of(context);
    final groupedList =
        prioritySubjects.isNotEmpty ? otherSubjects : allSubjects;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (prioritySubjects.isNotEmpty) ...[
          Text(
            'Priority',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          // Pair priority subjects in a 2-column Bento grid so Tier 2 stands out
          for (var i = 0; i < prioritySubjects.length; i += 2) ...[
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: _PrioritySubjectTile(
                      summary: prioritySubjects[i],
                      allocation: _allocationForSubject(
                        program,
                        prioritySubjects[i].subjectCode,
                      ),
                      accent: accent,
                      accentText: accentText,
                      accentSoft: accentSoft,
                      surface: surface,
                      raised: raised,
                      line: line,
                      subtext: subtext,
                      onTap: () => widget.onSelectSubject(
                        prioritySubjects[i].subjectCode,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (i + 1 < prioritySubjects.length)
                    Expanded(
                      child: _PrioritySubjectTile(
                        summary: prioritySubjects[i + 1],
                        allocation: _allocationForSubject(
                          program,
                          prioritySubjects[i + 1].subjectCode,
                        ),
                        accent: accent,
                        accentText: accentText,
                        accentSoft: accentSoft,
                        surface: surface,
                        raised: raised,
                        line: line,
                        subtext: subtext,
                        onTap: () => widget.onSelectSubject(
                          prioritySubjects[i + 1].subjectCode,
                        ),
                      ),
                    )
                  else
                    const Expanded(child: SizedBox.shrink()),
                ],
              ),
            ),
            if (i + 2 < prioritySubjects.length) const SizedBox(height: 10),
          ],
          if (groupedList.isNotEmpty) const SizedBox(height: 18),
        ],

        if (groupedList.isNotEmpty) ...[
          Text(
            prioritySubjects.isNotEmpty ? 'Other Subjects' : 'Subjects',
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          // Grouped iOS-style list container (replaces 6 identical repeating cards)
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: line),
            ),
            child: Column(
              children: List.generate(groupedList.length, (idx) {
                final summary = groupedList[idx];
                final alloc = _allocationForSubject(
                  program,
                  summary.subjectCode,
                );
                return Column(
                  children: [
                    _SubjectListRow(
                      summary: summary,
                      dailyMinutes: alloc?.dailyMinutes,
                      accentText: accentText,
                      accentSoft: accentSoft,
                      subtext: subtext,
                      onTap: () => widget.onSelectSubject(summary.subjectCode),
                    ),
                    if (idx < groupedList.length - 1)
                      Divider(
                        height: 1,
                        thickness: 1,
                        indent: 58,
                        color: line,
                      ),
                  ],
                );
              }),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTimelineHierarchy({
    required BuildContext context,
    required List<StudyProgramPhasePlan> phases,
    required List<AiDailyTaskItem> dailyTasks,
    required int bufferDays,
    required String? peakWindow,
    required Color accent,
    required Color accentText,
    required Color accentSoft,
    required Color surface,
    required Color raised,
    required Color line,
    required Color subtext,
  }) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (phases.isNotEmpty) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Roadmap',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              Text(
                '${bufferDays}d buffer',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: subtext,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...List.generate(phases.length, (idx) {
            final phase = phases[idx];
            final isFirst = idx == 0;
            final isLast = idx == phases.length - 1;
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(
                    width: 24,
                    child: Column(
                      children: [
                        Container(
                          width: 20,
                          height: 20,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isFirst ? accent : raised,
                            border: Border.all(
                              color: isFirst ? accent : line,
                              width: 1.5,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            '${phase.phaseNumber}',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: isFirst
                                  ? Colors.white
                                  : theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                        if (!isLast)
                          Expanded(
                            child: Container(
                              width: 1.5,
                              margin: const EdgeInsets.symmetric(vertical: 4),
                              color: line,
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  phase.title,
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w800,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Day ${phase.startDay}–${phase.endDay}',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: isFirst ? accentText : subtext,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            phase.summary,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.38,
                              color: subtext,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],

        if (dailyTasks.isNotEmpty) ...[
          if (phases.isNotEmpty) const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Daily Focus',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              if (peakWindow != null && peakWindow.isNotEmpty)
                Text(
                  peakWindow,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: subtext,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: line),
            ),
            child: Column(
              children: List.generate(dailyTasks.length, (idx) {
                final task = dailyTasks[idx];
                return Column(
                  children: [
                    InkWell(
                      onTap: widget.onOpenDailyTask != null
                          ? () => widget.onOpenDailyTask!(task)
                          : () => widget.onSelectSubject(task.subjectCode),
                      borderRadius: BorderRadius.vertical(
                        top: idx == 0 ? const Radius.circular(18) : Radius.zero,
                        bottom: idx == dailyTasks.length - 1
                            ? const Radius.circular(18)
                            : Radius.zero,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: accentSoft,
                                borderRadius: BorderRadius.circular(10),
                              ),
                              alignment: Alignment.center,
                              child: HugeIcon(
                                icon: AiStudyPresets.iconForSubjectCode(
                                  task.subjectCode,
                                ),
                                color: accentText,
                                size: 17,
                              ),
                            ),
                            const SizedBox(width: 11),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    task.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${task.subjectName} · ${task.durationMinutes}m',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: subtext,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            HugeIcon(
                              icon: HugeIcons.strokeRoundedArrowRight01,
                              color: subtext,
                              size: 16,
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (idx < dailyTasks.length - 1)
                      Divider(
                        height: 1,
                        thickness: 1,
                        indent: 58,
                        color: line,
                      ),
                  ],
                );
              }),
            ),
          ),
        ],
      ],
    );
  }

  // ===========================================================================
  // LEVEL 2: SUBJECT DETAIL -> PHASE FILTERS -> MODULE CARDS -> TOPIC STEPS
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
                  child: Semantics(
                    button: true,
                    label: 'Back to Study Program',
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
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    selectedSummary.subjectName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                ),
                Text(
                  '${selectedSummary.masteryPercentage}%',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: subtext,
                  ),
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
            ? 14
            : MediaQuery.paddingOf(context).top + 14,
        bottom: widget.isFullScreenSubjectRoute
            ? MediaQuery.paddingOf(context).bottom + 28
            : 132,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.isFullScreenSubjectRoute) ...[
            Row(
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
              ],
            ),
            const SizedBox(height: 12),
          ],

          // Compact Subject Summary Header (Zero nested chip soup)
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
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
                      icon: AiStudyPresets.iconForSubjectCode(
                        selectedSummary.subjectCode,
                      ),
                      color: accentText,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${selectedSummary.completedModules}/${selectedSummary.totalModules} modules',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        if (alloc != null)
                          Text(
                            '${alloc.formattedWeeklyHours}/wk · ${alloc.dailyMinutes}m/day',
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
              const SizedBox(height: 10),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  height: 5,
                  color: surface,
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

          // Phase Filter Pills
          if (allPhases.length > 1) ...[
            const SizedBox(height: 14),
            SizedBox(
              height: 34,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                children: [
                  _PhaseFilterChip(
                    label: 'All',
                    active: activePhase == null,
                    accent: accent,
                    onAccent: onAccent,
                    surface: surface,
                    line: line,
                    onTap: () => setState(() => _selectedPhaseFilter = null),
                  ),
                  const SizedBox(width: 7),
                  ...allPhases.map((phase) {
                    final shortTitle = phase.contains(':')
                        ? phase.split(':').last.trim()
                        : phase;
                    return Padding(
                      padding: const EdgeInsets.only(right: 7),
                      child: _PhaseFilterChip(
                        label: shortTitle,
                        active: activePhase == phase,
                        accent: accent,
                        onAccent: onAccent,
                        surface: surface,
                        line: line,
                        onTap: () =>
                            setState(() => _selectedPhaseFilter = phase),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),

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
                    size: 24,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No modules yet',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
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
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            phase,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: subtext,
                            ),
                          ),
                        ),
                        Text(
                          '${phaseModules.length}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            fontFeatures: const [FontFeature.tabularFigures()],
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

class _HeroInlineStat extends StatelessWidget {
  final String text;
  final Color color;

  const _HeroInlineStat({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w600,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: color,
      ),
    );
  }
}

class _VerticalDividerLine extends StatelessWidget {
  final Color color;

  const _VerticalDividerLine({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
      color: color,
    );
  }
}

class _OverviewTabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final Color raised;
  final Color line;
  final Color subtext;
  final VoidCallback onTap;

  const _OverviewTabButton({
    required this.label,
    required this.selected,
    required this.raised,
    required this.line,
    required this.subtext,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AcedexBounceable(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? raised : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          border: selected ? Border.all(color: line) : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: selected ? theme.colorScheme.onSurface : subtext,
          ),
        ),
      ),
    );
  }
}

class _PrioritySubjectTile extends StatelessWidget {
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

  const _PrioritySubjectTile({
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

    return AcedexBounceable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: accent.withValues(alpha: isDark ? 0.35 : 0.28),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: isComplete
                        ? successColor.withValues(alpha: 0.16)
                        : accentSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: HugeIcon(
                    icon: AiStudyPresets.iconForSubjectCode(summary.subjectCode),
                    color: isComplete ? successColor : accentText,
                    size: 17,
                  ),
                ),
                Text(
                  '${summary.masteryPercentage}%',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: isComplete ? successColor : theme.colorScheme.onSurface,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              summary.subjectName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.2,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              allocation != null
                  ? '${summary.completedModules}/${summary.totalModules} · ${allocation!.dailyMinutes}m/day'
                  : '${summary.completedModules}/${summary.totalModules} modules',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: subtext,
              ),
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: Container(
                height: 4,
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
    );
  }
}

class _SubjectListRow extends StatelessWidget {
  final AiTopicSubjectSummary summary;
  final int? dailyMinutes;
  final Color accentText;
  final Color accentSoft;
  final Color subtext;
  final VoidCallback onTap;

  const _SubjectListRow({
    required this.summary,
    this.dailyMinutes,
    required this.accentText,
    required this.accentSoft,
    required this.subtext,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final successColor = isDark ? AppColors.darkSuccess : AppColors.success;
    final isComplete = summary.masteryPercentage >= 100 && summary.totalModules > 0;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: isComplete
                    ? successColor.withValues(alpha: 0.16)
                    : accentSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.center,
              child: HugeIcon(
                icon: AiStudyPresets.iconForSubjectCode(summary.subjectCode),
                color: isComplete ? successColor : accentText,
                size: 17,
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    summary.subjectName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    dailyMinutes != null
                        ? '${summary.completedModules}/${summary.totalModules} modules · ${dailyMinutes}m/day'
                        : '${summary.completedModules}/${summary.totalModules} modules',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: subtext,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '${summary.masteryPercentage}%',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: isComplete ? successColor : subtext,
              ),
            ),
            const SizedBox(width: 6),
            HugeIcon(
              icon: HugeIcons.strokeRoundedArrowRight01,
              color: subtext,
              size: 15,
            ),
          ],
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
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: module.isCompleted
                ? successColor.withValues(alpha: 0.45)
                : (isFocus ? accent.withValues(alpha: 0.35) : line),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Module Summary Header (Tap opens Detail Sheet; trailing chevron toggles steps)
            InkWell(
              onTap: onOpenDetail,
              borderRadius: isTopicsExpanded
                  ? const BorderRadius.vertical(top: Radius.circular(18))
                  : BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 10, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: module.isCompleted
                                ? successColor.withValues(alpha: 0.16)
                                : accentSoft,
                            borderRadius: BorderRadius.circular(10),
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
                                    fontSize: 12,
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
                              const SizedBox(height: 2),
                              Row(
                                children: [
                                  Text(
                                    '$doneSteps/$totalSteps topics',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: module.isCompleted
                                          ? successColor
                                          : subtext,
                                    ),
                                  ),
                                  if (isFocus) ...[
                                    const SizedBox(width: 6),
                                    Tooltip(
                                      message: 'Priority focus module',
                                      child: Semantics(
                                        label: 'Focus module',
                                        child: HugeIcon(
                                          icon: HugeIcons.strokeRoundedTarget01,
                                          color: accentText,
                                          size: 12,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                        if (module.sequence.isNotEmpty)
                          Tooltip(
                            message:
                                isTopicsExpanded ? 'Hide topics' : 'Show topics',
                            child: InkWell(
                              onTap: onToggleTopics,
                              borderRadius: BorderRadius.circular(10),
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: AnimatedRotation(
                                  turns: isTopicsExpanded ? 0.5 : 0.0,
                                  duration: const Duration(milliseconds: 200),
                                  child: Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    size: 20,
                                    color: subtext,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        height: 4.5,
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
                                vertical: 3.5,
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

            // Inline Topic Checklist (Separated cleanly by a 1px hairline divider)
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: isTopicsExpanded && module.sequence.isNotEmpty
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(height: 1, thickness: 1, color: line),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                          child: Column(
                            children: module.sequence.map((step) {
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
                                borderRadius: BorderRadius.circular(10),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 4,
                                    vertical: 7,
                                  ),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 20,
                                        height: 20,
                                        margin: const EdgeInsets.only(top: 1),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isDone
                                              ? successColor
                                              : Colors.transparent,
                                          border: Border.all(
                                            color: isDone
                                                ? successColor
                                                : subtext,
                                            width: 1.5,
                                          ),
                                        ),
                                        alignment: Alignment.center,
                                        child: isDone
                                            ? const Icon(
                                                Icons.check_rounded,
                                                size: 12,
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
                                              const SizedBox(height: 2),
                                              Text(
                                                refBadge,
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w600,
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
                            }).toList(),
                          ),
                        ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ],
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
