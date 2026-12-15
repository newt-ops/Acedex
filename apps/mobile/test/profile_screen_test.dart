import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acedex/core/models/user_profile.dart';
import 'package:acedex/core/storage/auth_storage.dart';
import 'package:acedex/core/theme/app_theme.dart';
import 'package:acedex/core/ui/avatars/student_avatar_widget.dart';
import 'package:acedex/features/profile/screens/profile_screen.dart';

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

  testWidgets('renders clean hierarchy without duplicate track or barcode/flip clutter', (tester) async {
    await pumpProfileScreen(tester);

    // 1. Header & Single Edit Trigger
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Edit'), findsOneWidget);
    expect(find.text('STUDENT CREDENTIALS'), findsNothing);
    expect(find.text('Verified'), findsNothing);

    // 2. Account Identity with formatted phone & single inline metadata line
    expect(find.text('Aymen Mubarek'), findsOneWidget);
    expect(find.text('+251 913 951 115'), findsOneWidget);
    expect(find.text('Male · Grade 12 · Natural Science'), findsOneWidget);

    // Zero repeated separate track/pill clutter
    expect(find.text('Natural Science'), findsNothing);
    expect(find.text('Grade 12'), findsNothing);
    expect(find.text('Male'), findsNothing);

    // 3. Focused Exam Pass (no Flip/barcode confusion)
    expect(find.text('Exam Pass'), findsOneWidget);
    expect(find.text('ACX-26-1194'), findsOneWidget);
    expect(find.text('ET-AA-26-084912'), findsOneWidget);
    expect(find.text('Bole Preparatory Center · Hall B-04 · Seat S-114'), findsOneWidget);
    expect(find.textContaining('Hamle 14 – 18'), findsOneWidget);
    expect(find.text('Share QR'), findsOneWidget);
    expect(find.text('Export Credential'), findsOneWidget);
    expect(find.text('Flip'), findsNothing);
    expect(find.text('EXAM REGISTRATION'), findsNothing);

    // 4. Subjects Disclosure with concise preview
    expect(find.text('Subjects (6)'), findsOneWidget);
    expect(find.text('Physics, Mathematics +4'), findsOneWidget);

    // 5. Storage & Security + Appearance + Sign Out
    expect(find.text('Storage & Security'), findsOneWidget);
    expect(find.text('Offline Study Pack'), findsOneWidget);
    expect(find.text('App PIN Lock'), findsOneWidget);
    expect(find.text('Change PIN'), findsOneWidget);
    expect(find.text('Daily Reminders'), findsOneWidget);
    expect(find.text('Appearance'), findsOneWidget);
    expect(find.text('Sign Out'), findsOneWidget);
  });

  testWidgets('tapping Candidate ID and Admission No. copies identifiers cleanly', (tester) async {
    await pumpProfileScreen(tester);

    await tester.tap(find.text('ACX-26-1194'));
    await tester.pumpAndSettle();
    expect(find.text('Candidate ID copied'), findsOneWidget);

    // Toast floats cleanly in the lower viewport clear of the top header bar
    final toastRect = tester.getRect(find.text('Candidate ID copied'));
    final headerRect = tester.getRect(find.text('Profile'));
    expect(toastRect.top, greaterThan(headerRect.bottom + 100));

    await tester.tap(find.text('ET-AA-26-084912'));
    await tester.pumpAndSettle();
    expect(find.text('Admission Number copied'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
  });

  testWidgets('export credential button opens export sheet with formats and download action', (tester) async {
    await pumpProfileScreen(tester);

    await tester.tap(find.text('Export Credential'));
    await tester.pump(const Duration(milliseconds: 700));
    await tester.pumpAndSettle();

    expect(find.text('Export Credential'), findsWidgets);
    expect(find.text('PDF'), findsOneWidget);
    expect(find.text('PNG'), findsOneWidget);
    expect(find.text('Wallet'), findsOneWidget);
    expect(find.text('Download & Save'), findsOneWidget);

    await tester.tap(find.text('PNG'));
    await tester.pumpAndSettle();
    expect(find.textContaining('PNG · 2160×1350'), findsOneWidget);

    await tester.tap(find.text('Download & Save'));
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.textContaining('exported & saved'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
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

  testWidgets('subjects disclosure expands to show exam schedule', (tester) async {
    await pumpProfileScreen(tester);

    expect(find.text('PHYS-12 • Hamle 14 • 08:30'), findsNothing);

    await tester.tap(find.text('Subjects (6)'));
    await tester.pumpAndSettle();

    expect(find.text('PHYS-12 • Hamle 14 • 08:30'), findsOneWidget);
    expect(find.text('MATH-12 • Hamle 15 • 08:30'), findsOneWidget);
    expect(find.text('CHEM-12 • Hamle 16 • 08:30'), findsOneWidget);
    expect(find.text('BIOL-12 • Hamle 17 • 08:30'), findsOneWidget);
    expect(find.text('ENGL-12 • Hamle 18 • 08:30'), findsOneWidget);
    expect(find.text('SAPT-12 • Hamle 18 • 14:00'), findsOneWidget);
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
    expect(find.text('History, Social Mathematics +4'), findsOneWidget);
    expect(find.text('Registration details updated'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
  });

  testWidgets('offline sync button simulates sync and updates status label', (tester) async {
    await pumpProfileScreen(tester);

    expect(find.text('Sync'), findsOneWidget);
    expect(find.text('142 MB'), findsOneWidget);

    await tester.tap(find.text('Sync'));
    await tester.pump(const Duration(milliseconds: 900));
    await tester.pumpAndSettle();

    expect(find.text('Synced'), findsOneWidget);
    expect(find.text('142 MB • Synced'), findsOneWidget);
    expect(find.text('Offline study pack synced'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
  });

  testWidgets('change PIN keypad sheet inputs digits and updates PIN', (tester) async {
    await pumpProfileScreen(tester);

    await tester.tap(find.text('Change PIN'));
    await tester.pumpAndSettle();

    expect(find.text('Set New PIN'), findsOneWidget);

    for (int i = 1; i <= 6; i++) {
      await tester.tap(find.text('$i'));
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pump(const Duration(milliseconds: 800));
    await tester.pumpAndSettle();

    expect(find.text('Set New PIN'), findsNothing);
    expect(find.text('6-Digit PIN updated'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
  });

  testWidgets('sign out button triggers onSignOut callback', (tester) async {
    bool didSignOut = false;
    await pumpProfileScreen(tester, onSignOut: () => didSignOut = true);

    await tester.tap(find.text('Sign Out'));
    await tester.pumpAndSettle();

    expect(didSignOut, isTrue);
  });

  testWidgets('profile photo sheet updates staged preset, discards on close, and persists on Save Photo', (tester) async {
    final initialAvatar = AuthStorage.instance.avatarNotifier.value;
    addTearDown(() => AuthStorage.instance.avatarNotifier.value = initialAvatar);

    await pumpProfileScreen(tester);

    // Open Profile Photo sheet by tapping header avatar
    await tester.tap(find.bySemanticsLabel('Change profile photo'));
    await tester.pumpAndSettle();

    expect(find.text('Profile Photo'), findsOneWidget);
    expect(find.text('Upload Photo'), findsOneWidget);
    expect(find.text('Initials'), findsOneWidget);
    expect(find.text('Scholar'), findsOneWidget);

    // Tap Scholar preset -> preview updates immediately, storage remains unchanged
    await tester.tap(find.text('Scholar'));
    await tester.pumpAndSettle();

    final preview = tester.widget<StudentAvatarWidget>(
      find.byKey(const Key('avatar_staged_preview')),
    );
    expect(preview.avatar.presetId, 'scholar');
    expect(AuthStorage.instance.avatarNotifier.value.presetId, initialAvatar.presetId);

    // Close via X discards staged preset
    await tester.tap(find.byKey(const Key('avatar_picker_close')));
    await tester.pumpAndSettle();
    expect(find.text('Profile Photo'), findsNothing);
    expect(AuthStorage.instance.avatarNotifier.value.presetId, initialAvatar.presetId);

    // Reopen, select Scholar, and commit with Save Photo
    await tester.tap(find.bySemanticsLabel('Change profile photo'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Scholar'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Photo'));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Profile Photo'), findsNothing);
    expect(AuthStorage.instance.avatarNotifier.value.presetId, 'scholar');
    expect(find.text('Candidate photo updated'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 2300));
  });

  testWidgets('about & credits row opens sheet with all team contributors', (tester) async {
    await pumpProfileScreen(tester);

    await tester.tap(find.text('About & Credits'));
    await tester.pumpAndSettle();

    expect(find.text('Team & Contributors'), findsOneWidget);
    expect(find.text('Aymen M.'), findsOneWidget);
    expect(find.text('Dagim S.'), findsOneWidget);
    expect(find.text('Nebiyu E.'), findsOneWidget);
    expect(find.text('Abel A.'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Close'));
    await tester.pumpAndSettle();

    expect(find.text('Team & Contributors'), findsNothing);
  });
}
