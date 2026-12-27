import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../models/ai_study_models.dart';

part 'workspace/ai_workspace_cards.dart';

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
    this.onToggleModuleMastered,
    this.onOpenQuickNotes,
    required this.onRecalibrate,
  });

  @override
  State<AiTopicWorkspaceView> createState() => _AiTopicWorkspaceViewState();
}

class _AiTopicWorkspaceViewState extends State<AiTopicWorkspaceView> {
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

          // 2. Primary Focus Hero Card (Flat Surface + Flush 3.5px Bottom Bar + Up Next)
          if (program != null) ...[
            Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: line),
              ),
              clipBehavior: Clip.antiAlias,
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

                  // Integrated Up Next row with flush left emerald stripe
                  if (topFocusTask != null) ...[
                    Divider(height: 1, thickness: 1, color: line),
                    AcedexBounceable(
                      scaleFactor: 0.985,
                      onTap: widget.onOpenDailyTask != null
                          ? () => widget.onOpenDailyTask!(topFocusTask)
                          : () =>
                              widget.onSelectSubject(topFocusTask.subjectCode),
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Container(width: 3.5, color: accent),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 12,
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(
                                        color: accentSoft,
                                        borderRadius: BorderRadius.circular(9),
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
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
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
                                              color:
                                                  theme.colorScheme.onSurface,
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
                        ),
                      ),
                    ),
                  ],

                  // Flush 3.5px bottom mastery bar
                  Container(
                    height: 3.5,
                    color: raised,
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: (overallPct / 100).clamp(0.0, 1.0),
                      child: Container(color: accent),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
          ],

          // 3. Unified Subjects 2-Column Grid (Zero tabs)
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
          ),

          // 4. Roadmap & Daily Focus directly below (Zero tabs)
          if (hasTimelineContent) ...[
            const SizedBox(height: 22),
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
        ],
      ),
    );
  }

  Widget _buildSubjectGrid({
    required AiStudyProgram? program,
    required List<AiTopicSubjectSummary> items,
    required bool isPrioritySection,
    required Color accent,
    required Color accentText,
    required Color accentSoft,
    required Color surface,
    required Color raised,
    required Color line,
    required Color subtext,
  }) {
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += 2) {
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _SubjectGridCard(
                  summary: items[i],
                  allocation: _allocationForSubject(
                    program,
                    items[i].subjectCode,
                  ),
                  isPriority: isPrioritySection,
                  accent: accent,
                  accentText: accentText,
                  accentSoft: accentSoft,
                  surface: surface,
                  raised: raised,
                  line: line,
                  subtext: subtext,
                  onTap: () => widget.onSelectSubject(items[i].subjectCode),
                ),
              ),
              const SizedBox(width: 10),
              if (i + 1 < items.length)
                Expanded(
                  child: _SubjectGridCard(
                    summary: items[i + 1],
                    allocation: _allocationForSubject(
                      program,
                      items[i + 1].subjectCode,
                    ),
                    isPriority: isPrioritySection,
                    accent: accent,
                    accentText: accentText,
                    accentSoft: accentSoft,
                    surface: surface,
                    raised: raised,
                    line: line,
                    subtext: subtext,
                    onTap: () =>
                        widget.onSelectSubject(items[i + 1].subjectCode),
                  ),
                )
              else
                const Expanded(child: SizedBox.shrink()),
            ],
          ),
        ),
      );
      if (i + 2 < items.length) {
        rows.add(const SizedBox(height: 10));
      }
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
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
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          _buildSubjectGrid(
            program: program,
            items: prioritySubjects,
            isPrioritySection: true,
            accent: accent,
            accentText: accentText,
            accentSoft: accentSoft,
            surface: surface,
            raised: raised,
            line: line,
            subtext: subtext,
          ),
          if (groupedList.isNotEmpty) const SizedBox(height: 18),
        ],

        if (groupedList.isNotEmpty) ...[
          Text(
            prioritySubjects.isNotEmpty ? 'Other Subjects' : 'Subjects',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.2,
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 10),
          _buildSubjectGrid(
            program: program,
            items: groupedList,
            isPrioritySection: false,
            accent: accent,
            accentText: accentText,
            accentSoft: accentSoft,
            surface: surface,
            raised: raised,
            line: line,
            subtext: subtext,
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
          ...List.generate(dailyTasks.length, (idx) {
            final task = dailyTasks[idx];
            final tint = _subjectTintColor(
              task.subjectCode,
              theme.brightness == Brightness.dark,
            );
            return Padding(
              padding: EdgeInsets.only(
                bottom: idx == dailyTasks.length - 1 ? 0 : 8,
              ),
              child: AcedexBounceable(
                scaleFactor: 0.985,
                onTap: widget.onOpenDailyTask != null
                    ? () => widget.onOpenDailyTask!(task)
                    : () => widget.onSelectSubject(task.subjectCode),
                child: Container(
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: line),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(width: 3.5, color: tint),
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 11,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: tint.withValues(
                                      alpha: theme.brightness == Brightness.dark
                                          ? 0.18
                                          : 0.11,
                                    ),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  alignment: Alignment.center,
                                  child: HugeIcon(
                                    icon: AiStudyPresets.iconForSubjectCode(
                                      task.subjectCode,
                                    ),
                                    color: tint,
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        task.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.15,
                                          color: theme.colorScheme.onSurface,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        task.subjectName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: subtext,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${task.durationMinutes}m',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: subtext,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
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
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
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
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            color: theme.scaffoldBackgroundColor,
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
                          shape: BoxShape.circle,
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
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.45,
                      color: theme.colorScheme.onSurface,
                    ),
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
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final raised = isDark ? AppColors.darkRaised : AppColors.lightRaised;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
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
    final sortedModules = List<TopicModuleItem>.from(widget.modules)
      ..sort((a, b) => a.moduleNumber.compareTo(b.moduleNumber));

    final phasesOrder = <String>[];
    final groupedByPhase = <String, List<TopicModuleItem>>{};
    for (final mod in sortedModules) {
      groupedByPhase.putIfAbsent(mod.phase, () {
        phasesOrder.add(mod.phase);
        return [];
      }).add(mod);
    }

    final subjectTint =
        _subjectTintColor(selectedSummary.subjectCode, isDark);
    TopicModuleItem? nextModule;
    for (final m in sortedModules) {
      if (!m.isCompleted) {
        nextModule = m;
        break;
      }
    }
    nextModule ??= sortedModules.isNotEmpty ? sortedModules.first : null;

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(
        top: widget.isFullScreenSubjectRoute
            ? 6
            : MediaQuery.paddingOf(context).top + 14,
        bottom: widget.isFullScreenSubjectRoute
            ? MediaQuery.paddingOf(context).bottom + 28
            : 132,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!widget.isFullScreenSubjectRoute) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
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
            ),
            const SizedBox(height: 12),
          ],

          // Subject Summary Banner (zero-glow + flush 3.5px subject progress bar)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: line),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 12, 13),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: subjectTint.withValues(
                              alpha: isDark ? 0.18 : 0.12,
                            ),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          alignment: Alignment.center,
                          child: HugeIcon(
                            icon: AiStudyPresets.iconForSubjectCode(
                              selectedSummary.subjectCode,
                            ),
                            color: subjectTint,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${selectedSummary.masteryPercentage}%',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.5,
                                  height: 1.05,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${selectedSummary.completedModules}/${selectedSummary.totalModules} modules · ${selectedSummary.masteryPercentage}%',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: subtext,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (nextModule != null)
                          AcedexBounceable(
                            scaleFactor: 0.94,
                            onTap: () => widget.onOpenModule(nextModule!),
                            child: Container(
                              height: 34,
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 13),
                              decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              alignment: Alignment.center,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'M${nextModule.moduleNumber}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 14,
                                    color: Colors.white,
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  Container(
                    height: 3.5,
                    color: raised,
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: (selectedSummary.masteryPercentage / 100)
                          .clamp(0.0, 1.0),
                      child: Container(
                        color: selectedSummary.masteryPercentage >= 100
                            ? (isDark
                                ? AppColors.darkSuccess
                                : AppColors.success)
                            : subjectTint,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 16),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [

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
                    padding: const EdgeInsets.only(top: 6, bottom: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: subjectTint,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            phase,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.15,
                              color: theme.colorScheme.onSurface,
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
                    return _CategorizedModuleCard(
                      module: mod,
                      accent: accent,
                      subjectTint: subjectTint,
                      accentText: accentText,
                      accentSoft: accentSoft,
                      surface: surface,
                      raised: raised,
                      line: line,
                      subtext: subtext,
                      onOpenDetail: () => widget.onOpenModule(mod),
                    );
                  }),
                ],
              );
            }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
