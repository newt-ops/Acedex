import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../models/learning_models.dart';

/// Offline-first client for AcedexCore Learning Algorithm (`/api/v1/learning/*`).
class LearningService {
  LearningService._();
  static final LearningService instance = LearningService._();

  static const String _cacheKey = 'acedex_learning_next_actions_v1';

  final ValueNotifier<NextActionsSummary?> summaryNotifier =
      ValueNotifier<NextActionsSummary?>(null);

  Future<void> loadCached() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_cacheKey);
      if (raw == null || raw.isEmpty) return;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        summaryNotifier.value = NextActionsSummary.fromJson(decoded);
      }
    } catch (_) {
      // Ignore corrupt cache
    }
  }

  Future<NextActionsSummary?> refreshNextActions({int limit = 3}) async {
    try {
      final res = await ApiClient.instance
          .get(
            '${ApiEndpoints.learningNextActions}?limit=$limit',
            requiresAuth: true,
          )
          .timeout(const Duration(seconds: 7));
      final data = res['data'];
      if (data is Map<String, dynamic>) {
        final summary = NextActionsSummary.fromJson(data);
        summaryNotifier.value = summary;
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_cacheKey, jsonEncode(summary.toJson()));
        return summary;
      }
    } catch (_) {
      // Keep cached summary silently when offline
    }
    return summaryNotifier.value;
  }
}
