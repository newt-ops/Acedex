import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/economy/economy.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';
import '../../../core/ui/feedback/acedex_skeleton.dart';
import '../../../core/ui/progress/acedex_dots_loader.dart';
import '../models/study_models.dart';
import 'unit_quick_notes_sheet.dart';

/// Single-surface grouped Syllabus Unit rows with clean expand-in-place assessment & notes.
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
    final primaryColor = theme.colorScheme.primary;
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
        // Section Header: Title + subtle muted count
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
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
          ],
        ),

        const SizedBox(height: 10),

        if (widget.isLoading)
          Column(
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
                            // Compact leading Unit Index
                            Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: isUnitComplete
                                    ? primaryColor.withValues(alpha: 0.14)
                                    : raisedBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isUnitComplete
                                      ? primaryColor.withValues(alpha: 0.35)
                                      : lineBorder,
                                ),
                              ),
                              alignment: Alignment.center,
                              child: Text(
                                unit.code,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.2,
                                  color: isUnitComplete
                                      ? primaryColor
                                      : theme.colorScheme.onSurface,
                                ),
                              ),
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
