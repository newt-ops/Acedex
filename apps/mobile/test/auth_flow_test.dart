import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acedex/core/models/user_profile.dart';
import 'package:acedex/core/storage/auth_storage.dart';
import 'package:acedex/core/theme/app_theme.dart';
import 'package:acedex/core/ui/branding/acedex_logo.dart';
import 'package:acedex/core/ui/inputs/acedex_theme_toggle.dart';
import 'package:acedex/core/ui/inputs/ethiopian_phone_input_formatter.dart';
import 'package:acedex/features/auth/screens/auth_screen.dart';
import 'package:acedex/features/auth/screens/login_pin_screen.dart';
import 'package:acedex/features/auth/services/auth_service.dart';
import 'package:acedex/features/auth/services/biometric_auth_service.dart';
import 'package:acedex/features/onboarding/screens/onboarding_screen.dart';
import 'package:acedex/features/onboarding/widgets/numeric_keypad.dart';

class MockBiometricAuthService extends BiometricAuthService {
  bool biometricAvailable = true;
  bool authenticateResult = true;
  bool authenticateCalled = false;

  @override
  Future<bool> isBiometricAvailable() async => biometricAvailable;

  @override
  Future<bool> authenticate({
    String localizedReason = 'Verify with biometrics to autofill your Acedex PIN',
  }) async {
    authenticateCalled = true;
    return authenticateResult;
  }
}

class MockLoginAuthService extends AuthService {
  bool loginCalled = false;
  String? loginPhone;
  String? loginPin;
  bool phoneRegistered = true;
  bool shouldFailLogin = false;

  @override
  Future<bool> checkPhoneRegistered(String phone) async {
    return phoneRegistered;
  }

  @override
  Future<UserProfile> login({
    required String phone,
    required String pin,
  }) async {
    loginCalled = true;
    loginPhone = phone;
    loginPin = pin;

    if (shouldFailLogin) {
      throw Exception('Invalid credentials');
    }

    return UserProfile(
      id: 'test_student_id',
      acedexId: 'ACX-26-4432',
      displayName: 'Abebe Student',
      phone: phone,
      gender: 'male',
      grade: 12,
      stream: 'natural',
      role: 'student',
      status: 'active',
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('AuthService phone normalization and validation (Universal permutations)', () {
    test('normalizes 09, 07, 9, 7, +2510, and +251 formats to E.164 +251', () {
      expect(AuthService.normalizePhone('0912345678'), '+251912345678');
      expect(AuthService.normalizePhone('0712345678'), '+251712345678');
      expect(AuthService.normalizePhone('912345678'), '+251912345678');
      expect(AuthService.normalizePhone('712345678'), '+251712345678');
      expect(AuthService.normalizePhone('+2510912345678'), '+251912345678');
      expect(AuthService.normalizePhone('+2510712345678'), '+251712345678');
      expect(AuthService.normalizePhone('2510912345678'), '+251912345678');
      expect(AuthService.normalizePhone('+251912345678'), '+251912345678');
      expect(AuthService.normalizePhone('251912345678'), '+251912345678');
    });

    test('validates Ethiopian mobile numbers regardless of input prefix', () {
      expect(AuthService.isValidPhone('+251912345678'), true);
      expect(AuthService.isValidPhone('0912345678'), true);
      expect(AuthService.isValidPhone('0712345678'), true);
      expect(AuthService.isValidPhone('912345678'), true);
      expect(AuthService.isValidPhone('712345678'), true);
      expect(AuthService.isValidPhone('+2510912345678'), true);
      expect(AuthService.isValidPhone('123456'), false);
      expect(AuthService.isValidPhone('+1234567890'), false);
      expect(AuthService.isValidPhone('0812345678'), false);
    });
  });

  group('Onboarding and Auth UI Widgets', () {
    testWidgets('Onboarding renders initial step and advances on valid input',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const OnboardingScreen(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text("What's your name?"), findsOneWidget);

      // Enter valid student name
      await tester.enterText(find.byType(TextField), 'Abebe Kebede');
      await tester.pumpAndSettle();

      // Tap Continue to advance to Step 2
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.text("What's your phone number?"), findsOneWidget);
    });

    testWidgets('AuthScreen renders login gateway and navigates to Onboarding on Create Account tap',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      bool navigatedToOnboarding = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          routes: {
            '/onboarding': (context) {
              navigatedToOnboarding = true;
              return const Scaffold(body: Text('Onboarding Screen Mock'));
            },
          },
          home: const AuthScreen(),
        ),
      );
      await tester.pumpAndSettle();

      // Starts in Sign In / Login Gateway (Phone only)
      expect(find.text('Welcome Back'), findsOneWidget);
      expect(find.text('Phone Number'), findsOneWidget);
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Create Account'), findsWidgets);

      // Tap Create Account button
      await tester.tap(find.text('Create Account').first);
      await tester.pumpAndSettle();

      expect(navigatedToOnboarding, isTrue);
      expect(find.text('Onboarding Screen Mock'), findsOneWidget);
    });

    testWidgets('AuthScreen phone submission navigates to /auth/pin',
        (WidgetTester tester) async {
      String? routedPhone;
      final mockAuth = MockLoginAuthService()..phoneRegistered = true;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          routes: {
            '/auth/pin': (context) {
              final args = ModalRoute.of(context)?.settings.arguments
                  as Map<String, dynamic>?;
              routedPhone = args?['phone'] as String?;
              return const Scaffold(body: Text('Login PIN Screen Mock'));
            },
          },
          home: AuthScreen(authService: mockAuth),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '0912345678');
      // Await debounce timer
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(routedPhone, '+251912345678');
      expect(find.text('Login PIN Screen Mock'), findsOneWidget);
    });

    testWidgets('LoginForm disables continue and shows alert when phone is not registered',
        (WidgetTester tester) async {
      final mockAuth = MockLoginAuthService()..phoneRegistered = false;
      bool registerSwitched = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          routes: {
            '/onboarding': (context) {
              registerSwitched = true;
              return const Scaffold(body: Text('Onboarding Screen Mock'));
            },
          },
          home: AuthScreen(authService: mockAuth),
        ),
      );
      await tester.pumpAndSettle();

      // Enter unregistered phone
      await tester.enterText(find.byType(TextField), '0912345678');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();

      // Should show the unregistered alert without underlined sign-up link copy
      expect(find.text('This phone number is not registered yet.'), findsOneWidget);
      expect(find.text('Tap here to create an account'), findsNothing);
      expect(registerSwitched, isFalse);
    });

    test('EthiopianPhoneInputFormatter formats 9, 09, 7, and 07 entries properly', () {
      expect(EthiopianPhoneInputFormatter.format('912345678'), '912 345 678');
      expect(EthiopianPhoneInputFormatter.format('0912345678'), '0912 345 678');
      expect(EthiopianPhoneInputFormatter.format('712345678'), '712 345 678');
      expect(EthiopianPhoneInputFormatter.format('0712345678'), '0712 345 678');
      expect(EthiopianPhoneInputFormatter.format('+251912345678'), '912 345 678');
    });

    testWidgets(
        'AuthScreen renders unfilled phone field, live spacing, Verifying state, and clean 375x812 dark layout',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(375, 812);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final mockAuth = MockLoginAuthService()..phoneRegistered = true;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: AuthScreen(authService: mockAuth),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(AcedexLogo), findsOneWidget);
      expect(find.byType(AcedexThemeToggle), findsOneWidget);
      expect(find.byKey(const ValueKey('clear_phone_button')), findsNothing);
      expect(find.text('Ethiopian Grade 9–12 & EUEE Curriculum'), findsNothing);

      // Verify no fill box surrounds the phone TextField placeholder
      final tf = tester.widget<TextField>(find.byType(TextField));
      expect(tf.decoration?.filled, isFalse);
      expect(tf.decoration?.fillColor, Colors.transparent);

      // Enter 9-digit number -> formatted spacing without inline helper or checking label
      await tester.enterText(find.byType(TextField), '912345678');
      await tester.pump();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        '912 345 678',
      );
      expect(find.text('Verifying...'), findsOneWidget);
      expect(find.text('Checking account...'), findsNothing);

      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(find.text('Continue'), findsOneWidget);
      expect(find.text('Registered account found • Ready to continue'), findsNothing);
      expect(find.byKey(const ValueKey('clear_phone_button')), findsOneWidget);

      // Clear button resets input
      await tester.tap(find.byKey(const ValueKey('clear_phone_button')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        isEmpty,
      );

      // Leading-zero 07 number also formats cleanly
      await tester.enterText(find.byType(TextField), '0712345678');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(find.byType(TextField)).controller?.text,
        '0712 345 678',
      );
    });

    testWidgets('LoginPinScreen executes login via custom NumericKeypad without virtual keyboard',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await AuthStorage.instance.setDailyReminder(
        enabled: true,
        hour: 19,
        minute: 30,
      );
      final mockAuth = MockLoginAuthService();
      bool homeReached = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          routes: {
            '/home': (context) {
              homeReached = true;
              return const Scaffold(body: Text('Home Dashboard Mock'));
            },
          },
          home: LoginPinScreen(
            phone: '+251912345678',
            authService: mockAuth,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      expect(find.text('Enter your PIN'), findsOneWidget);
      expect(find.text('Enter your 6-digit security PIN'), findsNothing);
      expect(find.text('Touch ID'), findsNothing);
      expect(find.byKey(const Key('biometric_unlock_button')), findsOneWidget);
      expect(find.byType(AcedexThemeToggle), findsNothing);
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is HugeIcon &&
              w.icon == HugeIcons.strokeRoundedFingerprintPattern,
        ),
        findsOneWidget,
      );
      expect(find.text('+251 91 123 4567'), findsNothing); // format is +251 91 123 4567 or similar
      expect(find.byType(NumericKeypad), findsOneWidget);
      // Ensure zero editable system text fields exist (virtual keyboard blocked)
      expect(find.byType(TextField), findsNothing);

      // Enter 6 digits on the keypad: 6 5 4 3 2 1
      for (final digit in ['6', '5', '4', '3', '2', '1']) {
        await tester.tap(find.text(digit));
        await tester.pump(const Duration(milliseconds: 30));
      }
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(milliseconds: 300));

      expect(mockAuth.loginCalled, isTrue);
      expect(mockAuth.loginPhone, '+251912345678');
      expect(mockAuth.loginPin, '654321');
      expect(homeReached, isTrue);
      expect(
        await AuthStorage.instance.getBiometricPin('+251912345678'),
        '654321',
      );
    });

    testWidgets('LoginPinScreen Touch ID prompts enrollment before first login and autofills PIN after login',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await AuthStorage.instance.setNeverAskReminder('+251912345678', true);
      final mockAuth = MockLoginAuthService();
      final mockBio = MockBiometricAuthService();
      bool homeReached = false;

      // 1. No saved PIN yet -> asks student to sign in once with PIN first
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          routes: {
            '/home': (context) {
              homeReached = true;
              return const Scaffold(body: Text('Home Dashboard Mock'));
            },
          },
          home: LoginPinScreen(
            phone: '+251912345678',
            authService: mockAuth,
            biometricService: mockBio,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      await tester.tap(find.byKey(const Key('biometric_unlock_button')));
      await tester.pump(const Duration(milliseconds: 250));

      expect(
        find.text('Sign in once with your PIN to enable Touch ID'),
        findsOneWidget,
      );
      expect(mockBio.authenticateCalled, isFalse);

      // 2. Save PIN for this phone (as happens after first PIN login), then tap biometric button -> autofills & logs in
      await AuthStorage.instance.saveBiometricPin('+251912345678', '424242');
      await tester.tap(find.byKey(const Key('biometric_unlock_button')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pump(const Duration(milliseconds: 300));

      expect(mockBio.authenticateCalled, isTrue);
      expect(mockAuth.loginCalled, isTrue);
      expect(mockAuth.loginPhone, '+251912345678');
      expect(mockAuth.loginPin, '424242');
      expect(homeReached, isTrue);
    });

    testWidgets(
        'LoginPinScreen shows Wrong PIN feedback, shakes/resets, and cleans up Switch Account modal',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(800, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final failingAuth = MockLoginAuthService()..shouldFailLogin = true;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: LoginPinScreen(
            phone: '+251912345678',
            authService: failingAuth,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      // Account modal opens from the active phone chip and omits redundant labels
      await tester.tap(find.text('+251 91 234 5678'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Active Account'), findsOneWidget);
      expect(find.text('ACEDEX CANDIDATE ACCOUNT'), findsNothing);
      expect(find.text('Currently selected candidate number'), findsNothing);

      // Dismiss bottom sheet (allow 280ms cushioned fall + route pop to complete)
      await tester.tapAt(const Offset(20, 20));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 320));
      await tester.pump(const Duration(milliseconds: 100));

      // Enter wrong 6-digit PIN
      for (final digit in ['1', '2', '3', '4', '5', '6']) {
        await tester.tap(find.text(digit));
        await tester.pump(const Duration(milliseconds: 30));
      }
      await tester.pump(const Duration(milliseconds: 200));

      expect(failingAuth.loginCalled, isTrue);
      expect(find.text('Wrong PIN'), findsOneWidget);
      expect(find.textContaining('Invalid'), findsNothing);
      expect(find.textContaining('attempts'), findsNothing);
      expect(find.textContaining('Unable to connect'), findsNothing);

      // Auto-clears after 1050ms
      await tester.pump(const Duration(milliseconds: 1150));
      expect(find.text('Wrong PIN'), findsNothing);
      expect(find.text('Verifying credentials...'), findsNothing);
    });
  });
}
