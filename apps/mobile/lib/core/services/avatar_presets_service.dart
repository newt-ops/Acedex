import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../network/api_client.dart';
import '../network/api_endpoints.dart';

class AvatarPresetItem {
  final String id;
  final String label;
  final String gender; // 'male' | 'female'
  final String imageUrl;
  final String? localPath;

  const AvatarPresetItem({
    required this.id,
    required this.label,
    required this.gender,
    required this.imageUrl,
    this.localPath,
  });

  AvatarPresetItem copyWith({String? localPath}) => AvatarPresetItem(
        id: id,
        label: label,
        gender: gender,
        imageUrl: imageUrl,
        localPath: localPath ?? this.localPath,
      );

  factory AvatarPresetItem.fromJson(Map<String, dynamic> json) =>
      AvatarPresetItem(
        id: (json['id'] as String? ?? '').trim(),
        label: (json['label'] as String? ?? 'Memoji').trim(),
        gender: (json['gender'] as String? ?? 'male').trim().toLowerCase() ==
                'female'
            ? 'female'
            : 'male',
        imageUrl: (json['imageUrl'] as String? ?? '').trim(),
        localPath: json['localPath'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'gender': gender,
        'imageUrl': imageUrl,
        if (localPath != null) 'localPath': localPath,
      };
}

/// Fast offline-first gender-scoped Apple Memoji preset cache.
///
/// - Fetches once per gender from `GET /api/v1/avatar-presets?gender=male|female`
/// - Persists manifest in SharedPreferences AND downloads image bytes to disk
///   inside `ApplicationSupportDirectory/avatar_presets/` for instant offline load.
/// - Also caches the user's last resolved gender so offline startups know which
///   set to show without hitting the network.
class AvatarPresetsService {
  AvatarPresetsService._();
  static final AvatarPresetsService instance = AvatarPresetsService._();

  static const String _manifestPrefix = 'acedex_avatar_presets_v1_';
  static const String _lastGenderKey = 'acedex_last_user_gender_v1';

  final Map<String, List<AvatarPresetItem>> _memoryCache = {};
  final Set<String> _fetchingGenders = {};

  static String normalizeGender(String? raw) {
    return (raw ?? '').trim().toLowerCase() == 'female' ? 'female' : 'male';
  }

  Future<void> saveLastGender(String? gender) async {
    if (gender == null || gender.trim().isEmpty) return;
    final norm = normalizeGender(gender);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_lastGenderKey, norm);
  }

  Future<String> getLastGender() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_lastGenderKey);
    return normalizeGender(raw);
  }

  Future<Directory?> _getCacheDir() async {
    if (kIsWeb) return null;
    try {
      final base = await getApplicationSupportDirectory();
      final dir = Directory('${base.path}${Platform.pathSeparator}avatar_presets');
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      return dir;
    } catch (_) {
      return null;
    }
  }

  /// Reads cached presets from memory/SharedPreferences instantaneously (0 network).
  Future<List<AvatarPresetItem>> getCachedPresets(String? gender) async {
    final norm = normalizeGender(gender);
    final mem = _memoryCache[norm];
    if (mem != null && mem.isNotEmpty) return mem;

    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString('$_manifestPrefix$norm');
      if (raw == null || raw.isEmpty) return const [];
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final items = <AvatarPresetItem>[];
      for (final e in decoded) {
        if (e is! Map<String, dynamic>) continue;
        final item = AvatarPresetItem.fromJson(e);
        if (item.id.isEmpty || item.imageUrl.isEmpty) continue;
        String? verifiedPath = item.localPath;
        if (verifiedPath != null && !kIsWeb) {
          if (!await File(verifiedPath).exists()) {
            verifiedPath = null;
          }
        }
        items.add(item.copyWith(localPath: verifiedPath));
      }
      _memoryCache[norm] = items;
      return items;
    } catch (_) {
      return const [];
    }
  }

  /// Fetches gender-scoped presets and downloads image bytes into local disk cache.
  /// Safe to call fire-and-forget on registration, login, and profile hydration.
  Future<List<AvatarPresetItem>> fetchAndCachePresets({
    String? gender,
    bool forceRefresh = false,
  }) async {
    final resolvedGender = (gender != null && gender.trim().isNotEmpty)
        ? normalizeGender(gender)
        : await getLastGender();
    await saveLastGender(resolvedGender);

    final cached = await getCachedPresets(resolvedGender);
    if (!forceRefresh && cached.isNotEmpty) {
      // Refresh silently in background only if any file is missing locally
      final missingFile = cached.any(
        (p) => !kIsWeb && (p.localPath == null || p.localPath!.isEmpty),
      );
      if (!missingFile) return cached;
    }

    if (_fetchingGenders.contains(resolvedGender)) {
      return cached;
    }
    _fetchingGenders.add(resolvedGender);

    try {
      final res = await ApiClient.instance
          .get(
            ApiEndpoints.avatarPresets(gender: resolvedGender),
            requiresAuth: false,
          )
          .timeout(const Duration(seconds: 8));
      final data = res['data'];
      final rawItems = data is Map<String, dynamic> ? data['items'] : null;
      if (rawItems is! List) return cached;

      final cacheDir = await _getCacheDir();
      final prevById = {for (final p in cached) p.id: p};
      final result = <AvatarPresetItem>[];

      for (final raw in rawItems) {
        if (raw is! Map<String, dynamic>) continue;
        var item = AvatarPresetItem.fromJson(raw);
        if (item.id.isEmpty || item.imageUrl.isEmpty) continue;

        final prev = prevById[item.id];
        // Reuse cached disk file if URL is unchanged and file still exists
        if (prev != null &&
            prev.imageUrl == item.imageUrl &&
            prev.localPath != null &&
            !kIsWeb &&
            await File(prev.localPath!).exists()) {
          item = item.copyWith(localPath: prev.localPath);
        } else if (cacheDir != null) {
          final downloadedPath = await _downloadToCache(
            cacheDir,
            item.id,
            item.imageUrl,
          );
          if (downloadedPath != null) {
            item = item.copyWith(localPath: downloadedPath);
          }
        }
        result.add(item);
      }

      _memoryCache[resolvedGender] = result;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        '$_manifestPrefix$resolvedGender',
        jsonEncode(result.map((e) => e.toJson()).toList()),
      );
      return result;
    } catch (_) {
      return cached;
    } finally {
      _fetchingGenders.remove(resolvedGender);
    }
  }

  Future<void> prefetchForGender(String? gender) async {
    await fetchAndCachePresets(gender: gender, forceRefresh: true);
  }

  Future<String?> _downloadToCache(
    Directory dir,
    String id,
    String url,
  ) async {
    try {
      final resp = await http
          .get(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200 || resp.bodyBytes.isEmpty) return null;
      final safeId = id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
      final file = File('${dir.path}${Platform.pathSeparator}$safeId.img');
      await file.writeAsBytes(resp.bodyBytes, flush: true);
      return file.path;
    } catch (_) {
      return null;
    }
  }
}
