import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:unity_ads_plugin/unity_ads_plugin.dart';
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

/// Observes Flutter app lifecycle transitions while a fullscreen Unity Ad Activity is active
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

/// Shared repository interface for all rewarded ad features across ACEDEX
/// (`exam_access`, `offline_pack`, `streak_repair`, `ai_study_plan`).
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

/// Common Unity Ads + Backend Monetization Service shared across all ACEDEX features.
class AcedexAdsService implements AcedexAdsRepository {
  static final AcedexAdsService instance = AcedexAdsService();
  static const Duration _preloadFreshness = Duration(minutes: 30);
  static const Duration _initTimeout = Duration(seconds: 8);
  static const Duration _parallelLoadTimeout = Duration(seconds: 8);

  final ApiClient _apiClient;
  String? _initializedGameId;
  Future<bool>? _initInFlight;
  String? _initInFlightGameId;
  AcedexAdConfig? _cachedConfig;
  bool _warmUpRunning = false;

  /// Placements successfully loaded and ready for instant fullscreen playback.
  final Map<String, DateTime> _readyPlacements = {};

  /// Active in-flight load futures so concurrent preload/show share one load.
  final Map<String, Future<bool>> _loadingPlacements = {};
  final Map<String, int> _loadGeneration = {};
  bool _isShowingAd = false;
  int _showGeneration = 0;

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

  bool _isPlacementFresh(String placementId) {
    final loadedAt = _readyPlacements[placementId];
    if (loadedAt == null) return false;
    if (DateTime.now().difference(loadedAt) > _preloadFreshness) {
      _readyPlacements.remove(placementId);
      return false;
    }
    return true;
  }

  /// Proactively fetches ad config, initializes Unity Ads, and preloads
  /// rewarded placements in the background so ads play instantly when tapped.
  Future<void> warmUp() async {
    if (!isSupportedNativePlatform || _warmUpRunning || _isShowingAd) return;
    _warmUpRunning = true;
    try {
      final config = _cachedConfig ?? await fetchConfig();
      if (!config.enabled) return;

      final isIos = _currentPlatform == 'ios';
      final gameId = isIos ? config.iosGameId : config.androidGameId;
      final placements = isIos
          ? config.iosPlacements
          : config.androidPlacements;

      final ready = await ensureInitialized(gameId);
      if (!ready) return;

      await preloadPlacements(gameId, placements);
    } catch (e) {
      debugPrint('[UnityAds warmUp skipped] $e');
    } finally {
      _warmUpRunning = false;
    }
  }

  /// Kicks off non-blocking initialization/preload from cached config while
  /// `startRewardedSession` runs in parallel.
  Future<void> ensureReadyFromCache() async {
    if (!isSupportedNativePlatform) return;
    final config = _cachedConfig;
    if (config == null || !config.enabled) return;
    final isIos = _currentPlatform == 'ios';
    final gameId = isIos ? config.iosGameId : config.androidGameId;
    final placements = isIos ? config.iosPlacements : config.androidPlacements;
    final ready = await ensureInitialized(gameId);
    if (ready) {
      unawaited(preloadPlacements(gameId, placements));
    }
  }

  /// Preloads any non-fresh placements in parallel without blocking UI.
  Future<void> preloadPlacements(
    String gameId,
    List<String> placementIds,
  ) async {
    if (!isSupportedNativePlatform || placementIds.isEmpty || _isShowingAd) {
      return;
    }
    final initialized = await ensureInitialized(gameId);
    if (!initialized) return;

    final seen = <String>{};
    final toLoad = <Future<bool>>[];
    for (final raw in placementIds) {
      final id = raw.trim();
      if (id.isEmpty || !seen.add(id)) continue;
      if (_isPlacementFresh(id)) continue;
      toLoad.add(_loadPlacement(id));
    }
    if (toLoad.isNotEmpty) {
      await Future.wait(
        toLoad,
      ).timeout(_parallelLoadTimeout, onTimeout: () => const []);
    }
  }

  @override
  Future<AcedexAdConfig> fetchConfig() async {
    final res = await _apiClient.get(
      ApiEndpoints.adsConfig,
      requiresAuth: false,
    );
    final data = (res['data'] as Map<String, dynamic>?) ?? res;
    final config = AcedexAdConfig.fromJson(data);
    _cachedConfig = config;
    return config;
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

  /// Ensures Unity Ads SDK is initialized for the active Game ID, coalescing
  /// concurrent calls so warm-up and taps share the exact same init flight.
  Future<bool> ensureInitialized(String gameId) async {
    if (!isSupportedNativePlatform) return false;

    if (_initializedGameId == gameId) {
      return true;
    }

    if (_initInFlight != null && _initInFlightGameId == gameId) {
      return _initInFlight!;
    }

    try {
      final alreadyInit = await UnityAds.isInitialized();
      if (alreadyInit && _initializedGameId == gameId) {
        return true;
      }
    } catch (_) {
      return false;
    }

    final completer = Completer<bool>();
    final future = completer.future.timeout(
      _initTimeout,
      onTimeout: () => false,
    );
    _initInFlight = future;
    _initInFlightGameId = gameId;

    try {
      await UnityAds.init(
        gameId: gameId,
        testMode: kDebugMode,
        onComplete: () {
          _initializedGameId = gameId;
          if (!completer.isCompleted) completer.complete(true);
        },
        onFailed: (error, message) {
          debugPrint('[UnityAds init failed] $error: $message');
          if (!completer.isCompleted) completer.complete(false);
        },
      );
      return await future;
    } catch (e) {
      debugPrint('[UnityAds init exception] $e');
      return false;
    } finally {
      if (_initInFlight == future) {
        _initInFlight = null;
        _initInFlightGameId = null;
      }
    }
  }

  Future<bool> _loadPlacement(String placementId) {
    if (_isPlacementFresh(placementId)) {
      return Future.value(true);
    }
    final existing = _loadingPlacements[placementId];
    if (existing != null) {
      return existing;
    }

    final gen = (_loadGeneration[placementId] ?? 0) + 1;
    _loadGeneration[placementId] = gen;

    final completer = Completer<bool>();
    final future = completer.future.timeout(
      _parallelLoadTimeout,
      onTimeout: () => false,
    );
    _loadingPlacements[placementId] = future;

    UnityAds.load(
      placementId: placementId,
      onComplete: (_) {
        if (_loadGeneration[placementId] != gen || _isShowingAd) {
          if (!completer.isCompleted) completer.complete(false);
          return;
        }
        _readyPlacements[placementId] = DateTime.now();
        if (!completer.isCompleted) completer.complete(true);
      },
      onFailed: (id, error, message) {
        if (_loadGeneration[placementId] != gen || _isShowingAd) {
          if (!completer.isCompleted) completer.complete(false);
          return;
        }
        _readyPlacements.remove(id);
        debugPrint('[UnityAds load failed] $id ($error): $message');
        if (!completer.isCompleted) completer.complete(false);
      },
    ).catchError((Object e) {
      debugPrint('[UnityAds load exception] $placementId: $e');
      if (!completer.isCompleted) completer.complete(false);
    });

    future.whenComplete(() {
      if (_loadingPlacements[placementId] == future) {
        _loadingPlacements.remove(placementId);
      }
    });

    return future;
  }

  /// Races all candidate placements in parallel and resolves with the first
  /// one that loads successfully (or `null` if all fail or time out).
  Future<String?> _raceLoadPlacements(List<String> candidates) async {
    if (candidates.isEmpty) return null;

    final winner = Completer<String?>();
    var remaining = candidates.length;

    for (final placementId in candidates) {
      unawaited(
        _loadPlacement(placementId).then((loaded) {
          if (loaded && !winner.isCompleted) {
            winner.complete(placementId);
          } else {
            remaining -= 1;
            if (remaining <= 0 && !winner.isCompleted) {
              winner.complete(null);
            }
          }
        }),
      );
    }

    return winner.future.timeout(_parallelLoadTimeout, onTimeout: () => null);
  }

  Future<({bool completed, bool started})> _showLoadedPlacement(
    AcedexAdSession session,
    String placementId, {
    VoidCallback? onAdStarted,
  }) async {
    // Consume from preloaded cache before showing & invalidate any in-flight loads
    // so stale Unity load callbacks cannot fire while the ad is playing.
    _readyPlacements.remove(placementId);
    _isShowingAd = true;
    final gen = ++_showGeneration;
    _loadGeneration.updateAll((_, v) => v + 1);
    _loadingPlacements.clear();

    final showCompleter = Completer<bool>();
    final lifecycleObserver = _AdForegroundResumeObserver();
    var startedFired = false;
    var completedFired = false;
    WidgetsBinding.instance.addObserver(lifecycleObserver);

    try {
      await UnityAds.showVideoAd(
        placementId: placementId,
        serverId: session.adSessionId,
        onStart: (_) {
          if (gen != _showGeneration) return;
          startedFired = true;
          onAdStarted?.call();
        },
        onComplete: (_) async {
          if (gen != _showGeneration) return;
          completedFired = true;
          await lifecycleObserver.waitUntilAppResumed();
          if (!showCompleter.isCompleted) showCompleter.complete(true);
        },
        onSkipped: (_) async {
          if (gen != _showGeneration || completedFired) return;
          await lifecycleObserver.waitUntilAppResumed();
          if (!showCompleter.isCompleted) {
            showCompleter.completeError(const RewardedAdSkippedException());
          }
        },
        onFailed: (id, error, message) async {
          if (gen != _showGeneration) return;
          debugPrint('[UnityAds show failed] $id ($error): $message');
          if (completedFired) {
            if (!showCompleter.isCompleted) showCompleter.complete(true);
            return;
          }
          await lifecycleObserver.waitUntilAppResumed();
          if (!showCompleter.isCompleted) showCompleter.complete(false);
        },
      );

      final result = await showCompleter.future.timeout(
        const Duration(seconds: 240),
        onTimeout: () => completedFired,
      );
      return (completed: result, started: startedFired);
    } on RewardedAdSkippedException {
      rethrow;
    } catch (e) {
      debugPrint('[UnityAds show exception] $placementId: $e');
      return (completed: completedFired, started: startedFired);
    } finally {
      _isShowingAd = false;
      WidgetsBinding.instance.removeObserver(lifecycleObserver);
    }
  }

  @override
  Future<bool> showUnityRewardedAd(
    AcedexAdSession session, {
    VoidCallback? onAdStarted,
  }) async {
    final candidates = session.effectivePlacementIds;
    try {
      final initialized = await ensureInitialized(session.gameId);
      if (!initialized) return false;

      // Fast path: play any fresh preloaded placement instantly (0ms load wait).
      for (final placementId in candidates) {
        if (_isPlacementFresh(placementId)) {
          debugPrint(
            '[UnityAds] Instant play from preload cache: $placementId',
          );
          final res = await _showLoadedPlacement(
            session,
            placementId,
            onAdStarted: onAdStarted,
          );
          if (res.completed) return true;
          // If the ad actually started playing and then failed/aborted, do NOT
          // fall through into a fresh parallel load that causes a late timeout error.
          if (res.started) return false;
        }
      }

      // Parallel race fallback: load all remaining placements at once instead of 20s x N sequentially.
      final fastestPlacement = await _raceLoadPlacements(candidates);
      if (fastestPlacement != null) {
        debugPrint('[UnityAds] Fastest loaded placement: $fastestPlacement');
        final res = await _showLoadedPlacement(
          session,
          fastestPlacement,
          onAdStarted: onAdStarted,
        );
        return res.completed;
      }

      return false;
    } finally {
      // Refill cache slightly after returning so we never collide with closing ad channel.
      unawaited(
        Future<void>.delayed(
          const Duration(milliseconds: 500),
          () => preloadPlacements(session.gameId, candidates),
        ),
      );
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
