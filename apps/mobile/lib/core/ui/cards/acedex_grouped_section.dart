import 'package:flutter/material.dart';
import '../../theme/app_colors.dart';

/// Unified iOS-style grouped settings card with automatic 1px hairline dividers.
class AcedexGroupedSection extends StatelessWidget {
  final String? title;
  final List<Widget> children;
  final double borderRadius;

  const AcedexGroupedSection({
    super.key,
    this.title,
    required this.children,
    this.borderRadius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surfaceColor = AppColors.cardBackground(context);

    final spacedChildren = <Widget>[];
    for (var i = 0; i < children.length; i++) {
      if (i > 0) {
        spacedChildren.add(Divider(height: 1, color: lineColor));
      }
      spacedChildren.add(children[i]);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (title != null && title!.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 8),
            child: Text(
              title!,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        Container(
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(color: lineColor),
          ),
          child: Column(children: spacedChildren),
        ),
      ],
    );
  }
}
