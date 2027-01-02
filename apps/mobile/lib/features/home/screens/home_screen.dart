import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/ads/ads.dart';
import '../../../core/economy/economy.dart';
import '../../../core/models/user_profile.dart';
import '../../../core/notifications/daily_reminder_service.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/offline/offline_outbox_service.dart';
import '../../../core/offline/offline_vault_service.dart';
import '../../../core/storage/auth_storage.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../../../core/updater/services/app_update_service.dart';
import '../../../core/updater/widgets/app_update_modal.dart';
import '../../auth/services/auth_service.dart';
import 'dashboard_screen.dart';
import '../../ai_study/screens/ai_study_screen.dart';
import '../../profile/screens/profile_screen.dart';
import '../../profile/widgets/candidate_avatar_picker_sheet.dart';
import '../../progress/screens/progress_screen.dart';
import '../../study/screens/study_screen.dart';

/// Clean Apple-Style Root Home Navigation Shell
class HomeScreen extends StatefulWidget {
  final UserProfile? user;

  const HomeScreen({super.key, this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final GlobalKey<AcedexBottomNavBarState> _navBarKey =
      GlobalKey<AcedexBottomNavBarState>();
  int _currentIndex = 0;
  final List<int> _reloadTokens = [0, 0, 0, 0, 0];
  final Set<int> _mountedTabs = {0};

  bool _handlingSessionExpiry = false;
  bool _initialStreakChecked = false;
  String? _lastCheckedStreakDate;
  Timer? _silentSyncTimer;
  Timer? _midnightStreakTimer;
  Timer? _deferredWarmupTimer;

  void _triggerSilentSync() {
    unawaited(OfflineOutboxService.instance.flushQueue());
    unawaited(
      OfflineVaultService.instance.syncIfStale(stream: widget.user?.stream),
    );
  }

  String _localDateKey([DateTime? now]) {
    final d = now ?? DateTime.now();
    return '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
  }

  void _scheduleMidnightStreakTimer() {
    _midnightStreakTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1, 0, 0, 2);
    final wait = nextMidnight.difference(now);
    _midnightStreakTimer = Timer(wait, () {
      if (!mounted) return;
      _scheduleMidnightStreakTimer();
      unawaited(_checkDailyStreak());
    });
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AuthStorage.instance.sessionExpiredNotifier.addListener(_onSessionExpired);
    _scheduleMidnightStreakTimer();
    _silentSyncTimer = Timer.periodic(const Duration(seconds: 90), (_) {
      if (!mounted) return;
      _triggerSilentSync();
    });
    // Defer non-critical warm-ups (ads SDK, app update, vault sync, outbox flush)
    // by 2s so Home bootstrap gets 100% of startup bandwidth on slow networks.
    _deferredWarmupTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      _triggerSilentSync();
      unawaited(AcedexAdsService.instance.warmUp());
      unawaited(_checkAppUpdate());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_handleNotificationDeepLink());
    });
    DailyReminderService.instance.setNotificationRouteListener((route) {
      if (mounted && route == '/challenges') {
        Navigator.of(context).pushNamed('/challenges', arguments: widget.user);
      }
    });
  }

  @override
  void dispose() {
    _silentSyncTimer?.cancel();
    _midnightStreakTimer?.cancel();
    _deferredWarmupTimer?.cancel();
    DailyReminderService.instance.setNotificationRouteListener(null);
    WidgetsBinding.instance.removeObserver(this);
    AuthStorage.instance.sessionExpiredNotifier.removeListener(
      _onSessionExpired,
    );
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // Proactively re-validate & silently refresh session tokens while app remains open
      unawaited(AuthService().getProfile());
      unawaited(EconomyService.instance.syncWalletSilent());
      _triggerSilentSync();
      _scheduleMidnightStreakTimer();
      // Catch midnight (00:00) rollover when returning from background
      unawaited(_checkDailyStreak());
    }
  }

  bool _checkingStreak = false;

  Future<void> _handleOfflineDailyStreak(
    String userKey,
    String localToday,
  ) async {
    final offlineState = await AuthStorage.instance.recordOfflineDailyStreak(
      userKey,
      localToday,
    );
    await AuthStorage.instance.setLastStreakCelebratedDate(
      userKey,
      localToday,
    );
    _lastCheckedStreakDate = localToday;
    await OfflineOutboxService.instance.enqueue(
      type: 'streak_check_in',
      method: 'POST',
      endpoint: ApiEndpoints.progressStreakCheckIn,
      body: {'dateKey': localToday},
      id: 'streak_$localToday',
    );
    EconomyService.instance.applyServerBalanceUpdate(coinsAwarded: 5);
    if (!mounted) return;
    await DailyStreakOverlay.show(
      context,
      currentStreak: offlineState.currentStreak,
      coinsAwarded: 5,
      weekDays: offlineState.weekDays,
    );
  }

  Future<void> _checkDailyStreak() async {
    if (_checkingStreak || !mounted || _currentIndex != 0) return;
    final storedProfile =
        widget.user == null ? await AuthStorage.instance.getProfile() : null;
    final effectiveUser = widget.user ?? storedProfile;
    final userKey = effectiveUser?.id.isNotEmpty == true
        ? effectiveUser!.id
        : (effectiveUser?.phone ?? '');
    if (userKey.isEmpty) return;

    final localToday = _localDateKey();
    final alreadyShown =
        await AuthStorage.instance.getLastStreakCelebratedDate(userKey);
    if (alreadyShown == localToday) {
      _lastCheckedStreakDate = localToday;
      return;
    }

    _checkingStreak = true;
    try {
      final token = await AuthStorage.instance.getToken();
      if (token == null || token.isEmpty) return;

      final res = await ApiClient.instance
          .post(
            ApiEndpoints.progressStreakCheckIn,
            body: const <String, dynamic>{},
            requiresAuth: true,
          )
          .timeout(const Duration(seconds: 7));
      final data = res['data'];
      if (data is! Map<String, dynamic>) return;

      final todayKey = (data['todayKey'] as String?)?.trim().isNotEmpty == true
          ? (data['todayKey'] as String).trim()
          : localToday;
      final coinsAwarded = (data['coinsAwarded'] as num?)?.toInt() ?? 0;
      final newBalance = (data['newCoinBalance'] as num?)?.toInt();
      final currentStreak = (data['currentStreak'] as num?)?.toInt() ?? 1;
      final rawWeek = data['weekDays'];
      final weekDays = rawWeek is List
          ? rawWeek.map((e) => e == true).toList()
          : null;

      await AuthStorage.instance.syncLocalStreakFromServer(
        userKey,
        currentStreak: currentStreak,
        dateKey: todayKey,
      );
      await AuthStorage.instance.setLastStreakCelebratedDate(userKey, todayKey);
      if (todayKey != localToday) {
        await AuthStorage.instance.setLastStreakCelebratedDate(
          userKey,
          localToday,
        );
      }
      _lastCheckedStreakDate = localToday;

      if (coinsAwarded > 0 || newBalance != null) {
        EconomyService.instance.applyServerBalanceUpdate(
          coinsAwarded: coinsAwarded,
          newCoinBalance: newBalance,
        );
      }

      if (!mounted) return;
      // Show once per local calendar day even if a unit/assessment touched
      // lastActivityDate earlier after midnight (coins stay strictly idempotent).
      await DailyStreakOverlay.show(
        context,
        currentStreak: currentStreak,
        coinsAwarded: coinsAwarded,
        weekDays: weekDays,
      );
    } on ApiException catch (e) {
      final isTransient = e.isNetworkError ||
          e.statusCode == null ||
          e.statusCode == 408 ||
          e.statusCode == 429 ||
          e.statusCode! >= 500;
      if (!isTransient || !mounted) return;
      await _handleOfflineDailyStreak(userKey, localToday);
    } on TimeoutException {
      if (!mounted) return;
      await _handleOfflineDailyStreak(userKey, localToday);
    } catch (_) {
      // Silently ignore non-network errors
    } finally {
      _checkingStreak = false;
    }
  }

  Future<void> _handleNotificationDeepLink() async {
    final route = await DailyReminderService.instance.consumeInitialRoute();
    if (!mounted || route == null || route.isEmpty) return;
    if (route == '/challenges') {
      Navigator.of(context).pushNamed('/challenges', arguments: widget.user);
    }
  }

  Future<void> _checkAppUpdate() async {
    final update = await AppUpdateService.instance.checkForUpdate(
      oncePerSession: true,
      notifyIfNew: true,
    );
    if (update == null || !mounted) return;
    final appInfo = await AppUpdateService.instance.getInstalledInfo();
    if (!mounted) return;
    await AppUpdateModal.show(
      context,
      info: update,
      currentVersionName: appInfo.versionName,
    );
  }

  Future<void> _onSessionExpired() async {
    if (!AuthStorage.instance.sessionExpiredNotifier.value ||
        _handlingSessionExpiry ||
        !mounted) {
      return;
    }
    _handlingSessionExpiry = true;
    AuthStorage.instance.sessionExpiredNotifier.value = false;
    final phone =
        widget.user?.phone ?? await AuthStorage.instance.getLastPhone();
    if (!mounted) return;
    AcedexToast.show(
      context,
      message: 'Your session expired. Please enter your PIN to continue.',
      type: AcedexToastType.warning,
    );
    if (phone != null && phone.trim().isNotEmpty) {
      Navigator.of(context).pushNamedAndRemoveUntil(
        '/auth/pin',
        (route) => false,
        arguments: {'phone': phone.trim()},
      );
    } else {
      Navigator.of(context).pushNamedAndRemoveUntil('/auth', (route) => false);
    }
  }

  Future<void> _signOut(BuildContext context) async {
    await AuthStorage.instance.clear();
    EconomyService.instance.reset();
    if (!context.mounted) return;
    AcedexToast.show(
      context,
      message: 'Signed out successfully',
      type: AcedexToastType.info,
    );
    Navigator.of(context).pushReplacementNamed('/auth');
  }

  void _navigateToTab(int index) {
    if (index == _currentIndex) {
      // Tapping the active footer tab triggers a fresh reload with 3-dot & skeleton
      _reloadTab(index);
      return;
    }

    // Instant tab switch with lazy first-mount and state preservation thereafter
    setState(() {
      _mountedTabs.add(index);
      _currentIndex = index;
    });
    if (index == 0 && _lastCheckedStreakDate != _localDateKey()) {
      unawaited(_checkDailyStreak());
    }
  }

  /// Triggers canonical 3-dot footer wave loader + real in-screen reload.
  /// Each tab manages its own shimmer skeleton until live data finishes loading.
  void _reloadTab(int index) {
    _navBarKey.currentState?.triggerThreeDotAction();
    setState(() {
      _reloadTokens[index]++;
    });
  }

  void _onDashboardHydrated() {
    if (_initialStreakChecked || !mounted) return;
    _initialStreakChecked = true;
    unawaited(_checkDailyStreak());
  }

  @override
  Widget build(BuildContext context) {
    return AcedexAppBackground(
      child: Scaffold(
        extendBody: true,
        backgroundColor: Colors.transparent,
        appBar: _currentIndex == 0
            ? AcedexHeaderBar(
                user: widget.user,
                backgroundColor: AppColors.cardBackground(context),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(24),
                ),
                onProfileTap: () {
                  CandidateAvatarPickerSheet.show(
                    context,
                    studentName: widget.user?.displayName ?? 'Student',
                    gender: widget.user?.gender,
                    onShowToast: (msg) {
                      AcedexToast.show(
                        context,
                        message: msg,
                        type: AcedexToastType.success,
                      );
                    },
                  );
                },
              )
            : null,
        body: IndexedStack(
          index: _currentIndex,
          children: [
            DashboardScreen(
              user: widget.user,
              reloadToken: _reloadTokens[0],
              onHydrated: _onDashboardHydrated,
              onNavigateToStudy: () => _navigateToTab(1),
              onNavigateToAiStudy: () => _navigateToTab(2),
            ),
            _mountedTabs.contains(1)
                ? StudyScreen(
                    user: widget.user,
                    reloadToken: _reloadTokens[1],
                  )
                : const SizedBox.shrink(),
            _mountedTabs.contains(2)
                ? AiStudyScreen(
                    user: widget.user,
                    reloadToken: _reloadTokens[2],
                  )
                : const SizedBox.shrink(),
            _mountedTabs.contains(3)
                ? ProgressScreen(
                    user: widget.user,
                    reloadToken: _reloadTokens[3],
                  )
                : const SizedBox.shrink(),
            _mountedTabs.contains(4)
                ? ProfileScreen(
                    user: widget.user,
                    reloadToken: _reloadTokens[4],
                    onSignOut: () => _signOut(context),
                  )
                : const SizedBox.shrink(),
          ],
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: AcedexBottomNavBar(
              key: _navBarKey,
              currentIndex: _currentIndex,
              onTap: _navigateToTab,
              onActiveCircleTap: () => _reloadTab(_currentIndex),
            ),
          ),
        ),
      ),
    );
  }
}
