import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:solar_icons/solar_icons.dart';
import '../../../core/economy/economy.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../models/achievement_models.dart';

/// Flat matte, zero-glow Achievements & XP Level progression screen with
/// hybrid icons (Hugeicons outline for nav/in-progress, SolarIconsBold filled
/// for rewards/ready/claimed) and an interactive centered detail modal card.
class AchievementsScreen extends StatefulWidget {
  final AchievementsResponse? initialData;

  const AchievementsScreen({super.key, this.initialData});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _AchievementsScreenState extends State<AchievementsScreen> {
  AchievementsResponse? _data;
  bool _loading = true;
  String? _claimingKey;
  String _category = 'all';

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _data = widget.initialData;
      _loading = false;
    } else {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    try {
      final res = await ApiClient.instance
          .get(ApiEndpoints.economyAchievements, requiresAuth: true)
          .timeout(const Duration(seconds: 8));
      final data = (res['data'] as Map<String, dynamic>?) ?? res;
      if (!mounted) return;
      setState(() {
        _data = AchievementsResponse.fromJson(data);
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
    }
  }

  Future<bool> _claim(AchievementItem item) async {
    if (_claimingKey != null || !item.unlocked || item.claimed) return false;
    HapticFeedback.lightImpact();
    setState(() => _claimingKey = item.key);
    try {
      final res = await ApiClient.instance.post(
        ApiEndpoints.economyClaimAchievement,
        body: {'key': item.key},
        requiresAuth: true,
      );
      final data = (res['data'] as Map<String, dynamic>?) ?? res;
      final coins = (data['coinsAwarded'] as num?)?.toInt() ?? item.coinReward;
      final newBal = (data['newCoinBalance'] as num?)?.toInt();
      EconomyService.instance.applyServerBalanceUpdate(
        coinsAwarded: coins,
        newCoinBalance: newBal,
      );
      if (!mounted) return false;
      AcedexToast.show(
        context,
        message: 'Claimed ${item.title}: +$coins AC · +${item.xpReward} XP',
        type: AcedexToastType.success,
      );
      await _load();
      return true;
    } on ApiException catch (e) {
      if (!mounted) return false;
      AcedexToast.show(
        context,
        message: e.message,
        type: AcedexToastType.error,
      );
      return false;
    } catch (_) {
      if (!mounted) return false;
      AcedexToast.show(
        context,
        message: 'Could not claim right now',
        type: AcedexToastType.error,
      );
      return false;
    } finally {
      if (mounted) setState(() => _claimingKey = null);
    }
  }

  dynamic _iconForItem(AchievementItem item) {
    final isFilled = item.unlocked || item.claimed;
    switch (item.category) {
      case 'time':
        return isFilled
            ? SolarIconsBold.clockCircle
            : HugeIcons.strokeRoundedClock01;
      case 'streak':
        return isFilled ? SolarIconsBold.fire : HugeIcons.strokeRoundedFire;
      case 'ads':
        return isFilled
            ? SolarIconsBold.playCircle
            : HugeIcons.strokeRoundedPlayCircle;
      default:
        return isFilled
            ? SolarIconsBold.bookBookmark
            : HugeIcons.strokeRoundedBookOpen01;
    }
  }

  void _openDetailModal(AchievementItem item) {
    HapticFeedback.selectionClick();
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Close achievement details',
      barrierColor: Colors.black.withValues(alpha: 0.67),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (dialogCtx, _, _) {
        return _AchievementDetailModal(
          item: item,
          iconData: _iconForItem(item),
          onClaim: (target) async {
            final ok = await _claim(target);
            if (!ok) return target;
            final updated = _data?.items.where((i) => i.key == target.key);
            if (updated != null && updated.isNotEmpty) {
              return updated.first;
            }
            return AchievementItem(
              key: target.key,
              category: target.category,
              title: target.title,
              target: target.target,
              current: target.current,
              progressPct: target.progressPct,
              coinReward: target.coinReward,
              xpReward: target.xpReward,
              unlocked: target.unlocked,
              claimed: true,
            );
          },
          iconResolver: _iconForItem,
        );
      },
      transitionBuilder: (_, animation, _, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return BackdropFilter(
          filter: ImageFilter.blur(
            sigmaX: 4.0 * animation.value,
            sigmaY: 4.0 * animation.value,
          ),
          child: FadeTransition(
            opacity: curved,
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final raised = isDark ? AppColors.darkRaised : AppColors.lightRaised;
    final trackBg = isDark ? const Color(0xFF131614) : AppColors.lightMutedSurface;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentText = isDark ? AppColors.accentTextDark : AppColors.accentLight;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;
    final onAccent = isDark ? AppColors.onAccentDark : AppColors.onAccentLight;

    final level = _data?.level ?? const LevelProgressData();
    final allItems = _data?.items ?? const <AchievementItem>[];
    final items = _category == 'all'
        ? allItems
        : allItems.where((i) => i.category == _category).toList();

    const filters = <({String id, String label})>[
      (id: 'all', label: 'All'),
      (id: 'time', label: 'Time'),
      (id: 'units', label: 'Units'),
      (id: 'streak', label: 'Streak'),
      (id: 'ads', label: 'Ads'),
    ];

    return AcedexAppBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleSpacing: 0,
          leading: IconButton(
            tooltip: 'Back',
            icon: HugeIcon(
              icon: HugeIcons.strokeRoundedArrowLeft01,
              color: theme.colorScheme.onSurface,
              size: 22,
            ),
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            'Achievements',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.35,
              color: theme.colorScheme.onSurface,
            ),
          ),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: ValueListenableBuilder<int>(
                  valueListenable: EconomyService.instance.coinBalanceNotifier,
                  builder: (context, balance, _) {
                    return AcedexBounceable(
                      onTap: () => AcedexWalletSheet.show(context),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: line),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              SolarIconsBold.starCircle,
                              size: 15,
                              color: accentText,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '$balance',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              'AC',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: subtext,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Divider(
              height: 1,
              thickness: 1,
              color: line.withValues(alpha: isDark ? 0.65 : 0.75),
            ),
          ),
        ),
        body: _loading
            ? const Center(child: AcedexDotsLoader())
            : RefreshIndicator(
                color: accent,
                onRefresh: _load,
                child: ListView(
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
                  children: [
                    // Level Summary Hero Card
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(
                                  color: accentSoft,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: accent.withValues(alpha: 0.55),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${level.level}',
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.w900,
                                    height: 1.0,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: accentText,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      level.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 18.5,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.3,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Level ${level.level}',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: subtext,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: raised,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: line),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      SolarIconsBold.medalRibbonStar,
                                      size: 14,
                                      color: accentText,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      '${level.totalXp} XP',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w800,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                        color: theme.colorScheme.onSurface,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          Container(
                            height: 10,
                            decoration: BoxDecoration(
                              color: trackBg,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: line),
                            ),
                            clipBehavior: Clip.antiAlias,
                            alignment: Alignment.centerLeft,
                            child: TweenAnimationBuilder<double>(
                              duration: const Duration(milliseconds: 480),
                              curve: Curves.easeOutCubic,
                              tween: Tween<double>(
                                end: (level.progressPct / 100).clamp(0.0, 1.0),
                              ),
                              builder: (_, factor, _) => FractionallySizedBox(
                                widthFactor: factor,
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: accent,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 9),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${level.xpIntoLevel} / ${level.xpForNextLevel} XP',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: subtext,
                                ),
                              ),
                              Text(
                                '${level.progressPct}%',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: accentText,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 18),

                    // Category Filter Pills Row
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          for (int i = 0; i < filters.length; i++) ...[
                            if (i > 0) const SizedBox(width: 8),
                            AcedexBounceable(
                              onTap: () =>
                                  setState(() => _category = filters[i].id),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: _category == filters[i].id
                                      ? accent
                                      : surface,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: _category == filters[i].id
                                        ? accentText.withValues(alpha: 0.7)
                                        : line,
                                  ),
                                ),
                                child: Text(
                                  filters[i].label,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: _category == filters[i].id
                                        ? onAccent
                                        : subtext,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Achievements List
                    for (final item in items) ...[
                      _AchievementCardTile(
                        item: item,
                        icon: _iconForItem(item),
                        isClaiming: _claimingKey == item.key,
                        onTap: () => _openDetailModal(item),
                        onQuickClaim: () => _claim(item),
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}

class _AchievementCardTile extends StatelessWidget {
  final AchievementItem item;
  final dynamic icon;
  final bool isClaiming;
  final VoidCallback onTap;
  final VoidCallback onQuickClaim;

  const _AchievementCardTile({
    required this.item,
    required this.icon,
    required this.isClaiming,
    required this.onTap,
    required this.onQuickClaim,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentText = isDark ? AppColors.accentTextDark : AppColors.accentLight;
    final onAccent = isDark ? AppColors.onAccentDark : AppColors.onAccentLight;

    final isReady = item.unlocked && !item.claimed;
    final isClaimed = item.claimed;

    final cardBg = isReady
        ? (isDark ? const Color(0xFF16221B) : AppColors.accentSoftLight)
        : isClaimed
            ? (isDark ? const Color(0xFF191D1A) : AppColors.lightSurface)
            : (isDark ? AppColors.darkSurface : AppColors.lightSurface);

    final cardBorder = isReady
        ? accent
        : isClaimed
            ? (isDark ? const Color(0xFF253D2E) : accent.withValues(alpha: 0.35))
            : line;

    final iconBoxBg = isReady
        ? (isDark ? const Color(0xFF14251C) : accent.withValues(alpha: 0.14))
        : isClaimed
            ? (isDark ? const Color(0xFF16221B) : accent.withValues(alpha: 0.10))
            : (isDark ? AppColors.darkRaised : AppColors.lightMutedSurface);

    final iconBoxBorder = isReady
        ? accent.withValues(alpha: 0.6)
        : isClaimed
            ? (isDark ? const Color(0xFF253D2E) : accent.withValues(alpha: 0.30))
            : line;

    final barTrack = isDark ? const Color(0xFF121513) : AppColors.lightMutedSurface;
    final barFill = (isReady || isClaimed)
        ? accent
        : (isDark ? const Color(0xFF8F9692) : const Color(0xFF64748B));

    return Semantics(
      button: true,
      label: '${item.title} achievement details',
      child: AcedexBounceable(
        scaleFactor: 0.985,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cardBorder),
          ),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconBoxBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: iconBoxBorder),
                ),
                alignment: Alignment.center,
                child: AcedexIcon(
                  icon: icon,
                  color: (isReady || isClaimed) ? accentText : subtext,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.2,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: barTrack,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: isDark ? const Color(0xFF242926) : line,
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: (item.progressPct / 100).clamp(0.0, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: barFill,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.progressLabel,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: subtext,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              if (isReady)
                AcedexBounceable(
                  scaleFactor: 0.94,
                  onTap: isClaiming ? null : onQuickClaim,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: accentText.withValues(alpha: 0.65),
                      ),
                    ),
                    child: Text(
                      isClaiming ? '...' : '+${item.coinReward} AC',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        fontFeatures: const [FontFeature.tabularFigures()],
                        color: onAccent,
                      ),
                    ),
                  ),
                )
              else if (isClaimed)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF15241B)
                        : AppColors.accentSoftLight,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isDark
                          ? const Color(0xFF253D2E)
                          : accent.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        SolarIconsBold.checkCircle,
                        size: 13,
                        color: accentText,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Claimed',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: accentText,
                        ),
                      ),
                    ],
                  ),
                )
              else
                Text(
                  '+${item.coinReward} AC',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.8),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AchievementDetailModal extends StatefulWidget {
  final AchievementItem item;
  final dynamic iconData;
  final dynamic Function(AchievementItem item) iconResolver;
  final Future<AchievementItem> Function(AchievementItem item) onClaim;

  const _AchievementDetailModal({
    required this.item,
    required this.iconData,
    required this.iconResolver,
    required this.onClaim,
  });

  @override
  State<_AchievementDetailModal> createState() =>
      _AchievementDetailModalState();
}

class _AchievementDetailModalState extends State<_AchievementDetailModal> {
  late AchievementItem _item;
  bool _claiming = false;

  @override
  void initState() {
    super.initState();
    _item = widget.item;
  }

  Future<void> _handleClaim() async {
    if (_claiming || !_item.unlocked || _item.claimed) return;
    setState(() => _claiming = true);
    final updated = await widget.onClaim(_item);
    if (!mounted) return;
    setState(() {
      _item = updated;
      _claiming = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final deep = isDark ? const Color(0xFF151816) : AppColors.lightMutedSurface;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final accentText = isDark ? AppColors.accentTextDark : AppColors.accentLight;
    final accentSoft =
        isDark ? AppColors.accentSoftDark : AppColors.accentSoftLight;

    final isReady = _item.unlocked && !_item.claimed;
    final isClaimed = _item.claimed;
    final iconData = widget.iconResolver(_item);

    final statusLabel = isReady
        ? 'Ready to Claim'
        : isClaimed
            ? 'Claimed'
            : 'In Progress';

    final iconBoxBg = (isReady || isClaimed) ? accentSoft : deep;
    final iconBoxBorder = isReady
        ? accent
        : isClaimed
            ? accent.withValues(alpha: 0.45)
            : line;

    final statusBg = (isReady || isClaimed) ? accentSoft : deep;
    final statusBorder = isReady
        ? accent.withValues(alpha: 0.6)
        : isClaimed
            ? accent.withValues(alpha: 0.35)
            : line;
    final statusTextColor = (isReady || isClaimed) ? accentText : subtext;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Material(
          color: Colors.transparent,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: surface,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: line),
              ),
              child: Stack(
                children: [
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Tooltip(
                      message: 'Close',
                      child: AcedexBounceable(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: deep,
                            shape: BoxShape.circle,
                            border: Border.all(color: line),
                          ),
                          alignment: Alignment.center,
                          child: HugeIcon(
                            icon: HugeIcons.strokeRoundedCancel01,
                            color: subtext,
                            size: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 6),
                      Center(
                        child: Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: iconBoxBg,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: iconBoxBorder),
                          ),
                          alignment: Alignment.center,
                          child: AcedexIcon(
                            icon: iconData,
                            color: (isReady || isClaimed) ? accentText : subtext,
                            size: 26,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _item.title,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.35,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: deep,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: line),
                            ),
                            child: Text(
                              _item.categoryLabel.toUpperCase(),
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.4,
                                color: subtext,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusBg,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: statusBorder),
                            ),
                            child: Text(
                              statusLabel,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: statusTextColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Text(
                        _item.description,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.45,
                          color: subtext,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Progress Box
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: deep,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: line),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _item.progressLabel,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                Text(
                                  '${_item.progressPct}%',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: accentText,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Container(
                              height: 8,
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF0E110F)
                                    : AppColors.lightSurface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: line),
                              ),
                              clipBehavior: Clip.antiAlias,
                              alignment: Alignment.centerLeft,
                              child: FractionallySizedBox(
                                widthFactor:
                                    (_item.progressPct / 100).clamp(0.0, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: accent,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _item.remainingLabel,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: subtext,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // 2-Column Reward Breakdown
                      Row(
                        children: [
                          Expanded(
                            child: _RewardBreakdownCard(
                              icon: SolarIconsBold.starCircle,
                              label: 'Ace Coins',
                              value: '+${_item.coinReward} AC',
                              deep: deep,
                              line: line,
                              accentSoft: accentSoft,
                              accent: accent,
                              accentText: accentText,
                              subtext: subtext,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _RewardBreakdownCard(
                              icon: SolarIconsBold.medalRibbonStar,
                              label: 'Mastery XP',
                              value: '+${_item.xpReward} XP',
                              deep: deep,
                              line: line,
                              accentSoft: accentSoft,
                              accent: accent,
                              accentText: accentText,
                              subtext: subtext,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),

                      // Action Button
                      if (isReady)
                        AcedexButton(
                          label: 'Claim Reward (+${_item.coinReward} AC)',
                          isLoading: _claiming,
                          onPressed: _claiming ? null : _handleClaim,
                        )
                      else if (isClaimed)
                        AcedexButton(
                          label: 'Claimed',
                          variant: AcedexButtonVariant.surface,
                          onPressed: null,
                        )
                      else
                        AcedexButton(
                          label: 'Continue Studying',
                          variant: AcedexButtonVariant.surface,
                          onPressed: () => Navigator.of(context).pop(),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RewardBreakdownCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color deep;
  final Color line;
  final Color accentSoft;
  final Color accent;
  final Color accentText;
  final Color subtext;

  const _RewardBreakdownCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.deep,
    required this.line,
    required this.accentSoft,
    required this.accent,
    required this.accentText,
    required this.subtext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: deep,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: line),
      ),
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: accentSoft,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accent.withValues(alpha: 0.4)),
            ),
            alignment: Alignment.center,
            child: Icon(icon, size: 16, color: accentText),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: subtext,
                  ),
                ),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
