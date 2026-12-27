import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';
import '../network/api_exception.dart';
import '../storage/auth_storage.dart';

class OfflineSyncResult {
  final bool success;
  final int syncedUnits;
  final int syncedModules;
  final int bytesStored;
  final String? errorMessage;

  const OfflineSyncResult({
    required this.success,
    this.syncedUnits = 0,
    this.syncedModules = 0,
    this.bytesStored = 0,
    this.errorMessage,
  });
}

/// Manages compressed offline curriculum & topics bundles + local assessment grading.
class OfflineVaultService {
  OfflineVaultService._internal();
  static final OfflineVaultService instance = OfflineVaultService._internal();

  static const String _keySyncedAt = 'acedex_vault_synced_at_v1';
  static const String _keyBytes = 'acedex_vault_bytes_v1';
  static const String _keyStream = 'acedex_vault_stream_v1';
  static const String _keyAnalyticsSnapshot = 'acedex_offline_analytics_v1';

  final ValueNotifier<DateTime?> lastSyncedNotifier = ValueNotifier(null);
  final ValueNotifier<int> vaultBytesNotifier = ValueNotifier(0);
  final ValueNotifier<bool> isSyncingNotifier = ValueNotifier(false);

  Map<String, dynamic>? _memoryCurriculumVault;
  String? _memoryCurriculumStream;
  Map<String, dynamic>? _memoryTopicsVault;
  Future<OfflineSyncResult>? _activeSyncFuture;

  Future<void> initMetadata() async {
    final prefs = await SharedPreferences.getInstance();
    final iso = prefs.getString(_keySyncedAt);
    final bytes = prefs.getInt(_keyBytes) ?? 0;
    lastSyncedNotifier.value = iso != null ? DateTime.tryParse(iso) : null;
    vaultBytesNotifier.value = bytes;
  }

  static String formatBytes(int bytes) {
    if (bytes <= 0) return 'Not downloaded';
    if (bytes < 1024 * 1024) {
      final kb = (bytes / 1024).clamp(1, 999).round();
      return '$kb KB';
    }
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }

  Future<String> _resolveStream([String? explicitStream]) async {
    if (explicitStream != null && explicitStream.isNotEmpty) {
      return explicitStream.toLowerCase();
    }
    final profile = await AuthStorage.instance.getProfile();
    if (profile?.stream != null && profile!.stream!.isNotEmpty) {
      return profile.stream!.toLowerCase();
    }
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyStream) ?? 'natural';
  }

  Future<File?> _vaultFile(String filename) async {
    if (kIsWeb) return null;
    try {
      final dir = await getApplicationDocumentsDirectory();
      return File('${dir.path}/$filename');
    } catch (_) {
      return null;
    }
  }

  Future<int> _writeCompressedJson(
    String filename,
    Map<String, dynamic> data,
  ) async {
    final encoded = utf8.encode(jsonEncode(data));
    final compressed = gzip.encode(encoded);
    final file = await _vaultFile(filename);
    if (file != null) {
      await file.writeAsBytes(compressed, flush: true);
    }
    return compressed.length;
  }

  Future<Map<String, dynamic>?> _readCompressedJson(String filename) async {
    final file = await _vaultFile(filename);
    if (file == null || !await file.exists()) return null;
    try {
      final compressed = await file.readAsBytes();
      final decoded = utf8.decode(gzip.decode(compressed));
      return jsonDecode(decoded) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> _loadCurriculumVault({String? stream}) async {
    if (_memoryCurriculumVault == null && vaultBytesNotifier.value <= 0) {
      return null;
    }
    final resolvedStream = await _resolveStream(stream);
    if (_memoryCurriculumVault != null &&
        _memoryCurriculumStream == resolvedStream) {
      return _memoryCurriculumVault;
    }
    final prefs = await SharedPreferences.getInstance();
    if ((prefs.getInt(_keyBytes) ?? 0) <= 0) {
      return null;
    }
    final loaded =
        await _readCompressedJson('acedex_curriculum_$resolvedStream.json.gz');
    if (loaded != null) {
      _memoryCurriculumVault = loaded;
      _memoryCurriculumStream = resolvedStream;
    }
    return _memoryCurriculumVault;
  }

  Future<void> _saveCurriculumVault(
    Map<String, dynamic> vault,
    String stream,
  ) async {
    _memoryCurriculumVault = vault;
    _memoryCurriculumStream = stream;
    final cBytes =
        await _writeCompressedJson('acedex_curriculum_$stream.json.gz', vault);
    await _persistSyncMeta(stream: stream, addedBytes: cBytes);
  }

  Future<Map<String, dynamic>?> _loadTopicsVault() async {
    if (_memoryTopicsVault != null) return _memoryTopicsVault;
    if (vaultBytesNotifier.value <= 0) return null;
    final prefs = await SharedPreferences.getInstance();
    if ((prefs.getInt(_keyBytes) ?? 0) <= 0) {
      return null;
    }
    final loaded = await _readCompressedJson('acedex_topics_vault.json.gz');
    if (loaded != null) {
      _memoryTopicsVault = loaded;
    }
    return _memoryTopicsVault;
  }

  Future<void> _persistSyncMeta({
    required String stream,
    required int addedBytes,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final now = DateTime.now().toUtc();
    await prefs.setString(_keySyncedAt, now.toIso8601String());
    await prefs.setString(_keyStream, stream);
    final total = addedBytes > 0 ? addedBytes : prefs.getInt(_keyBytes) ?? 0;
    await prefs.setInt(_keyBytes, total);
    lastSyncedNotifier.value = now;
    vaultBytesNotifier.value = total;
  }

  /// Downloads complete track curriculum & AI topics bundles cleanly into gzipped storage.
  Future<OfflineSyncResult> syncAll({String? stream}) {
    final active = _activeSyncFuture;
    if (active != null) return active;

    final future = _performSyncAll(stream: stream);
    _activeSyncFuture = future;
    future.whenComplete(() {
      if (identical(_activeSyncFuture, future)) {
        _activeSyncFuture = null;
      }
    });
    return future;
  }

  Future<OfflineSyncResult> _performSyncAll({String? stream}) async {
    final token = await AuthStorage.instance.getToken();
    if (token == null || token.isEmpty) {
      return const OfflineSyncResult(
        success: false,
        errorMessage: 'Sign in required to sync',
      );
    }

    isSyncingNotifier.value = true;
    try {
      final resolvedStream = await _resolveStream(stream);
      final results = await Future.wait([
        ApiClient.instance.get(
          '${ApiEndpoints.curriculumOfflineBundle}?stream=$resolvedStream',
          timeout: const Duration(seconds: 30),
        ),
        ApiClient.instance.get(
          ApiEndpoints.topicsOfflineBundle,
          timeout: const Duration(seconds: 30),
        ),
      ]);

      final currRes = results[0];
      final topicsRes = results[1];

      final currData = currRes['data'] as Map<String, dynamic>?;
      final topicsData = topicsRes['data'] as Map<String, dynamic>?;

      var totalBytes = 0;
      var unitCount = 0;
      var moduleCount = 0;

      if (currData != null) {
        _memoryCurriculumVault = currData;
        _memoryCurriculumStream = resolvedStream;
        totalBytes += await _writeCompressedJson(
          'acedex_curriculum_$resolvedStream.json.gz',
          currData,
        );
        final unitsByKey = currData['unitsByKey'] as Map<String, dynamic>? ?? {};
        for (final entry in unitsByKey.values) {
          if (entry is List) unitCount += entry.length;
        }
      }

      if (topicsData != null) {
        _memoryTopicsVault = topicsData;
        totalBytes += await _writeCompressedJson(
          'acedex_topics_vault.json.gz',
          topicsData,
        );

        final overview =
            topicsData['programOverview'] as Map<String, dynamic>?;
        if (overview != null) {
          await AuthStorage.instance.saveAiTopicOverview(overview);
        }
        final modulesBySubject =
            topicsData['modulesBySubject'] as Map<String, dynamic>? ?? {};
        for (final entry in modulesBySubject.entries) {
          final rawVal = entry.value;
          if (rawVal is List) {
            final list = rawVal.whereType<Map<String, dynamic>>().toList();
            moduleCount += list.length;
            await AuthStorage.instance.saveSubjectTopicModules(entry.key, list);
          }
        }
      }

      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now().toUtc();
      await prefs.setString(_keySyncedAt, now.toIso8601String());
      await prefs.setString(_keyStream, resolvedStream);
      await prefs.setInt(_keyBytes, totalBytes);
      lastSyncedNotifier.value = now;
      vaultBytesNotifier.value = totalBytes;

      return OfflineSyncResult(
        success: true,
        syncedUnits: unitCount,
        syncedModules: moduleCount,
        bytesStored: totalBytes,
      );
    } on ApiException catch (e) {
      return OfflineSyncResult(success: false, errorMessage: e.message);
    } catch (e) {
      return OfflineSyncResult(success: false, errorMessage: e.toString());
    } finally {
      isSyncingNotifier.value = false;
    }
  }

  Future<void> syncIfStale({String? stream}) async {
    await initMetadata();
    final last = lastSyncedNotifier.value;
    if (last != null &&
        DateTime.now().toUtc().difference(last) < const Duration(hours: 6)) {
      return;
    }
    await syncSilently(stream: stream);
  }

  /// Runs a silent background sync without surfacing errors or UI chrome.
  Future<void> syncSilently({String? stream}) async {
    try {
      final token = await AuthStorage.instance.getToken();
      if (token == null || token.isEmpty) return;
      await syncAll(stream: stream);
    } catch (_) {
      // Silently ignore offline/transient failures during background sync
    }
  }

  Future<void> seedInMemoryForTests({
    String stream = 'natural',
    Map<String, dynamic>? curriculumVault,
    Map<String, dynamic>? topicsVault,
  }) async {
    if (curriculumVault != null) {
      _memoryCurriculumVault = curriculumVault;
      _memoryCurriculumStream = stream;
    }
    if (topicsVault != null) {
      _memoryTopicsVault = topicsVault;
    }
  }

  // ── Offline Curriculum Lookups ──────────────────────────────────────────

  Future<List<Map<String, dynamic>>?> getSubjects({
    int? grade,
    String? stream,
  }) async {
    final vault = await _loadCurriculumVault(stream: stream);
    final raw = vault?['subjects'];
    if (raw is! List) return null;
    final items = raw.whereType<Map<String, dynamic>>().toList();
    if (grade == null) return items;
    return items.where((s) {
      final grades = s['grades'];
      if (grades is List) return grades.contains(grade);
      return true;
    }).toList();
  }

  Future<List<Map<String, dynamic>>?> getUnits({
    required int grade,
    required String subjectCode,
    String? stream,
  }) async {
    final vault = await _loadCurriculumVault(stream: stream);
    final unitsByKey = vault?['unitsByKey'] as Map<String, dynamic>?;
    if (unitsByKey == null) return null;
    final raw = unitsByKey['${grade}_${subjectCode.toUpperCase().trim()}'];
    if (raw is! List) return null;
    return raw.whereType<Map<String, dynamic>>().toList();
  }

  Future<Map<String, dynamic>?> findUnitByIdOrCode(
    String unitIdOrCode, {
    String? stream,
  }) async {
    final vault = await _loadCurriculumVault(stream: stream);
    final unitsByKey = vault?['unitsByKey'] as Map<String, dynamic>?;
    if (unitsByKey == null) return null;
    final upper = unitIdOrCode.toUpperCase().trim();
    for (final list in unitsByKey.values) {
      if (list is! List) continue;
      for (final raw in list) {
        if (raw is! Map<String, dynamic>) continue;
        final id = (raw['id'] ?? raw['_id'])?.toString();
        final code = raw['code']?.toString().toUpperCase().trim();
        if (id == unitIdOrCode || code == upper) {
          return raw;
        }
      }
    }
    return null;
  }

  Future<Map<String, dynamic>?> getUnitNotes(
    String unitIdOrCode, {
    String? stream,
  }) async {
    final vault = await _loadCurriculumVault(stream: stream);
    final notesMap = vault?['notesByUnitCode'] as Map<String, dynamic>?;
    if (notesMap == null) return null;
    final upper = unitIdOrCode.toUpperCase().trim();
    if (notesMap[upper] is Map<String, dynamic>) {
      return notesMap[upper] as Map<String, dynamic>;
    }
    final unit = await findUnitByIdOrCode(unitIdOrCode, stream: stream);
    final code = unit?['code']?.toString().toUpperCase().trim();
    if (code != null && notesMap[code] is Map<String, dynamic>) {
      return notesMap[code] as Map<String, dynamic>;
    }
    return null;
  }

  Future<List<Map<String, dynamic>>?> getUnitAssessmentQuestions(
    String unitIdOrCode, {
    String? stream,
  }) async {
    final vault = await _loadCurriculumVault(stream: stream);
    final qMap = vault?['assessmentsByUnitCode'] as Map<String, dynamic>?;
    if (qMap == null) return null;

    var code = unitIdOrCode.toUpperCase().trim();
    if (qMap[code] == null) {
      final unit = await findUnitByIdOrCode(unitIdOrCode, stream: stream);
      final resolved = unit?['code']?.toString().toUpperCase().trim();
      if (resolved != null) code = resolved;
    }

    final raw = qMap[code];
    if (raw is! List) return null;
    return raw.whereType<Map<String, dynamic>>().toList();
  }

  Future<void> updateUnitStudyLocal({
    required String unitIdOrCode,
    required String studyStatus,
    required bool completed,
    String? stream,
  }) async {
    final resolvedStream = await _resolveStream(stream);
    final vault = await _loadCurriculumVault(stream: resolvedStream);
    if (vault == null) return;
    final unitsByKey = vault['unitsByKey'] as Map<String, dynamic>?;
    if (unitsByKey == null) return;

    final upper = unitIdOrCode.toUpperCase().trim();
    var touched = false;
    for (final key in unitsByKey.keys.toList()) {
      final list = unitsByKey[key];
      if (list is! List) continue;
      final updatedList = <Map<String, dynamic>>[];
      var listTouched = false;
      for (final raw in list) {
        if (raw is! Map) continue;
        final item = Map<String, dynamic>.from(raw);
        final id = (item['id'] ?? item['_id'])?.toString();
        final code = item['code']?.toString().toUpperCase().trim();
        if (id == unitIdOrCode || code == upper) {
          updatedList.add({
            ...item,
            'studyStatus': studyStatus,
            'isStudyCompleted': completed,
            'isExamUnlocked': completed,
          });
          listTouched = true;
          touched = true;
        } else {
          updatedList.add(item);
        }
      }
      if (listTouched) {
        unitsByKey[key] = updatedList;
      }
    }

    if (touched) {
      await _saveCurriculumVault(vault, resolvedStream);
    }
  }

  /// Grades an assessment locally offline using synced answer keys & explanations.
  Future<Map<String, dynamic>?> gradeAssessmentOffline({
    required String unitIdOrCode,
    required String attemptId,
    required int durationSeconds,
    required List<Map<String, dynamic>> answers,
    String? stream,
  }) async {
    final questions = await getUnitAssessmentQuestions(
      unitIdOrCode,
      stream: stream,
    );
    if (questions == null || questions.isEmpty) return null;

    final unit = await findUnitByIdOrCode(unitIdOrCode, stream: stream);
    final unitCode =
        unit?['code']?.toString() ?? unitIdOrCode.toUpperCase().trim();
    final unitId = (unit?['id'] ?? unit?['_id'] ?? unitCode).toString();

    final qById = <String, Map<String, dynamic>>{};
    for (final q in questions) {
      final qid = q['id']?.toString();
      if (qid != null) qById[qid] = q;
    }

    var score = 0;
    final graded = <Map<String, dynamic>>[];

    for (final ans in answers) {
      final qid = ans['questionId']?.toString() ?? '';
      final selected = ans['selectedOptionId']?.toString();
      final q = qById[qid];
      if (q == null) continue;
      final correctOptionId = q['correctOptionId']?.toString() ?? 'A';
      final explanation = q['explanation']?.toString() ?? '';
      final isCorrect = selected != null && selected == correctOptionId;
      if (isCorrect) score++;

      graded.add({
        'questionId': qid,
        'externalId': qid,
        'selectedOptionId': selected,
        'correctOptionId': correctOptionId,
        'isCorrect': isCorrect,
        'explanation': explanation,
      });
    }

    final total = questions.length;
    final percentage = ((score / total) * 1000).round() / 10.0;
    final passed = percentage >= 70.0;

    // Update cached unit score metrics
    final resolvedStream = await _resolveStream(stream);
    final vault = await _loadCurriculumVault(stream: resolvedStream);
    if (vault != null && vault['unitsByKey'] is Map) {
      final unitsByKey = Map<String, dynamic>.from(vault['unitsByKey'] as Map);
      vault['unitsByKey'] = unitsByKey;
      for (final key in unitsByKey.keys.toList()) {
        final list = unitsByKey[key];
        if (list is! List) continue;
        final updatedList = <Map<String, dynamic>>[];
        var listTouched = false;
        for (final raw in list) {
          if (raw is! Map) continue;
          final item = Map<String, dynamic>.from(raw);
          if (item['code']?.toString().toUpperCase().trim() ==
              unitCode.toUpperCase()) {
            final prevBest = (item['bestPercentage'] as num?)?.toDouble() ?? 0.0;
            final prevScore = (item['bestScore'] as num?)?.toInt() ?? 0;
            updatedList.add({
              ...item,
              'bestScore': score > prevScore ? score : prevScore,
              'bestPercentage': percentage > prevBest ? percentage : prevBest,
              'passed': (item['passed'] == true) || passed,
            });
            listTouched = true;
          } else {
            updatedList.add(item);
          }
        }
        if (listTouched) {
          unitsByKey[key] = updatedList;
        }
      }
      await _saveCurriculumVault(vault, resolvedStream);
    }

    return {
      'attemptId': attemptId,
      'unitId': unitId,
      'unitCode': unitCode,
      'score': score,
      'totalQuestions': total,
      'percentage': percentage,
      'passed': passed,
      'durationSeconds': durationSeconds,
      'answers': graded,
      'completedAt': DateTime.now().toUtc().toIso8601String(),
      'offlineGraded': true,
    };
  }

  // ── Offline Topics Lookups ──────────────────────────────────────────────

  Future<Map<String, dynamic>?> getTopicProgramOverview() async {
    final vault = await _loadTopicsVault();
    return vault?['programOverview'] as Map<String, dynamic>?;
  }

  Future<List<Map<String, dynamic>>?> getSubjectTopicModules(
    String subjectCode,
  ) async {
    final vault = await _loadTopicsVault();
    final bySubj = vault?['modulesBySubject'] as Map<String, dynamic>?;
    if (bySubj == null) return null;
    final raw = bySubj[subjectCode.toUpperCase().trim()];
    if (raw is! List) return null;
    return raw.whereType<Map<String, dynamic>>().toList();
  }

  // ── Analytics & Tasks Snapshots ─────────────────────────────────────────

  Future<void> saveAnalyticsSnapshot(Map<String, dynamic> data) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAnalyticsSnapshot, jsonEncode(data));
  }

  Future<Map<String, dynamic>?> getAnalyticsSnapshot() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyAnalyticsSnapshot);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> clearAll() async {
    _memoryCurriculumVault = null;
    _memoryCurriculumStream = null;
    _memoryTopicsVault = null;
    lastSyncedNotifier.value = null;
    vaultBytesNotifier.value = 0;

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keySyncedAt);
    await prefs.remove(_keyBytes);
    await prefs.remove(_keyStream);
    await prefs.remove(_keyAnalyticsSnapshot);

    if (!kIsWeb) {
      try {
        final dir = await getApplicationDocumentsDirectory();
        for (final name in [
          'acedex_curriculum_natural.json.gz',
          'acedex_curriculum_social.json.gz',
          'acedex_topics_vault.json.gz',
        ]) {
          final file = File('${dir.path}/$name');
          if (await file.exists()) {
            await file.delete();
          }
        }
      } catch (_) {
        // Ignore cleanup failures
      }
    }
  }
}
