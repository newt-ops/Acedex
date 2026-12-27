import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';
import '../models/study_models.dart';

/// Horizontal Subject Switcher Rail with subject-tinted icons and flush 3.5px progress bars.
class SubjectPillRailAndSearch extends StatelessWidget {
  final List<SubjectCurriculum> subjects;
  final String activeSubjectId;
  final ValueChanged<String> onSelectSubject;

  // Kept optional for backwards compatibility with callers/tests.
  final String activeFilter;
  final ValueChanged<String>? onFilterChanged;
  final int bookmarkedCount;

  const SubjectPillRailAndSearch({
    super.key,
    required this.subjects,
    required this.activeSubjectId,
    required this.onSelectSubject,
    this.activeFilter = 'all',
    this.onFilterChanged,
    this.bookmarkedCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final primaryColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final surfaceColor =
        isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final lineBorder = isDark ? AppColors.darkLine : AppColors.lightLine;
    final subtextColor =
        isDark ? AppColors.darkSubtext : AppColors.lightSubtext;

    return SizedBox(
      height: 92,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: subjects.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final subject = subjects[index];
          final isActive = subject.id == activeSubjectId;

          final totalUnits = subject.units.length;
          final doneUnits = subject.units.where((u) => u.isCompleted).length;

          return AcedexBounceable(
            onTap: () => onSelectSubject(subject.id),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: 132,
              decoration: BoxDecoration(
                color: isActive ? primaryColor : surfaceColor,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isActive ? primaryColor : lineBorder,
                  width: 1.0,
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Container(
                                width: 30,
                                height: 30,
                                decoration: BoxDecoration(
                                  color: isActive
                                      ? Colors.white.withValues(alpha: 0.20)
                                      : subject.color.withValues(
                                          alpha: isDark ? 0.20 : 0.12,
                                        ),
                                  borderRadius: BorderRadius.circular(9),
                                ),
                                alignment: Alignment.center,
                                child: HugeIcon(
                                  icon: subject.iconData,
                                  color:
                                      isActive ? Colors.white : subject.color,
                                  size: 15,
                                ),
                              ),
                              if (totalUnits > 0)
                                Text(
                                  '$doneUnits/$totalUnits',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: isActive
                                        ? Colors.white.withValues(alpha: 0.88)
                                        : subtextColor,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                          Text(
                            subject.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.2,
                              color: isActive
                                  ? Colors.white
                                  : theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    height: 3.5,
                    color: isActive
                        ? Colors.white.withValues(alpha: 0.24)
                        : (isDark
                            ? AppColors.darkMutedSurface
                            : AppColors.lightMutedSurface),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: (subject.mastery / 100).clamp(0.0, 1.0),
                      child: Container(
                        color: isActive ? Colors.white : subject.color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
