import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acedex/core/storage/auth_storage.dart';
import 'package:acedex/core/theme/app_theme.dart';
import 'package:acedex/core/ui/ui.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('AcedexCheckbox toggles value and invokes callback', (tester) async {
    var checked = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, setState) {
              return Center(
                child: AcedexCheckbox(
                  value: checked,
                  label: 'Agree',
                  onChanged: (v) => setState(() => checked = v),
                ),
              );
            },
          ),
        ),
      ),
    );

    expect(find.text('Agree'), findsOneWidget);
    await tester.tap(find.text('Agree'));
    await tester.pumpAndSettle();
    expect(checked, isTrue);
  });

  testWidgets('DailyStreakOverlay runs Flagora choreography, odometer, and Continue burst',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const DailyStreakOverlay(
          currentStreak: 3,
          coinsAwarded: 5,
          weekDays: [false, false, false, false, true, true, true],
        ),
      ),
    );

    await tester.pump(const Duration(milliseconds: 1200));
    expect(find.byType(StreakFlameAnimation), findsOneWidget);
    expect(find.byType(StreakBurstOverlay), findsOneWidget);
    expect(find.text('DAY STREAK!'), findsOneWidget);
    expect(find.byKey(const Key('odometer_from')), findsOneWidget);
    expect(find.byKey(const Key('odometer_to')), findsOneWidget);
    expect(find.text('3-Day Streak'), findsOneWidget);
    expect(find.text('+5 AC'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);

    await tester.tap(find.text('Continue'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Streak Active!'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 600));
  });

  test('shouldPromptDailyReminder respects enabled and Never ask again flags', () async {
    const phone = '+251911000111';
    expect(await AuthStorage.instance.shouldPromptDailyReminder(phone), isTrue);

    await AuthStorage.instance.setNeverAskReminder(phone, true);
    expect(await AuthStorage.instance.shouldPromptDailyReminder(phone), isFalse);

    await AuthStorage.instance.setNeverAskReminder(phone, false);
    expect(await AuthStorage.instance.shouldPromptDailyReminder(phone), isTrue);

    await AuthStorage.instance.setDailyReminder(enabled: true, hour: 19, minute: 30);
    expect(await AuthStorage.instance.shouldPromptDailyReminder(phone), isFalse);
  });

  test('recordOfflineDailyStreak increments consecutive days and builds 7-day strip', () async {
    const userKey = 'usr_offline_streak_1';
    final d1 = await AuthStorage.instance.recordOfflineDailyStreak(userKey, '2026-12-20');
    expect(d1.currentStreak, 1);
    expect(d1.weekDays.last, isTrue);

    final d2 = await AuthStorage.instance.recordOfflineDailyStreak(userKey, '2026-12-21');
    expect(d2.currentStreak, 2);
    expect(d2.weekDays[5], isTrue);
    expect(d2.weekDays[6], isTrue);

    // Same day does not double increment
    final d2Repeat = await AuthStorage.instance.recordOfflineDailyStreak(userKey, '2026-12-21');
    expect(d2Repeat.currentStreak, 2);
  });
}
