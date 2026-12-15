import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../models/ai_study_models.dart';

/// Phase 0: Welcome Overview for ACEDEX Cross-Grade Topic Study Program.
class AiWelcomeView extends StatelessWidget {
  final UserProfile? user;
  final bool canGenerateToday;
  final bool requiresAd;
  final VoidCallback onStartCalibration;

  const AiWelcomeView({
    super.key,
    required this.user,
    required this.canGenerateToday,
    required this.requiresAd,
    required this.onStartCalibration,
  });

  @override
  Widget build(BuildContext context) {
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

    final streamName = AiStudyPresets.streamDisplayLabel(user?.stream);
    final gradeNum = user?.grade ?? 12;

    const highlights = [
      (HugeIcons.strokeRoundedBook02, 'Exact textbook page citations'),
      (HugeIcons.strokeRoundedTarget01, 'Prioritizes weak subjects'),
      (HugeIcons.strokeRoundedLayers01, 'Tracks topic mastery'),
    ];

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.only(
        left: 16,
        right: 16,
        top: MediaQuery.paddingOf(context).top + 16,
        bottom: 132,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Minimal Editorial Header
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: raised,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: line),
                ),
                padding: const EdgeInsets.all(7),
                child: AcedexLogo(size: 30, color: accentText),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Grade $gradeNum • $streamName',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: subtext,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Master Ethiopian Subjects by Connected Topics',
            style: TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              height: 1.18,
              color: theme.colorScheme.onSurface,
            ),
          ),

          const SizedBox(height: 18),

          // 2. Concise 2-Up Approach Comparison
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: line),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        HugeIcon(
                          icon: HugeIcons.strokeRoundedBookOpen01,
                          color: subtext,
                          size: 18,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Study Tab',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Grade by grade',
                          style: TextStyle(fontSize: 12, color: subtext),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: accentSoft,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: accent.withValues(alpha: 0.45)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        HugeIcon(
                          icon: HugeIcons.strokeRoundedAiBrain01,
                          color: accentText,
                          size: 18,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'AI Program',
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: theme.colorScheme.onSurface,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'By topic (G9–12)',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: accentText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // 3. Single Grouped Feature List
          Container(
            decoration: BoxDecoration(
              color: surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: line),
            ),
            child: Column(
              children: List.generate(highlights.length, (idx) {
                final item = highlights[idx];
                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      child: Row(
                        children: [
                          HugeIcon(
                            icon: item.$1,
                            color: accentText,
                            size: 18,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item.$2,
                              style: TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (idx < highlights.length - 1)
                      Divider(
                        height: 1,
                        thickness: 1,
                        indent: 44,
                        color: line,
                      ),
                  ],
                );
              }),
            ),
          ),

          const SizedBox(height: 22),

          // 4. Primary CTA
          AcedexButton(
            label: 'Generate Study Program',
            size: AcedexButtonSize.lg,
            leadingIcon: HugeIcon(
              icon: HugeIcons.strokeRoundedAiSparkles,
              color: onAccent,
              size: 18,
            ),
            trailingIcon: HugeIcon(
              icon: HugeIcons.strokeRoundedArrowRight01,
              color: onAccent,
              size: 18,
            ),
            onPressed: onStartCalibration,
          ),

          const SizedBox(height: 10),

          Text(
            requiresAd ? '1 ad · once daily' : 'Once daily',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: subtext,
            ),
          ),
        ],
      ),
    );
  }
}
