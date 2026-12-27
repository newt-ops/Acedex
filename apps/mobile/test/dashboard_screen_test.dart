import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acedex/core/config/feature_flags.dart';
import 'package:acedex/core/models/user_profile.dart';
import 'package:acedex/core/storage/auth_storage.dart';
import 'package:acedex/features/home/models/dashboard_data.dart';
import 'package:acedex/features/home/screens/dashboard_screen.dart';
import 'package:acedex/features/home/widgets/add_study_plan_sheet.dart';
import 'package:acedex/features/home/widgets/curriculum_bento_grid.dart';
import 'package:acedex/features/home/widgets/formula_flashcards_carousel.dart';
import 'package:acedex/features/home/widgets/hero_countdown_card.dart';
import 'package:acedex/features/home/widgets/study_plan_section.dart';

void main() {
  const testUser = UserProfile(
    id: 'usr_test_1',
    acedexId: 'ACX-26-0001',
    displayName: 'Abebe Kebede',
    phone: '+251911223344',
    gender: 'male',
    grade: 12,
    stream: 'natural',
    role: 'student',
    status: 'active',
  );

  final sampleTasks = [
    const StudyTaskItem(
      id: 'sample-1',
      title: 'Physics: Electromagnetism Formula Review',
      subject: 'Physics',
      duration: '15m',
      completed: true,
    ),
    const StudyTaskItem(
      id: 'sample-2',
      title: 'Mathematics: Definite Integrals Past Set',
      subject: 'Math',
      duration: '20m',
      completed: true,
    ),
    const StudyTaskItem(
      id: 'sample-3',
      title: 'Chemistry: Galvanic Cells & Electrochemistry',
      subject: 'Chemistry',
      duration: '25m',
      completed: false,
    ),
    const StudyTaskItem(
      id: 'sample-4',
      title: 'Biology: Molecular Genetics Enzymes Check',
      subject: 'Biology',
      duration: '15m',
      completed: false,
    ),
  ];

  Widget createDashboardHarness({UserProfile? user, List<StudyTaskItem>? tasks}) {
    return MaterialApp(
      home: Scaffold(
        body: DashboardScreen(
          user: user ?? testUser,
          initialTasks: tasks,
          initialUnitsMastered: 0,
          initialTotalUnits: 237,
          initialAccuracyPct: 0.0,
          initialExamDate: DateTime(2026, 6, 8, 9, 0),
        ),
      ),
    );
  }

  void configureViewport(WidgetTester tester) {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
  }

  group('DashboardScreen Full Inside UI Showcase Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      AuthStorage.instance.dailyFocusGoalMinutesNotifier.value = 0;
      AuthStorage.instance.dailyFocusCompletedMinutesNotifier.value = 0;
      FeatureFlags.enableFlashcards = true;
      FeatureFlags.enableSmartNotes = true;
    });

    testWidgets('renders all canonical inside dashboard sections starting at 0 focus time and no Continue button', (tester) async {
      configureViewport(tester);
      await tester.pumpWidget(createDashboardHarness());
      await tester.pump();

      // Section 1: Hero Remaining Study Time Countdown Card (No Continue button, no Readiness button, no grade badge)
      expect(find.byType(HeroCountdownCard), findsOneWidget);
      expect(find.text('G12 • NATURAL SCIENCE'), findsNothing);
      expect(find.text('STUDY TIME REMAINING'), findsOneWidget);
      expect(find.text('Until EUEE Exam'), findsNothing);
      expect(find.text('EUEE'), findsOneWidget);
      expect(find.text('Countdown'), findsNothing);
      expect(find.text('Readiness'), findsNothing);
      expect(find.text('Continue Unit 4'), findsNothing);

      // Section 2: Live Curriculum Bento Grid starts at 0 / 0m
      expect(find.byType(CurriculumBentoGrid), findsOneWidget);
      expect(find.text('Curriculum Pulse'), findsOneWidget);
      expect(find.text('Live Metrics'), findsNothing);
      expect(find.text('Last 120 questions'), findsNothing);
      expect(find.text('Today'), findsNothing);
      expect(find.text('0 / 237'), findsOneWidget);
      expect(find.text('0.0%'), findsOneWidget);
      expect(find.text('0 / 0m'), findsOneWidget);
      expect(find.text('+15m'), findsNothing);
      expect(find.text('Top 5%'), findsOneWidget);

      // Section 3: Today's Study Plan (Empty by default, no '0 planned' / 'x of x done' badge)
      expect(find.byType(StudyPlanSection), findsOneWidget);
      expect(find.text("Today's Study Plan"), findsOneWidget);
      expect(find.text('0 planned'), findsNothing);
      expect(find.text('No Tasks Planned Yet'), findsNothing);
      expect(find.text('No tasks yet'), findsOneWidget);
      expect(find.text('Add task'), findsOneWidget);
      expect(find.text('Add'), findsOneWidget);

      // Section 5: Formula Flashcards (When enabled)
      expect(find.byType(FormulaFlashcardsCarousel), findsOneWidget);
      expect(find.text('Formula Flashcards'), findsOneWidget);
    });

    testWidgets('Hero card renders study time remaining countdown tiles without Readiness toggle', (tester) async {
      configureViewport(tester);
      await tester.pumpWidget(createDashboardHarness());
      await tester.pump();

      expect(find.text('STUDY TIME REMAINING'), findsOneWidget);
      expect(find.text('DAYS'), findsOneWidget);
      expect(find.text('HOURS'), findsOneWidget);
      expect(find.text('MINS'), findsOneWidget);
      expect(find.text('Readiness'), findsNothing);
      expect(find.text('Exam Readiness'), findsNothing);
    });

    testWidgets('Bento grid: Daily Focus uses calibrated onboarding goal and updates when tasks complete',
        (tester) async {
      await AuthStorage.instance.setDailyFocusGoalMinutes(90);
      configureViewport(tester);
      await tester.pumpWidget(createDashboardHarness(tasks: sampleTasks));
      await tester.pumpAndSettle();

      // Initially 2 completed sample tasks (15m + 20m = 35m) out of 90m onboarding goal
      expect(find.text('35 / 90m'), findsOneWidget);

      // Completing 25m task advances Daily Focus to 60 / 90m
      await tester.tap(find.text('Chemistry: Galvanic Cells & Electrochemistry'));
      await tester.pumpAndSettle();
      expect(find.text('60 / 90m'), findsOneWidget);

      // Tap Stream Standing card to toggle Weekly -> All-Time via icon/tooltip state
      expect(find.text('WEEKLY'), findsNothing);
      expect(find.byTooltip('Weekly Standing'), findsOneWidget);
      expect(find.text('Top 5%'), findsOneWidget);
      expect(find.text('2,480 XP'), findsOneWidget);

      await tester.tap(find.text('Top 5%'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));

      expect(find.text('ALL-TIME'), findsNothing);
      expect(find.byTooltip('All-Time Standing'), findsOneWidget);
      expect(find.text('Top 3%'), findsOneWidget);
      expect(find.text('18,940 XP'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('Study plan: toggling tasks updates state without done-count badge or congratulation banner',
        (tester) async {
      configureViewport(tester);
      await tester.pumpWidget(createDashboardHarness(tasks: sampleTasks));
      await tester.pump();

      expect(find.text('2 of 4 done'), findsNothing);

      await tester.tap(find.text('Chemistry: Galvanic Cells & Electrochemistry'));
      await tester.pumpAndSettle();
      expect(find.text('3 of 4 done'), findsNothing);

      await tester.tap(find.text('Biology: Molecular Genetics Enzymes Check'));
      await tester.pumpAndSettle();

      expect(find.text('4 of 4 done'), findsNothing);
      expect(find.text('All daily goals complete! +50 XP'), findsNothing);
      expect(
        find.descendant(
          of: find.byType(StudyPlanSection),
          matching: find.text('100%'),
        ),
        findsNothing,
      );
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('Study plan: AddStudyPlanSheet uses custom duration wheel without start/end range', (tester) async {
      configureViewport(tester);
      await tester.pumpWidget(createDashboardHarness());
      await tester.pump();

      expect(find.text('0 planned'), findsNothing);

      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      expect(find.byType(AddStudyPlanSheet), findsOneWidget);
      // Removed uppercase section labels, start/end time range, mode controls, slider
      expect(find.text('SUBJECT'), findsNothing);
      expect(find.text('TOPIC'), findsNothing);
      expect(find.text('TIME RANGE'), findsNothing);
      expect(find.text('MODE'), findsNothing);
      expect(find.text('START'), findsNothing);
      expect(find.text('END'), findsNothing);
      expect(find.byKey(const Key('start_time_picker_button')), findsNothing);
      expect(find.byKey(const Key('end_time_picker_button')), findsNothing);
      expect(find.byType(RangeSlider), findsNothing);
      expect(find.text('Electromagnetism • Unit 4'), findsNothing);

      // Default 45m, tap Custom to show wheel dial, then pick 2h preset
      expect(
        find.descendant(
          of: find.byKey(const Key('selected_duration_readout')),
          matching: find.text('45m'),
        ),
        findsNothing, // Text widget itself has key 'selected_duration_readout'
      );
      expect(find.byKey(const Key('selected_duration_readout')), findsOneWidget);
      await tester.tap(find.text('Custom'));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('custom_duration_wheel_picker')), findsOneWidget);
      expect(find.byKey(const Key('duration_hours_wheel')), findsOneWidget);
      expect(find.byKey(const Key('duration_minutes_wheel')), findsOneWidget);

      await tester.tap(find.text('2h').first);
      await tester.pumpAndSettle();

      final inputFinder = find.byType(TextField);
      expect(inputFinder, findsOneWidget);
      await tester.enterText(inputFinder, 'Physics: Wave Optics Review');
      await tester.pump();

      await tester.tap(find.text('Add to Plan'));
      await tester.pump(const Duration(milliseconds: 700));
      await tester.pumpAndSettle();

      expect(find.byType(AddStudyPlanSheet), findsNothing);
      expect(find.text('Physics: Wave Optics Review'), findsOneWidget);
      expect(find.text('0 of 1 done'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('Curriculum Pulse scopes total and mastered units to user track', (tester) async {
      configureViewport(tester);
      final initialUnits = AuthStorage.instance.completedUnitsNotifier.value;
      addTearDown(() => AuthStorage.instance.completedUnitsNotifier.value = initialUnits);
      SharedPreferences.setMockInitialValues({
        'acedex_completed_units': [
          'PHY-G12-U01',
          'ECO-G12-U01',
          'HIS-G12-U02',
        ],
      });
      await AuthStorage.instance.getCompletedUnits();

      const socialUser = UserProfile(
        id: 'usr_soc_1',
        acedexId: 'ACX-26-0002',
        displayName: 'Hanna Tesfaye',
        phone: '+251911223345',
        gender: 'female',
        grade: 12,
        stream: 'social',
        role: 'student',
        status: 'active',
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DashboardScreen(
              user: socialUser,
              initialTasks: const [],
              initialExamDate: DateTime(2026, 6, 8, 9, 0),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Social track totals 140 units and ignores PHY-G12-U01 (only ECO + HIS count -> 2)
      expect(find.text('2 / 140'), findsOneWidget);
    });

    testWidgets('Study plan: tasks can be deleted with the delete icon', (tester) async {
      configureViewport(tester);
      await tester.pumpWidget(createDashboardHarness(tasks: sampleTasks));
      await tester.pump();

      expect(find.text('2 of 4 done'), findsNothing);
      final deleteIconFinder = find.byWidgetPredicate(
        (widget) => widget is HugeIcon && widget.icon == HugeIcons.strokeRoundedDelete02,
      );
      expect(deleteIconFinder, findsNWidgets(4));

      await tester.tap(deleteIconFinder.first);
      await tester.pumpAndSettle();

      expect(find.text('Delete Task'), findsOneWidget);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Physics: Electromagnetism Formula Review'), findsNothing);
      expect(find.text('1 of 3 done'), findsNothing);
      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('Formula flashcard: tap flips card 180 degrees to show formula and tip',
        (tester) async {
      configureViewport(tester);
      await tester.pumpWidget(createDashboardHarness());
      await tester.pump();

      expect(find.text("Faraday's Law"), findsOneWidget);
      await tester.tap(find.text("Faraday's Law"));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      expect(find.text('ε = −N · (ΔΦ / Δt)'), findsOneWidget);
      expect(find.text('Tap to flip back'), findsOneWidget);
    });
  });
}
