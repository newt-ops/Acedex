import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/animations/bounceable.dart';
import '../models/learning_models.dart';

/// Minimalist 3-card Next-Best-Action strip for Home.
/// Zero glow, crisp hairline border, icon + code + 1-word action.
class NextActionStrip extends StatelessWidget {
  final List<NextBestActionItem> actions;
  final ValueChanged<NextBestActionItem>? onTapAction;

  const NextActionStrip({
    super.key,
    required this.actions,
    this.onTapAction,
  });

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final errorColor = isDark ? AppColors.darkError : AppColors.error;

    return Row(
      children: [
        for (int i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: AcedexBounceable(
              onTap: onTapAction != null ? () => onTapAction!(actions[i]) : null,
              child: Semantics(
                button: true,
                label: '${actions[i].actionLabel} ${actions[i].unitCode}',
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: actions[i].kind == 'recovery'
                          ? errorColor.withValues(alpha: 0.45)
                          : line,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          HugeIcon(
                            icon: _iconForKind(actions[i].kind),
                            color: actions[i].kind == 'recovery'
                                ? errorColor
                                : accent,
                            size: 16,
                          ),
                          const Spacer(),
                          if (actions[i].masteryScore > 0)
                            Text(
                              '${actions[i].masteryScore}%',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                fontFeatures: const [FontFeature.tabularFigures()],
                                color: subtext,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        actions[i].actionLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        actions[i].unitCode,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: subtext,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  List<List<dynamic>> _iconForKind(String kind) {
    switch (kind) {
      case 'recovery':
        return HugeIcons.strokeRoundedRefresh;
      case 'review':
        return HugeIcons.strokeRoundedClock01;
      case 'weak':
        return HugeIcons.strokeRoundedTarget02;
      default:
        return HugeIcons.strokeRoundedPlayCircle;
    }
  }
}
