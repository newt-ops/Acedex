import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/ui.dart';
import '../models/profile_models.dart';

/// Compact Interactive Disclosure for Registered Exam Subjects
///
/// Clearly differentiated from data rows by an inline subject preview and
/// smooth expansion revealing the exam timetable.
class RegisteredSubjectsCard extends StatefulWidget {
  final String stream;

  const RegisteredSubjectsCard({
    super.key,
    required this.stream,
  });

  @override
  State<RegisteredSubjectsCard> createState() => _RegisteredSubjectsCardState();
}

class _RegisteredSubjectsCardState extends State<RegisteredSubjectsCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surfaceColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    final subjects = ProfileData.subjectsByStream[widget.stream] ??
        ProfileData.subjectsByStream['Natural Science']!;

    final previewText = subjects.length > 2
        ? '${subjects[0].name}, ${subjects[1].name} +${subjects.length - 2}'
        : subjects.map((s) => s.name).join(', ');

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: lineColor),
      ),
      child: Column(
        children: [
          Semantics(
            label: 'Toggle registered subjects schedule',
            button: true,
            child: AcedexBounceable(
              onTap: () => setState(() => _isExpanded = !_isExpanded),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                child: Row(
                  children: [
                    HugeIcon(
                      icon: HugeIcons.strokeRoundedBookOpen01,
                      color: theme.colorScheme.onSurface,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Subjects (${subjects.length})',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          if (!_isExpanded) ...[
                            const SizedBox(height: 1),
                            Text(
                              previewText,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w500,
                                color: subtextColor,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                    AnimatedRotation(
                      turns: _isExpanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 240),
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedArrowDown01,
                        color: subtextColor,
                        size: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: _isExpanded
                ? Column(
                    children: [
                      for (final s in subjects) ...[
                        Divider(height: 1, indent: 14, endIndent: 14, color: lineColor),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.name,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 1),
                                  Text(
                                    '${s.code} • ${s.date}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: subtextColor,
                                    ),
                                  ),
                                ],
                              ),
                              Text(
                                s.duration,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: subtextColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
    );
  }
}
