import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/ui/ui.dart';
import '../models/progress_models.dart';

/// Card 3: 28-Day Study Consistency Heatmap (4×7 Forest Emerald Intensity Grid)
class ConsistencyHeatmapCard extends StatefulWidget {
  final List<HeatmapDay> days;
  final int currentStreak;
  final int longestStreak;

  const ConsistencyHeatmapCard({
    super.key,
    required this.days,
    this.currentStreak = 0,
    this.longestStreak = 0,
  });

  @override
  State<ConsistencyHeatmapCard> createState() => _ConsistencyHeatmapCardState();
}

class _ConsistencyHeatmapCardState extends State<ConsistencyHeatmapCard> {
  late int _selectedIdx;

  @override
  void initState() {
    super.initState();
    _selectedIdx = widget.days.isEmpty ? 0 : widget.days.length - 1;
  }

  @override
  void didUpdateWidget(covariant ConsistencyHeatmapCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.days.length != widget.days.length) {
      _selectedIdx = widget.days.isEmpty ? 0 : widget.days.length - 1;
    }
  }

  Color _getHeatColor(int level, bool isDark) {
    if (isDark) {
      switch (level) {
        case 1:
          return const Color(0xFF102419);
        case 2:
          return const Color(0xFF123F27);
        case 3:
          return const Color(0xFF0A663B);
        case 4:
          return AppColors.darkAccentText;
        case 0:
        default:
          return AppColors.darkRaised;
      }
    } else {
      switch (level) {
        case 1:
          return const Color(0xFFD9EBDD);
        case 2:
          return const Color(0xFF8CCAA1);
        case 3:
          return const Color(0xFF2C965E);
        case 4:
          return AppColors.emerald;
        case 0:
        default:
          return AppColors.lightMutedSurface;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.accentDark : AppColors.accentLight;
    final subtextColor = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final lineColor = isDark ? AppColors.darkLine : AppColors.lightLine;
    final surfaceColor = isDark ? AppColors.darkSurface : AppColors.lightSurface;

    final selectedDay = widget.days.isEmpty
        ? const HeatmapDay(date: 'Today', hours: 0, acc: 0, level: 0)
        : widget.days[_selectedIdx.clamp(0, widget.days.length - 1)];

    final String selectedInfoText;
    if (selectedDay.minutes > 0 || selectedDay.hours > 0) {
      final durationText = selectedDay.hours >= 0.1
          ? '${selectedDay.hours.toStringAsFixed(1)}h'
          : '${selectedDay.minutes}m';
      selectedInfoText = selectedDay.qs > 0
          ? '${selectedDay.date} · $durationText · ${selectedDay.acc}%'
          : '${selectedDay.date} · $durationText';
    } else {
      selectedInfoText = '${selectedDay.date} · 0m';
    }

    final weekdays = widget.days.length >= 7
        ? widget.days.take(7).map((d) => d.weekdayShort).toList()
        : const ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

    return Container(
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: lineColor),
      ),
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header: Title + Inline Streak Readout (Zero pill soup)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '28-Day Consistency',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.25,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      selectedInfoText,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: subtextColor,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${widget.currentStreak}d Streak',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: widget.currentStreak > 0 ? accentColor : subtextColor,
                    ),
                  ),
                  Text(
                    ' · ',
                    style: TextStyle(fontSize: 11.5, color: subtextColor),
                  ),
                  Text(
                    'Best ${widget.longestStreak}d',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: subtextColor,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Weekday Micro Labels
          Row(
            children: [
              for (final w in weekdays)
                Expanded(
                  child: Center(
                    child: Text(
                      w,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        color: subtextColor,
                      ),
                    ),
                  ),
                ),
            ],
          ),

          const SizedBox(height: 6),

          // 4x7 Heatmap Grid
          GridView.builder(
            padding: EdgeInsets.zero,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 7,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
              childAspectRatio: 1.0,
            ),
            itemCount: widget.days.length,
            itemBuilder: (context, idx) {
              final day = widget.days[idx];
              final isSelected = idx == _selectedIdx;
              final cellColor = _getHeatColor(day.level, isDark);

              return AcedexBounceable(
                onTap: () {
                  setState(() => _selectedIdx = idx);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  decoration: BoxDecoration(
                    color: cellColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isSelected
                          ? theme.colorScheme.onSurface
                          : (day.level == 0
                              ? lineColor
                              : lineColor.withValues(alpha: 0.4)),
                      width: isSelected ? 1.8 : 1.0,
                    ),
                  ),
                ),
              );
            },
          ),

          const SizedBox(height: 10),

          // Intensity Legend Strip
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Less',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: subtextColor,
                    ),
                  ),
                  const SizedBox(width: 4),
                  for (int lvl = 0; lvl <= 4; lvl++) ...[
                    Container(
                      width: 9,
                      height: 9,
                      margin: const EdgeInsets.symmetric(horizontal: 1.5),
                      decoration: BoxDecoration(
                        color: _getHeatColor(lvl, isDark),
                        borderRadius: BorderRadius.circular(2.5),
                        border: lvl == 0
                            ? Border.all(color: lineColor, width: 0.8)
                            : null,
                      ),
                    ),
                  ],
                  const SizedBox(width: 4),
                  Text(
                    'More',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: subtextColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}
