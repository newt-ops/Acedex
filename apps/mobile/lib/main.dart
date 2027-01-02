import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/config/feature_flags.dart';
import 'core/models/user_profile.dart';
import 'core/notifications/daily_reminder_service.dart';
import 'core/offline/offline_vault_service.dart';
import 'core/storage/auth_storage.dart';
import 'core/theme/app_theme.dart';
import 'core/ui/ui.dart';
import 'features/auth/screens/auth_screen.dart';
import 'features/auth/screens/login_pin_screen.dart';
import 'features/home/screens/home_screen.dart';
import 'features/challenges/screens/challenge_calendar_screen.dart';
import 'features/onboarding/screens/onboarding_screen.dart';
import 'features/onboarding/widgets/beta_tester_welcome_screen.dart';
import 'features/reminders/screens/daily_reminder_setup_screen.dart';
import 'features/splash/screens/loading_screen.dart';
import 'features/splash/screens/minimal_loading_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Full-screen edge-to-edge system chrome configuration
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarDividerColor: Colors.transparent,
    ),
  );

  final storage = AuthStorage.instance;
  final results = await Future.wait<dynamic>([
    storage.getToken(),
    storage.getProfile(),
    storage.hasSeenOnboarding(),
    storage.hasSeenSplash(),
    storage.getLastPhone(),
    storage.isAppPinLockEnabled(),
    SharedPreferences.getInstance(),
  ]);

  final token = results[0] as String?;
  final profile = results[1] as UserProfile?;
  final hasSeenOnboarding = results[2] as bool;
  final hasSeenSplash = results[3] as bool;
  final lastPhone = (results[4] as String?) ?? profile?.phone;
  final pinLockEnabled = results[5] as bool;
  final prefs = results[6] as SharedPreferences;

  final hasSeenBetaNotice = FeatureFlags.isBetaBuild
      ? (prefs.getBool(kBetaNoticeSeenPrefKey) ?? false)
      : true;
  final savedTheme = prefs.getString('acedex_theme_mode');
  if (savedTheme == 'light') {
    AcedexApp.themeModeNotifier.value = ThemeMode.light;
  } else if (savedTheme == 'dark') {
    AcedexApp.themeModeNotifier.value = ThemeMode.dark;
  } else {
    AcedexApp.themeModeNotifier.value = ThemeMode.system;
  }

  runApp(
    AcedexApp(
      initialUser: token != null ? profile : null,
      hasSeenOnboarding: hasSeenOnboarding,
      hasSeenSplash: hasSeenSplash,
      hasSeenBetaNotice: hasSeenBetaNotice,
      lastPhone: lastPhone,
      requirePinOnLaunch: pinLockEnabled,
    ),
  );

  // Defer non-critical platform channel & vault metadata warm-up until after Frame 1
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    try {
      await OfflineVaultService.instance.initMetadata();
      if (await storage.isDailyReminderEnabled()) {
        final t = await storage.getDailyReminderTime();
        await DailyReminderService.instance.scheduleDailyReminder(
          hour: t.hour,
          minute: t.minute,
        );
      }
    } catch (_) {
      // Never crash post-frame warm-up
    }
  });
}

class AcedexApp extends StatelessWidget {
  static final ValueNotifier<ThemeMode> themeModeNotifier =
      ValueNotifier<ThemeMode>(ThemeMode.system);

  static Future<void> setThemeMode(ThemeMode mode) async {
    themeModeNotifier.value = mode;
    try {
      final prefs = await SharedPreferences.getInstance();
      final str = switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      };
      await prefs.setString('acedex_theme_mode', str);
    } catch (_) {}
  }

  static void toggleTheme(BuildContext context) {
    final current = themeModeNotifier.value;
    switch (current) {
      case ThemeMode.system:
        setThemeMode(ThemeMode.light);
        break;
      case ThemeMode.light:
        setThemeMode(ThemeMode.dark);
        break;
      case ThemeMode.dark:
        setThemeMode(ThemeMode.system);
        break;
    }
  }

  final UserProfile? initialUser;
  final bool hasSeenOnboarding;
  final bool hasSeenSplash;
  final bool hasSeenBetaNotice;
  final String? lastPhone;
  final bool requirePinOnLaunch;

  const AcedexApp({
    super.key,
    this.initialUser,
    this.hasSeenOnboarding = false,
    this.hasSeenSplash = false,
    this.hasSeenBetaNotice = true,
    this.lastPhone,
    this.requirePinOnLaunch = false,
  });

  @override
  Widget build(BuildContext context) {
    final String initialRouteName = (initialUser != null && !requirePinOnLaunch)
        ? '/home'
        : (hasSeenSplash ? '/loading/minimal' : '/loading');

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, themeMode, _) {
        return MaterialApp(
          title: 'Acedex',
          debugShowCheckedModeBanner: false,
          scrollBehavior: const AcedexScrollBehavior(),
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeMode,
          builder: (context, child) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final content = FeatureFlags.isBetaBuild
                ? BetaTesterWelcomeGate(
                    initiallySeen: hasSeenBetaNotice,
                    child: child ?? const SizedBox.shrink(),
                  )
                : (child ?? const SizedBox.shrink());
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: isDark
                    ? Brightness.light
                    : Brightness.dark,
                statusBarBrightness: isDark
                    ? Brightness.dark
                    : Brightness.light,
                systemNavigationBarColor: Colors.transparent,
                systemNavigationBarDividerColor: Colors.transparent,
                systemNavigationBarIconBrightness: isDark
                    ? Brightness.light
                    : Brightness.dark,
              ),
              child: content,
            );
          },
          initialRoute: initialRouteName,
          routes: {
            '/loading': (context) => const LoadingScreen(),
            '/loading/minimal': (context) =>
                MinimalLoadingScreen(lastPhone: lastPhone),
            '/auth': (context) {
              final args =
                  ModalRoute.of(context)?.settings.arguments
                      as Map<String, dynamic>?;
              final prefilledPhone = args?['prefilledPhone'] as String?;
              return AuthScreen(initialPhone: prefilledPhone);
            },
            '/auth/pin': (context) {
              final args =
                  ModalRoute.of(context)?.settings.arguments
                      as Map<String, dynamic>?;
              final phone = args?['phone'] as String? ?? lastPhone ?? '';
              return LoginPinScreen(phone: phone);
            },
            '/onboarding': (context) => const OnboardingScreen(),
          },
          onGenerateRoute: (settings) {
            if (settings.name == '/challenges') {
              final user = settings.arguments as UserProfile? ?? initialUser;
              return MaterialPageRoute<void>(
                settings: settings,
                builder: (_) => ChallengeCalendarScreen(user: user),
              );
            }
            if (settings.name == '/reminder-setup') {
              final args = settings.arguments as Map<String, dynamic>?;
              final user = args?['user'] as UserProfile? ?? initialUser;
              final phone = args?['phone'] as String? ?? lastPhone;
              return MaterialPageRoute<void>(
                settings: settings,
                builder: (_) => DailyReminderSetupScreen(
                  user: user,
                  phone: phone,
                  isOnboardingFlow: true,
                ),
              );
            }
            if (settings.name == '/home') {
              final user = settings.arguments as UserProfile? ?? initialUser;
              return PageRouteBuilder<void>(
                settings: settings,
                transitionDuration: const Duration(milliseconds: 520),
                reverseTransitionDuration: const Duration(milliseconds: 320),
                pageBuilder: (context, animation, secondaryAnimation) =>
                    HomeScreen(user: user),
                transitionsBuilder:
                    (context, animation, secondaryAnimation, child) {
                      final curved = CurvedAnimation(
                        parent: animation,
                        curve: Curves.easeOutCubic,
                        reverseCurve: Curves.easeInCubic,
                      );
                      return FadeTransition(
                        opacity: Tween<double>(begin: 0.0, end: 1.0).animate(
                          CurvedAnimation(
                            parent: animation,
                            curve: const Interval(
                              0.0,
                              0.75,
                              curve: Curves.easeOut,
                            ),
                          ),
                        ),
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0.0, 0.025),
                            end: Offset.zero,
                          ).animate(curved),
                          child: ScaleTransition(
                            scale: Tween<double>(
                              begin: 0.965,
                              end: 1.0,
                            ).animate(curved),
                            child: child,
                          ),
                        ),
                      );
                    },
              );
            }
            return null;
          },
        );
      },
    );
  }
}
