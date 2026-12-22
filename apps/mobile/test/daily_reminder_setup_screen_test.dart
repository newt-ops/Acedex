import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acedex/core/models/user_profile.dart';
import 'package:acedex/core/storage/auth_storage.dart';
import 'package:acedex/core/theme/app_theme.dart';
import 'package:acedex/features/reminders/screens/daily_reminder_setup_screen.dart';

void main() {
  const channel = MethodChannel('com.aymen.acedex/reminders');
  late bool nativeHasPermission;
  late bool grantOnRequest;
  late List<MethodCall> calls;

  const dummyUser = UserProfile(
    id: 'usr_rem_1',
    acedexId: 'ACX-26-5500',
    displayName: 'Abel Tesfaye',
    phone: '+251911223344',
    grade: 12,
    stream: 'natural',
    gender: 'male',
    role: 'student',
    status: 'active',
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    nativeHasPermission = false;
    grantOnRequest = true;
    calls = <MethodCall>[];

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      switch (call.method) {
        case 'hasPermission':
          return nativeHasPermission;
        case 'requestPermission':
          if (grantOnRequest) {
            nativeHasPermission = true;
          }
          return nativeHasPermission;
        case 'scheduleDailyReminder':
        case 'showWelcomeNotification':
        case 'cancelDailyReminder':
        case 'openNotificationSettings':
          return true;
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets(
      'shows Allow when unpermitted, morphs to Add reminder on grant, schedules alarm and welcome notification',
      (tester) async {
    await AuthStorage.instance.setNeedsReminderOnboarding('+251911223344', true);
    var completedCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: DailyReminderSetupScreen(
          user: dummyUser,
          phone: '+251911223344',
          isOnboardingFlow: true,
          onCompleted: () => completedCalled = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Daily Reminder'), findsOneWidget);
    expect(find.text('07:30 PM'), findsOneWidget);
    expect(find.text('Allow'), findsOneWidget);
    expect(find.text('Add reminder'), findsNothing);

    await tester.tap(find.text('Allow'));
    await tester.pumpAndSettle();

    expect(calls.any((c) => c.method == 'requestPermission'), isTrue);
    expect(find.text('Add reminder'), findsOneWidget);
    expect(find.text('Allow'), findsNothing);

    await tester.tap(find.text('Add reminder'));
    await tester.pumpAndSettle();

    expect(completedCalled, isTrue);
    expect(
      calls.any(
        (c) =>
            c.method == 'scheduleDailyReminder' &&
            (c.arguments as Map)['hour'] == 19 &&
            (c.arguments as Map)['minute'] == 30,
      ),
      isTrue,
    );
    expect(
      calls.any((c) => c.method == 'showWelcomeNotification'),
      isTrue,
    );
    expect(await AuthStorage.instance.isDailyReminderEnabled(), isTrue);
    expect(
      await AuthStorage.instance.needsReminderOnboarding('+251911223344'),
      isFalse,
    );
  });

  testWidgets('Never ask again suppresses future login reminder prompts',
      (tester) async {
    var completedCalled = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: DailyReminderSetupScreen(
          user: dummyUser,
          phone: '+251911223344',
          isOnboardingFlow: true,
          onCompleted: () => completedCalled = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Never ask again'), findsOneWidget);
    await tester.tap(find.text('Never ask again'));
    await tester.pumpAndSettle();

    expect(completedCalled, isTrue);
    expect(
      await AuthStorage.instance.isNeverAskReminder('+251911223344'),
      isTrue,
    );
    expect(
      await AuthStorage.instance.shouldPromptDailyReminder('+251911223344'),
      isFalse,
    );
  });
}
