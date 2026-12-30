import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acedex/core/models/user_profile.dart';
import 'package:acedex/core/theme/app_theme.dart';
import 'package:acedex/core/ui/feedback/acedex_skeleton.dart';
import 'package:acedex/features/profile/screens/profile_screen.dart';
import 'package:acedex/features/progress/models/progress_models.dart';
import 'package:acedex/features/progress/screens/progress_screen.dart';
import 'package:acedex/features/progress/services/progress_analytics_service.dart';

class _DelayedProgressRepo implements ProgressAnalyticsRepository {
  final Completer<ProgressAnalyticsData> completer =
      Completer<ProgressAnalyticsData>();

  @override
  Future<ProgressAnalyticsData> fetchAnalytics() => completer.future;

  @override
  Future<ProgressAnalyticsData?> getCachedAnalytics() async => null;

  @override
  Future<void> saveCachedAnalytics(ProgressAnalyticsData data) async {}
}

ProgressAnalyticsData _realAnalytics() {
  final base = ProgressAnalyticsData.emptyBaseline(
    stream: 'natural',
    dailyGoalMinutes: 90,
    completedUnitsCount: 14,
    totalUnitsFallback: 200,
    todayCompletedMinutes: 60,
  );
  return ProgressAnalyticsData(
    stream: 'natural',
    dailyGoalMinutes: 90,
    currentStreak: 5,
    longestStreak: 11,
    timeframes: {
      for (final tf in ProgressTimeframe.values)
        tf: TimeframeData(
          readinessPct: 54,
          projectedScore: 422,
          percentile: 'Top 12%',
          delta: '+4.0%',
          subcopy: 'Steady pace.',
          coveragePct: 7,
          accuracyPct: 82,
          consistencyPct: 71,
          completedUnits: 14,
          totalUnits: 200,
          assessmentsCount: 4,
          dailyGoalMinutes: 90,
          activeDays: 5,
          windowDays: 7,
          footerHours: '6.0 hrs',
          footerAcc: '82.0%',
          footerQs: '40 Qs',
          points: base.timeframes[tf]!.points,
        ),
    },
    heatmapDays: base.heatmapDays,
    simulatorSubjects: base.simulatorSubjects,
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  final skeletons = <String, Widget>{
    'Dashboard': const AcedexDashboardSkeleton(),
    'Study (grid)': const AcedexStudySkeleton(isGridMode: true),
    'Study (list)': const AcedexStudySkeleton(isGridMode: false),
    'AI Study': const AcedexAiStudySkeleton(),
    'AI Modules': const SingleChildScrollView(child: AcedexAiModulesSkeleton()),
    'Progress': const AcedexProgressSkeleton(),
    'Profile': const AcedexProfileSkeleton(),
    'Challenge Calendar': const AcedexChallengeCalendarSkeleton(),
    'Mock Exams Grid': const SizedBox(height: 640, child: AcedexMockExamsGridSkeleton()),
    'Mock Exams Versions': const SizedBox(height: 520, child: AcedexMockExamsVersionsSkeleton()),
    'Wallet Sheet': const AcedexWalletTransactionsSkeleton(),
  };

  for (final entry in skeletons.entries) {
    testWidgets('${entry.key} skeleton renders cleanly in light & dark modes',
        (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            themeMode: mode,
            home: Scaffold(body: entry.value),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.byType(AcedexShimmerScope), findsAtLeastNWidgets(1));
        expect(tester.takeException(), isNull);
      }
    });
  }

  testWidgets('AcedexShimmerScope respects disableAnimations accessibility flag',
      (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: Scaffold(
            body: AcedexDashboardSkeleton(),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byType(AcedexShimmerScope), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProgressScreen keeps shimmer skeleton until real analytics complete',
      (tester) async {
    final repo = _DelayedProgressRepo();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ProgressScreen(
            user: const UserProfile(
              id: 'u1',
              acedexId: 'ACX-26-0001',
              displayName: 'Test Student',
              grade: 12,
              stream: 'natural',
              role: 'student',
              status: 'active',
            ),
            analyticsRepository: repo,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));

    // Must still be showing skeleton; zero-baseline UI must NOT flash prematurely
    expect(find.byType(AcedexProgressSkeleton), findsOneWidget);
    expect(find.text('6.0 hrs'), findsNothing);
    expect(find.text('0 / 200 units'), findsNothing);

    // Complete real data fetch -> skeleton fades cleanly to real hydrated content
    repo.completer.complete(_realAnalytics());
    await tester.pumpAndSettle();

    expect(find.byType(AcedexProgressSkeleton), findsNothing);
    expect(find.text('14 / 200 units'), findsOneWidget);
    expect(find.text('6.0 hrs'), findsOneWidget);
  });

  testWidgets('ProfileScreen does not flash hardcoded default mock name',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: ProfileScreen(
            user: null,
            onSignOut: () {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 50));

    // Skeleton is visible while hydrating and mock name never appears
    expect(find.byType(AcedexProfileSkeleton), findsOneWidget);
    expect(find.text('Aymen Mubarek'), findsNothing);

    await tester.pumpAndSettle();
    expect(find.text('Aymen Mubarek'), findsNothing);
  });
}
