import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acedex/core/models/user_profile.dart';
import 'package:acedex/core/storage/auth_storage.dart';
import 'package:acedex/core/theme/app_theme.dart';
import 'package:acedex/features/challenges/models/challenge_models.dart';
import 'package:acedex/features/challenges/screens/challenge_calendar_screen.dart';
import 'package:acedex/features/challenges/services/challenge_service.dart';
import 'package:acedex/features/challenges/widgets/active_challenge_card.dart';

void main() {
  const reminderChannel = MethodChannel('com.aymen.acedex/reminders');
  const testUser = UserProfile(
    id: 'usr_chg_1',
    acedexId: 'ACX-26-7700',
    displayName: 'Dawit Bekele',
    phone: '+251911223355',
    grade: 12,
    stream: 'natural',
    role: 'student',
    status: 'active',
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ChallengeService.instance.challengesNotifier.value = const [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(reminderChannel, (call) async {
      switch (call.method) {
        case 'hasPermission':
        case 'requestPermission':
        case 'scheduleDailyReminder':
        case 'syncChallengeReminderMeta':
        case 'setSilentBypassEnabled':
          return true;
        case 'getReliabilityStatus':
          return {
            'notificationsEnabled': true,
            'exactAlarmsAllowed': true,
            'batteryUnrestricted': true,
            'dndAccessGranted': false,
            'silentBypassEnabled': false,
          };
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(reminderChannel, null);
  });

  test('StudyChallenge date and progress math works accurately', () {
    final start = DateTime(2026, 12, 20);
    final challenge = StudyChallenge(
      id: 'c1',
      title: '30-Day Math Grind',
      totalDays: 30,
      startDateKey: StudyChallenge.formatDateKey(start),
      days: const [
        ChallengeDayEntry(
          dayNumber: 1,
          dateKey: '2026-12-20',
          completed: true,
        ),
        ChallengeDayEntry(
          dayNumber: 2,
          dateKey: '2026-12-21',
          completed: true,
        ),
      ],
    );

    expect(challenge.currentDayNumber(DateTime(2026, 12, 22)), 3);
    expect(challenge.isFutureDay(4, DateTime(2026, 12, 22)), isTrue);
    expect(challenge.isFutureDay(2, DateTime(2026, 12, 22)), isFalse);
    expect(challenge.isPastDay(2, DateTime(2026, 12, 22)), isTrue);
    expect(challenge.isPastDay(3, DateTime(2026, 12, 22)), isFalse);
    expect(challenge.isMissedDay(2, DateTime(2026, 12, 22)), isFalse);
    expect(challenge.isMissedDay(1, DateTime(2026, 12, 22)), isFalse);
    expect(challenge.missedDaysCount(DateTime(2026, 12, 23)), 1);
    expect(challenge.isMissedDay(3, DateTime(2026, 12, 23)), isTrue);
    expect(challenge.completedDaysCount, 2);
    expect(challenge.lastCompletedDateKey, '2026-12-21');
  });

  testWidgets(
      'ChallengeCalendarScreen walks through 4-step onboarding, allows battery, and checks off Day 1',
      (tester) async {
    var batteryAllowed = false;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(reminderChannel, (call) async {
      switch (call.method) {
        case 'hasPermission':
        case 'requestPermission':
        case 'scheduleDailyReminder':
        case 'syncChallengeReminderMeta':
        case 'setSilentBypassEnabled':
          return true;
        case 'requestBatteryUnrestricted':
          batteryAllowed = true;
          return true;
        case 'getReliabilityStatus':
          return {
            'notificationsEnabled': true,
            'exactAlarmsAllowed': true,
            'batteryUnrestricted': batteryAllowed,
            'dndAccessGranted': false,
            'silentBypassEnabled': false,
          };
      }
      return null;
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ChallengeCalendarScreen(user: testUser),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('No challenge yet'), findsOneWidget);
    await tester.tap(find.byKey(const Key('challenge_empty_create_btn')));
    await tester.pumpAndSettle();

    // Step 1: Title
    await tester.enterText(
      find.byKey(const Key('challenge_title_input')),
      'Physics Sprint',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('challenge_next_button')));
    await tester.pumpAndSettle();

    // Step 2: Duration
    await tester.tap(find.byKey(const Key('challenge_preset_60')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('challenge_next_button')));
    await tester.pumpAndSettle();

    // Step 3: Daily tasks
    await tester.enterText(
      find.byKey(const Key('challenge_task_input')),
      'Solve 20 questions',
    );
    await tester.pump();
    await tester.tap(find.byKey(const Key('challenge_next_button')));
    await tester.pumpAndSettle();

    // Step 4: Reminder + Unrestricted Battery
    expect(find.text('Unrestricted battery'), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('battery_unrestricted_row')),
        matching: find.text('Allow'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Allowed'), findsNWidgets(2));

    await tester.tap(find.byKey(const Key('challenge_save_button')));
    await tester.pumpAndSettle();

    // Success modal pops cleanly with Continue button
    expect(find.byKey(const Key('challenge_started_modal')), findsOneWidget);
    expect(find.text('Challenge Started'), findsOneWidget);
    await tester.tap(find.byKey(const Key('challenge_started_continue_btn')));
    await tester.pumpAndSettle();

    expect(find.text('Physics Sprint'), findsOneWidget);
    expect(find.text('Day 1 / 60'), findsOneWidget);
    expect(find.byKey(const Key('challenge_day_tile_1')), findsOneWidget);

    await tester.tap(find.byKey(const Key('challenge_day_tile_1')));
    await tester.pumpAndSettle();

    expect(find.text('Solve 20 questions'), findsOneWidget);
    await tester.enterText(
      find.byKey(const Key('daily_card_note_input')),
      'Finished kinematics problems',
    );
    await tester.tap(find.byKey(const Key('daily_card_save_button')));
    await tester.pumpAndSettle();

    final active = ChallengeService.instance.activeChallenge;
    expect(active, isNotNull);
    expect(active!.totalDays, 60);
    expect(active.completedDaysCount, 1);
    expect(active.entryForDay(1).note, 'Finished kinematics problems');
    await tester.pump(const Duration(seconds: 4));
  });

  testWidgets('ActiveChallengeCard renders empty and active states cleanly',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ActiveChallengeCard(
            challenge: null,
            onOpen: () {},
            onCreate: () {},
          ),
        ),
      ),
    );
    expect(find.text('30 / 60 / 90-Day Challenge'), findsOneWidget);

    final active = StudyChallenge(
      id: 'c2',
      title: 'EUEE Grind',
      totalDays: 60,
      startDateKey: StudyChallenge.todayKey(),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ActiveChallengeCard(
            challenge: active,
            onOpen: () {},
            onCreate: () {},
          ),
        ),
      ),
    );
    expect(find.text('EUEE Grind'), findsOneWidget);
    expect(find.text('Day 1/60'), findsOneWidget);
  });

  testWidgets('Missed past day renders read-only and cannot be marked via service or sheet',
      (tester) async {
    final threeDaysAgo = DateTime.now().subtract(const Duration(days: 2));
    final pastChallenge = StudyChallenge(
      id: 'c_past',
      title: 'Past Lock Test',
      totalDays: 30,
      startDateKey: StudyChallenge.formatDateKey(threeDaysAgo),
      days: [
        ChallengeDayEntry(
          dayNumber: 1,
          dateKey: StudyChallenge.formatDateKey(threeDaysAgo),
          completed: true,
        ),
        // Day 2 missed!
      ],
    );
    await AuthStorage.instance.saveChallenges(
      'usr_chg_1',
      [pastChallenge.toJson()],
    );
    ChallengeService.instance.challengesNotifier.value = [pastChallenge];

    // Service refuses to retroactively mark Day 2
    final afterAttempt = await ChallengeService.instance.upsertDay(
      challengeId: 'c_past',
      dayNumber: 2,
      completed: true,
      userKey: 'usr_chg_1',
    );
    expect(afterAttempt!.entryForDay(2).completed, isFalse);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const ChallengeCalendarScreen(user: testUser),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Missed'), findsWidgets);
    await tester.tap(find.byKey(const Key('challenge_day_tile_2')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('daily_card_missed_badge')), findsOneWidget);
    expect(find.byKey(const Key('daily_card_close_button')), findsOneWidget);
    expect(find.byKey(const Key('daily_card_save_button')), findsNothing);
    expect(find.byKey(const Key('daily_card_complete_checkbox')), findsNothing);

    await tester.tap(find.byKey(const Key('daily_card_close_button')));
    await tester.pumpAndSettle();
  });
}
