part of '../ai_topic_workspace_view.dart';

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
                AcedexIconTile(
                  size: 34,
                  iconSize: 17,
                  icon: AiStudyPresets.iconForSubjectCode(summary.subjectCode),
                  iconColor: isComplete ? successColor : accentText,
                  backgroundColor: isComplete
                      ? successColor.withValues(alpha: 0.16)
                      : accentSoft,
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
            AcedexIconTile(
              size: 34,
              iconSize: 17,
              icon: AiStudyPresets.iconForSubjectCode(summary.subjectCode),
              iconColor: isComplete ? successColor : accentText,
              backgroundColor: isComplete
                  ? successColor.withValues(alpha: 0.16)
                  : accentSoft,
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

  List<String> _splitScannableTopicLines(String rawText) {
    final trimmed = rawText.trim();
    if (!trimmed.contains(';')) return [trimmed];
    return trimmed
        .split(RegExp(r';\s+(?![^$]*\$)'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .map((s) => '${s[0].toUpperCase()}${s.substring(1)}')
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final successColor = isDark ? AppColors.darkSuccess : AppColors.success;
    final totalSteps = module.sequence.length;
    final doneSteps = module.completedSteps.length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: module.isCompleted
                ? successColor.withValues(alpha: 0.45)
                : line,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Compact Uniform Collapsed Card Header (M badge, title, muted progress, chevron)
            InkWell(
              onTap: onOpenDetail,
              borderRadius: isTopicsExpanded
                  ? const BorderRadius.vertical(top: Radius.circular(16))
                  : BorderRadius.circular(16),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        module.isCompleted
                            ? AcedexIconTile(
                                size: 34,
                                iconSize: 15,
                                icon: HugeIcons.strokeRoundedTick02,
                                iconColor: successColor,
                                backgroundColor:
                                    successColor.withValues(alpha: 0.16),
                              )
                            : AcedexCodeBadge(
                                code: 'M${module.moduleNumber}',
                                fontSize: 12,
                              ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              AcedexMathText(
                                module.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  height: 1.28,
                                  letterSpacing: -0.15,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                '$doneSteps/$totalSteps topics',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: module.isCompleted
                                      ? successColor
                                      : subtext,
                                ),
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
                    const SizedBox(height: 9),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        height: 3.5,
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
                  ],
                ),
              ),
            ),

            // Expanded Topic Checklist + Compact Reference Metadata Footer
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              child: isTopicsExpanded && module.sequence.isNotEmpty
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Divider(height: 1, thickness: 1, color: line),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ...module.sequence.map((step) {
                                final isDone = module.completedSteps
                                    .contains(step.stepNumber);
                                final lines =
                                    _splitScannableTopicLines(step.text);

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
                                      horizontal: 2,
                                      vertical: 7,
                                    ),
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        SizedBox(
                                          width: 22,
                                          child: isDone
                                              ? Icon(
                                                  Icons.check_circle_rounded,
                                                  size: 16,
                                                  color: successColor,
                                                )
                                              : Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                    top: 1,
                                                  ),
                                                  child: Text(
                                                    '${step.stepNumber}.',
                                                    style: TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      fontFeatures: const [
                                                        FontFeature
                                                            .tabularFigures(),
                                                      ],
                                                      color: subtext,
                                                    ),
                                                  ),
                                                ),
                                        ),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              for (int idx = 0;
                                                  idx < lines.length;
                                                  idx++) ...[
                                                if (idx > 0)
                                                  const SizedBox(height: 3),
                                                AcedexMathText(
                                                  lines[idx],
                                                  highlightLeadingColonTerm:
                                                      true,
                                                  boldLeadingPhrase: true,
                                                  lineThrough: isDone,
                                                  style: TextStyle(
                                                    fontSize: 12.5,
                                                    fontWeight: FontWeight.w500,
                                                    height: 1.4,
                                                    color: isDone
                                                        ? subtext
                                                        : theme.colorScheme
                                                            .onSurface,
                                                    decorationColor: subtext,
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
                              if (module.references.isNotEmpty) ...[
                                Padding(
                                  padding: const EdgeInsets.only(
                                    top: 6,
                                    bottom: 6,
                                  ),
                                  child: Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: line,
                                  ),
                                ),
                                Wrap(
                                  spacing: 10,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      'Refs:',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: subtext,
                                      ),
                                    ),
                                    ...module.references.take(4).map((ref) {
                                      final canOpen = ref.hasQuickNotes &&
                                          onOpenQuickNotes != null;
                                      return GestureDetector(
                                        onTap: canOpen
                                            ? () => onOpenQuickNotes!(ref)
                                            : null,
                                        child: Text(
                                          ref.shortChipLabel,
                                          style: TextStyle(
                                            fontSize: 11,
                                            fontWeight: canOpen
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                            color: ref.isUnitCompleted
                                                ? successColor
                                                : (canOpen
                                                    ? accentText
                                                    : subtext),
                                            decoration: canOpen
                                                ? TextDecoration.underline
                                                : null,
                                            decorationColor: accentText
                                                .withValues(alpha: 0.45),
                                          ),
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ],
                            ],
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
