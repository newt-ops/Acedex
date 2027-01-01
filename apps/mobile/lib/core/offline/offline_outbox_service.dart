import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../economy/economy.dart';
import '../models/student_avatar.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';
import '../network/api_exception.dart';
import '../storage/auth_storage.dart';

class OutboxMutation {
  final String id;
  final String type;
  final String method; // 'POST' | 'PATCH' | 'PUT' | 'DELETE'
  final String endpoint;
  final Map<String, dynamic>? body;
  final String createdAt;

  const OutboxMutation({
    required this.id,
    required this.type,
    required this.method,
    required this.endpoint,
    this.body,
    required this.createdAt,
  });

  factory OutboxMutation.fromJson(Map<String, dynamic> json) {
    return OutboxMutation(
      id: json['id'] as String? ?? '',
      type: json['type'] as String? ?? '',
      method: json['method'] as String? ?? 'POST',
      endpoint: json['endpoint'] as String? ?? '',
      body: json['body'] as Map<String, dynamic>?,
      createdAt: json['createdAt'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type,
        'method': method,
        'endpoint': endpoint,
        if (body != null) 'body': body,
        'createdAt': createdAt,
      };
}

class OutboxFlushResult {
  final int syncedCount;
  final int remainingCount;
  final bool stoppedDueToNetwork;

  const OutboxFlushResult({
    required this.syncedCount,
    required this.remainingCount,
    required this.stoppedDueToNetwork,
  });
}

/// Persistent FIFO mutation queue for syncing offline study progress, assessments,
/// and tasks seamlessly when connectivity resumes.
class OfflineOutboxService {
  OfflineOutboxService._internal();
  static final OfflineOutboxService instance = OfflineOutboxService._internal();

  static const String _keyOutbox = 'acedex_offline_outbox_v1';

  final ValueNotifier<int> pendingCountNotifier = ValueNotifier(0);
  Future<OutboxFlushResult>? _activeFlush;

  Future<List<OutboxMutation>> getQueue() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyOutbox);
    if (raw == null || raw.isEmpty) {
      pendingCountNotifier.value = 0;
      return [];
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final items = list
          .whereType<Map<String, dynamic>>()
          .map(OutboxMutation.fromJson)
          .where((m) => m.endpoint.isNotEmpty)
          .toList();
      pendingCountNotifier.value = items.length;
      return items;
    } catch (_) {
      pendingCountNotifier.value = 0;
      return [];
    }
  }

  Future<void> _saveQueue(List<OutboxMutation> queue) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _keyOutbox,
      jsonEncode(queue.map((m) => m.toJson()).toList()),
    );
    pendingCountNotifier.value = queue.length;
  }

  Future<bool> hasPendingAvatarUpdate() async {
    final queue = await getQueue();
    return queue.any(
      (m) => m.type == 'avatar_update' || m.type == 'avatar_photo_upload',
    );
  }

  Future<void> enqueue({
    required String type,
    required String method,
    required String endpoint,
    Map<String, dynamic>? body,
    String? id,
  }) async {
    final queue = await getQueue();
    final cleanMethod = method.toUpperCase();
    final mutationId =
        id ?? '${DateTime.now().microsecondsSinceEpoch}_${queue.length}';

    // Deduplicate latest unit/topic/task status toggles targeting the exact same endpoint+type
    if (type == 'unit_status' ||
        type == 'topic_unit_mastery' ||
        type == 'challenge_day_upsert' ||
        type == 'challenge_update') {
      queue.removeWhere((m) => m.type == type && m.endpoint == endpoint);
    } else if (type == 'avatar_update' || type == 'avatar_photo_upload') {
      // Latest offline avatar choice always supersedes earlier queued changes
      queue.removeWhere(
        (m) => m.type == 'avatar_update' || m.type == 'avatar_photo_upload',
      );
    } else if (type == 'streak_check_in' || type == 'challenge_create') {
      queue.removeWhere((m) => m.id == mutationId);
    }

    queue.add(
      OutboxMutation(
        id: mutationId,
        type: type,
        method: cleanMethod,
        endpoint: endpoint,
        body: body,
        createdAt: DateTime.now().toUtc().toIso8601String(),
      ),
    );
    await _saveQueue(queue);
  }

  Future<OutboxFlushResult> flushQueue() {
    final active = _activeFlush;
    if (active != null) return active;
    final future = _performFlush();
    _activeFlush = future;
    future.whenComplete(() {
      if (identical(_activeFlush, future)) {
        _activeFlush = null;
      }
    });
    return future;
  }

  Future<OutboxFlushResult> _performFlush() async {
    final token = await AuthStorage.instance.getToken();
    if (token == null || token.isEmpty) {
      final queue = await getQueue();
      return OutboxFlushResult(
        syncedCount: 0,
        remainingCount: queue.length,
        stoppedDueToNetwork: false,
      );
    }

    final queue = await getQueue();
    if (queue.isEmpty) {
      return const OutboxFlushResult(
        syncedCount: 0,
        remainingCount: 0,
        stoppedDueToNetwork: false,
      );
    }

    var synced = 0;
    var syncedStreak = false;
    var stoppedOffline = false;
    final remaining = <OutboxMutation>[];

    for (var i = 0; i < queue.length; i++) {
      final item = queue[i];
      if (stoppedOffline) {
        remaining.add(item);
        continue;
      }

      try {
        await _dispatchMutation(item);
        synced++;
        if (item.type == 'streak_check_in') {
          syncedStreak = true;
        }
      } on ApiException catch (e) {
        if (e.isNetworkError ||
            e.statusCode == 401 ||
            e.statusCode == 408 ||
            e.statusCode == 429 ||
            (e.statusCode != null && e.statusCode! >= 500)) {
          stoppedOffline = true;
          remaining.add(item);
        } else {
          // Permanent 4xx rejection (e.g. validation / already processed): drop cleanly
          synced++;
        }
      } catch (_) {
        stoppedOffline = true;
        remaining.add(item);
      }
    }

    await _saveQueue(remaining);
    if (syncedStreak) {
      EconomyService.instance.syncWalletSilent();
    }
    return OutboxFlushResult(
      syncedCount: synced,
      remainingCount: remaining.length,
      stoppedDueToNetwork: stoppedOffline,
    );
  }

  Future<void> _dispatchMutation(OutboxMutation item) async {
    if (item.type == 'avatar_photo_upload') {
      final dataUrl = item.body?['dataUrl'] as String? ?? '';
      if (dataUrl.isEmpty) return;
      final uploadRes = await ApiClient.instance.post(
        ApiEndpoints.mediaUpload,
        body: {'dataUrl': dataUrl, 'scope': 'avatar'},
        requiresAuth: true,
        timeout: const Duration(seconds: 30),
      );
      final data = uploadRes['data'];
      final url = data is Map<String, dynamic> ? data['url'] as String? : null;
      if (url == null || url.isEmpty) {
        throw const ApiException('Photo upload returned no URL');
      }
      await ApiClient.instance.patch(
        ApiEndpoints.me,
        body: {'avatarUrl': url},
        requiresAuth: true,
      );
      final current = await AuthStorage.instance.getAvatar();
      await AuthStorage.instance.saveAvatar(
        StudentAvatar.custom(
          imageUrl: url,
          dataBase64: current.dataBase64,
        ),
      );
      final profile = await AuthStorage.instance.getProfile();
      if (profile != null) {
        await AuthStorage.instance.saveProfile(
          profile.copyWith(avatarUrl: url),
        );
      }
      return;
    }

    switch (item.method) {
      case 'PATCH':
        await ApiClient.instance.patch(item.endpoint, body: item.body);
        break;
      case 'PUT':
        await ApiClient.instance.put(item.endpoint, body: item.body);
        break;
      case 'DELETE':
        await ApiClient.instance.delete(item.endpoint, body: item.body);
        break;
      default:
        await ApiClient.instance.post(
          item.endpoint,
          body: item.body,
          requiresAuth: true,
        );
        break;
    }
  }

  Future<void> clearAll() async {
    pendingCountNotifier.value = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyOutbox);
  }
}
