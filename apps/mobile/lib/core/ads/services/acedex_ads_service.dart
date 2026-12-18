import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:unity_levelplay_mediation/unity_levelplay_mediation.dart';
import '../../network/api_client.dart';
import '../../network/api_endpoints.dart';
import '../models/acedex_ad_models.dart';

class RewardedAdSkippedException implements Exception {
  final String message;
  const RewardedAdSkippedException([
    this.message =
        'Please finish watching the rewarded ad to claim your reward.',
  ]);
}

class RewardedAdUnavailableException implements Exception {
  final String message;
  const RewardedAdUnavailableException([
    this.message =
        'Rewarded ad could not be loaded right now. Please check your connection and try again.',
  ]);
}

/// Observes Flutter app lifecycle transitions while a fullscreen LevelPlay Ad Activity is active
/// so rewards are never processed until the student has closed the ad and returned to the app.
class _AdForegroundResumeObserver with WidgetsBindingObserver {
  bool leftForeground = false;
  Completer<void>? _resumeCompleter;

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      leftForeground = true;
    } else if (_resumeCompleter != null && !_resumeCompleter!.isCompleted) {
      _resumeCompleter!.complete();
    }
  }

  Future<void> waitUntilAppResumed() async {
    final currentState = WidgetsBinding.instance.lifecycleState;
    if (leftForeground &&
        currentState != null &&
        currentState != AppLifecycleState.resumed) {
      _resumeCompleter ??= Completer<void>();
      await _resumeCompleter!.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () {},
      );
      await Future<void>.delayed(const Duration(milliseconds: 200));
    }
  }
}

class _LevelPlayInitBridge implements LevelPlayInitListener {
  final void Function(LevelPlayConfiguration config) onSuccess;
  final void Function(LevelPlayInitError error) onFailed;

  const _LevelPlayInitBridge({required this.onSuccess, required this.onFailed});

  @override
  void onInitSuccess(LevelPlayConfiguration configuration) =>
      onSuccess(configuration);

  @override
  void onInitFailed(LevelPlayInitError error) => onFailed(error);
}

class _LevelPlayRewardedBridge implements LevelPlayRewardedAdListener {
  final void Function(LevelPlayAdInfo adInfo) onLoaded;
  final void Function(LevelPlayAdError error) onLoadFailed;
  final void Function(LevelPlayAdError error, LevelPlayAdInfo adInfo)
  onDisplayFailed;
  final void Function(LevelPlayReward reward, LevelPlayAdInfo adInfo)
  onRewarded;
  final void Function(LevelPlayAdInfo adInfo) onClosed;

  const _LevelPlayRewardedBridge({
    required this.onLoaded,
    required this.onLoadFailed,
    required this.onDisplayFailed,
    required this.onRewarded,
    required this.onClosed,
  });

  @override
  void onAdLoaded(LevelPlayAdInfo adInfo) => onLoaded(adInfo);

  @override
  void onAdLoadFailed(LevelPlayAdError error) => onLoadFailed(error);

  @override
  void onAdDisplayed(LevelPlayAdInfo adInfo) {}

  @override
  void onAdDisplayFailed(LevelPlayAdError error, LevelPlayAdInfo adInfo) =>
      onDisplayFailed(error, adInfo);

  @override
  void onAdClicked(LevelPlayAdInfo adInfo) {}

  @override
  void onAdInfoChanged(LevelPlayAdInfo adInfo) {}

  @override
  void onAdRewarded(LevelPlayReward reward, LevelPlayAdInfo adInfo) =>
      onRewarded(reward, adInfo);

  @override
  void onAdClosed(LevelPlayAdInfo adInfo) => onClosed(adInfo);
}

/// Shared repository interface for all rewarded ad features across ACEDEX
/// (`exam_access`, `offline_pack`, `streak_repair`, `ai_study_plan`, `bonus_coins`).
abstract class AcedexAdsRepository {
  int get minimumWatchSeconds;
  Future<AcedexAdConfig> fetchConfig();
  Future<AcedexStudentAdStatus> fetchStudentStatus();
  Future<AcedexAdSession> startRewardedSession({
    required AcedexRewardType rewardType,
    String? targetUnitId,
  });
  Future<bool> showUnityRewardedAd(AcedexAdSession session);
  Future<AcedexClaimRewardResult> claimReward({
    required String adSessionId,
    required AcedexRewardType rewardType,
  });
}

/// Unity LevelPlay Mediation + Backend Monetization Service shared across all ACEDEX features.
class AcedexAdsService implements AcedexAdsRepository {
  static final AcedexAdsService instance = AcedexAdsService();

  final ApiClient _apiClient;
  String? _initializedAppKey;
  Future<bool>? _initInFlight;

  AcedexAdsService({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient.instance;

  /// Production backend enforces >= 15s elapsed watch time when S2S hasn't verified.
  @override
  int get minimumWatchSeconds => 16;

  bool get isSupportedNativePlatform {
    if (kIsWeb) return false;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS;
  }

  String get _currentPlatform {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
      return 'ios';
    }
    return 'android';
  }

  @override
  Future<AcedexAdConfig> fetchConfig() async {
    final res = await _apiClient.get(
      ApiEndpoints.adsConfig,
      requiresAuth: false,
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? res;
    return AcedexAdConfig.fromJson(data);
  }

  @override
  Future<AcedexStudentAdStatus> fetchStudentStatus() async {
    final res = await _apiClient.get(
      ApiEndpoints.adsStatus,
      requiresAuth: true,
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? res;
    return AcedexStudentAdStatus.fromJson(data);
  }

  @override
  Future<AcedexAdSession> startRewardedSession({
    required AcedexRewardType rewardType,
    String? targetUnitId,
  }) async {
    final body = <String, dynamic>{
      'rewardType': rewardType.apiValue,
      'platform': _currentPlatform,
      'targetUnitId': ?targetUnitId,
    };

    final res = await _apiClient.post(
      ApiEndpoints.adsSessionStart,
      requiresAuth: true,
      body: body,
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? res;
    return AcedexAdSession.fromJson(data);
  }

  /// Ensures Unity LevelPlay SDK is initialized once per session with the active App Key.
  Future<bool> ensureInitialized(String appKey) async {
    if (!isSupportedNativePlatform || appKey.trim().isEmpty) return false;
    if (_initializedAppKey == appKey) return true;
    if (_initInFlight != null) return _initInFlight!;

    final completer = Completer<bool>();
    final future = completer.future.timeout(
      const Duration(seconds: 10),
      onTimeout: () => false,
    );
    _initInFlight = future;

    try {
      if (kDebugMode) {
        await LevelPlay.setAdaptersDebug(true);
      }
      final request = LevelPlayInitRequest.builder(appKey).build();
      await LevelPlay.init(
        initRequest: request,
        initListener: _LevelPlayInitBridge(
          onSuccess: (_) {
            _initializedAppKey = appKey;
            if (!completer.isCompleted) completer.complete(true);
          },
          onFailed: (error) {
            debugPrint(
              '[LevelPlay init failed] ${error.errorCode}: ${error.errorMessage}',
            );
            if (!completer.isCompleted) completer.complete(false);
          },
        ),
      );
      return await future;
    } catch (e) {
      debugPrint('[LevelPlay init exception] $e');
      if (!completer.isCompleted) completer.complete(false);
      return false;
    } finally {
      _initInFlight = null;
    }
  }

  @override
  Future<bool> showUnityRewardedAd(AcedexAdSession session) async {
    final appKey = session.resolvedLevelPlayAppKey;
    final adUnitId = session.resolvedLevelPlayAdUnitId;

    final initialized = await ensureInitialized(appKey);
    if (!initialized) return false;

    final loadCompleter = Completer<bool>();
    final showCompleter = Completer<bool>();
    var earnedReward = false;

    final lifecycleObserver = _AdForegroundResumeObserver();
    WidgetsBinding.instance.addObserver(lifecycleObserver);

    final rewardedAd = LevelPlayRewardedAd(adUnitId: adUnitId);
    rewardedAd.setListener(
      _LevelPlayRewardedBridge(
        onLoaded: (_) {
          if (!loadCompleter.isCompleted) loadCompleter.complete(true);
        },
        onLoadFailed: (error) {
          debugPrint(
            '[LevelPlay load failed] ${error.errorCode}: ${error.errorMessage}',
          );
          if (!loadCompleter.isCompleted) loadCompleter.complete(false);
        },
        onDisplayFailed: (error, _) async {
          debugPrint(
            '[LevelPlay display failed] ${error.errorCode}: ${error.errorMessage}',
          );
          await lifecycleObserver.waitUntilAppResumed();
          if (!showCompleter.isCompleted) showCompleter.complete(false);
        },
        onRewarded: (reward, _) {
          debugPrint('[LevelPlay rewarded] ${reward.name} (${reward.amount})');
          earnedReward = true;
        },
        onClosed: (_) async {
          await lifecycleObserver.waitUntilAppResumed();
          if (showCompleter.isCompleted) return;
          if (earnedReward) {
            showCompleter.complete(true);
          } else {
            showCompleter.completeError(const RewardedAdSkippedException());
          }
        },
      ),
    );

    try {
      await LevelPlay.setDynamicUserId(session.adSessionId);
      await rewardedAd.loadAd();

      final loaded = await loadCompleter.future.timeout(
        const Duration(seconds: 15),
        onTimeout: () => false,
      );
      if (!loaded) return false;

      await rewardedAd.showAd();

      return await showCompleter.future.timeout(
        const Duration(seconds: 120),
        onTimeout: () => false,
      );
    } on RewardedAdSkippedException {
      rethrow;
    } catch (e) {
      debugPrint('[LevelPlay show exception] $e');
      return false;
    } finally {
      WidgetsBinding.instance.removeObserver(lifecycleObserver);
      try {
        await rewardedAd.dispose();
      } catch (_) {}
    }
  }

  @override
  Future<AcedexClaimRewardResult> claimReward({
    required String adSessionId,
    required AcedexRewardType rewardType,
  }) async {
    final res = await _apiClient.post(
      ApiEndpoints.adsRewardClaim,
      requiresAuth: true,
      body: {'adSessionId': adSessionId, 'rewardType': rewardType.apiValue},
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? res;
    return AcedexClaimRewardResult.fromJson(data, adSessionId: adSessionId);
  }
}
