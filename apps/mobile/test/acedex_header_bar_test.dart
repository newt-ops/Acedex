import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:solar_icons/solar_icons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acedex/core/models/student_avatar.dart';
import 'package:acedex/core/models/user_profile.dart';
import 'package:acedex/core/storage/auth_storage.dart';
import 'package:acedex/core/theme/app_colors.dart';
import 'package:acedex/core/theme/app_theme.dart';
import 'package:acedex/core/ui/navigation/acedex_header_actions.dart';
import 'package:acedex/core/ui/navigation/acedex_header_bar.dart';
import 'package:acedex/core/ui/feedback/profile_photo_modal.dart';
import 'package:acedex/core/ui/avatars/student_avatar_widget.dart';
import 'package:acedex/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    AuthStorage.instance.clear();
  });

  const testUser = UserProfile(
    id: 'usr_001',
    acedexId: 'ETH-2026-9921',
    displayName: 'Aymen Mubarek',
    phone: '+251911223344',
    gender: 'male',
    grade: 12,
    stream: 'natural',
    role: 'student',
    status: 'active',
  );

  Widget buildTestableWidget(Widget child, {ThemeData? theme}) {
    return MaterialApp(
      theme: theme ?? AppTheme.lightTheme,
      home: Scaffold(
        appBar: child is PreferredSizeWidget ? child : null,
        body: child is! PreferredSizeWidget ? child : const SizedBox.shrink(),
      ),
    );
  }

  Finder findHugeIcon(dynamic iconData) {
    return find.byWidgetPredicate(
      (w) => w is HugeIcon && w.icon == iconData,
    );
  }

  Finder findFilledIcon(IconData iconData) {
    return find.byWidgetPredicate(
      (w) => w is Icon && w.icon == iconData,
    );
  }

  group('AcedexHeaderBar Widget Tests', () {
    testWidgets('renders 64px flat header with avatar medallion, camera badge, greeting stack, coin pill, and theme toggle without notification bell', (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          const AcedexHeaderBar(user: testUser),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Header PreferredSize is 64px
      final headerFinder = find.byType(AcedexHeaderBar);
      expect(headerFinder, findsOneWidget);
      final AcedexHeaderBar headerWidget = tester.widget(headerFinder);
      expect(headerWidget.preferredSize.height, 64.0);

      // Verify Greeting Stack
      expect(find.text('Hi, Aymen'), findsOneWidget);
      expect(
        find.textContaining(RegExp(r'Good (morning|afternoon|evening)')),
        findsOneWidget,
      );

      // Verify single-initial fallback and filled camera edit badge in medallion
      expect(find.byType(AcedexAvatarMedallion), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      expect(findFilledIcon(SolarIconsBold.camera), findsOneWidget);

      // Verify Coin Pill and Theme Toggle Button are rendered cleanly
      expect(find.byType(AcedexCoinPill), findsOneWidget);
      expect(find.byKey(const Key('header_coin_wallet_button')), findsOneWidget);
      expect(find.byType(AcedexThemeCircleButton), findsOneWidget);
      expect(find.byKey(const Key('header_theme_toggle_button')), findsOneWidget);

      // Verify Notification Bell stays absent
      expect(findHugeIcon(HugeIcons.strokeRoundedNotification01), findsNothing);
    });

    testWidgets('renders dark mode palette cleanly on header actions', (tester) async {
      AcedexApp.themeModeNotifier.value = ThemeMode.dark;
      await tester.pumpWidget(
        buildTestableWidget(
          const AcedexHeaderBar(user: testUser),
          theme: AppTheme.darkTheme,
        ),
      );
      await tester.pumpAndSettle();

      final coinIcon = tester.widget<Icon>(
        findFilledIcon(SolarIconsBold.starCircle),
      );
      expect(coinIcon.color, AppColors.accentTextDark);

      final themeIcon = tester.widget<Icon>(
        findFilledIcon(SolarIconsBold.moon),
      );
      expect(themeIcon.color, AppColors.accentTextDark);
    });

    testWidgets('tapping theme toggle button reveals 3-mode appearance popover (System, Light, Dark)', (tester) async {
      AcedexApp.themeModeNotifier.value = ThemeMode.system;
      await tester.pumpWidget(
        buildTestableWidget(
          const AcedexHeaderBar(user: testUser),
        ),
      );
      await tester.pumpAndSettle();

      final toggleFinder = find.byKey(const Key('header_theme_toggle_button'));
      expect(toggleFinder, findsOneWidget);

      // Tap theme toggle button
      await tester.tap(toggleFinder);
      await tester.pumpAndSettle();

      // Verify Popover reveals compact 3 appearance choices without subtitles or badges
      expect(find.text('APPEARANCE'), findsNothing);
      expect(find.text('SYSTEM'), findsNothing);
      expect(find.text('Follow device settings'), findsNothing);
      expect(find.text('Clean, bright interface'), findsNothing);
      expect(find.text('Deep OLED night palette'), findsNothing);
      expect(find.text('System'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);

      // Tap Light Mode option
      await tester.tap(find.byKey(const Key('theme_option_light')));
      await tester.pumpAndSettle();

      // Verify theme switched to light
      expect(AcedexApp.themeModeNotifier.value, ThemeMode.light);

      // Re-open popover and select Dark Mode
      await tester.tap(find.byKey(const Key('header_theme_toggle_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('theme_option_dark')));
      await tester.pumpAndSettle();

      // Verify theme switched to dark
      expect(AcedexApp.themeModeNotifier.value, ThemeMode.dark);
    });

    testWidgets('tapping avatar medallion triggers profile photo callback', (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        buildTestableWidget(
          AcedexHeaderBar(
            user: testUser,
            onProfileTap: () {
              tapped = true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('header_avatar_button')));
      await tester.pumpAndSettle();

      expect(tapped, isTrue);
    });

    testWidgets('supports custom greeting, title, and trailing widgets for reuse', (tester) async {
      await tester.pumpWidget(
        buildTestableWidget(
          const AcedexHeaderBar(
            user: testUser,
            greeting: 'Study Track',
            title: 'Physics',
            trailing: [Text('CustomAction')],
            showBottomBorder: true,
            height: 72,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Study Track'), findsOneWidget);
      expect(find.text('Physics'), findsOneWidget);
      expect(find.text('CustomAction'), findsOneWidget);
      expect(find.byType(AcedexCoinPill), findsNothing);
    });
  });

  group('ProfilePhotoModal & Storage Tests', () {
    testWidgets('renders modal with title, presets, live stage, reset, and save buttons', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: ProfilePhotoModal(user: testUser),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Title & Student Name
      expect(find.text('Profile Photo'), findsOneWidget);
      expect(find.text('Aymen Mubarek'), findsOneWidget);

      // Verify "Upload from Device" Pill
      expect(find.text('Upload from Device'), findsOneWidget);

      // Verify "QUICK STUDIO AVATARS" label
      expect(find.text('QUICK STUDIO AVATARS'), findsOneWidget);

      // Verify Action Buttons
      expect(find.text('Reset'), findsOneWidget);
      expect(find.text('Save Photo'), findsOneWidget);
    });

    testWidgets('selecting preset and saving persists avatar to local storage', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: ProfilePhotoModal(user: testUser),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the second preset (monogram)
      final presetWidgets = find.byType(StudentAvatarWidget);
      // Stage avatar widget + 5 presets in strip = 6 total
      expect(presetWidgets, findsNWidgets(6));

      // Tap the 2nd preset chip (monogram)
      await tester.tap(presetWidgets.at(2));
      await tester.pumpAndSettle();

      // Tap Save Photo
      await tester.tap(find.text('Save Photo'));
      // Step through wave loader hold (750ms)
      await tester.pump(const Duration(milliseconds: 800));
      // Updated checkmark state
      expect(find.text('Updated'), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 600));

      // Check persisted avatar in AuthStorage
      final saved = await AuthStorage.instance.getAvatar();
      expect(saved.presetId, 'monogram');
      expect(AuthStorage.instance.avatarNotifier.value.presetId, 'monogram');
    });

    testWidgets('tapping reset reverts avatar to default initials', (tester) async {
      // Set initial avatar to a memoji preset id
      await AuthStorage.instance.saveAvatar(const StudentAvatar.preset('memoji_male_1'));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: ProfilePhotoModal(user: testUser),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Memoji'), findsOneWidget);

      // Tap Reset
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      expect(find.text('Initials'), findsOneWidget);
    });
  });
}
