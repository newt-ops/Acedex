import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:acedex/core/theme/app_colors.dart';
import 'package:acedex/core/theme/app_theme.dart';
import 'package:acedex/core/ui/display/acedex_metric_card.dart';
import 'package:acedex/features/home/widgets/curriculum_bento_grid.dart';

void main() {
  testWidgets(
      'CurriculumBentoGrid renders 4 unified AcedexMetricCards with no fake accuracy delta',
      (tester) async {
    bool toggled = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: CurriculumBentoGrid(
              unitsMastered: 18,
              totalUnits: 120,
              accuracyPercentage: 84.5,
              focusMinutes: 45,
              focusGoalMinutes: 60,
              standingIsAllTime: false,
              standingXp: 120,
              onToggleStanding: () => toggled = true,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AcedexMetricCard), findsNWidgets(4));
    expect(find.byType(MiniSparkline), findsNWidgets(3));
    expect(find.text('18 / 120'), findsOneWidget);
    expect(find.text('84.5%'), findsOneWidget);
    expect(find.text('+2.8%'), findsNothing);
    expect(find.text('45 / 60m'), findsOneWidget);
    expect(find.text('Top 5%'), findsOneWidget);
    expect(find.text('120 XP'), findsOneWidget);

    await tester.tap(find.text('Top 5%'));
    await tester.pumpAndSettle();
    expect(toggled, isTrue);
  });

  testWidgets('CurriculumBentoGrid shows real delta and dark mode accents',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: CurriculumBentoGrid(
              unitsMastered: 0,
              totalUnits: 120,
              accuracyPercentage: 72.0,
              accuracyDeltaPct: 3.4,
              focusMinutes: 60,
              focusGoalMinutes: 60,
              standingIsAllTime: true,
              standingXp: 450,
              onToggleStanding: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('+3.4%'), findsOneWidget);
    expect(find.text('Top 3%'), findsOneWidget);
    expect(find.text('450 XP'), findsOneWidget);

    // Goal hit flips Daily Focus card accent to emerald
    final focusCard = tester.widget<AcedexMetricCard>(
      find.byWidgetPredicate(
        (w) => w is AcedexMetricCard && w.label == 'Daily Focus',
      ),
    );
    expect(focusCard.accentColor, AppColors.accentTextDark);
  });
}
