import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/economy/economy.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';
import '../../../core/ui/badges/acedex_code_badge.dart';
import '../../../core/ui/feedback/acedex_skeleton.dart';
import '../../../core/ui/progress/acedex_dots_loader.dart';
import '../models/study_models.dart';
import 'unit_action_sheet.dart';
import 'unit_quick_notes_sheet.dart';

/// Syllabus Units displayed as an attractive 2-column bounceable card grid
/// by default, with a compact icon toggle to switch to expandable list rows.
class SyllabusUnitAccordion extends StatefulWidget {
  final SubjectCurriculum subject;
  final String searchQuery;
  final String activeFilter; // 'all' | 'progress' | 'bookmarked'
  final ValueChanged<String> onToggleUnitExpand;
  final ValueChanged<String>? onToggleUnitComplete;
  final ValueChanged<String> onToggleTopicComplete;
  final ValueChanged<String> onOpenNotes;
  final ValueChanged<StudyUnit>? onOpenUnitQuickNotes;
  final FutureOr<void> Function(StudyUnit)? onUnlockUnitAssessment;
  final FutureOr<void> Function(StudyUnit)? onTakeUnitAssessment;
  final VoidCallback onResetFilters;
  final bool showNotesButton;
  final bool isLoading;
  final bool isGridMode;
  final ValueChanged<bool>? onToggleViewMode;

  const SyllabusUnitAccordion({
    super.key,
    required this.subject,
    required this.searchQuery,
    required this.activeFilter,
    required this.onToggleUnitExpand,
    this.onToggleUnitComplete,
    required this.onToggleTopicComplete,
    required this.onOpenNotes,
    this.onOpenUnitQuickNotes,
    this.onUnlockUnitAssessment,
    this.onTakeUnitAssessment,
    required this.onResetFilters,
    this.showNotesButton = true,
    this.isLoading = false,
    this.isGridMode = true,
    this.onToggleViewMode,
  });

  @override
  State<SyllabusUnitAccordion> createState() => _SyllabusUnitAccordionState();
}

class _SyllabusUnitAccordionState extends State<SyllabusUnitAccordion> {
  String? _loadingNotesTopicId;
  String? _loadingUnitAssessmentId;

  bool _topicMatchesSearch(StudyUnit unit, StudyTopic topic, String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    final notes = topic.notes;
    final haystack = [
      unit.code,
      unit.title,
      topic.code,
      topic.title,
      if (notes != null) ...notes.summary,
      if (notes != null) ...notes.formulas.map((f) => '${f.name} ${f.expr}'),
    ].join(' ').toLowerCase();
    return haystack.contains(q);
  }

  String _formatUnitMeta(StudyUnit unit, int doneCount, int totalCount) {
    final qMatch = RegExp(
      r'(\d+)\s*Questions?',
      caseSensitive: false,
    ).firstMatch(unit.examWeight);
    final qsLabel = qMatch != null ? '${qMatch.group(1)} Qs' : '15 Qs';
    if (unit.topics.isNotEmpty) {
      return '$qsLabel · $doneCount/$totalCount';
    }
    return qsLabel;
  }

  void _handleNotesTap(String topicId) {
    if (_loadingNotesTopicId != null || _loadingUnitAssessmentId != null) {
      return;
    }
    setState(() => _loadingNotesTopicId = topicId);

    Future.delayed(const Duration(milliseconds: 500), () {
      if (mounted) {
        setState(() => _loadingNotesTopicId = null);
        widget.onOpenNotes(topicId);
      }
    });
  }

  Future<void> _handleUnitAssessmentTap(StudyUnit unit) async {
    if (_loadingNotesTopicId != null || _loadingUnitAssessmentId != null) {
      return;
    }
    setState(() => _loadingUnitAssessmentId = unit.id);

    try {
      await widget.onTakeUnitAssessment?.call(unit);
    } finally {
      if (mounted) {
        setState(() => _loadingUnitAssessmentId = null);
      }
    }
  }

  Future<void> _handleUnlockAssessmentTap(StudyUnit unit) async {
    if (_loadingNotesTopicId != null || _loadingUnitAssessmentId != null) {
      return;
    }
    setState(() => _loadingUnitAssessmentId = unit.id);

    try {
      if (widget.onUnlockUnitAssessment != null) {
        await widget.onUnlockUnitAssessment!(unit);
      } else {
        await widget.onTakeUnitAssessment?.call(unit);
      }
    } finally {
      if (mounted) {
        setState(() => _loadingUnitAssessmentId = null);
      }
    }
  }

  void _openQuickNotesForUnit(StudyUnit unit) {
    if (widget.onOpenUnitQuickNotes != null) {
      widget.onOpenUnitQuickNotes!(unit);
    } else {
      UnitQuickNotesSheet.show(
        context,
        unit: unit,
        subject: widget.subject,
        onCompleteAndUnlockAssessment: () {
          if (!unit.isCompleted) {
            widget.onToggleUnitComplete?.call(unit.id);
          }
          widget.onTakeUnitAssessment?.call(unit);
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final successColor = isDark ? AppColors.darkSuccess : AppColors.success;
    final surfaceColor =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final raisedBg = isDark ? AppColors.darkRaised : Colors.white;
    final lineBorder = isDark ? AppColors.darkLine : AppColors.lightLine;
    final subtextColor =
        isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    final visibleUnits = <Map<String, dynamic>>[];

    for (final unit in widget.subject.units) {
      final unitDoneCount = unit.topics.where((t) => t.completed).length;
      final unitTotalCount = unit.topics.length;
      final isUnitComplete =
          unit.isCompleted ||
          (unitDoneCount == unitTotalCount && unitTotalCount > 0);

      if (widget.activeFilter == 'progress' && isUnitComplete) continue;

      final unitMatchesSearch =
          widget.searchQuery.isEmpty ||
          unit.code.toLowerCase().contains(widget.searchQuery.toLowerCase()) ||
          unit.title.toLowerCase().contains(widget.searchQuery.toLowerCase());

      if (unit.topics.isEmpty) {
        if (unitMatchesSearch && widget.activeFilter != 'bookmarked') {
          visibleUnits.add({
            'unit': unit,
            'matchingTopics': <StudyTopic>[],
            'isUnitComplete': isUnitComplete,
            'unitDoneCount': isUnitComplete ? 1 : 0,
            'unitTotalCount': 1,
          });
        }
        continue;
      }

      final matchingTopics = unit.topics.where((t) {
        if (widget.activeFilter == 'bookmarked' && !t.bookmarked) return false;
        if (widget.activeFilter == 'progress' && t.completed) return false;
        return _topicMatchesSearch(unit, t, widget.searchQuery);
      }).toList();

      if (matchingTopics.isNotEmpty ||
          (unitMatchesSearch && widget.activeFilter != 'bookmarked')) {
        visibleUnits.add({
          'unit': unit,
          'matchingTopics': matchingTopics,
          'isUnitComplete': isUnitComplete,
          'unitDoneCount': unitDoneCount,
          'unitTotalCount': unitTotalCount,
        });
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Section Header: Title + subtle muted count + icon-only Grid/List toggle
        Row(
          children: [
            Text(
              'Syllabus Units',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.3,
                color: theme.colorScheme.onSurface,
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${visibleUnits.length} of ${widget.subject.units.length}',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                fontFeatures: const [FontFeature.tabularFigures()],
                color: subtextColor,
              ),
            ),
            const Spacer(),
            if (widget.onToggleViewMode != null)
              Container(
                height: 30,
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: lineBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _buildViewModeButton(
                      key: const Key('study_view_grid_button'),
                      tooltip: 'Grid view',
                      icon: HugeIcons.strokeRoundedGridView,
                      selected: widget.isGridMode,
                      onTap: () => widget.onToggleViewMode!(true),
                      activeColor: primaryColor,
                      inactiveColor: subtextColor,
                    ),
                    _buildViewModeButton(
                      key: const Key('study_view_list_button'),
                      tooltip: 'List view',
                      icon: HugeIcons.strokeRoundedLeftToRightListBullet,
                      selected: !widget.isGridMode,
                      onTap: () => widget.onToggleViewMode!(false),
                      activeColor: primaryColor,
                      inactiveColor: subtextColor,
                    ),
                  ],
                ),
              ),
          ],
        ),

        const SizedBox(height: 10),

        if (widget.isLoading)
          widget.isGridMode
              ? Column(
                  children: List.generate(
                    2,
                    (_) => const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: Row(
                        children: [
                          Expanded(
                            child: AcedexSkeleton(
                              child: AcedexSkeletonBox(
                                height: 126,
                                borderRadius: 18,
                              ),
                            ),
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: AcedexSkeleton(
                              child: AcedexSkeletonBox(
                                height: 126,
                                borderRadius: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : Column(
                  children: List.generate(
                    3,
                    (_) => const Padding(
                      padding: EdgeInsets.only(bottom: 10),
                      child: AcedexSkeleton(
                        child: AcedexSkeletonBox(height: 58, borderRadius: 16),
                      ),
                    ),
                  ),
                )
        else if (visibleUnits.isEmpty)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: lineBorder),
            ),
            child: Column(
              children: [
                HugeIcon(
                  icon: HugeIcons.strokeRoundedSearch01,
                  color: subtextColor,
                  size: 24,
                ),
                const SizedBox(height: 10),
                Text(
                  'No matching units',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 12),
                AcedexBounceable(
                  onTap: widget.onResetFilters,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: primaryColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Text(
                      'Reset filter',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          )
        else if (widget.isGridMode)
          _buildUnitsGrid(
            context: context,
            visibleUnits: visibleUnits,
            isDark: isDark,
            primaryColor: primaryColor,
            successColor: successColor,
            surfaceColor: surfaceColor,
            lineBorder: lineBorder,
            subtextColor: subtextColor,
          )
        else
          // Clean single-surface grouped list separated by thin dividers (no box soup)
          Container(
            decoration: BoxDecoration(
              color: surfaceColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: lineBorder),
            ),
            child: Column(
              children: List.generate(visibleUnits.length, (index) {
                final item = visibleUnits[index];
                final unit = item['unit'] as StudyUnit;
                final matchingTopics =
                    item['matchingTopics'] as List<StudyTopic>;
                final isUnitComplete = item['isUnitComplete'] as bool;
                final unitDoneCount = item['unitDoneCount'] as int;
                final unitTotalCount = item['unitTotalCount'] as int;

                final isExpanded =
                    widget.searchQuery.isNotEmpty ||
                        widget.activeFilter == 'bookmarked'
                    ? true
                    : unit.expanded;

                return Column(
                  children: [
                    // Primary Unit Row
                    InkWell(
                      onTap: () => widget.onToggleUnitExpand(unit.id),
                      borderRadius: BorderRadius.vertical(
                        top: index == 0
                            ? const Radius.circular(18)
                            : Radius.zero,
                        bottom: index == visibleUnits.length - 1 && !isExpanded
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
                            // Compact leading Unit Index matching M1 badge
                            AcedexCodeBadge(
                              code: unit.code,
                              isCompleted: isUnitComplete,
                            ),

                            const SizedBox(width: 12),

                            // Unit Title + Muted "15 Qs" Metadata
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    unit.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: -0.15,
                                      height: 1.25,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    _formatUnitMeta(
                                      unit,
                                      unitDoneCount,
                                      unitTotalCount,
                                    ),
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w500,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: subtextColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            const SizedBox(width: 8),

                            // Single Completion Check Circle
                            Tooltip(
                              message: isUnitComplete
                                  ? 'Completed'
                                  : 'Mark unit complete',
                              child: Semantics(
                                button: true,
                                label: isUnitComplete
                                    ? '${unit.code} completed'
                                    : 'Mark ${unit.code} complete',
                                child: AcedexBounceable(
                                  onTap: () => widget.onToggleUnitComplete
                                      ?.call(unit.id),
                                  child: Container(
                                    width: 24,
                                    height: 24,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isUnitComplete
                                          ? primaryColor
                                          : Colors.transparent,
                                      border: Border.all(
                                        color: isUnitComplete
                                            ? primaryColor
                                            : subtextColor.withValues(
                                                alpha: 0.7,
                                              ),
                                        width: 1.6,
                                      ),
                                    ),
                                    alignment: Alignment.center,
                                    child: isUnitComplete
                                        ? const Icon(
                                            Icons.check_rounded,
                                            size: 14,
                                            color: Colors.white,
                                          )
                                        : null,
                                  ),
                                ),
                              ),
                            ),

                            const SizedBox(width: 8),

                            // Expand Chevron
                            AnimatedRotation(
                              turns: isExpanded ? 0.5 : 0.0,
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              child: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                size: 19,
                                color: subtextColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    // Expanded Detail Section (Single-surface divider separation)
                    AnimatedSize(
                      duration: const Duration(milliseconds: 240),
                      curve: Curves.easeOutCubic,
                      child: isExpanded
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Divider(
                                  height: 1,
                                  thickness: 1,
                                  indent: 14,
                                  endIndent: 14,
                                  color: lineBorder,
                                ),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(
                                    14,
                                    10,
                                    14,
                                    12,
                                  ),
                                  child: isUnitComplete
                                      ? _buildUnlockedAssessmentBar(
                                          context: context,
                                          unit: unit,
                                          primaryColor: primaryColor,
                                          successColor: successColor,
                                          raisedBg: raisedBg,
                                          lineBorder: lineBorder,
                                          subtextColor: subtextColor,
                                        )
                                      : _buildIncompleteActionsRow(
                                          context: context,
                                          unit: unit,
                                          primaryColor: primaryColor,
                                          raisedBg: raisedBg,
                                          lineBorder: lineBorder,
                                        ),
                                ),

                                if (matchingTopics.isNotEmpty)
                                  ...matchingTopics.map((topic) {
                                    final isLoadingNotes =
                                        _loadingNotesTopicId == topic.id;

                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        border: Border(
                                          top: BorderSide(
                                            color: lineBorder,
                                            width: 0.8,
                                          ),
                                        ),
                                      ),
                                      child: Row(
                                        children: [
                                          AcedexBounceable(
                                            onTap: () => widget
                                                .onToggleTopicComplete(
                                                  topic.id,
                                                ),
                                            child: Container(
                                              width: 20,
                                              height: 20,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: topic.completed
                                                    ? primaryColor
                                                    : Colors.transparent,
                                                border: Border.all(
                                                  color: topic.completed
                                                      ? primaryColor
                                                      : subtextColor,
                                                  width: 1.5,
                                                ),
                                              ),
                                              alignment: Alignment.center,
                                              child: topic.completed
                                                  ? const Icon(
                                                      Icons.check_rounded,
                                                      size: 13,
                                                      color: Colors.white,
                                                    )
                                                  : null,
                                            ),
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  '${topic.code} · ${topic.title}',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: topic.completed
                                                        ? subtextColor
                                                        : theme
                                                              .colorScheme
                                                              .onSurface,
                                                    decoration: topic.completed
                                                        ? TextDecoration
                                                              .lineThrough
                                                        : null,
                                                  ),
                                                ),
                                                Text(
                                                  '${topic.duration} · ${topic.questionCount} Qs',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    color: subtextColor,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          if (widget.showNotesButton)
                                            AcedexBounceable(
                                              onTap: () =>
                                                  _handleNotesTap(topic.id),
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 4,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: raisedBg,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: lineBorder,
                                                  ),
                                                ),
                                                child: isLoadingNotes
                                                    ? AcedexDotsLoader(
                                                        color: primaryColor,
                                                        dotSize: 3,
                                                        gap: 2,
                                                      )
                                                    : Text(
                                                        'Notes',
                                                        style: TextStyle(
                                                          fontSize: 10.5,
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          color: theme
                                                              .colorScheme
                                                              .onSurface,
                                                        ),
                                                      ),
                                              ),
                                            ),
                                        ],
                                      ),
                                    );
                                  }),
                              ],
                            )
                          : const SizedBox.shrink(),
                    ),

                    if (index < visibleUnits.length - 1)
                      Divider(
                        height: 1,
                        thickness: 1,
                        color: lineBorder,
                      ),
                  ],
                );
              }),
            ),
          ),
      ],
    );
  }

  Widget _buildViewModeButton({
    required Key key,
    required String tooltip,
    required List<List<dynamic>> icon,
    required bool selected,
    required VoidCallback onTap,
    required Color activeColor,
    required Color inactiveColor,
  }) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        selected: selected,
        label: tooltip,
        child: GestureDetector(
          key: key,
          behavior: HitTestBehavior.opaque,
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: 28,
            height: 23,
            decoration: BoxDecoration(
              color: selected
                  ? activeColor.withValues(alpha: 0.14)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(7),
            ),
            alignment: Alignment.center,
            child: HugeIcon(
              icon: icon,
              size: 13.5,
              color: selected ? activeColor : inactiveColor,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUnitsGrid({
    required BuildContext context,
    required List<Map<String, dynamic>> visibleUnits,
    required bool isDark,
    required Color primaryColor,
    required Color successColor,
    required Color surfaceColor,
    required Color lineBorder,
    required Color subtextColor,
  }) {
    final firstIncompleteIdx = visibleUnits.indexWhere(
      (entry) => !(entry['isUnitComplete'] as bool),
    );
    final rows = <Widget>[];

    for (var i = 0; i < visibleUnits.length; i += 2) {
      final left = visibleUnits[i];
      final hasRight = i + 1 < visibleUnits.length;
      final right = hasRight ? visibleUnits[i + 1] : null;

      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _buildGridUnitCard(
                  context: context,
                  item: left,
                  isUpNext: i == firstIncompleteIdx,
                  isDark: isDark,
                  primaryColor: primaryColor,
                  successColor: successColor,
                  surfaceColor: surfaceColor,
                  lineBorder: lineBorder,
                  subtextColor: subtextColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: hasRight
                    ? _buildGridUnitCard(
                        context: context,
                        item: right!,
                        isUpNext: (i + 1) == firstIncompleteIdx,
                        isDark: isDark,
                        primaryColor: primaryColor,
                        successColor: successColor,
                        surfaceColor: surfaceColor,
                        lineBorder: lineBorder,
                        subtextColor: subtextColor,
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      );
      if (i + 2 < visibleUnits.length) {
        rows.add(const SizedBox(height: 10));
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }

  Widget _buildGridUnitCard({
    required BuildContext context,
    required Map<String, dynamic> item,
    required bool isUpNext,
    required bool isDark,
    required Color primaryColor,
    required Color successColor,
    required Color surfaceColor,
    required Color lineBorder,
    required Color subtextColor,
  }) {
    final theme = Theme.of(context);
    final unit = item['unit'] as StudyUnit;
    final matchingTopics = item['matchingTopics'] as List<StudyTopic>;
    final isUnitComplete = item['isUnitComplete'] as bool;
    final unitDoneCount = item['unitDoneCount'] as int;
    final unitTotalCount = item['unitTotalCount'] as int;

    final subjectAccent = widget.subject.color;
    final barColor = isUnitComplete
        ? primaryColor
        : (isUpNext ? subjectAccent : subjectAccent.withValues(alpha: 0.72));
    final progressFactor = isUnitComplete
        ? 1.0
        : (unit.topics.isNotEmpty && unitTotalCount > 0
            ? (unitDoneCount / unitTotalCount).clamp(0.0, 1.0)
            : (isUpNext ? 0.16 : 0.0));
    final cardBorder = isUpNext
        ? primaryColor.withValues(alpha: isDark ? 0.50 : 0.38)
        : lineBorder;
    final trackColor = isDark
        ? AppColors.darkMutedSurface
        : AppColors.lightMutedSurface;

    return AcedexBounceable(
      scaleFactor: 0.96,
      onTap: () {
        UnitActionSheet.show(
          context,
          unit: unit,
          subject: widget.subject,
          matchingTopics: matchingTopics,
          initialCompleted: isUnitComplete,
          showNotesButton: widget.showNotesButton,
          onToggleUnitComplete: widget.onToggleUnitComplete,
          onToggleTopicComplete: widget.onToggleTopicComplete,
          onOpenNotes: widget.onOpenNotes,
          onOpenQuickNotes: () => _openQuickNotesForUnit(unit),
          onUnlockUnitAssessment: widget.onUnlockUnitAssessment,
          onTakeUnitAssessment: widget.onTakeUnitAssessment,
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: cardBorder, width: 1),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 11),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      AcedexCodeBadge(
                        code: unit.code,
                        isCompleted: isUnitComplete,
                      ),
                      Tooltip(
                        message:
                            isUnitComplete ? 'Completed' : 'Mark unit complete',
                        child: Semantics(
                          button: true,
                          label: isUnitComplete
                              ? '${unit.code} completed'
                              : 'Mark ${unit.code} complete',
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () =>
                                widget.onToggleUnitComplete?.call(unit.id),
                            child: Padding(
                              padding: const EdgeInsets.all(2),
                              child: Container(
                                width: 22,
                                height: 22,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isUnitComplete
                                      ? primaryColor
                                      : Colors.transparent,
                                  border: Border.all(
                                    color: isUnitComplete
                                        ? primaryColor
                                        : subtextColor.withValues(alpha: 0.65),
                                    width: 1.5,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: isUnitComplete
                                    ? const Icon(
                                        Icons.check_rounded,
                                        size: 13,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    unit.title,
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                      height: 1.24,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    unit.assessmentScore != null
                        ? '${_formatUnitMeta(unit, unitDoneCount, unitTotalCount)} · ${unit.assessmentScore}/15'
                        : _formatUnitMeta(unit, unitDoneCount, unitTotalCount),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: unit.assessmentScore != null
                          ? successColor
                          : subtextColor,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              height: 3.5,
              color: trackColor,
              alignment: Alignment.centerLeft,
              child: TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 480),
                curve: Curves.easeOutCubic,
                tween: Tween<double>(begin: 0.0, end: progressFactor),
                builder: (context, factor, _) {
                  return FractionallySizedBox(
                    widthFactor: factor,
                    child: Container(color: barColor),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUnlockedAssessmentBar({
    required BuildContext context,
    required StudyUnit unit,
    required Color primaryColor,
    required Color successColor,
    required Color raisedBg,
    required Color lineBorder,
    required Color subtextColor,
  }) {
    final theme = Theme.of(context);
    return Row(
      children: [
        HugeIcon(
          icon: HugeIcons.strokeRoundedAward01,
          color: primaryColor,
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Unit Assessment',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              Text(
                unit.assessmentScore != null
                    ? '${unit.assessmentScore}/15 score'
                    : '15 Qs',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: unit.assessmentScore != null
                      ? successColor
                      : subtextColor,
                ),
              ),
            ],
          ),
        ),
        Tooltip(
          message: 'Quick Notes',
          child: Semantics(
            button: true,
            label: 'Quick Notes',
            child: AcedexBounceable(
              onTap: () => _openQuickNotesForUnit(unit),
              child: Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: raisedBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: lineBorder),
                ),
                alignment: Alignment.center,
                child: HugeIcon(
                  icon: HugeIcons.strokeRoundedNote01,
                  color: theme.colorScheme.onSurface,
                  size: 14,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        ValueListenableBuilder<Set<String>>(
          valueListenable: EconomyService.instance.unlockedAssessmentUnitsNotifier,
          builder: (context, unlockedCodes, _) {
            final resolvedCode = unit
                .resolvedUnitCode(widget.subject.subjectCode)
                .toUpperCase()
                .trim();
            final isAssessmentUnlocked =
                unit.assessmentScore != null ||
                unlockedCodes.contains(resolvedCode);

            return AcedexBounceable(
              onTap: () {
                if (!isAssessmentUnlocked) {
                  _handleUnlockAssessmentTap(unit);
                } else {
                  _handleUnitAssessmentTap(unit);
                }
              },
              child: Container(
                height: 32,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: primaryColor,
                  borderRadius: BorderRadius.circular(999),
                ),
                alignment: Alignment.center,
                child: _loadingUnitAssessmentId == unit.id
                    ? const AcedexDotsLoader(
                        color: Colors.white,
                        dotSize: 3.5,
                        gap: 2.5,
                      )
                    : !isAssessmentUnlocked
                    ? const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          HugeIcon(
                            icon: HugeIcons.strokeRoundedLockKey,
                            color: Colors.white,
                            size: 13,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Unlock',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        unit.assessmentScore != null
                            ? 'Retake'
                            : 'Take Assessment',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildIncompleteActionsRow({
    required BuildContext context,
    required StudyUnit unit,
    required Color primaryColor,
    required Color raisedBg,
    required Color lineBorder,
  }) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: AcedexBounceable(
            onTap: () => _openQuickNotesForUnit(unit),
            child: Container(
              height: 34,
              decoration: BoxDecoration(
                color: raisedBg,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: lineBorder),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  HugeIcon(
                    icon: HugeIcons.strokeRoundedBookOpen01,
                    color: theme.colorScheme.onSurface,
                    size: 13.5,
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      'Quick Notes',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: AcedexBounceable(
            onTap: () => widget.onToggleUnitComplete?.call(unit.id),
            child: Container(
              height: 34,
              decoration: BoxDecoration(
                color: primaryColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: primaryColor.withValues(alpha: 0.28),
                ),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_rounded, color: primaryColor, size: 15),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      'Complete Unit',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: primaryColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
