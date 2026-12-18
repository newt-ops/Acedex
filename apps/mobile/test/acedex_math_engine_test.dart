import 'package:flutter/material.dart';
import 'package:flutter_math_fork/flutter_math.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:acedex/core/math/acedex_math_formula.dart';
import 'package:acedex/core/math/acedex_math_text.dart';
import 'package:acedex/core/math/latex_normalizer.dart';
import 'package:acedex/core/math/math_content_tokenizer.dart';
import 'package:acedex/core/theme/app_theme.dart';
import 'package:acedex/features/ai_study/models/ai_study_models.dart';
import 'package:acedex/features/ai_study/widgets/ai_topic_workspace_view.dart';
import 'package:acedex/features/study/models/study_models.dart';
import 'package:acedex/features/study/widgets/smart_notes_reader_sheet.dart';
import 'package:acedex/features/study/widgets/topic_drill_engine_sheet.dart';

void main() {
  group('LatexNormalizer', () {
    test('repairs JSON control-character corruptions and double backslashes', () {
      const mangled = '\x0crac{1}{2} + \\sin(\x09heta) - \x0dho + \x08eta';
      expect(
        LatexNormalizer.recoverCorruptedEscapes(mangled),
        r'\frac{1}{2} + \sin(\theta) - \rho + \beta',
      );
      expect(
        LatexNormalizer.collapseDoubleEscapes(r'\\frac{a}{b} + \\sqrt{x}'),
        r'\frac{a}{b} + \sqrt{x}',
      );
    });

    test('converts ASCII & Unicode curriculum formulas to TeX', () {
      expect(
        LatexNormalizer.toTex('R = c * t / 2', isStandaloneFormula: true),
        r'R = \frac{c \cdot t}{2}',
      );
      expect(
        LatexNormalizer.toTex('Kw = [H₃O⁺][OH⁻] = 1.0 × 10⁻¹⁴', isStandaloneFormula: true),
        r'Kw = [H_{3}O^{+}][OH^{-}] = 1.0 \times 10^{-14}',
      );
      expect(
        LatexNormalizer.toTex('A₁ · v₁ = A₂ · v₂', isStandaloneFormula: true),
        r'A_{1} \cdot v_{1} = A_{2} \cdot v_{2}',
      );
      expect(
        LatexNormalizer.toTex(
          'v_av = ΔS / Δt = (X_f - X_i) / (t_f - t_i)',
          isStandaloneFormula: false,
        ),
        r'v_{\text{av}} = \frac{\Delta S}{\Delta t} = \frac{X_{f} - X_{i}}{t_{f} - t_{i}}',
      );
      expect(
        LatexNormalizer.toTex(
          'a_av = Δv / Δt = (v_f - v_i) / t',
          isStandaloneFormula: false,
        ),
        r'a_{\text{av}} = \frac{\Delta v}{\Delta t} = \frac{v_{f} - v_{i}}{t}',
      );
      expect(
        LatexNormalizer.toTex(
          'ε = -N (ΔΦ_B / Δt)',
          isStandaloneFormula: false,
        ),
        r'\varepsilon = -N \left(\frac{\Delta \Phi_{B}}{\Delta t}\right)',
      );
    });
  });

  group('MathContentTokenizer', () {
    test('splits mixed prose, inline/block LaTeX, and naked commands while preserving currency', () {
      const input =
          r'Compute $\frac{x^2 - 1}{x - 1}$ when $x \to 1$, cost is $100 or \$50, block $$\int_a^b f(x)\,dx = F(b) - F(a)$$ and naked \sqrt{16}.';
      final segments = MathContentTokenizer.tokenize(input);

      expect(
        segments.where((s) => s.type == MathSegmentType.inlineMath).map((s) => s.content),
        containsAll([r'\frac{x^2 - 1}{x - 1}', r'x \to 1', r'\sqrt{16}']),
      );
      expect(
        segments.where((s) => s.type == MathSegmentType.blockMath).map((s) => s.content),
        [r'\int_a^b f(x)\,dx = F(b) - F(a)'],
      );
      final combinedText =
          segments.where((s) => s.type == MathSegmentType.text).map((s) => s.content).join(' ');
      expect(combinedText, contains(r'$100 or $50'));
    });
  });

  group('AcedexMath Widgets', () {
    testWidgets('AcedexMathText & AcedexMathFormula render TeX cleanly without overflow in Light & Dark modes',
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
            home: const Scaffold(
              body: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AcedexMathText(
                    r'Range is $R = \frac{v_0^2 \sin(2\theta)}{g}$ for projectile motion.',
                  ),
                  SizedBox(height: 12),
                  AcedexMathFormula(
                    expr: r'\varepsilon = -N \frac{\Delta \Phi_B}{\Delta t}',
                  ),
                  SizedBox(height: 12),
                  AcedexMathFormula(
                    expr: r'\frac{broken',
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump();
        expect(find.byType(Math), findsWidgets);
        expect(find.textContaining('broken'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });

    testWidgets('TopicDrillEngineSheet renders LaTeX stem, options, hint, and rationale cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final subject = SubjectCurriculum(
        id: 'phy',
        name: 'Physics',
        mastery: 50,
        lastTopicId: 'u2',
        iconData: HugeIcons.strokeRoundedAtom02,
        color: Colors.green,
        units: const [],
      );

      const questions = [
        DrillQuestionItem(
          topicCode: 'PHY-G12-U02-Q01',
          difficulty: 'Medium',
          q: r'What is the critical angle relation for total internal reflection $\sin(\theta_c) = \frac{n_2}{n_1}$?',
          options: [
            r'$n_1 > n_2$ with $\theta_c = \arcsin\left(\frac{n_2}{n_1}\right)$',
            r'$n_2 > n_1$ with $\theta_c = \frac{n_1}{n_2}$',
            r'$n_1 = n_2$',
            r'$\sin(\theta_c) = n_1 n_2$',
          ],
          correctIndex: 0,
          explanation: r'Because $\sin\theta_c \le 1$, total internal reflection requires $\frac{n_2}{n_1} < 1$.',
          sourceReference: r'Recall Snell law: $n_1 \sin\theta_1 = n_2 \sin\theta_2$.',
        ),
      ];

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: TopicDrillEngineSheet(
            questions: questions,
            headerBadge: 'Physics',
            headerTitle: 'Wave Optics',
            subject: subject,
            onDrillCompleted: (_, _, _) {},
          ),
        ),
      );
      await tester.pump();

      expect(find.byType(Math), findsWidgets);

      // Tap Hint
      await tester.tap(find.text('Hint'));
      await tester.pump();
      expect(find.byType(Math), findsWidgets);

      // Select Option A & Check Answer to reveal EUEE rationale with LaTeX
      await tester.tap(find.text('A'));
      await tester.pump();
      await tester.tap(find.text('Check Answer'));
      await tester.pump();

      expect(tester.takeException(), isNull);
    });

    testWidgets('SmartNotesReaderSheet renders LaTeX formulas & notes without monospace fallback',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final subject = SubjectCurriculum(
        id: 'mat',
        name: 'Mathematics',
        mastery: 40,
        lastTopicId: 'u1',
        iconData: HugeIcons.strokeRoundedFunction,
        color: Colors.green,
        units: const [],
      );

      const topic = StudyTopic(
        id: 't1',
        code: '1.1',
        title: 'Infinite Series',
        notes: TopicNotes(
          summary: [r'A geometric series $\sum ar^n$ converges iff $|r| < 1$.'],
          formulas: [
            FormulaItem(
              name: 'Infinite Sum',
              expr: r'S_\infty = \frac{a_1}{1 - r}',
              vars: r'where $a_1$ is first term and $|r| < 1$',
            ),
          ],
          tips: [r'Always test $|r| < 1$ first.'],
          conceptCheck: ConceptCheck(
            q: r'Sum of $1 + \frac{1}{2} + \frac{1}{4} + \dots$?',
            options: ['2', '1'],
            correctIdx: 0,
            feedback: r'Using $S = \frac{1}{1 - 1/2} = 2$.',
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: Scaffold(
            body: SmartNotesReaderSheet(
              topic: topic,
              subject: subject,
              onToggleBookmark: () {},
              onToggleComplete: () {},
              onDrillTopic: () {},
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(Math), findsWidgets);

      // Switch to Key Formulas tab
      await tester.tap(find.textContaining('Formulas'));
      await tester.pump();
      expect(find.byType(AcedexMathFormula), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'AiSubjectModulesScreen renders Physics math topics cleanly, hides collapsed pill soup, and unifies header progress',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      const overview = AiTopicProgramOverview(
        hasProgram: true,
        canGenerateToday: false,
        requiresAd: false,
        subjectSummaries: [
          AiTopicSubjectSummary(
            subjectCode: 'PHY',
            subjectName: 'Physics',
            totalModules: 10,
            completedModules: 0,
            masteryPercentage: 1,
            hasTopicBank: true,
          ),
        ],
      );

      const modules = [
        TopicModuleItem(
          moduleId: 'PHY-M01',
          subjectCode: 'PHY',
          subjectName: 'Physics',
          streamCategory: 'natural',
          moduleNumber: 1,
          phase: 'Phase I: Foundational Core',
          title: 'Measurement Standards, Precision & Vector Analysis',
          rationale: 'Builds SI measurement and vector foundations.',
          references: [
            TopicReadingReference(
              grade: 9,
              unitNumber: 1,
              unitCode: 'PHY-G09-U01',
              unitTitle: 'Physics & Human Society',
              pages: 'pp. 1–10',
              hasQuickNotes: true,
            ),
          ],
          sequence: [
            TopicLearningStep(
              stepNumber: 1,
              text:
                  'Metric prefixes: convert 10^(12) to 10^(-12); resolve A_x = A cos theta, A_y = A sin theta along hat{i}, hat{j}, hat{k}',
              grade: 9,
              unitNumber: 1,
              unitCode: 'PHY-G09-U01',
              pages: 'pp. 1–10',
            ),
            TopicLearningStep(
              stepNumber: 2,
              text:
                  r'Average Velocity: v_av = ΔS / Δt = (X_f - X_i) / (t_f - t_i); Average Acceleration: a_av = Δv / Δt = (v_f - v_i) / t; Faraday Law: ε = -N (ΔΦ_B / Δt)',
            ),
            TopicLearningStep(
              stepNumber: 3,
              text: r'Vector products: compute vec{A} \cdot vec{B} = AB cos theta and vec{A} \times vec{B}',
            ),
          ],
          prerequisites: [],
          masteryCheckpoint: 'Resolve vectors',
          completedSteps: [],
          isCompleted: false,
          progressPercentage: 0,
        ),
        TopicModuleItem(
          moduleId: 'PHY-M02',
          subjectCode: 'PHY',
          subjectName: 'Physics',
          streamCategory: 'natural',
          moduleNumber: 2,
          phase: 'Phase II: Advanced Dynamics',
          title: 'Kinematics & Free Fall',
          rationale: 'Core motion laws.',
          references: [
            TopicReadingReference(
              grade: 10,
              unitNumber: 2,
              unitCode: 'PHY-G10-U02',
              unitTitle: 'Kinematics',
              pages: 'pp. 20–40',
              hasQuickNotes: false,
            ),
          ],
          sequence: [
            TopicLearningStep(stepNumber: 1, text: 'Velocity vectors'),
          ],
          prerequisites: [],
          masteryCheckpoint: 'Motion equations',
          completedSteps: [],
          isCompleted: false,
          progressPercentage: 0,
        ),
      ];

      final revision = ValueNotifier<int>(0);
      addTearDown(revision.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: AiSubjectModulesScreen(
            revisionListenable: revision,
            getOverview: () => overview,
            subjectCode: 'PHY',
            getModules: () => modules,
            getIsLoadingModules: () => false,
            getModulesError: () => null,
            onRetryLoadModules: () {},
            onOpenModule: (_) {},
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Single header metric, no unexplained weekly/daily study metric clutter
      expect(find.text('0/10 modules · 1%'), findsOneWidget);
      expect(find.textContaining('8.3h/wk'), findsNothing);

      // All module cards start collapsed by default (no auto-expansion without tap)
      expect(find.text('Refs:'), findsNothing);
      expect(find.text('G10 U2 • pp. 20–40'), findsNothing);
      expect(find.text('G9 U1 • pp. 1–10'), findsNothing);

      // Tap M1 chevron to expand topics
      await tester.tap(find.byTooltip('Show topics').first);
      await tester.pumpAndSettle();

      // Expanded card (M1) shows math widgets without raw ASCII math tokens,
      // hides per-topic accent ref badges, and moves refs to compact footer.
      expect(find.byType(Math), findsWidgets);
      expect(find.textContaining('10^(12)'), findsNothing);
      expect(find.textContaining('hat{i}'), findsNothing);
      expect(find.textContaining('vec{A}'), findsNothing);
      expect(find.textContaining('A_x'), findsNothing);
      expect(find.textContaining('v_av'), findsNothing);
      expect(find.textContaining('a_av'), findsNothing);
      expect(find.textContaining('Φ_B'), findsNothing);
      expect(find.text('Refs:'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
