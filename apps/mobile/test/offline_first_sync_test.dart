import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acedex/core/ads/ads.dart';
import 'package:acedex/core/models/user_profile.dart';
import 'package:acedex/core/network/api_exception.dart';
import 'package:acedex/core/offline/offline_outbox_service.dart';
import 'package:acedex/core/offline/offline_vault_service.dart';
import 'package:acedex/core/storage/auth_storage.dart';
import 'package:acedex/core/theme/app_theme.dart';
import 'package:acedex/core/ui/feedback/acedex_state_views.dart';
import 'package:acedex/features/ai_study/models/ai_study_models.dart';
import 'package:acedex/features/ai_study/screens/ai_study_screen.dart';
import 'package:acedex/features/ai_study/services/ai_study_service.dart';
import 'package:acedex/features/ai_study/widgets/ai_welcome_view.dart';

class _ToggleableOfflineAiRepo implements AiStudyRepository {
  bool simulateOffline = true;

  @override
  Future<AiTopicProgramOverview?> getCachedOverview() async => null;

  @override
  Future<void> saveCachedOverview(AiTopicProgramOverview overview) async {}

  @override
  Future<AiTopicProgramOverview> fetchProgramOverview() async {
    if (simulateOffline) {
      throw const ApiException('Unable to connect to Acedex. Please check your internet connection.');
    }
    return const AiTopicProgramOverview(
      hasProgram: false,
      canGenerateToday: true,
      requiresAd: true,
      subjectSummaries: [
        AiTopicSubjectSummary(
          subjectCode: 'PHY',
          subjectName: 'Physics',
          totalModules: 10,
          completedModules: 0,
          masteryPercentage: 0,
          hasTopicBank: true,
        ),
      ],
    );
  }

  @override
  Future<List<TopicModuleItem>?> getCachedSubjectModules(String subjectCode) async => null;

  @override
  Future<void> saveCachedSubjectModules(String subjectCode, List<TopicModuleItem> modules) async {}

  @override
  Future<List<TopicModuleItem>> fetchSubjectModules(String subjectCode) async => const [];

  @override
  Future<AiTopicProgramOverview> generateProgram(
    AiCalibrationInput input, {
    String? adSessionId,
  }) async =>
      throw UnimplementedError();

  @override
  Future<TopicModuleItem> updateModuleProgress({
    required String moduleId,
    TopicModuleItem? existingModule,
    int? stepNumber,
    bool? stepCompleted,
    bool? isCompleted,
  }) async =>
      throw UnimplementedError();

  @override
  Future<TopicUnitMasteryResult> toggleUnitMastery({
    required String unitCode,
    required bool completed,
    String? moduleId,
  }) async =>
      throw UnimplementedError();
}

class _NoopAdsRepository implements AcedexAdsRepository {
  @override
  int get minimumWatchSeconds => 1;

  @override
  Future<AcedexAdConfig> fetchConfig() async => const AcedexAdConfig();

  @override
  Future<AcedexStudentAdStatus> fetchStudentStatus() async =>
      const AcedexStudentAdStatus();

  @override
  Future<AcedexAdSession> startRewardedSession({
    required AcedexRewardType rewardType,
    String? targetUnitId,
  }) async =>
      AcedexAdSession(
        adSessionId: 's1',
        rewardType: rewardType,
        gameId: '6220248',
        placementId: 'p1',
        startedAtLocal: DateTime.now(),
      );

  @override
  Future<bool> showUnityRewardedAd(AcedexAdSession session) async => true;

  @override
  Future<AcedexClaimRewardResult> claimReward({
    required String adSessionId,
    required AcedexRewardType rewardType,
  }) async =>
      AcedexClaimRewardResult(
        rewardType: rewardType,
        adSessionId: adSessionId,
        aiStudyPlanUnlocked: true,
        aiPlanAdSessionId: adSessionId,
      );
}

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await OfflineVaultService.instance.clearAll();
    await OfflineOutboxService.instance.clearAll();
  });

  testWidgets('AiStudyScreen displays AcedexNoInternetView when no plan exists offline and recovers on Retry',
      (tester) async {
    final repo = _ToggleableOfflineAiRepo();
    const user = UserProfile(
      id: 'usr_1',
      acedexId: 'ACX-26-1001',
      displayName: 'Test Student',
      phone: '+251911223344',
      grade: 12,
      stream: 'natural',
      gender: 'male',
      role: 'student',
      status: 'active',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: AiStudyScreen(
            user: user,
            repository: repo,
            adsRepository: _NoopAdsRepository(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AcedexNoInternetView), findsOneWidget);
    expect(find.text('No Internet Connection'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    // Restore connectivity & tap Retry -> reveals AiWelcomeView cleanly
    repo.simulateOffline = false;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.byType(AcedexNoInternetView), findsNothing);
    expect(find.byType(AiWelcomeView), findsOneWidget);
    expect(find.text('Generate Study Program'), findsOneWidget);
  });

  test('OfflineVaultService grades unit assessments locally using synced answer keys', () async {
    await OfflineVaultService.instance.seedInMemoryForTests(
      stream: 'natural',
      curriculumVault: {
        'unitsByKey': {
          '12_PHY': [
            {
              'id': 'u1',
              'code': 'PHY-G12-U01',
              'title': 'Physics and Human Society',
              'unitNumber': 1,
              'questionCount': 2,
              'isStudyCompleted': false,
              'bestScore': 0,
              'bestPercentage': 0,
              'passed': false,
            }
          ],
        },
        'notesByUnitCode': {
          'PHY-G12-U01': {
            'unitCode': 'PHY-G12-U01',
            'summaryPoints': ['Optics powers endoscopy'],
            'formulas': [],
            'examTip': 'Know medical applications.',
          },
        },
        'assessmentsByUnitCode': {
          'PHY-G12-U01': [
            {
              'id': 'Q1',
              'question': 'Sample Q1',
              'options': [],
              'correctOptionId': 'B',
              'explanation': 'B is correct.',
            },
            {
              'id': 'Q2',
              'question': 'Sample Q2',
              'options': [],
              'correctOptionId': 'C',
              'explanation': 'C is correct.',
            },
          ],
        },
      },
    );

    final notes = await OfflineVaultService.instance.getUnitNotes('PHY-G12-U01');
    expect(notes, isNotNull);
    expect(notes!['examTip'], 'Know medical applications.');

    final graded = await OfflineVaultService.instance.gradeAssessmentOffline(
      unitIdOrCode: 'PHY-G12-U01',
      attemptId: 'ATT-TEST-1',
      durationSeconds: 45,
      answers: [
        {'questionId': 'Q1', 'selectedOptionId': 'B'},
        {'questionId': 'Q2', 'selectedOptionId': 'A'},
      ],
    );

    expect(graded, isNotNull);
    expect(graded!['score'], 1);
    expect(graded['totalQuestions'], 2);
    expect(graded['percentage'], 50.0);
    expect(graded['passed'], isFalse);
    expect(graded['offlineGraded'], isTrue);
  });

  test('OfflineOutboxService queues and deduplicates unit status mutations', () async {
    await OfflineOutboxService.instance.enqueue(
      type: 'unit_status',
      method: 'POST',
      endpoint: '/api/v1/study/units/PHY-G12-U01/status',
      body: {'status': 'not_started'},
    );
    await OfflineOutboxService.instance.enqueue(
      type: 'unit_status',
      method: 'POST',
      endpoint: '/api/v1/study/units/PHY-G12-U01/status',
      body: {'status': 'completed'},
    );
    await OfflineOutboxService.instance.enqueue(
      type: 'assessment_submit',
      method: 'POST',
      endpoint: '/api/v1/assessments/submit',
      body: {'unitId': 'PHY-G12-U01', 'attemptId': 'ATT-1'},
    );

    final queue = await OfflineOutboxService.instance.getQueue();
    expect(queue.length, 2);
    expect(queue.first.body?['status'], 'completed');
    expect(queue.last.type, 'assessment_submit');
  });

  test('AuthStorage persists App PIN Lock preference and validates offline session PIN', () async {
    expect(await AuthStorage.instance.isAppPinLockEnabled(), isTrue);
    await AuthStorage.instance.setAppPinLockEnabled(false);
    expect(await AuthStorage.instance.isAppPinLockEnabled(), isFalse);

    await AuthStorage.instance.saveSessionPin('+251911223344', '258014');
    expect(await AuthStorage.instance.verifyLocalPin('+251911223344', '258014'), isTrue);
    expect(await AuthStorage.instance.verifyLocalPin('+251911223344', '999999'), isFalse);
  });
}
