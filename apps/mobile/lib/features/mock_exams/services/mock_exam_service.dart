import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/economy/economy.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/offline/offline_outbox_service.dart';
import '../models/mock_exam_models.dart';

/// Offline-first service for Mock Exams:
/// - Lists track-scoped subject groups and exam versions
/// - Handles permanent 50 AC unlock via EconomyService
/// - Caches unlocked papers locally in gzipped storage for offline retakes & PDFs
/// - Persists active timed exam drafts for seamless pause/resume
/// - Grades offline when disconnected and queues submission in OfflineOutboxService
class MockExamService {
  MockExamService._internal();
  static final MockExamService instance = MockExamService._internal();

  static const String _catalogPrefix = 'acedex_mock_catalog_';
  static const String _draftPrefix = 'acedex_mock_draft_';

  Future<File?> _paperFile(String examCode) async {
    if (kIsWeb) return null;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final safe = examCode.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9_-]'), '');
      return File('${dir.path}/acedex_mock_$safe.json.gz');
    } catch (_) {
      return null;
    }
  }

  Future<void> _saveCachedPaper(MockExamPaper paper) async {
    final file = await _paperFile(paper.examCode);
    if (file == null) return;
    final bytes = gzip.encode(utf8.encode(jsonEncode(paper.toJson())));
    await file.writeAsBytes(bytes, flush: true);
  }

  Future<MockExamPaper?> getCachedPaper(String examCode) async {
    final file = await _paperFile(examCode);
    if (file == null || !await file.exists()) return null;
    try {
      final bytes = await file.readAsBytes();
      final decoded = jsonDecode(utf8.decode(gzip.decode(bytes)));
      if (decoded is Map<String, dynamic>) {
        final paper = MockExamPaper.fromJson(decoded);
        final allBlank = paper.questions.isNotEmpty &&
            paper.questions.every((q) => q.question.trim().isEmpty);
        if (!allBlank) return paper;
      }
    } catch (_) {}
    return null;
  }

  Future<List<MockExamSubjectGroup>> getCachedCatalog(String stream) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_catalogPrefix${stream.toLowerCase()}');
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(MockExamSubjectGroup.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<List<MockExamSubjectGroup>> fetchCatalog({String? stream}) async {
    final resolvedStream = (stream ?? 'natural').toLowerCase();
    try {
      final res = await ApiClient.instance.get(
        ApiEndpoints.mockExams(stream: resolvedStream),
        requiresAuth: true,
      );
      final data = res['data'] ?? res;
      final rawList = data is Map<String, dynamic> ? data['subjects'] : null;
      if (rawList is List) {
        final groups = rawList
            .whereType<Map<String, dynamic>>()
            .map(MockExamSubjectGroup.fromJson)
            .toList();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          '$_catalogPrefix$resolvedStream',
          jsonEncode(groups.map((g) => g.toJson()).toList()),
        );
        return groups;
      }
    } catch (_) {
      // Offline fallback to cached catalog
    }
    return getCachedCatalog(resolvedStream);
  }

  Future<({bool success, int coinsSpent, int newBalance, String message})>
      unlockExam(String examCode) async {
    final res = await ApiClient.instance.post(
      ApiEndpoints.mockExamUnlock(examCode),
      body: const {},
      requiresAuth: true,
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? res;
    final spent = (data['coinsSpent'] as num?)?.toInt() ?? 0;
    final newBalance = (data['newBalance'] as num?)?.toInt() ??
        EconomyService.instance.coinBalanceNotifier.value;
    final message = (data['message'] as String?) ?? 'Mock exam unlocked';
    EconomyService.instance.applyServerBalanceUpdate(
      newCoinBalance: newBalance,
    );
    return (
      success: true,
      coinsSpent: spent,
      newBalance: newBalance,
      message: message,
    );
  }

  Future<MockExamPaper> fetchPaper(String examCode) async {
    try {
      final res = await ApiClient.instance.get(
        ApiEndpoints.mockExamPaper(examCode),
        requiresAuth: true,
      );
      final data = (res['data'] as Map<String, dynamic>?) ?? res;
      final paperJson = data['paper'] as Map<String, dynamic>?;
      if (paperJson != null) {
        final paper = MockExamPaper.fromJson(paperJson);
        await _saveCachedPaper(paper);
        return paper;
      }
    } catch (_) {
      final cached = await getCachedPaper(examCode);
      if (cached != null) return cached;
      rethrow;
    }
    final cached = await getCachedPaper(examCode);
    if (cached != null) return cached;
    throw StateError('Exam paper unavailable');
  }

  Future<MockExamResult> submitAttempt({
    required MockExamPaper paper,
    required Map<String, String> answers,
    required int durationSeconds,
  }) async {
    final attemptId = 'mock_${DateTime.now().millisecondsSinceEpoch}';
    final payload = {
      'attemptId': attemptId,
      'durationSeconds': durationSeconds,
      'answers': paper.questions
          .map(
            (q) => {
              'externalId': q.externalId,
              'selectedOptionId': answers[q.externalId],
            },
          )
          .toList(),
    };

    try {
      final res = await ApiClient.instance.post(
        ApiEndpoints.mockExamSubmit(paper.examCode),
        body: payload,
        requiresAuth: true,
      );
      final data = (res['data'] as Map<String, dynamic>?) ?? res;
      final resultJson = data['result'] as Map<String, dynamic>?;
      if (resultJson != null) {
        final result = MockExamResult.fromJson(resultJson);
        if (result.coinsAwarded > 0 || result.newCoinBalance != null) {
          EconomyService.instance.applyServerBalanceUpdate(
            coinsAwarded: result.coinsAwarded,
            newCoinBalance: result.newCoinBalance,
          );
        }
        await clearDraft(paper.examCode);
        return result;
      }
    } catch (_) {
      // Offline grading using locally cached unlocked paper + outbox queue
      await OfflineOutboxService.instance.enqueue(
        id: attemptId,
        type: 'mock_exam_submit',
        method: 'POST',
        endpoint: ApiEndpoints.mockExamSubmit(paper.examCode),
        body: payload,
      );
      await clearDraft(paper.examCode);
      return gradeOffline(
        paper: paper,
        attemptId: attemptId,
        answers: answers,
        durationSeconds: durationSeconds,
      );
    }

    await clearDraft(paper.examCode);
    return gradeOffline(
      paper: paper,
      attemptId: attemptId,
      answers: answers,
      durationSeconds: durationSeconds,
    );
  }

  MockExamResult gradeOffline({
    required MockExamPaper paper,
    required String attemptId,
    required Map<String, String> answers,
    required int durationSeconds,
  }) {
    var score = 0;
    final graded = <MockExamGradedAnswer>[];
    for (final q in paper.questions) {
      final selected = answers[q.externalId];
      final isCorrect = selected != null && selected == q.correctOptionId;
      if (isCorrect) score++;
      graded.add(
        MockExamGradedAnswer(
          externalId: q.externalId,
          selectedOptionId: selected,
          correctOptionId: q.correctOptionId,
          isCorrect: isCorrect,
          explanation: q.explanation,
        ),
      );
    }
    final total = paper.questions.isEmpty ? 1 : paper.questions.length;
    final pct = ((score / total) * 1000).round() / 10.0;
    return MockExamResult(
      attemptId: attemptId,
      examCode: paper.examCode,
      score: score,
      totalQuestions: paper.questions.length,
      percentage: pct,
      passed: pct >= 70.0,
      durationSeconds: durationSeconds,
      coinsAwarded: 0,
      answers: graded,
      completedAt: DateTime.now().toUtc().toIso8601String(),
      offlineGraded: true,
    );
  }

  // ── Draft Persistence (Crash/Close Safe Pause & Resume) ─────────────────

  Future<void> saveDraft(MockExamDraft draft) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_draftPrefix${draft.examCode.toUpperCase()}',
      jsonEncode(draft.toJson()),
    );
  }

  Future<MockExamDraft?> loadDraft(String examCode) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_draftPrefix${examCode.toUpperCase()}');
    if (raw == null || raw.isEmpty) return null;
    try {
      return MockExamDraft.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> clearDraft(String examCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_draftPrefix${examCode.toUpperCase()}');
  }
}
