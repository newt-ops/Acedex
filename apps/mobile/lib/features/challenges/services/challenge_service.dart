import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/notifications/daily_reminder_service.dart';
import '../../../core/offline/offline_outbox_service.dart';
import '../../../core/storage/auth_storage.dart';
import '../models/challenge_models.dart';

/// Offline-first Study Challenge service backed by AuthStorage, OfflineOutboxService,
/// MongoDB `/api/v1/challenges`, and Android native ReminderScheduler metadata.
class ChallengeService {
  ChallengeService._internal();
  static final ChallengeService instance = ChallengeService._internal();

  final ValueNotifier<List<StudyChallenge>> challengesNotifier =
      ValueNotifier<List<StudyChallenge>>([]);

  String? _loadedUserKey;
  bool _hasHydrated = false;

  /// True once at least one cache load or server refresh has completed.
  bool get hasHydrated => _hasHydrated;

  StudyChallenge? get activeChallenge {
    for (final c in challengesNotifier.value) {
      if (c.status == ChallengeStatus.active) return c;
    }
    return null;
  }

  String _resolveUserKey(String? userKey) {
    if (userKey != null && userKey.trim().isNotEmpty) return userKey.trim();
    return _loadedUserKey ?? 'guest';
  }

  Future<void> _persistAndSyncNative(
    String userKey,
    List<StudyChallenge> list,
  ) async {
    challengesNotifier.value = List<StudyChallenge>.unmodifiable(list);
    await AuthStorage.instance.saveChallenges(
      userKey,
      list.map((c) => c.toJson()).toList(),
    );

    StudyChallenge? active;
    for (final c in list) {
      if (c.status == ChallengeStatus.active) {
        active = c;
        break;
      }
    }

    if (active != null && active.reminderEnabled) {
      await DailyReminderService.instance.syncChallengeReminderMeta(
        title: active.title,
        startDateKey: active.startDateKey,
        totalDays: active.totalDays,
        lastDoneDateKey: active.lastCompletedDateKey,
      );
      await DailyReminderService.instance.setSilentBypassEnabled(
        active.silentBypassEnabled,
      );
      await AuthStorage.instance.setDailyReminder(
        enabled: true,
        hour: active.reminderHour,
        minute: active.reminderMinute,
      );
      await DailyReminderService.instance.scheduleDailyReminder(
        hour: active.reminderHour,
        minute: active.reminderMinute,
      );
    } else if (active == null) {
      await DailyReminderService.instance.syncChallengeReminderMeta();
    }
  }

  Future<List<StudyChallenge>> loadCached({String? userKey}) async {
    final key = _resolveUserKey(userKey);
    _loadedUserKey = key;
    final raw = await AuthStorage.instance.getChallenges(key);
    final items = (raw ?? [])
        .map(StudyChallenge.fromJson)
        .where((c) => c.id.isNotEmpty)
        .toList();
    challengesNotifier.value = List<StudyChallenge>.unmodifiable(items);
    _hasHydrated = true;
    return items;
  }

  Future<List<StudyChallenge>> refreshFromServer({String? userKey}) async {
    final key = _resolveUserKey(userKey);
    _loadedUserKey = key;
    try {
      final token = await AuthStorage.instance.getToken();
      if (token == null || token.isEmpty) {
        _hasHydrated = true;
        return challengesNotifier.value;
      }

      final res = await ApiClient.instance.get(
        ApiEndpoints.challenges,
        requiresAuth: true,
      );
      final data = res['data'] ?? res;
      final list = data is Map<String, dynamic> ? data['challenges'] : null;
      if (list is List) {
        final parsed = list
            .whereType<Map<String, dynamic>>()
            .map(StudyChallenge.fromJson)
            .toList();
        await _persistAndSyncNative(key, parsed);
        _hasHydrated = true;
        return parsed;
      }
    } catch (_) {
      // Offline fallback: retain cached challenges
    } finally {
      _hasHydrated = true;
    }
    return challengesNotifier.value;
  }

  Future<StudyChallenge> createChallenge({
    required String title,
    required int totalDays,
    required String startDateKey,
    required bool reminderEnabled,
    required int reminderHour,
    required int reminderMinute,
    required bool silentBypassEnabled,
    required List<ChallengeTaskTemplate> dailyTasks,
    String? userKey,
  }) async {
    final key = _resolveUserKey(userKey);
    final clientId = 'chg_${DateTime.now().millisecondsSinceEpoch}';
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final local = StudyChallenge(
      id: clientId,
      clientId: clientId,
      title: title.trim(),
      totalDays: totalDays.clamp(1, 365),
      startDateKey: startDateKey,
      reminderEnabled: reminderEnabled,
      reminderHour: reminderHour.clamp(0, 23),
      reminderMinute: reminderMinute.clamp(0, 59),
      silentBypassEnabled: silentBypassEnabled,
      dailyTasks: dailyTasks,
      days: const [],
      status: ChallengeStatus.active,
      createdAt: nowIso,
      updatedAt: nowIso,
    );

    final nextList = <StudyChallenge>[
      local,
      ...challengesNotifier.value.map(
        (c) => c.status == ChallengeStatus.active
            ? c.copyWith(status: ChallengeStatus.archived)
            : c,
      ),
    ];
    await _persistAndSyncNative(key, nextList);

    final payload = {
      'clientId': clientId,
      'title': local.title,
      'totalDays': local.totalDays,
      'startDateKey': local.startDateKey,
      'reminderEnabled': local.reminderEnabled,
      'reminderHour': local.reminderHour,
      'reminderMinute': local.reminderMinute,
      'silentBypassEnabled': local.silentBypassEnabled,
      'dailyTasks': local.dailyTasks.map((t) => t.toJson()).toList(),
    };

    try {
      final token = await AuthStorage.instance.getToken();
      if (token != null && token.isNotEmpty) {
        final res = await ApiClient.instance.post(
          ApiEndpoints.challenges,
          body: payload,
          requiresAuth: true,
        );
        final data = res['data'] ?? res;
        final createdJson = data is Map<String, dynamic>
            ? data['challenge']
            : null;
        if (createdJson is Map<String, dynamic>) {
          final remote = StudyChallenge.fromJson(createdJson);
          final replaced = challengesNotifier.value
              .map((c) => c.id == clientId ? remote : c)
              .toList();
          await _persistAndSyncNative(key, replaced);
          return remote;
        }
      }
    } catch (_) {
      await OfflineOutboxService.instance.enqueue(
        id: 'challenge_create_$clientId',
        type: 'challenge_create',
        method: 'POST',
        endpoint: ApiEndpoints.challenges,
        body: payload,
      );
    }

    return local;
  }

  Future<StudyChallenge?> updateChallenge(
    String challengeId, {
    String? title,
    int? totalDays,
    bool? reminderEnabled,
    int? reminderHour,
    int? reminderMinute,
    bool? silentBypassEnabled,
    List<ChallengeTaskTemplate>? dailyTasks,
    ChallengeStatus? status,
    String? userKey,
  }) async {
    final key = _resolveUserKey(userKey);
    final idx = challengesNotifier.value.indexWhere((c) => c.id == challengeId);
    if (idx == -1) return null;

    final current = challengesNotifier.value[idx];
    final updated = current.copyWith(
      title: title,
      totalDays: totalDays,
      reminderEnabled: reminderEnabled,
      reminderHour: reminderHour,
      reminderMinute: reminderMinute,
      silentBypassEnabled: silentBypassEnabled,
      dailyTasks: dailyTasks,
      status: status,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );

    final nextList = [...challengesNotifier.value];
    nextList[idx] = updated;
    await _persistAndSyncNative(key, nextList);

    final body = <String, dynamic>{
      if (title != null) 'title': title.trim(),
      if (totalDays != null) 'totalDays': totalDays.clamp(1, 365),
      'reminderEnabled': ?reminderEnabled,
      if (reminderHour != null) 'reminderHour': reminderHour.clamp(0, 23),
      if (reminderMinute != null) 'reminderMinute': reminderMinute.clamp(0, 59),
      'silentBypassEnabled': ?silentBypassEnabled,
      if (dailyTasks != null)
        'dailyTasks': dailyTasks.map((t) => t.toJson()).toList(),
      if (status != null) 'status': status.name,
    };

    try {
      final token = await AuthStorage.instance.getToken();
      if (token != null && token.isNotEmpty) {
        final endpoint = ApiEndpoints.challengeById(current.id);
        await ApiClient.instance.patch(
          endpoint,
          body: body,
          requiresAuth: true,
        );
      }
    } catch (_) {
      await OfflineOutboxService.instance.enqueue(
        type: 'challenge_update',
        method: 'PATCH',
        endpoint: ApiEndpoints.challengeById(current.id),
        body: body,
      );
    }

    return updated;
  }

  Future<StudyChallenge?> upsertDay({
    required String challengeId,
    required int dayNumber,
    bool? completed,
    List<String>? completedTaskIds,
    String? note,
    ChallengeMood? mood,
    bool clearMood = false,
    String? userKey,
  }) async {
    final key = _resolveUserKey(userKey);
    final idx = challengesNotifier.value.indexWhere((c) => c.id == challengeId);
    if (idx == -1) return null;

    final current = challengesNotifier.value[idx];
    if (current.isPastDay(dayNumber)) {
      return current;
    }
    final dateKey = current.dateKeyForDay(dayNumber);
    final nowIso = DateTime.now().toUtc().toIso8601String();

    final daysCopy = [...current.days];
    final dayIdx = daysCopy.indexWhere((d) => d.dayNumber == dayNumber);
    ChallengeDayEntry nextEntry;
    if (dayIdx == -1) {
      nextEntry = ChallengeDayEntry(
        dayNumber: dayNumber,
        dateKey: dateKey,
        completed: completed ?? false,
        completedTaskIds: completedTaskIds ?? const [],
        note: note?.trim().isNotEmpty == true ? note!.trim() : null,
        mood: clearMood ? null : mood,
        updatedAt: nowIso,
      );
      daysCopy.add(nextEntry);
    } else {
      nextEntry = daysCopy[dayIdx].copyWith(
        completed: completed,
        completedTaskIds: completedTaskIds,
        note: note,
        clearNote: note != null && note.trim().isEmpty,
        mood: mood,
        clearMood: clearMood,
        updatedAt: nowIso,
      );
      daysCopy[dayIdx] = nextEntry;
    }

    final completedCount = daysCopy.where((d) => d.completed).length;
    final nextStatus = completedCount >= current.totalDays
        ? ChallengeStatus.completed
        : (current.status == ChallengeStatus.completed
              ? ChallengeStatus.active
              : current.status);

    final updated = current.copyWith(
      days: daysCopy,
      status: nextStatus,
      updatedAt: nowIso,
    );

    final nextList = [...challengesNotifier.value];
    nextList[idx] = updated;
    await _persistAndSyncNative(key, nextList);

    final body = <String, dynamic>{
      'dateKey': dateKey,
      'completed': nextEntry.completed,
      'completedTaskIds': nextEntry.completedTaskIds,
      'note': nextEntry.note ?? '',
      'mood': nextEntry.mood?.name,
    };

    try {
      final token = await AuthStorage.instance.getToken();
      if (token != null && token.isNotEmpty) {
        final endpoint = ApiEndpoints.challengeDay(current.id, dayNumber);
        await ApiClient.instance.put(endpoint, body: body, requiresAuth: true);
      }
    } catch (_) {
      await OfflineOutboxService.instance.enqueue(
        type: 'challenge_day_upsert',
        method: 'PUT',
        endpoint: ApiEndpoints.challengeDay(current.id, dayNumber),
        body: body,
      );
    }

    return updated;
  }

  Future<void> deleteChallenge(String challengeId, {String? userKey}) async {
    final key = _resolveUserKey(userKey);
    final nextList = challengesNotifier.value
        .where((c) => c.id != challengeId)
        .toList();
    await _persistAndSyncNative(key, nextList);

    try {
      final token = await AuthStorage.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await ApiClient.instance.delete(
          ApiEndpoints.challengeById(challengeId),
          requiresAuth: true,
        );
      }
    } catch (_) {
      await OfflineOutboxService.instance.enqueue(
        type: 'challenge_delete',
        method: 'DELETE',
        endpoint: ApiEndpoints.challengeById(challengeId),
      );
    }
  }
}
