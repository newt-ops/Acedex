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
  final Set<int> _loadingTabs = {};
  final List<int> _reloadKeys = [0, 0, 0, 0, 0];

  bool _handlingSessionExpiry = false;
  Timer? _silentSyncTimer;

  void _triggerSilentSync() {
    unawaited(OfflineOutboxService.instance.flushQueue());
    unawaited(
      OfflineVaultService.instance.syncIfStale(stream: widget.user?.stream),
    );
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    AuthStorage.instance.sessionExpiredNotifier.addListener(_onSessionExpired);
    unawaited(AuthService().getProfile());
    _triggerSilentSync();
    _silentSyncTimer = Timer.periodic(const Duration(seconds: 90), (_) {
      if (!mounted) return;
      _triggerSilentSync();
    });
    unawaited(AcedexAdsService.instance.warmUp());
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_checkAppUpdate());
      unawaited(_handleNotificationDeepLink());
    });
    DailyReminderService.instance.setNotificationRouteListener((route) {
      if (mounted && route == '/challenges') {
        Navigator.of(context).pushNamed('/challenges', arguments: widget.user);
      }
    });
    // Brief graceful initial skeleton on Home launch
    _loadingTabs.add(0);
    Future.delayed(const Duration(milliseconds: 320), () {
      if (mounted) {
        setState(() {
          _loadingTabs.remove(0);
        });
        unawaited(_checkDailyStreak());
      }
    });
  }

  @override
  void dispose() {
    _silentSyncTimer?.cancel();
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
    }
  }

  bool _checkingStreak = false;

  Future<void> _checkDailyStreak() async {
    if (_checkingStreak || !mounted || _currentIndex != 0) return;
    final userKey = widget.user?.id.isNotEmpty == true
        ? widget.user!.id
        : (widget.user?.phone ?? '');
    if (userKey.isEmpty) return;

    final now = DateTime.now();
    final localToday =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final alreadyShown =
        await AuthStorage.instance.getLastStreakCelebratedDate(userKey);
    if (alreadyShown == localToday) return;

    _checkingStreak = true;
    try {
      final token = await AuthStorage.instance.getToken();
      if (token == null || token.isEmpty) return;

      final res = await ApiClient.instance.post(
        ApiEndpoints.progressStreakCheckIn,
        body: {'dateKey': localToday},
      );
      final data = res['data'];
      if (data is! Map<String, dynamic>) return;

      final todayKey = (data['todayKey'] as String?)?.trim().isNotEmpty == true
          ? (data['todayKey'] as String).trim()
          : localToday;
      final isNewDay = data['isNewDay'] == true;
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

      if (coinsAwarded > 0 || newBalance != null) {
        EconomyService.instance.applyServerBalanceUpdate(
          coinsAwarded: coinsAwarded,
          newCoinBalance: newBalance,
        );
      }

      if (!mounted || (!isNewDay && coinsAwarded <= 0)) return;
      await DailyStreakOverlay.show(
        context,
        currentStreak: currentStreak,
        coinsAwarded: coinsAwarded > 0 ? coinsAwarded : 5,
        weekDays: weekDays,
      );
    } on ApiException catch (e) {
      if (!e.isNetworkError || !mounted) return;
      final offlineState = await AuthStorage.instance.recordOfflineDailyStreak(
        userKey,
        localToday,
      );
      await AuthStorage.instance.setLastStreakCelebratedDate(
        userKey,
        localToday,
      );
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

    // Instant tab switch with zero reload and state preservation
    setState(() {
      _currentIndex = index;
    });
  }

  /// Triggers canonical 3-dot footer wave loader + screen skeleton reload
  void _reloadTab(int index) {
    if (_loadingTabs.contains(index)) return;

    // Trigger 3-dots action animation in footer bar elevated notch
    _navBarKey.currentState?.triggerThreeDotAction();

    setState(() {
      _loadingTabs.add(index);
      _reloadKeys[index]++;
    });

    // Graceful smooth skeleton duration then render fresh live data
    Future.delayed(const Duration(milliseconds: 550), () {
      if (mounted) {
        setState(() {
          _loadingTabs.remove(index);
        });
      }
    });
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
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: _loadingTabs.contains(0)
                  ? const AcedexDashboardSkeleton(key: ValueKey('skeleton_0'))
                  : DashboardScreen(
                      key: ValueKey('screen_0_${_reloadKeys[0]}'),
                      user: widget.user,
                      onNavigateToStudy: () => _navigateToTab(1),
                      onNavigateToAiStudy: () => _navigateToTab(2),
                    ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: _loadingTabs.contains(1)
                  ? const AcedexStudySkeleton(key: ValueKey('skeleton_1'))
                  : StudyScreen(
                      key: ValueKey('screen_1_${_reloadKeys[1]}'),
                      user: widget.user,
                    ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: _loadingTabs.contains(2)
                  ? const AcedexAiStudySkeleton(key: ValueKey('skeleton_2'))
                  : AiStudyScreen(
                      key: ValueKey('screen_2_${_reloadKeys[2]}'),
                      user: widget.user,
                    ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: _loadingTabs.contains(3)
                  ? const AcedexProgressSkeleton(key: ValueKey('skeleton_3'))
                  : ProgressScreen(
                      key: ValueKey('screen_3_${_reloadKeys[3]}'),
                      user: widget.user,
                    ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 240),
              child: _loadingTabs.contains(4)
                  ? const AcedexProfileSkeleton(key: ValueKey('skeleton_4'))
                  : ProfileScreen(
                      key: ValueKey('screen_4_${_reloadKeys[4]}'),
                      user: widget.user,
                      onSignOut: () => _signOut(context),
                    ),
            ),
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
