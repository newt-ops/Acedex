import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acedex/core/models/student_avatar.dart';
import 'package:acedex/core/models/user_profile.dart';
import 'package:acedex/core/storage/auth_storage.dart';
import 'package:acedex/core/theme/app_theme.dart';
import 'package:acedex/core/ui/avatars/student_avatar_widget.dart';
import 'package:acedex/features/profile/screens/profile_screen.dart';
import 'package:acedex/features/profile/widgets/pin_keypad_sheet.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const dummyUser = UserProfile(
    id: 'usr_test_1',
    acedexId: 'ACX-26-1194',
    displayName: 'Aymen Mubarek',
    phone: '+251913951115',
    grade: 12,
    stream: 'natural',
    gender: 'male',
    role: 'student',
    status: 'active',
  );

  Future<void> pumpProfileScreen(
    WidgetTester tester, {
    VoidCallback? onSignOut,
  }) async {
    tester.view.physicalSize = const Size(800, 2600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ProfileScreen(
            user: dummyUser,
            onSignOut: onSignOut ?? () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('renders clean hierarchy without Exam Pass card or duplicate clutter', (tester) async {
    await pumpProfileScreen(tester);

    // 1. Header with Share QR & Single Edit Trigger
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Share QR'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('STUDENT CREDENTIALS'), findsNothing);
    expect(find.text('Verified'), findsNothing);

    // 2. Account Identity & About row directly underneath
    expect(find.text('Aymen Mubarek'), findsOneWidget);
    expect(find.text('+251 913 951 115'), findsOneWidget);
    expect(find.text('Male · Grade 12 · Natural Science'), findsOneWidget);
    expect(find.text('About & Credits'), findsOneWidget);

    // Zero Exam Pass card or repeated track/pill clutter
    expect(find.text('Exam Pass'), findsNothing);
    expect(find.text('Export Credential'), findsNothing);
    expect(find.text('Natural Science'), findsNothing);
    expect(find.text('Grade 12'), findsNothing);
    expect(find.text('Male'), findsNothing);
    expect(find.text('Flip'), findsNothing);

    // 3. Security & Reminders (no manual offline sync button) + Appearance + App + Sign Out
    expect(find.text('Security & Reminders'), findsOneWidget);
    expect(find.text('Offline Study Pack'), findsNothing);
    expect(find.text('Sync'), findsNothing);
    expect(find.text('App PIN Lock'), findsOneWidget);
    expect(find.text('Change PIN'), findsOneWidget);
    expect(find.text('Daily Reminders'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('App'), findsOneWidget);
    expect(find.text('Check for Updates'), findsOneWidget);
    expect(find.text('Sign Out'), findsOneWidget);
    expect(find.text('ACX-26-1194'), findsOneWidget);
  });

  testWidgets('about & credits sheet displays Acedex Study branding without location text', (tester) async {
    await pumpProfileScreen(tester);

    await tester.tap(find.text('About & Credits'));
    await tester.pumpAndSettle();

    expect(find.text('Acedex Study'), findsOneWidget);
    expect(find.text('Acedex Education'), findsNothing);
    expect(find.textContaining('Tepi, Ethiopia'), findsNothing);

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('share QR button opens share QR sheet with copyable verification link', (tester) async {
    await pumpProfileScreen(tester);

    await tester.tap(find.text('Share QR'));
    await tester.pumpAndSettle();

    expect(find.text('Share QR'), findsWidgets);
    expect(find.text('acedex.vercel.app/verify/ACX-26-1194'), findsOneWidget);
    expect(find.text('Copy'), findsOneWidget);

    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();

    expect(find.text('Copied'), findsOneWidget);
    expect(find.text('Verification link copied'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
  });

  testWidgets('unified Edit button opens details sheet and saves formatted updates', (tester) async {
    await pumpProfileScreen(tester);

    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Details'), findsOneWidget);
    expect(find.text('Save Changes'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Aymen Mubarek'), 'Dawit Kebede');
    await tester.tap(find.text('Social Science'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Changes'));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(find.text('Dawit Kebede'), findsOneWidget);
    expect(find.text('Male · Grade 12 · Social Science'), findsOneWidget);
    expect(find.text('Registration details updated'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
  });

  testWidgets('manual offline sync button is removed since syncing runs silently', (tester) async {
    await pumpProfileScreen(tester);

    expect(find.text('Offline Study Pack'), findsNothing);
    expect(find.text('Sync'), findsNothing);
    expect(find.text('Not downloaded'), findsNothing);
  });

  testWidgets('change PIN keypad sheet inputs digits and updates PIN', (tester) async {
    await pumpProfileScreen(tester);

    await tester.tap(find.text('Change PIN'));
    await tester.pumpAndSettle();

    expect(find.text('Set New PIN'), findsOneWidget);

    for (int i = 1; i <= 6; i++) {
      await tester.tap(
        find.descendant(
          of: find.byType(PinKeypadSheet),
          matching: find.text('$i'),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.text('Set New PIN'), findsNothing);
    expect(find.text('6-Digit PIN updated'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
  });

  testWidgets('sign out button shows confirmation dialog before calling onSignOut', (tester) async {
    bool didSignOut = false;
    await pumpProfileScreen(tester, onSignOut: () => didSignOut = true);

    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();

    expect(find.text('Sign out of your account on this device?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(didSignOut, isFalse);

    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sign Out').last);
    await tester.pumpAndSettle();

    expect(didSignOut, isTrue);
  });

  testWidgets('profile photo sheet shows Upload Photo morph button, Initials default, and saves selection', (tester) async {
    final initialAvatar = AuthStorage.instance.avatarNotifier.value;
    addTearDown(() => AuthStorage.instance.avatarNotifier.value = initialAvatar);
    await AuthStorage.instance.saveAvatar(
      const StudentAvatar.custom(dataBase64: 'YWJjMTIz'),
    );

    await pumpProfileScreen(tester);

    // Open Profile Photo sheet by tapping header avatar
    await tester.tap(find.byType(StudentAvatarWidget).first);
    await tester.pumpAndSettle();

    expect(find.text('Profile Photo'), findsOneWidget);
    expect(find.text('Upload Photo'), findsOneWidget);
    expect(find.text('Initials'), findsOneWidget);

    // Tap Initials default -> preview updates immediately, storage remains unchanged
    await tester.tap(find.text('Initials'));
    await tester.pumpAndSettle();

    final preview = tester.widget<StudentAvatarWidget>(
      find.byKey(const Key('avatar_staged_preview')),
    );
    expect(preview.avatar.isDefaultInitials, isTrue);
    expect(AuthStorage.instance.avatarNotifier.value.type, StudentAvatarType.custom);

    // Close via X discards staged preset
    await tester.tap(find.byKey(const Key('avatar_picker_close')));
    await tester.pumpAndSettle();
    expect(find.text('Profile Photo'), findsNothing);
    expect(AuthStorage.instance.avatarNotifier.value.type, StudentAvatarType.custom);

    // Reopen, select Initials, and commit with Save Photo
    await tester.tap(find.byType(StudentAvatarWidget).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('Initials'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Photo'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Profile Photo'), findsNothing);
    expect(AuthStorage.instance.avatarNotifier.value.isDefaultInitials, isTrue);
    expect(find.text('Profile photo updated'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
  });

  testWidgets('about & credits row opens sheet with interactive fan deck', (tester) async {
    await pumpProfileScreen(tester);

    await tester.tap(find.text('About & Credits'));
    await tester.pumpAndSettle();

    expect(find.text('Team & Contributors'), findsOneWidget);
    expect(find.text('Aymen M.'), findsOneWidget);
    expect(find.text('Dagim S.'), findsOneWidget);
    expect(find.text('Nebiyu E.'), findsOneWidget);
    expect(find.text('Abel A.'), findsOneWidget);
    expect(find.byKey(const Key('verified_founder_badge')), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Next contributor'));
    await tester.pumpAndSettle();
    await tester.tap(find.bySemanticsLabel('Previous contributor'));
    await tester.pumpAndSettle();

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();

    expect(find.text('Team & Contributors'), findsNothing);
  });
}
