import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';
import '../../../core/ui/feedback/acedex_dialog.dart';
import '../../../core/ui/inputs/acedex_checkbox.dart';
import '../models/dashboard_data.dart';
import 'add_study_plan_sheet.dart';

/// Today's Study Plan (Section 3)
///
/// Clean single-row task cards inspired by native daily task trackers:
/// - Header with dynamic progress badge, thin 3px progress bar, optional
///   active challenge shortcut pill, and "+ Add" button
/// - Each row: flush left 3px subject accent bar + soft-tinted subject monogram
///   square + task title / muted subject + muted tabular duration + right-edge
///   [AcedexCheckbox] + quiet delete icon button
class StudyPlanSection extends StatefulWidget {
  final List<StudyTaskItem> tasks;
  final ValueChanged<String> onToggleTask;
  final void Function(String title, String subject, String duration) onAddTask;
  final ValueChanged<String>? onDeleteTask;
  final ValueChanged<StudyTaskItem>? onAddStudyPlan;
  final String? activeChallengeLabel;
  final VoidCallback? onOpenChallenge;

  const StudyPlanSection({
    super.key,
    required this.tasks,
    required this.onToggleTask,
    required this.onAddTask,
    this.onDeleteTask,
    this.onAddStudyPlan,
    this.activeChallengeLabel,
    this.onOpenChallenge,
  });

  @override
  State<StudyPlanSection> createState() => _StudyPlanSectionState();
}

class _StudyPlanSectionState extends State<StudyPlanSection> {
  void _openAddModal() {
    AddStudyPlanSheet.show(
      context,
      onSave: (task) {
        if (widget.onAddStudyPlan != null) {
          widget.onAddStudyPlan!(task);
        } else {
          widget.onAddTask(task.title, task.subject, task.duration);
        }
      },
    );
  }

  String _subjectCode(String subject) {
    final trimmed = subject.trim();
    if (trimmed.isEmpty) return 'St';
    if (trimmed.length == 1) return trimmed.toUpperCase();
    return '${trimmed[0].toUpperCase()}${trimmed[1].toLowerCase()}';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final primaryColor =
        isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentTextColor =
        isDark ? AppColors.accentTextDark : AppColors.accentLight;
    final surfaceColor = AppColors.cardBackground(context);
    final mutedBg = AppColors.mutedSurface(context);
    final lineBorder = AppColors.border(context);
    final textColor = AppColors.primaryText(context);
    final subtextColor = AppColors.secondaryText(context);

    final completedCount = widget.tasks.where((t) => t.completed).length;
    final totalCount = widget.tasks.length;
    final progress = totalCount > 0 ? completedCount / totalCount : 0.0;
    final firstUncheckedIdx = widget.tasks.indexWhere((t) => !t.completed);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Header row: title + optional challenge shortcut + "+ Add"
        Row(
          children: [
            Expanded(
              child: Text(
                "Today's Study Plan",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: textColor,
                ),
              ),
            ),

            if (widget.activeChallengeLabel != null &&
                widget.onOpenChallenge != null) ...[
              const SizedBox(width: 6),
              Tooltip(
                message: 'Open Challenge Calendar',
                child: AcedexBounceable(
                  key: const Key('home_challenge_shortcut_pill'),
                  onTap: widget.onOpenChallenge!,
                  child: Container(
                    height: 28,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: surfaceColor,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: lineBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        HugeIcon(
                          icon: HugeIcons.strokeRoundedCalendar03,
                          size: 12,
                          color: accentTextColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          widget.activeChallengeLabel!,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: textColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],

            const SizedBox(width: 6),

            AcedexBounceable(
              onTap: _openAddModal,
              child: Container(
                height: 28,
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: lineBorder),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add_rounded, size: 14, color: textColor),
                    const SizedBox(width: 3),
                    Text(
                      'Add',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: textColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),

        if (totalCount > 0) ...[
          const SizedBox(height: 9),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 3.5,
              color: mutedBg,
              alignment: Alignment.centerLeft,
              child: TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 480),
                curve: Curves.easeOutCubic,
                tween: Tween<double>(begin: 0.0, end: progress),
                builder: (context, value, _) {
                  return FractionallySizedBox(
                    widthFactor: value,
                    child: Container(color: primaryColor),
                  );
                },
              ),
            ),
          ),
        ],

        const SizedBox(height: 11),

        // Empty state
        if (widget.tasks.isEmpty)
          AcedexBounceable(
            scaleFactor: 0.985,
            onTap: _openAddModal,
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
              decoration: BoxDecoration(
                color: surfaceColor,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: lineBorder),
              ),
              child: Column(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.accentSoftDark
                          : AppColors.accentSoftLight,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: HugeIcon(
                      icon: HugeIcons.strokeRoundedCalendar03,
                      color: accentTextColor,
                      size: 18,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'No tasks yet',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 32,
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: primaryColor,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.add_rounded, size: 14, color: Colors.white),
                        SizedBox(width: 4),
                        Text(
                          'Add task',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: widget.tasks.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final task = widget.tasks[index];
              final isUpNext = !task.completed && index == firstUncheckedIdx;
              final subjectColor = getSubjectColor(task.subject);
              final stripeColor = task.completed
                  ? lineBorder
                  : (isUpNext ? primaryColor : subjectColor);
              final badgeColor =
                  task.completed ? subtextColor : subjectColor;
              final rowBg = isUpNext
                  ? (isDark
                      ? primaryColor.withValues(alpha: 0.08)
                      : primaryColor.withValues(alpha: 0.035))
                  : surfaceColor;
              final rowBorder = isUpNext
                  ? primaryColor.withValues(alpha: isDark ? 0.45 : 0.35)
                  : lineBorder;

              return AcedexBounceable(
                scaleFactor: 0.985,
                onTap: () => widget.onToggleTask(task.id),
                child: Container(
                  decoration: BoxDecoration(
                    color: rowBg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: rowBorder, width: 1),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Flush 3.5px left accent stripe
                        Container(
                          width: 3.5,
                          color: stripeColor,
                        ),

                        // Main single-row content
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(11, 11, 8, 11),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                // Soft-tinted subject monogram square
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: badgeColor.withValues(
                                      alpha: task.completed
                                          ? (isDark ? 0.12 : 0.08)
                                          : (isDark ? 0.18 : 0.11),
                                    ),
                                    borderRadius: BorderRadius.circular(11),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    _subjectCode(task.subject),
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.3,
                                      color: badgeColor,
                                    ),
                                  ),
                                ),

                                const SizedBox(width: 11),

                                // Title + quiet single subject line
                                Expanded(
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        task.title,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w700,
                                          letterSpacing: -0.2,
                                          height: 1.2,
                                          color: task.completed
                                              ? subtextColor
                                              : textColor,
                                          decoration: task.completed
                                              ? TextDecoration.lineThrough
                                              : TextDecoration.none,
                                          decorationColor: subtextColor,
                                        ),
                                      ),
                                      const SizedBox(height: 2.5),
                                      Text(
                                        task.subject,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w500,
                                          color: subtextColor,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),

                                const SizedBox(width: 8),

                                // Muted tabular duration (no bordered pill)
                                Text(
                                  task.duration,
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: subtextColor,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),

                                const SizedBox(width: 10),

                                // Right-edge tactile checkbox
                                AcedexCheckbox(
                                  value: task.completed,
                                  onChanged: (_) =>
                                      widget.onToggleTask(task.id),
                                  size: 22,
                                  semanticLabel: task.completed
                                      ? 'Mark ${task.title} incomplete'
                                      : 'Mark ${task.title} complete',
                                ),

                                // Quiet delete icon button
                                if (widget.onDeleteTask != null) ...[
                                  const SizedBox(width: 2),
                                  Tooltip(
                                    message: 'Delete task',
                                    child: Semantics(
                                      button: true,
                                      label: 'Delete ${task.title}',
                                      child: AcedexBounceable(
                                        onTap: () async {
                                          final confirmed =
                                              await showAcedexConfirmDialog(
                                            context,
                                            title: 'Delete Task',
                                            message:
                                                'Are you sure you want to remove "${task.title}" from today\'s plan?',
                                            confirmLabel: 'Delete',
                                            cancelLabel: 'Keep',
                                            isDestructive: true,
                                            icon: const HugeIcon(
                                              icon: HugeIcons
                                                  .strokeRoundedDelete02,
                                              color: Color(0xFFEF4444),
                                              size: 22,
                                            ),
                                          );
                                          if (confirmed == true &&
                                              context.mounted) {
                                            widget.onDeleteTask!(task.id);
                                          }
                                        },
                                        child: Container(
                                          width: 28,
                                          height: 28,
                                          alignment: Alignment.center,
                                          child: HugeIcon(
                                            icon:
                                                HugeIcons.strokeRoundedDelete02,
                                            size: 14,
                                            color: subtextColor.withValues(
                                              alpha: 0.62,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }
}
