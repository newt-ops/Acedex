import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../../core/economy/economy.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/ui.dart';
import '../models/achievement_models.dart';

/// Minimalist, zero-glow Achievements & XP Level progression screen.
class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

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
    unawaited(_load());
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

  Future<void> _claim(AchievementItem item) async {
    if (_claimingKey != null) return;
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
      if (!mounted) return;
      AcedexToast.show(
        context,
        message: '+$coins AC • +${item.xpReward} XP',
        type: AcedexToastType.success,
      );
      await _load();
    } on ApiException catch (e) {
      if (!mounted) return;
      AcedexToast.show(
        context,
        message: e.message,
        type: AcedexToastType.error,
      );
    } catch (_) {
      if (!mounted) return;
      AcedexToast.show(
        context,
        message: 'Could not claim right now',
        type: AcedexToastType.error,
      );
    } finally {
      if (mounted) setState(() => _claimingKey = null);
    }
  }

  List<List<dynamic>> _iconForCategory(String category) {
    switch (category) {
      case 'time':
        return HugeIcons.strokeRoundedClock01;
      case 'streak':
        return HugeIcons.strokeRoundedFire;
      case 'ads':
        return HugeIcons.strokeRoundedPlayCircle;
      default:
        return HugeIcons.strokeRoundedBookOpen01;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final raised = isDark ? AppColors.darkRaised : AppColors.lightRaised;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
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
          leading: IconButton(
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
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              color: theme.colorScheme.onSurface,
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
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 36),
                  children: [
                    // Level Hero Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: line),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: accentSoft,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: accent.withValues(alpha: 0.25),
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  '${level.level}',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.w900,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: accent,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      level.title,
                                      style: TextStyle(
                                        fontSize: 17,
                                        fontWeight: FontWeight.w800,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      'Level ${level.level}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: subtext,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: raised,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: line),
                                ),
                                child: Text(
                                  '${level.totalXp} XP',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w800,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(999),
                            child: LinearProgressIndicator(
                              value: (level.progressPct / 100).clamp(0.0, 1.0),
                              minHeight: 7,
                              backgroundColor: raised,
                              valueColor: AlwaysStoppedAnimation<Color>(accent),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${level.xpIntoLevel} / ${level.xpForNextLevel} XP',
                                style: TextStyle(
                                  fontSize: 11,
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
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: accent,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // Category Filter Row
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
                                  horizontal: 14,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: _category == filters[i].id
                                      ? accent
                                      : surface,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: _category == filters[i].id
                                        ? accent
                                        : line,
                                  ),
                                ),
                                child: Text(
                                  filters[i].label,
                                  style: TextStyle(
                                    fontSize: 12,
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

                    const SizedBox(height: 14),

                    // Achievements List
                    for (final item in items) ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: item.unlocked && !item.claimed
                                ? accent
                                : line,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: item.unlocked ? accentSoft : raised,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              alignment: Alignment.center,
                              child: HugeIcon(
                                icon: _iconForCategory(item.category),
                                color: item.unlocked ? accent : subtext,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(999),
                                    child: LinearProgressIndicator(
                                      value: (item.progressPct / 100)
                                          .clamp(0.0, 1.0),
                                      minHeight: 5,
                                      backgroundColor: raised,
                                      valueColor: AlwaysStoppedAnimation<Color>(
                                        item.unlocked ? accent : subtext,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.progressLabel,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600,
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                      color: subtext,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 12),
                            if (item.claimed)
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: accentSoft,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: HugeIcon(
                                  icon: HugeIcons.strokeRoundedTick02,
                                  color: accent,
                                  size: 16,
                                ),
                              )
                            else if (item.unlocked)
                              AcedexBounceable(
                                onTap: _claimingKey == item.key
                                    ? null
                                    : () => _claim(item),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accent,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    _claimingKey == item.key
                                        ? '...'
                                        : '+${item.coinReward} AC',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: onAccent,
                                    ),
                                  ),
                                ),
                              )
                            else
                              Text(
                                '+${item.coinReward} AC',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                  color: subtext,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
      ),
    );
  }
}
