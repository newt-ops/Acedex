import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acedex/core/config/feature_flags.dart';
import 'package:acedex/core/economy/economy.dart';
import 'package:acedex/core/models/user_profile.dart';
import 'package:acedex/features/study/models/study_models.dart';
import 'package:acedex/features/study/screens/study_screen.dart';
import 'package:acedex/features/study/widgets/curriculum_hero_card.dart';
import 'package:acedex/features/study/widgets/subject_pill_rail_and_search.dart';
import 'package:acedex/features/study/widgets/syllabus_unit_accordion.dart';
import 'package:acedex/features/study/widgets/topic_drill_engine_sheet.dart';
import 'package:acedex/features/study/widgets/unit_quick_notes_sheet.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  const testUser = UserProfile(
    id: 'usr_test_study',
    acedexId: 'ACX-26-0002',
    displayName: 'Selamawit Tadesse',
    phone: '+251911998877',
    gender: 'female',
    grade: 12,
    stream: 'natural',
    role: 'student',
    status: 'active',
  );

  final mockTestCurriculum = {
    'physics': const SubjectCurriculum(
      id: 'physics',
      name: 'Physics',
      mastery: 82,
      lastTopicId: 'PHY-G12-U01',
      iconData: HugeIcons.strokeRoundedAtom01,
      color: Color(0xFF6E39CB),
      units: [
        StudyUnit(
          id: 'PHY-G12-U01',
          code: 'U1',
          unitCode: 'PHY-G12-U01',
          title: 'Application of Physics in Other Fields',
          examWeight: '15 Questions • Ethiopian Curriculum Bank',
          expanded: false,
          topics: [],
        ),
        StudyUnit(
          id: 'PHY-G12-U03',
          code: 'U3',
          unitCode: 'PHY-G12-U03',
          title: 'Fluid Mechanics',
          examWeight: '15 Questions • Ethiopian Curriculum Bank',
          expanded: false,
          topics: [],
        ),
      ],
    ),
    'mathematics': const SubjectCurriculum(
      id: 'mathematics',
      name: 'Mathematics',
      mastery: 88,
      lastTopicId: 'MAT-G12-U01',
      iconData: HugeIcons.strokeRoundedCalculate,
      color: Color(0xFF2563EB),
      units: [
        StudyUnit(
          id: 'MAT-G12-U01',
          code: 'U1',
          unitCode: 'MAT-G12-U01',
          title: 'Sequences and Series',
          examWeight: '15 Questions • Ethiopian Curriculum Bank',
          expanded: false,
          topics: [],
        ),
        StudyUnit(
          id: 'MAT-G12-U02',
          code: 'U2',
          unitCode: 'MAT-G12-U02',
          title: 'Introductions to Calculus',
          examWeight: '15 Questions • Ethiopian Curriculum Bank',
          expanded: false,
          topics: [],
        ),
        StudyUnit(
          id: 'MAT-G12-U03',
          code: 'U3',
          unitCode: 'MAT-G12-U03',
          title: 'Statistics',
          examWeight: '15 Questions • Ethiopian Curriculum Bank',
          expanded: false,
          topics: [],
        ),
        StudyUnit(
          id: 'MAT-G12-U04',
          code: 'U4',
          unitCode: 'MAT-G12-U04',
          title: 'Introduction to Linear Programming',
          examWeight: '15 Questions • Ethiopian Curriculum Bank',
          expanded: false,
          topics: [],
        ),
        StudyUnit(
          id: 'MAT-G12-U05',
          code: 'U5',
          unitCode: 'MAT-G12-U05',
          title: 'Mathematical Applications in Business',
          examWeight: '15 Questions • Ethiopian Curriculum Bank',
          expanded: false,
          topics: [],
        ),
      ],
    ),
    'chemistry': const SubjectCurriculum(
      id: 'chemistry',
      name: 'Chemistry',
      mastery: 71,
      lastTopicId: 'CHE-G12-U01',
      iconData: HugeIcons.strokeRoundedTestTube01,
      color: Color(0xFF0D9488),
      units: [],
    ),
    'biology': const SubjectCurriculum(
      id: 'biology',
      name: 'Biology',
      mastery: 79,
      lastTopicId: 'BIO-G12-U01',
      iconData: HugeIcons.strokeRoundedDna01,
      color: Color(0xFF16A34A),
      units: [],
    ),
  };

  Widget createStudyHarness({
    UserProfile? user,
    Map<String, SubjectCurriculum>? initialCurriculum,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: StudyScreen(
          user: user ?? testUser,
          initialCurriculum: initialCurriculum ?? mockTestCurriculum,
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

  group('StudyScreen Live Curriculum & 15-Question Assessment Tests', () {
    setUp(() {
      FeatureFlags.enableSmartNotes = true;
      EconomyService.instance.reset();
    });

    testWidgets('renders all core inside components without hardcoded data', (tester) async {
      configureViewport(tester);
      await tester.pumpWidget(createStudyHarness());
      await tester.pump();

      // Component 1: Subject Switcher Rail (single progress indicator, no filter bar)
      expect(find.byType(SubjectPillRailAndSearch), findsOneWidget);
      expect(find.text('Physics'), findsOneWidget);
      expect(find.text('Mathematics'), findsOneWidget);
      expect(find.text('Chemistry'), findsOneWidget);
      expect(find.text('Biology'), findsOneWidget);
      expect(find.text('0% Mastered'), findsNothing);
      expect(find.text('All Units'), findsNothing);
      expect(find.text('In Progress'), findsNothing);
      expect(find.text('Bookmarked'), findsNothing);

      // Component 2: Compact Next Action Bar (replaces duplicate hero card & mastery ring)
      expect(find.byType(CurriculumHeroCard), findsOneWidget);
      expect(find.text('Explore'), findsOneWidget);
      expect(find.text('G12 • NATIONAL CURRICULUM'), findsNothing);
      expect(find.text('MASTERY'), findsNothing);
      expect(find.text('UP NEXT'), findsNothing);

      // Component 3: Syllabus Unit Rows (simplified rows, zero "Tap to expand" or Completed badge)
      expect(find.byType(SyllabusUnitAccordion), findsOneWidget);
      expect(find.text('Syllabus Units'), findsOneWidget);
      expect(find.text('2 of 2'), findsOneWidget);
      expect(find.text('15 Qs'), findsWidgets);
      expect(find.text('Application of Physics in Other Fields'), findsOneWidget);
      expect(find.textContaining('Tap to expand'), findsNothing);
      expect(find.text('• Completed'), findsNothing);
    });

    testWidgets('switching to Mathematics shows all 5 Grade 12 units', (tester) async {
      configureViewport(tester);
      await tester.pumpWidget(createStudyHarness());
      await tester.pump();

      // Tap Mathematics in subject pill rail
      await tester.tap(find.text('Mathematics'));
      await tester.pumpAndSettle();

      // Hero card and syllabus reflect Mathematics with real unit titles
      expect(find.text('Sequences and Series'), findsWidgets);
      expect(find.text('Introductions to Calculus'), findsOneWidget);
      expect(find.text('Statistics'), findsOneWidget);
      expect(find.text('Introduction to Linear Programming'), findsOneWidget);
      expect(find.text('Mathematical Applications in Business'), findsOneWidget);
    });

    testWidgets('omits search bar, track subtitle, and filter tabs', (tester) async {
      configureViewport(tester);
      await tester.pumpWidget(createStudyHarness());
      await tester.pump();

      expect(find.text('Study'), findsOneWidget);
      expect(find.text('Natural Science Track'), findsNothing);
      expect(find.text('Social Science Track'), findsNothing);
      expect(find.byType(TextField), findsNothing);
      expect(find.text('All Units'), findsNothing);
      expect(find.text('In Progress'), findsNothing);
      expect(find.text('Bookmarked'), findsNothing);
      expect(find.text('Application of Physics in Other Fields'), findsOneWidget);
    });

    testWidgets('UnitQuickNotesSheet formats math expressions, header metadata, and CTA cleanly',
        (tester) async {
      configureViewport(tester);

      expect(
        UnitQuickNotesSheet.formatMathExpression('sin(theta_c) = n_2 / n_1 (cladding)'),
        'sin θ꜀ = n₂ / n₁',
      );
      expect(
        UnitQuickNotesSheet.formatMathExpression('R = c * t / 2'),
        'R = ct / 2',
      );
      expect(
        UnitQuickNotesSheet.formatMathExpression("f' = f_0 * (v +- v_r) / (v -+ v_s)"),
        'f′ = f₀ (v ± vᵣ) / (v ∓ vₛ)',
      );

      const completedPhysicsUnit = StudyUnit(
        id: 'phy_u1',
        code: 'U1',
        unitCode: 'PHY-G12-U01',
        title: 'Application of Physics in Other Fields',
        examWeight: '14% EUEE',
        expanded: false,
        topics: [],
        isCompleted: true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: UnitQuickNotesSheet(
              unit: completedPhysicsUnit,
              subject: mockTestCurriculum['physics']!,
              onCompleteAndUnlockAssessment: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Physics · Unit 1'), findsOneWidget);
      expect(find.textContaining('Weight:'), findsNothing);
      expect(find.text('Completed'), findsOneWidget);
      expect(find.text('Summary'), findsOneWidget);
      expect(find.text('Formulas'), findsOneWidget);
      expect(find.text('Exam Tip'), findsOneWidget);
      expect(find.text('Start Assessment'), findsOneWidget);

      expect(find.textContaining('PHY-G12-U01'), findsNothing);
      expect(find.text('CONCISE SYLLABUS SUMMARY'), findsNothing);
      expect(find.text('KEY FORMULAS & EQUATIONS'), findsNothing);
      expect(find.text('EUEE EXAM INSIGHT'), findsNothing);
      expect(find.text('Unit Completed • Launch Assessment'), findsNothing);
      expect(find.text('Copy'), findsNothing);
    });

    testWidgets('marking unit complete unlocks 15-question assessment card', (tester) async {
      configureViewport(tester);
      await tester.pumpWidget(createStudyHarness());
      await tester.pump();

      // Expand U1 (Physics)
      final u1Header = find.text('Application of Physics in Other Fields');
      await tester.tap(u1Header);
      await tester.pumpAndSettle();

      // Concise actions shown without explanatory sentence
      expect(find.textContaining('Check mark this unit'), findsNothing);
      expect(find.text('Quick Notes'), findsWidgets);
      expect(find.text('Complete Unit'), findsWidgets);

      // Tap "Complete Unit" to mark U1 done
      await tester.tap(find.text('Complete Unit').first);
      await tester.pumpAndSettle();

      // Now "Unit Assessment" card is visible with "Unlock" CTA and no "10 AC" label
      expect(find.text('Unit Assessment'), findsWidgets);
      expect(find.text('15 Qs'), findsWidgets);
      expect(find.text('10 AC'), findsNothing);
      expect(find.text('Unlock'), findsWidgets);

      // Once unlocked for this unit, the button switches to "Take Assessment"
      EconomyService.instance.markAssessmentUnlocked('PHY-G12-U01');
      await tester.pumpAndSettle();
      expect(find.text('Take Assessment'), findsWidgets);
    });

    testWidgets('toggles cleanly between Grid and List syllabus views', (tester) async {
      configureViewport(tester);
      await tester.pumpWidget(createStudyHarness());
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('study_view_grid_button')), findsOneWidget);
      expect(find.byKey(const Key('study_view_list_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('study_view_list_button')));
      await tester.pumpAndSettle();

      // List view shows inline expand chevrons
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsWidgets);

      await tester.tap(find.byKey(const Key('study_view_grid_button')));
      await tester.pumpAndSettle();
      expect(find.text('Application of Physics in Other Fields'), findsOneWidget);
    });

    testWidgets('initial load without curriculum displays loading / error state gracefully',
        (tester) async {
      configureViewport(tester);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StudyScreen(
              user: testUser,
              initialCurriculum: const {}, // Empty initial state to test live fetch state
            ),
          ),
        ),
      );
      await tester.pump();

      // Should display loading or error message when map is empty
      expect(find.textContaining('Curriculum'), findsWidgets);
    });

    testWidgets('TopicDrillEngineSheet renders interactive EUEE flow, rationale drawer & summary',
        (tester) async {
      configureViewport(tester);
      int? completedScore;
      int? completedTotal;

      const physicsSubject = SubjectCurriculum(
        id: 'phy',
        name: 'Physics',
        mastery: 50,
        lastTopicId: 'phy-u1',
        iconData: HugeIcons.strokeRoundedAtom01,
        color: Color(0xFF036D3D),
        units: [],
      );

      final sampleQuestions = [
        const DrillQuestionItem(
          topicCode: 'PHY-U1-Q1',
          topicTitle: 'Optics',
          difficulty: 'EUEE Standard',
          q: 'Which phenomenon enables optical fiber endoscopy?',
          options: [
            'Total Internal Reflection',
            'Rayleigh Scattering',
            'Diffraction',
            'Polarization',
          ],
          correctIndex: 0,
          explanation: 'Light reflects internally above the critical angle.',
        ),
        const DrillQuestionItem(
          topicCode: 'PHY-U1-Q2',
          topicTitle: 'Geophysics',
          difficulty: 'EUEE High-Yield',
          q: 'Which seismic wave cannot travel through liquids?',
          options: [
            'P-waves',
            'S-waves',
            'Sound waves',
            'Gamma waves',
          ],
          correctIndex: 1,
          explanation: 'Liquids cannot support transverse shear restoring forces.',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: TopicDrillEngineSheet(
            questions: sampleQuestions,
            headerBadge: 'Physics • 15-Q Assessment',
            headerTitle: 'U1 • Application of Physics',
            subject: physicsSubject,
            onDrillCompleted: (score, total, boost) {
              completedScore = score;
              completedTotal = total;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Physics • 15-Q Assessment'), findsOneWidget);
      expect(find.text('Question 1 of 2'), findsOneWidget);
      expect(find.text('0/2 Correct'), findsOneWidget);
      expect(find.text('Check Answer'), findsOneWidget);
      expect(find.text('PHY-U1-Q1'), findsNothing);

      // Select correct option A for Q1
      await tester.tap(find.text('Total Internal Reflection'));
      await tester.pumpAndSettle();
      expect(find.text('Check Answer'), findsOneWidget);

      await tester.tap(find.text('Check Answer'));
      await tester.pumpAndSettle();
      expect(find.text('CORRECT • EUEE RATIONALE'), findsOneWidget);
      expect(find.text('1/2 Correct'), findsOneWidget);
      expect(find.text('Next Question'), findsOneWidget);

      // Advance to Q2, pick wrong option A, check -> complete
      await tester.tap(find.text('Next Question'));
      await tester.pumpAndSettle();
      expect(find.text('Question 2 of 2'), findsOneWidget);

      await tester.tap(find.text('P-waves'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Check Answer'));
      await tester.pumpAndSettle();
      expect(find.text('ANSWER: B • EUEE RATIONALE'), findsOneWidget);
      expect(find.text('Complete Assessment'), findsOneWidget);

      await tester.tap(find.text('Complete Assessment'));
      await tester.pumpAndSettle();

      expect(completedScore, 1);
      expect(completedTotal, 2);
      expect(find.text('ASSESSMENT COMPLETE'), findsOneWidget);
      expect(find.text('1 / 2 Correct!'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('Review All 2 Questions'), findsOneWidget);
      expect(find.text('Back to Study Syllabus'), findsOneWidget);
    });
  });
}
