import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/economy/economy.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';
import '../../../core/ui/badges/acedex_code_badge.dart';
import '../../../core/ui/progress/acedex_dots_loader.dart';
import '../models/study_models.dart';

/// Focused zero-glow bottom sheet opened when tapping a unit card in Grid mode.
///
/// Updates completion and unlock states immediately in place so students can
/// mark a unit complete and unlock/launch its 15-question assessment seamlessly.
class UnitActionSheet extends StatefulWidget {
  final StudyUnit unit;
  final SubjectCurriculum subject;
  final List<StudyTopic> matchingTopics;
  final bool initialCompleted;
  final bool showNotesButton;
  final ValueChanged<String>? onToggleUnitComplete;
  final ValueChanged<String> onToggleTopicComplete;
  final ValueChanged<String> onOpenNotes;
  final VoidCallback onOpenQuickNotes;
  final FutureOr<void> Function(StudyUnit)? onUnlockUnitAssessment;
  final FutureOr<void> Function(StudyUnit)? onTakeUnitAssessment;

  const UnitActionSheet({
    super.key,
    required this.unit,
    required this.subject,
    required this.matchingTopics,
    required this.initialCompleted,
    required this.showNotesButton,
    this.onToggleUnitComplete,
    required this.onToggleTopicComplete,
    required this.onOpenNotes,
    required this.onOpenQuickNotes,
    this.onUnlockUnitAssessment,
    this.onTakeUnitAssessment,
  });

  static Future<void> show(
    BuildContext context, {
    required StudyUnit unit,
    required SubjectCurriculum subject,
    required List<StudyTopic> matchingTopics,
    required bool initialCompleted,
    required bool showNotesButton,
    ValueChanged<String>? onToggleUnitComplete,
    required ValueChanged<String> onToggleTopicComplete,
    required ValueChanged<String> onOpenNotes,
    required VoidCallback onOpenQuickNotes,
    FutureOr<void> Function(StudyUnit)? onUnlockUnitAssessment,
    FutureOr<void> Function(StudyUnit)? onTakeUnitAssessment,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UnitActionSheet(
        unit: unit,
        subject: subject,
        matchingTopics: matchingTopics,
        initialCompleted: initialCompleted,
        showNotesButton: showNotesButton,
        onToggleUnitComplete: onToggleUnitComplete,
        onToggleTopicComplete: onToggleTopicComplete,
        onOpenNotes: onOpenNotes,
        onOpenQuickNotes: onOpenQuickNotes,
        onUnlockUnitAssessment: onUnlockUnitAssessment,
        onTakeUnitAssessment: onTakeUnitAssessment,
      ),
    );
  }

  @override
  State<UnitActionSheet> createState() => _UnitActionSheetState();
}

class _UnitActionSheetState extends State<UnitActionSheet> {
  late bool _isCompleted;
  late List<StudyTopic> _topics;
  bool _isLoadingAssessment = false;
  String? _loadingNotesTopicId;

  @override
  void initState() {
    super.initState();
    _isCompleted = widget.initialCompleted;
    _topics = List<StudyTopic>.from(widget.matchingTopics);
  }

  String _formatQuestionCount() {
    final qMatch = RegExp(
      r'(\d+)\s*Questions?',
      caseSensitive: false,
    ).firstMatch(widget.unit.examWeight);
    return qMatch != null ? '${qMatch.group(1)} Qs' : '15 Qs';
  }

  void _toggleComplete() {
    setState(() {
      _isCompleted = !_isCompleted;
      if (_topics.isNotEmpty) {
        _topics =
            _topics.map((t) => t.copyWith(completed: _isCompleted)).toList();
      }
    });
    widget.onToggleUnitComplete?.call(widget.unit.id);
  }

  void _toggleTopic(String topicId) {
    setState(() {
      _topics = _topics
          .map((t) => t.id == topicId ? t.copyWith(completed: !t.completed) : t)
          .toList();
    });
    widget.onToggleTopicComplete(topicId);
  }

  Future<void> _handleAssessmentAction({required bool isUnlocked}) async {
    if (_isLoadingAssessment) return;
    setState(() => _isLoadingAssessment = true);
    try {
      if (!isUnlocked) {
        if (widget.onUnlockUnitAssessment != null) {
          await widget.onUnlockUnitAssessment!(widget.unit);
        } else {
          await widget.onTakeUnitAssessment?.call(widget.unit);
        }
      } else {
        await widget.onTakeUnitAssessment?.call(widget.unit);
      }
    } finally {
      if (mounted) {
        setState(() => _isLoadingAssessment = false);
      }
    }
  }

  void _handleTopicNotes(String topicId) {
    if (_loadingNotesTopicId != null) return;
    setState(() => _loadingNotesTopicId = topicId);
    Future.delayed(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      setState(() => _loadingNotesTopicId = null);
      Navigator.of(context).pop();
      widget.onOpenNotes(topicId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final primaryColor =
        isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentTextColor =
        isDark ? AppColors.accentTextDark : AppColors.accentLight;
    final successColor = isDark ? AppColors.darkSuccess : AppColors.success;
    final surfaceColor = AppColors.cardBackground(context);
    final mutedBg = AppColors.mutedSurface(context);
    final lineBorder = AppColors.border(context);
    final textColor = AppColors.primaryText(context);
    final subtextColor = AppColors.secondaryText(context);

    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final qsLabel = _formatQuestionCount();

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        border: Border(top: BorderSide(color: lineBorder)),
      ),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.78,
          ),
          child: SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(18, 10, 18, bottomInset > 0 ? 14 : 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Handle bar
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: lineBorder,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                // Header row: Code badge + Unit title + Completion toggle
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AcedexCodeBadge(
                      code: widget.unit.code,
                      isCompleted: _isCompleted,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.unit.title,
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.35,
                              height: 1.22,
                              color: textColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            widget.unit.assessmentScore != null
                                ? '${widget.subject.name} · $qsLabel · ${widget.unit.assessmentScore}/15'
                                : '${widget.subject.name} · $qsLabel',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: widget.unit.assessmentScore != null
                                  ? successColor
                                  : subtextColor,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Semantics(
                      button: true,
                      label: _isCompleted
                          ? '${widget.unit.code} completed'
                          : 'Mark ${widget.unit.code} complete',
                      child: AcedexBounceable(
                        onTap: _toggleComplete,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: _isCompleted
                                ? primaryColor
                                : Colors.transparent,
                            border: Border.all(
                              color: _isCompleted
                                  ? primaryColor
                                  : subtextColor.withValues(alpha: 0.7),
                              width: 1.7,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: _isCompleted
                              ? const Icon(
                                  Icons.check_rounded,
                                  size: 16,
                                  color: Colors.white,
                                )
                              : null,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 18),

                // Primary Action Section
                AnimatedSize(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: _isCompleted
                      ? Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: mutedBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: lineBorder),
                          ),
                          child: Row(
                            children: [
                              HugeIcon(
                                icon: HugeIcons.strokeRoundedAward01,
                                color: accentTextColor,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Unit Assessment',
                                      style: TextStyle(
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w700,
                                        color: textColor,
                                      ),
                                    ),
                                    Text(
                                      widget.unit.assessmentScore != null
                                          ? '${widget.unit.assessmentScore}/15 score'
                                          : qsLabel,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w600,
                                        color:
                                            widget.unit.assessmentScore != null
                                                ? successColor
                                                : subtextColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Tooltip(
                                message: 'Quick Notes',
                                child: AcedexBounceable(
                                  onTap: () {
                                    Navigator.of(context).pop();
                                    widget.onOpenQuickNotes();
                                  },
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: surfaceColor,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: lineBorder),
                                    ),
                                    alignment: Alignment.center,
                                    child: HugeIcon(
                                      icon: HugeIcons.strokeRoundedNote01,
                                      color: textColor,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ValueListenableBuilder<Set<String>>(
                                valueListenable: EconomyService
                                    .instance.unlockedAssessmentUnitsNotifier,
                                builder: (context, unlockedCodes, _) {
                                  final resolvedCode = widget.unit
                                      .resolvedUnitCode(
                                        widget.subject.subjectCode,
                                      )
                                      .toUpperCase()
                                      .trim();
                                  final isUnlocked =
                                      widget.unit.assessmentScore != null ||
                                          unlockedCodes.contains(resolvedCode);

                                  return AcedexBounceable(
                                    onTap: () => _handleAssessmentAction(
                                      isUnlocked: isUnlocked,
                                    ),
                                    child: Container(
                                      height: 36,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                      decoration: BoxDecoration(
                                        color: primaryColor,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      alignment: Alignment.center,
                                      child: _isLoadingAssessment
                                          ? const AcedexDotsLoader(
                                              color: Colors.white,
                                              dotSize: 3.5,
                                              gap: 2.5,
                                            )
                                          : !isUnlocked
                                              ? const Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    HugeIcon(
                                                      icon: HugeIcons
                                                          .strokeRoundedLockKey,
                                                      color: Colors.white,
                                                      size: 13.5,
                                                    ),
                                                    SizedBox(width: 5),
                                                    Text(
                                                      'Unlock',
                                                      style: TextStyle(
                                                        fontSize: 12,
                                                        fontWeight:
                                                            FontWeight.w700,
                                                        color: Colors.white,
                                                      ),
                                                    ),
                                                  ],
                                                )
                                              : Text(
                                                  widget.unit.assessmentScore !=
                                                          null
                                                      ? 'Retake'
                                                      : 'Take Assessment',
                                                  style: const TextStyle(
                                                    fontSize: 12,
                                                    fontWeight: FontWeight.w700,
                                                    color: Colors.white,
                                                  ),
                                                ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        )
                      : Row(
                          children: [
                            Expanded(
                              child: AcedexBounceable(
                                onTap: () {
                                  Navigator.of(context).pop();
                                  widget.onOpenQuickNotes();
                                },
                                child: Container(
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: mutedBg,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: lineBorder),
                                  ),
                                  alignment: Alignment.center,
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      HugeIcon(
                                        icon: HugeIcons.strokeRoundedBookOpen01,
                                        color: textColor,
                                        size: 16,
                                      ),
                                      const SizedBox(width: 7),
                                      Text(
                                        'Quick Notes',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: textColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: AcedexBounceable(
                                onTap: _toggleComplete,
                                child: Container(
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: primaryColor,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  alignment: Alignment.center,
                                  child: const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(
                                        Icons.check_rounded,
                                        color: Colors.white,
                                        size: 17,
                                      ),
                                      SizedBox(width: 6),
                                      Text(
                                        'Complete Unit',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w700,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                ),

                // Topics list (when unit includes sub-topics)
                if (_topics.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  Divider(height: 1, thickness: 1, color: lineBorder),
                  const SizedBox(height: 8),
                  ..._topics.map((topic) {
                    final loadingNotes = _loadingNotesTopicId == topic.id;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 7),
                      child: Row(
                        children: [
                          AcedexBounceable(
                            onTap: () => _toggleTopic(topic.id),
                            child: Container(
                              width: 22,
                              height: 22,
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
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '${topic.code} · ${topic.title}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: topic.completed
                                        ? subtextColor
                                        : textColor,
                                    decoration: topic.completed
                                        ? TextDecoration.lineThrough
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
                              onTap: () => _handleTopicNotes(topic.id),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: mutedBg,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: lineBorder),
                                ),
                                child: loadingNotes
                                    ? AcedexDotsLoader(
                                        color: accentTextColor,
                                        dotSize: 3,
                                        gap: 2,
                                      )
                                    : Text(
                                        'Notes',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: textColor,
                                        ),
                                      ),
                              ),
                            ),
                        ],
                      ),
                    );
                  }),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
