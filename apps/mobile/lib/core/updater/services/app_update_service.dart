import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/feature_flags.dart';
import '../../network/api_endpoints.dart';
import '../models/app_update_info.dart';

/// Simple update checker that notifies the user and redirects them to the
/// Acedex web store to download & install the latest APK.
class AppUpdateService {
  AppUpdateService._internal();
  static final AppUpdateService instance = AppUpdateService._internal();

  static const MethodChannel _channel = MethodChannel('com.aymen.acedex/updater');
  static const String _prefSnoozeVersion = 'acedex_update_snooze_version';
  static const String _prefSnoozeAt = 'acedex_update_snooze_at';
  static const String _prefNotifiedVersion = 'acedex_update_notified_version';

  static const int _fallbackVersionCode = 25;
  static const String _fallbackVersionName = '2.5.2';

  InstalledAppInfo? _cachedAppInfo;
  bool _checkedThisSession = false;

  Future<InstalledAppInfo> getInstalledInfo() async {
    if (_cachedAppInfo != null) return _cachedAppInfo!;
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('getAppInfo');
      if (raw != null) {
        _cachedAppInfo = InstalledAppInfo(
          packageName: raw['packageName'] as String? ?? 'com.aymen.acedex',
          versionName: raw['versionName'] as String? ?? _fallbackVersionName,
          versionCode: (raw['versionCode'] as num?)?.toInt() ?? _fallbackVersionCode,
          primaryAbi: raw['primaryAbi'] as String? ?? 'arm64-v8a',
        );
        return _cachedAppInfo!;
      }
    } on MissingPluginException {
      // Non-Android / unit test fallback
    } on PlatformException {
      // Fallback below
    }
    _cachedAppInfo = const InstalledAppInfo(
      packageName: 'com.aymen.acedex',
      versionName: _fallbackVersionName,
      versionCode: _fallbackVersionCode,
      primaryAbi: 'arm64-v8a',
    );
    return _cachedAppInfo!;
  }

  /// Checks the Acedex Store API for a newer release.
  /// Returns `null` when offline, up to date, or snoozed (unless `ignoreSnooze` is true).
  Future<AppUpdateInfo?> checkForUpdate({
    bool ignoreSnooze = false,
    bool oncePerSession = false,
    bool notifyIfNew = true,
  }) async {
    if (oncePerSession && _checkedThisSession) return null;
    _checkedThisSession = true;

    try {
      final appInfo = await getInstalledInfo();
      final uri = Uri.parse(
        '${ApiEndpoints.baseUrl}${ApiEndpoints.storeAppLatest(
          slug: FeatureFlags.isBetaBuild ? 'acedex-beta-test' : 'acedex-study',
          versionCode: appInfo.versionCode,
          abi: appInfo.primaryAbi,
        )}',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;

      final decoded = jsonDecode(response.body) as Map<String, dynamic>;
      final data = (decoded['data'] as Map<String, dynamic>?) ?? decoded;
      final info = AppUpdateInfo.fromJson(data);

      if (!info.updateAvailable) return null;

      final prefs = await SharedPreferences.getInstance();
      final latestCode = info.latestVersionCode ?? 0;

      // Post system notification once per newly discovered version
      if (notifyIfNew && latestCode > 0) {
        final lastNotified = prefs.getInt(_prefNotifiedVersion) ?? 0;
        if (latestCode > lastNotified) {
          await prefs.setInt(_prefNotifiedVersion, latestCode);
          await _showNotification(info);
        }
      }

      // Optional update 24h snooze check
      if (!ignoreSnooze && !info.forceUpdate && latestCode > 0) {
        final snoozedVersion = prefs.getInt(_prefSnoozeVersion) ?? 0;
        final snoozedAt = prefs.getInt(_prefSnoozeAt) ?? 0;
        final elapsedMs = DateTime.now().millisecondsSinceEpoch - snoozedAt;
        if (snoozedVersion == latestCode && elapsedMs < 24 * 60 * 60 * 1000) {
          return null;
        }
      }

      return info;
    } catch (_) {
      // Fail silently when offline or server unreachable
      return null;
    }
  }

  Future<void> snoozeVersion(int versionCode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefSnoozeVersion, versionCode);
    await prefs.setInt(_prefSnoozeAt, DateTime.now().millisecondsSinceEpoch);
  }

  Future<bool> openStorePage(String url) async {
    try {
      final result = await _channel.invokeMethod<bool>('openUrl', {'url': url});
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> _showNotification(AppUpdateInfo info) async {
    try {
      await _channel.invokeMethod<bool>('showUpdateNotification', {
        'title': info.notificationTitle ??
            'Acedex v${info.latestVersionName ?? ''} available',
        'body': info.notificationBody ?? 'Tap to download from Acedex Store.',
        'url': info.storePageUrl,
      });
    } on MissingPluginException {
      // Ignore on non-Android hosts
    } on PlatformException {
      // Ignore permission/channel errors
    }
  }

  /// Sends a forced high-priority notification the first time a user becomes
  /// an official `beta_tester`.
  Future<void> notifyBetaTesterIfNeeded(String userId) async {
    if (userId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = 'acedex_beta_role_notified_$userId';
      if (prefs.getBool(key) == true) return;
      await prefs.setBool(key, true);
      await _channel.invokeMethod<bool>('showBetaTesterNotification', {
        'title': 'Official Beta Tester',
        'body':
            'You have been promoted to an official Acedex Beta Tester. Thank you for testing and improving Acedex!',
      });
    } on MissingPluginException {
      // Ignore on non-Android hosts
    } on PlatformException {
      // Ignore permission/channel errors
    }
  }
}
