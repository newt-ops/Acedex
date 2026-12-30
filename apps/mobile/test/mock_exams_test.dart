import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acedex/core/theme/app_theme.dart';
import 'package:acedex/features/mock_exams/models/mock_exam_models.dart';
import 'package:acedex/features/mock_exams/screens/mock_exam_review_screen.dart';
import 'package:acedex/features/mock_exams/screens/mock_exam_simulator_screen.dart';
import 'package:acedex/features/mock_exams/services/mock_exam_pdf_builder.dart';
import 'package:acedex/features/mock_exams/services/mock_exam_service.dart';
import 'package:acedex/features/mock_exams/widgets/mock_exam_pdf_sheet.dart';

MockExamPaper _samplePaper() {
  return const MockExamPaper(
    id: 'mock_1',
    examCode: 'MAT-MOCK-V1',
    subjectCode: 'MAT',
    subjectName: 'Mathematics',
    streamCategory: 'common',
    title: 'Mathematics Mock Exam — Version 1',
    versionNumber: 1,
    durationMinutes: 180,
    totalQuestions: 2,
    instructions: ['Choose the single best answer.'],
    sections: [
      MockExamSection(
        id: 'sec-1',
        title: 'Section I: Algebra',
        directions: 'Answer all items.',
        passage: 'Use the function f(x) = 2x + 3 for items 1–2.',
      ),
    ],
    questions: [
      MockExamQuestion(
        number: 1,
        externalId: 'MAT-MOCK-V1-Q001',
        sectionId: 'sec-1',
        difficulty: 'easy',
        question: r'What is $f(2)$?',
        options: [
          MockExamOption(id: 'A', text: r'$5$'),
          MockExamOption(id: 'B', text: r'$7$'),
          MockExamOption(id: 'C', text: r'$9$'),
          MockExamOption(id: 'D', text: r'$11$'),
        ],
        correctOptionId: 'B',
        explanation: r'$f(2)=2(2)+3=7$.',
      ),
      MockExamQuestion(
        number: 2,
        externalId: 'MAT-MOCK-V1-Q002',
        sectionId: 'sec-1',
        difficulty: 'medium',
        question: r'What is $f^{-1}(7)$?',
        options: [
          MockExamOption(id: 'A', text: r'$1$'),
          MockExamOption(id: 'B', text: r'$2$'),
          MockExamOption(id: 'C', text: r'$3$'),
          MockExamOption(id: 'D', text: r'$4$'),
        ],
        correctOptionId: 'B',
        explanation: r'Solve $2x+3=7 \Rightarrow x=2$.',
      ),
    ],
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('MockExamPdfBuilder embeds dark transparent logo, offline KaTeX, A4 2-column layout, and toggles Answer Key', () {
    final paper = _samplePaper();

    final paperOnly = MockExamPdfBuilder.buildHtml(
      paper,
      mode: MockExamPdfMode.paperOnly,
    );
    expect(paperOnly, contains('assets/images/acedex_logo_mark_dark.png'));
    expect(paperOnly, contains('assets/katex/katex.min.css'));
    expect(paperOnly, contains('assets/katex/katex.min.js'));
    expect(paperOnly, contains('size: A4 portrait'));
    expect(paperOnly, contains('column-count: 2'));
    expect(paperOnly, contains('Use the function f(x) = 2x + 3'));
    expect(paperOnly, isNot(contains('ANSWER KEY &amp; EXPLANATIONS')));

    final full = MockExamPdfBuilder.buildHtml(
      paper,
      mode: MockExamPdfMode.paperWithKey,
    );
    expect(full, contains('MOCK EXAM BOOKLET'));
    expect(full, contains('ANSWER KEY &amp; EXPLANATIONS'));
    expect(full, contains('page-break'));

    final keyOnly = MockExamPdfBuilder.buildHtml(
      paper,
      mode: MockExamPdfMode.answerKeyOnly,
    );
    expect(keyOnly, isNot(contains('MOCK EXAM BOOKLET')));
    expect(keyOnly, contains('ANSWER KEY &amp; EXPLANATIONS'));
  });

  test('MockExamService grades unlocked exam offline accurately', () {
    final paper = _samplePaper();
    final res = MockExamService.instance.gradeOffline(
      paper: paper,
      attemptId: 'att_1',
      answers: {'MAT-MOCK-V1-Q001': 'B', 'MAT-MOCK-V1-Q002': 'A'},
      durationSeconds: 300,
    );

    expect(res.score, 1);
    expect(res.totalQuestions, 2);
    expect(res.percentage, 50.0);
    expect(res.passed, isFalse);
    expect(res.offlineGraded, isTrue);
  });

  testWidgets('MockExamPdfSheet lets student pick any of the 3 PDF booklet modes', (tester) async {
    MockExamPdfMode? picked;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: MockExamPdfSheet(
            examTitle: 'Mathematics Mock Exam — Version 1',
            onSelect: (m) => picked = m,
          ),
        ),
      ),
    );

    expect(find.text('Exam Paper'), findsOneWidget);
    expect(find.text('Paper + Answer Key'), findsOneWidget);
    expect(find.text('Answer Key Only'), findsOneWidget);

    await tester.tap(find.text('Paper + Answer Key'));
    expect(picked, MockExamPdfMode.paperWithKey);
  });

  testWidgets('MockExamSimulatorScreen navigates, flags, opens navigator, and submits to review', (tester) async {
    final paper = _samplePaper();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MockExamSimulatorScreen(paper: paper),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('mock_exam_timer')), findsOneWidget);
    expect(find.text('Q1 / 2'), findsOneWidget);

    // Flag Q1 and choose B
    await tester.tap(find.byKey(const Key('mock_flag_button')));
    await tester.pump();
    await tester.tap(find.text('B'));
    await tester.pump();

    // Open navigator sheet and confirm 1/2 answered, 1 flagged
    await tester.tap(find.byKey(const Key('mock_navigator_button')));
    await tester.pumpAndSettle();
    expect(find.text('1/2 answered'), findsOneWidget);
    expect(find.text('1 flagged'), findsOneWidget);
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();

    expect(find.text('Q2 / 2'), findsOneWidget);
    await tester.tap(find.text('B'));
    await tester.pump();

    // Submit & confirm
    await tester.tap(find.byKey(const Key('mock_submit_btn')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Submit').last);
    await tester.pumpAndSettle();

    expect(find.byType(MockExamReviewScreen), findsOneWidget);
    expect(find.text('100.0%'), findsOneWidget);
    expect(find.text('2 / 2 correct'), findsOneWidget);
  });
}
