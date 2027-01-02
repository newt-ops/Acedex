import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:solar_icons/solar_icons.dart';
import 'package:acedex/core/economy/economy.dart';
import 'package:acedex/core/theme/app_theme.dart';
import 'package:acedex/features/achievements/models/achievement_models.dart';
import 'package:acedex/features/achievements/screens/achievements_screen.dart';

void main() {
  const sampleData = AchievementsResponse(
    level: LevelProgressData(
      level: 1,
      title: 'Starter',
      totalXp: 30,
      xpIntoLevel: 30,
      xpForNextLevel: 100,
      progressPct: 30,
    ),
    claimableCount: 1,
    items: [
      AchievementItem(
        key: 'time_60m',
        category: 'time',
        title: 'First Hour',
        target: 60,
        current: 41,
        progressPct: 68,
        coinReward: 10,
        xpReward: 15,
        unlocked: false,
        claimed: false,
      ),
      AchievementItem(
        key: 'units_1',
        category: 'units',
        title: 'First Step',
        target: 1,
        current: 1,
        progressPct: 100,
        coinReward: 10,
        xpReward: 15,
        unlocked: true,
        claimed: false,
      ),
      AchievementItem(
        key: 'streak_7',
        category: 'streak',
        title: 'Week Warrior',
        target: 7,
        current: 7,
        progressPct: 100,
        coinReward: 25,
        xpReward: 30,
        unlocked: true,
        claimed: true,
      ),
    ],
  );

  setUp(() {
    EconomyService.instance.coinBalanceNotifier.value = 25;
  });

  testWidgets('renders hero, AC pill, filters, and hybrid achievement states',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const AchievementsScreen(initialData: sampleData),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Achievements'), findsOneWidget);
    expect(find.text('25'), findsOneWidget);
    expect(find.text('AC'), findsOneWidget);
    expect(find.text('Starter'), findsOneWidget);
    expect(find.text('30 XP'), findsOneWidget);
    expect(find.text('30 / 100 XP'), findsOneWidget);
    expect(find.text('First Hour'), findsOneWidget);
    expect(find.text('First Step'), findsOneWidget);
    expect(find.text('Claimed'), findsOneWidget);

    // Hybrid icons: in-progress uses HugeIcon stroke, ready/claimed use Solar Bold
    expect(
      find.byWidgetPredicate(
        (w) => w is HugeIcon && w.icon == HugeIcons.strokeRoundedClock01,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is Icon && w.icon == SolarIconsBold.bookBookmark,
      ),
      findsOneWidget,
    );
    expect(
      find.byWidgetPredicate(
        (w) => w is Icon && w.icon == SolarIconsBold.fire,
      ),
      findsOneWidget,
    );
  });

  testWidgets('tapping an achievement opens centered interactive modal card',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: const AchievementsScreen(initialData: sampleData),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('First Hour'));
    await tester.pumpAndSettle();

    expect(find.text('In Progress'), findsOneWidget);
    expect(find.text('19m remaining'), findsOneWidget);
    expect(find.text('Ace Coins'), findsOneWidget);
    expect(find.text('Mastery XP'), findsOneWidget);
    expect(find.text('Continue Studying'), findsOneWidget);

    await tester.tap(find.text('Continue Studying'));
    await tester.pumpAndSettle();

    expect(find.text('Continue Studying'), findsNothing);

    // Ready-to-claim modal
    await tester.tap(find.text('First Step'));
    await tester.pumpAndSettle();

    expect(find.text('Ready to Claim'), findsOneWidget);
    expect(find.text('Claim Reward (+10 AC)'), findsOneWidget);
  });
}
