import 'dart:async';
import '../../../core/economy/economy.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/offline/offline_outbox_service.dart';
import '../../../core/offline/offline_vault_service.dart';
import '../../../core/storage/auth_storage.dart';
import '../models/ai_study_models.dart';

/// Repository/Service boundary for AI Cross-Grade Topic Study endpoints (`/api/v1/topics/*`).
abstract class AiStudyRepository {
  Future<AiTopicProgramOverview?> getCachedOverview();
  Future<void> saveCachedOverview(AiTopicProgramOverview overview);
  Future<AiTopicProgramOverview> fetchProgramOverview();
  Future<List<TopicModuleItem>?> getCachedSubjectModules(String subjectCode);
  Future<void> saveCachedSubjectModules(
    String subjectCode,
    List<TopicModuleItem> modules,
  );
  Future<List<TopicModuleItem>> fetchSubjectModules(String subjectCode);
  Future<AiTopicProgramOverview> generateProgram(
    AiCalibrationInput input, {
    String? adSessionId,
  });
  Future<TopicModuleItem> updateModuleProgress({
    required String moduleId,
    TopicModuleItem? existingModule,
    int? stepNumber,
    bool? stepCompleted,
    bool? isCompleted,
  });
  Future<TopicUnitMasteryResult> toggleUnitMastery({
    required String unitCode,
    required bool completed,
    String? moduleId,
  });
}

class AiStudyService implements AiStudyRepository {
  static final AiStudyService instance = AiStudyService();

  final ApiClient _apiClient;
  final AuthStorage _storage;

  AiStudyService({
    ApiClient? apiClient,
    AuthStorage? storage,
  })  : _apiClient = apiClient ?? ApiClient.instance,
        _storage = storage ?? AuthStorage.instance;

  @override
  Future<AiTopicProgramOverview?> getCachedOverview() async {
    final json =
        (await _storage.getAiTopicOverview()) ??
        (await OfflineVaultService.instance.getTopicProgramOverview());
    if (json == null) return null;
    try {
      final overview = AiTopicProgramOverview.fromJson(json);
      final daily = overview.program?.calibration.dailyMinutes;
      if (daily != null && daily > 0) {
        unawaited(_storage.setDailyFocusGoalMinutes(daily));
      }
      return overview;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveCachedOverview(AiTopicProgramOverview overview) async {
    await _storage.saveAiTopicOverview(overview.toJson());
    final daily = overview.program?.calibration.dailyMinutes;
    if (daily != null && daily > 0) {
      await _storage.setDailyFocusGoalMinutes(daily);
    }
  }

  @override
  Future<AiTopicProgramOverview> fetchProgramOverview() async {
    final res = await _apiClient.get(
      ApiEndpoints.topicProgram,
      requiresAuth: true,
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? res;
    final overview = AiTopicProgramOverview.fromJson(data);
    await saveCachedOverview(overview);
    return overview;
  }

  @override
  Future<List<TopicModuleItem>?> getCachedSubjectModules(String subjectCode) async {
    final cached =
        (await _storage.getSubjectTopicModules(subjectCode)) ??
        (await OfflineVaultService.instance.getSubjectTopicModules(subjectCode));
    if (cached == null) return null;
    try {
      return cached.map(TopicModuleItem.fromJson).toList();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveCachedSubjectModules(
    String subjectCode,
    List<TopicModuleItem> modules,
  ) async {
    await _storage.saveSubjectTopicModules(
      subjectCode,
      modules.map((m) => m.toJson()).toList(),
    );
  }

  @override
  Future<List<TopicModuleItem>> fetchSubjectModules(String subjectCode) async {
    final res = await _apiClient.get(
      ApiEndpoints.subjectTopicModules(subjectCode),
      requiresAuth: true,
    );
    final dynamic payload = res.containsKey('data') ? res['data'] : res;

    // Backend returns `data` as a direct JSON array `[ ...modules ]`,
    // while tests or legacy wrappers may wrap `{ modules: [ ... ] }`.
    final List<dynamic> rawList;
    if (payload is List<dynamic>) {
      rawList = payload;
    } else if (payload is Map<String, dynamic>) {
      rawList = (payload['modules'] as List<dynamic>?) ?? const [];
    } else {
      rawList = const [];
    }

    final modules = rawList
        .whereType<Map<String, dynamic>>()
        .map(TopicModuleItem.fromJson)
        .toList()
      ..sort((a, b) => a.moduleNumber.compareTo(b.moduleNumber));

    // Synchronize backend Study-unit completion state into shared AuthStorage notifier
    final completedUnitCodes = <String>[];
    final uncompletedUnitCodes = <String>[];
    for (final mod in modules) {
      for (final r in mod.references) {
        final code = r.unitCode.toUpperCase().trim();
        if (code.isEmpty) continue;
        if (r.isUnitCompleted) {
          completedUnitCodes.add(code);
        } else {
          uncompletedUnitCodes.add(code);
        }
      }
    }
    if (completedUnitCodes.isNotEmpty) {
      await _storage.setUnitCompletions(completedUnitCodes, true);
    }
    if (uncompletedUnitCodes.isNotEmpty) {
      await _storage.setUnitCompletions(uncompletedUnitCodes, false);
    }

    await saveCachedSubjectModules(subjectCode, modules);
    return modules;
  }

  @override
  Future<AiTopicProgramOverview> generateProgram(
    AiCalibrationInput input, {
    String? adSessionId,
  }) async {
    final res = await _apiClient.post(
      ApiEndpoints.topicProgram,
      requiresAuth: true,
      timeout: const Duration(seconds: 45),
      body: input.toJson(adSessionId: adSessionId),
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? res;
    final overview = AiTopicProgramOverview.fromJson(data);
    await saveCachedOverview(overview);
    return overview;
  }

  @override
  Future<TopicModuleItem> updateModuleProgress({
    required String moduleId,
    TopicModuleItem? existingModule,
    int? stepNumber,
    bool? stepCompleted,
    bool? isCompleted,
  }) async {
    final body = <String, dynamic>{
      'stepNumber': ?stepNumber,
      'stepCompleted': ?stepCompleted,
      'isCompleted': ?isCompleted,
    };

    try {
      final res = await _apiClient.post(
        ApiEndpoints.topicModuleProgress(moduleId),
        requiresAuth: true,
        body: body,
      );
      final data = (res['data'] as Map<String, dynamic>?) ?? res;
      final moduleJson = (data['module'] as Map<String, dynamic>?) ?? data;

      final coinsAwarded = (data['coinsAwarded'] as num?)?.toInt();
      final newCoinBalance = (data['newCoinBalance'] as num?)?.toInt();
      if (coinsAwarded != null || newCoinBalance != null) {
        EconomyService.instance.applyServerBalanceUpdate(
          coinsAwarded: coinsAwarded,
          newCoinBalance: newCoinBalance,
        );
      }

      if (existingModule != null &&
          (moduleJson['title'] as String? ?? '').isEmpty) {
        final updatedSteps = (moduleJson['completedSteps'] as List<dynamic>?)
                ?.map((e) => (e as num).toInt())
                .toList() ??
            existingModule.completedSteps;
        final updatedDone =
            moduleJson['isCompleted'] as bool? ?? existingModule.isCompleted;
        final updatedPct =
            (moduleJson['progressPercentage'] as num?)?.toInt() ??
                existingModule.progressPercentage;

        return existingModule.copyWith(
          completedSteps: updatedSteps,
          isCompleted: updatedDone,
          progressPercentage: updatedPct,
          coinsAwarded: coinsAwarded,
          newCoinBalance: newCoinBalance,
        );
      }

      return TopicModuleItem.fromJson({
        ...moduleJson,
        'coinsAwarded': ?coinsAwarded,
        'newCoinBalance': ?newCoinBalance,
      });
    } on ApiException catch (e) {
      if (!e.isNetworkError || existingModule == null) rethrow;

      await OfflineOutboxService.instance.enqueue(
        type: 'topic_module_progress',
        method: 'POST',
        endpoint: ApiEndpoints.topicModuleProgress(moduleId),
        body: body,
      );

      final stepSet = existingModule.completedSteps.toSet();
      var nextCompleted = existingModule.isCompleted;
      if (isCompleted != null) {
        nextCompleted = isCompleted;
        if (isCompleted) {
          stepSet.addAll(existingModule.sequence.map((s) => s.stepNumber));
        } else {
          stepSet.clear();
        }
      } else if (stepNumber != null) {
        final shouldAdd = stepCompleted ?? !stepSet.contains(stepNumber);
        if (shouldAdd) {
          stepSet.add(stepNumber);
        } else {
          stepSet.remove(stepNumber);
        }
        final total = existingModule.sequence.length;
        nextCompleted = total > 0 && stepSet.length >= total;
      }

      final sortedSteps = stepSet.toList()..sort();
      final totalSteps = existingModule.sequence.length;
      final pct = nextCompleted
          ? 100
          : (totalSteps > 0
                ? ((sortedSteps.length / totalSteps) * 100).round().clamp(0, 99)
                : 0);

      return existingModule.copyWith(
        completedSteps: sortedSteps,
        isCompleted: nextCompleted,
        progressPercentage: pct,
      );
    }
  }

  @override
  Future<TopicUnitMasteryResult> toggleUnitMastery({
    required String unitCode,
    required bool completed,
    String? moduleId,
  }) async {
    final cleanCode = unitCode.toUpperCase().trim();
    final reqBody = <String, dynamic>{
      'completed': completed,
      if (moduleId != null && moduleId.isNotEmpty) 'moduleId': moduleId,
    };

    try {
      final res = await _apiClient.post(
        ApiEndpoints.topicUnitMastery(cleanCode),
        requiresAuth: true,
        body: reqBody,
      );
      final data = (res['data'] as Map<String, dynamic>?) ?? res;
      final result = TopicUnitMasteryResult.fromJson(data);
      if (result.coinsAwarded != null || result.newCoinBalance != null) {
        EconomyService.instance.applyServerBalanceUpdate(
          coinsAwarded: result.coinsAwarded,
          newCoinBalance: result.newCoinBalance,
        );
      }
      await _storage.setUnitCompletion(
        result.unitCode.isNotEmpty ? result.unitCode : cleanCode,
        result.isStudyCompleted,
      );
      await OfflineVaultService.instance.updateUnitStudyLocal(
        unitIdOrCode: cleanCode,
        studyStatus: result.isStudyCompleted ? 'completed' : 'not_started',
        completed: result.isStudyCompleted,
      );
      return result;
    } on ApiException catch (e) {
      if (!e.isNetworkError) rethrow;

      await _storage.setUnitCompletion(cleanCode, completed);
      await OfflineVaultService.instance.updateUnitStudyLocal(
        unitIdOrCode: cleanCode,
        studyStatus: completed ? 'completed' : 'not_started',
        completed: completed,
      );
      await OfflineOutboxService.instance.enqueue(
        type: 'topic_unit_mastery',
        method: 'POST',
        endpoint: ApiEndpoints.topicUnitMastery(cleanCode),
        body: reqBody,
      );

      return TopicUnitMasteryResult(
        unitCode: cleanCode,
        isStudyCompleted: completed,
      );
    }
  }
}
