import 'dart:async';
import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';
import '../../ads/ads.dart';
import '../../network/api_exception.dart';
import '../../theme/app_colors.dart';
import '../../ui/modals/acedex_spring_sheet.dart';
import '../../ui/ui.dart';
import '../models/economy_models.dart';
import '../services/economy_service.dart';

enum _LedgerFilter { all, earn, spend }

class _DailyTxGroup {
  final String dayKey;
  final String label;
  final List<CoinTransactionItem> items;
  final int earnedTotal;
  final int spentTotal;

  const _DailyTxGroup({
    required this.dayKey,
    required this.label,
    required this.items,
    required this.earnedTotal,
    required this.spentTotal,
  });
}

/// Bank-statement style Ace Coins Wallet with Rewarded Ad top-ups and live transaction ledger.
class AcedexWalletSheet extends StatefulWidget {
  final EconomyRepository? economyRepository;
  final AcedexAdsRepository? adsRepository;
  final WalletOverview? initialOverview;

  const AcedexWalletSheet({
    super.key,
    this.economyRepository,
    this.adsRepository,
    this.initialOverview,
  });

  static Future<void> show(
    BuildContext context, {
    EconomyRepository? economyRepository,
    AcedexAdsRepository? adsRepository,
    WalletOverview? initialOverview,
  }) {
    return AcedexSpringSheet.show<void>(
      context,
      maxHeightFactor: 0.90,
      barrierColor: Colors.black.withValues(alpha: 0.56),
      builder: (_) => AcedexWalletSheet(
        economyRepository: economyRepository,
        adsRepository: adsRepository,
        initialOverview: initialOverview,
      ),
    );
  }

  @override
  State<AcedexWalletSheet> createState() => _AcedexWalletSheetState();
}

class _AcedexWalletSheetState extends State<AcedexWalletSheet> {
  late final EconomyRepository _economyRepo;
  WalletOverview? _overview;
  bool _loading = true;
  String? _error;
  _LedgerFilter _filter = _LedgerFilter.all;
  final Set<String> _expandedDays = {};
  final Set<String> _collapsedDays = {};

  @override
  void initState() {
    super.initState();
    _economyRepo = widget.economyRepository ?? EconomyService.instance;
    if (widget.initialOverview != null) {
      _overview = widget.initialOverview;
      _loading = false;
    } else {
      _overview = EconomyService.instance.walletNotifier.value;
      unawaited(_loadWallet());
    }
  }

  Future<void> _loadWallet() async {
    try {
      final live = await _economyRepo.fetchWallet();
      if (!mounted) return;
      setState(() {
        _overview = live;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _overview ??= const WalletOverview();
        _error = e is ApiException ? e.message : null;
      });
    }
  }

  Future<void> _watchAdForCoins() async {
    final coinsPerAd = _overview?.coinsPerAd ?? 10;
    final result = await AcedexRewardedAdSheet.show(
      context,
      rewardType: AcedexRewardType.bonusCoins,
      adsRepository: widget.adsRepository,
      title: 'Earn +$coinsPerAd Ace Coins',
    );

    if (!mounted || result == null) return;

    final awarded = result.coinsAwarded ?? coinsPerAd;
    EconomyService.instance.applyServerBalanceUpdate(
      coinsAwarded: awarded,
      newCoinBalance: result.newCoinBalance,
    );

    AcedexToast.show(
      context,
      message: '+$awarded AC added',
      type: AcedexToastType.success,
    );
    await _loadWallet();
  }

  String _formatTxTime(String iso) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return '';
    final local = parsed.toLocal();
    final hh = local.hour.toString().padLeft(2, '0');
    final mm = local.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  List<_DailyTxGroup> _groupTransactionsByDay(List<CoinTransactionItem> items) {
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final now = DateTime.now();
    final todayStart = DateTime(now.year, now.month, now.day);

    final order = <String>[];
    final labels = <String, String>{};
    final grouped = <String, List<CoinTransactionItem>>{};
    final earnedTotals = <String, int>{};
    final spentTotals = <String, int>{};

    for (final tx in items) {
      final parsed = DateTime.tryParse(tx.createdAt)?.toLocal();
      late final String dayKey;
      late final String dayLabel;

      if (parsed == null) {
        dayKey = 'other';
        dayLabel = 'Other Activity';
      } else {
        final yyyy = parsed.year.toString().padLeft(4, '0');
        final mm = parsed.month.toString().padLeft(2, '0');
        final dd = parsed.day.toString().padLeft(2, '0');
        dayKey = '$yyyy-$mm-$dd';

        final txDayStart = DateTime(parsed.year, parsed.month, parsed.day);
        final diffDays = todayStart.difference(txDayStart).inDays;
        if (diffDays == 0) {
          dayLabel = 'Today';
        } else if (diffDays == 1) {
          dayLabel = 'Yesterday';
        } else {
          dayLabel = '${months[parsed.month - 1]} ${parsed.day}, ${parsed.year}';
        }
      }

      if (!grouped.containsKey(dayKey)) {
        order.add(dayKey);
        labels[dayKey] = dayLabel;
        grouped[dayKey] = [];
        earnedTotals[dayKey] = 0;
        spentTotals[dayKey] = 0;
      }

      grouped[dayKey]!.add(tx);
      if (tx.isEarn) {
        earnedTotals[dayKey] = earnedTotals[dayKey]! + tx.amount;
      } else {
        spentTotals[dayKey] = spentTotals[dayKey]! + tx.amount.abs();
      }
    }

    return order
        .map(
          (key) => _DailyTxGroup(
            dayKey: key,
            label: labels[key]!,
            items: grouped[key]!,
            earnedTotal: earnedTotals[key]!,
            spentTotal: spentTotals[key]!,
          ),
        )
        .toList();
  }

  bool _isDayExpanded(String dayKey, int groupIndex) {
    if (_collapsedDays.contains(dayKey)) return false;
    if (_expandedDays.contains(dayKey)) return true;
    return groupIndex == 0;
  }

  void _toggleDayExpanded(String dayKey, bool currentlyExpanded) {
    setState(() {
      if (currentlyExpanded) {
        _expandedDays.remove(dayKey);
        _collapsedDays.add(dayKey);
      } else {
        _collapsedDays.remove(dayKey);
        _expandedDays.add(dayKey);
      }
    });
  }

  List<Widget> _buildDailyLogCards({
    required ThemeData theme,
    required Color surface,
    required Color raised,
    required Color line,
    required Color subtext,
    required Color accent,
    required List<CoinTransactionItem> transactions,
  }) {
    final isDark = theme.brightness == Brightness.dark;
    final successColor = isDark ? AppColors.darkSuccess : AppColors.success;
    final errorColor = isDark ? AppColors.darkError : AppColors.error;
    final groups = _groupTransactionsByDay(transactions);
    return List.generate(groups.length, (groupIndex) {
      final group = groups[groupIndex];
      final isExpanded = _isDayExpanded(group.dayKey, groupIndex);

      return Container(
        margin: EdgeInsets.only(
          bottom: groupIndex < groups.length - 1 ? 10 : 0,
        ),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: line),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            InkWell(
              onTap: () => _toggleDayExpanded(group.dayKey, isExpanded),
              borderRadius: isExpanded
                  ? const BorderRadius.vertical(top: Radius.circular(18))
                  : BorderRadius.circular(18),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: raised,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: line),
                      ),
                      alignment: Alignment.center,
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedCalendar03,
                        color: accent,
                        size: 14,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        group.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (group.earnedTotal > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: successColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '+${group.earnedTotal}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: successColor,
                          ),
                        ),
                      ),
                    if (group.earnedTotal > 0 && group.spentTotal > 0)
                      const SizedBox(width: 5),
                    if (group.spentTotal > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: errorColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '-${group.spentTotal}',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: errorColor,
                          ),
                        ),
                      ),
                    const SizedBox(width: 8),
                    AnimatedRotation(
                      turns: isExpanded ? 0.5 : 0.0,
                      duration: const Duration(milliseconds: 200),
                      child: HugeIcon(
                        icon: HugeIcons.strokeRoundedArrowDown01,
                        color: subtext,
                        size: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            AnimatedCrossFade(
              duration: const Duration(milliseconds: 200),
              crossFadeState: isExpanded
                  ? CrossFadeState.showFirst
                  : CrossFadeState.showSecond,
              firstChild: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Divider(
                    height: 1,
                    thickness: 0.8,
                    color: line,
                  ),
                  ...List.generate(
                    group.items.length,
                    (idx) => _buildTransactionRow(
                      theme: theme,
                      line: line,
                      subtext: subtext,
                      successColor: successColor,
                      errorColor: errorColor,
                      tx: group.items[idx],
                      showDivider: idx < group.items.length - 1,
                    ),
                  ),
                ],
              ),
              secondChild: const SizedBox(width: double.infinity),
            ),
          ],
        ),
      );
    });
  }

  List<List<dynamic>> _iconForTx(CoinTransactionItem tx) {
    if (!tx.isEarn) return HugeIcons.strokeRoundedShoppingCart01;
    switch (tx.txCategory) {
      case 'streak':
        return HugeIcons.strokeRoundedFire;
      case 'ad':
        return HugeIcons.strokeRoundedPlayCircle;
      case 'achievement':
        return HugeIcons.strokeRoundedAward01;
      case 'welcome':
        return HugeIcons.strokeRoundedGift;
      case 'recovery':
        return HugeIcons.strokeRoundedRefresh;
      case 'mock':
      case 'assessment':
        return HugeIcons.strokeRoundedCheckmarkBadge01;
      default:
        return HugeIcons.strokeRoundedCoins01;
    }
  }

  Widget _buildTransactionRow({
    required ThemeData theme,
    required Color line,
    required Color subtext,
    required Color successColor,
    required Color errorColor,
    required CoinTransactionItem tx,
    required bool showDivider,
  }) {
    final isEarn = tx.isEarn;
    final statusColor = isEarn ? successColor : errorColor;
    final txIcon = _iconForTx(tx);
    final timeText = _formatTxTime(tx.createdAt);
    final metaLine = [
      if (tx.subtitle.isNotEmpty) tx.subtitle,
      if (timeText.isNotEmpty) timeText,
    ].join(' · ');

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 11,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: HugeIcon(
                  icon: txIcon,
                  color: statusColor,
                  size: 16,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx.reason,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    if (metaLine.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        metaLine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: subtext,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    isEarn ? '+${tx.amount} AC' : '−${tx.amount.abs()} AC',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Bal ${tx.balanceAfter} AC',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      color: subtext,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (showDivider)
          Divider(
            height: 1,
            thickness: 0.7,
            indent: 60,
            endIndent: 14,
            color: line,
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDark ? AppColors.accentDark : AppColors.accentLight;
    final onAccent = isDark ? AppColors.onAccentDark : AppColors.onAccentLight;
    final surface = isDark ? AppColors.darkSurface : AppColors.lightSurface;
    final raised = isDark ? AppColors.darkRaised : AppColors.lightRaised;
    final line = isDark ? AppColors.darkLine : AppColors.lightLine;
    final subtext = isDark ? AppColors.darkSubtext : AppColors.lightSubtext;
    final successColor = isDark ? AppColors.darkSuccess : AppColors.success;
    final errorColor = isDark ? AppColors.darkError : AppColors.error;
    const coinGold = Color(0xFFF59E0B);

    final wallet = _overview ?? const WalletOverview();
    final filteredTransactions = wallet.recentTransactions.where((tx) {
      switch (_filter) {
        case _LedgerFilter.earn:
          return tx.isEarn;
        case _LedgerFilter.spend:
          return !tx.isEarn;
        case _LedgerFilter.all:
          return true;
      }
    }).toList();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.90,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: line)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 10, bottom: 8),
                width: 36,
                height: 4.5,
                decoration: BoxDecoration(
                  color: line,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Ace Coins Wallet',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                  Tooltip(
                    message: 'Close',
                    child: Semantics(
                      button: true,
                      label: 'Close',
                      child: AcedexBounceable(
                        onTap: () => closeAcedexSpringSheet(context),
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: surface,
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
                ],
              ),
            ),

            Divider(height: 16, color: line),

            Flexible(
              child: _loading && _overview == null
                  ? const SingleChildScrollView(
                      physics: NeverScrollableScrollPhysics(),
                      child: AcedexWalletTransactionsSkeleton(),
                    )
                  : RefreshIndicator(
                      color: accent,
                      onRefresh: _loadWallet,
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(
                          parent: AlwaysScrollableScrollPhysics(),
                        ),
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Account Balance Hero Card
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
                                      width: 44,
                                      height: 44,
                                      decoration: BoxDecoration(
                                        color: coinGold.withValues(alpha: 0.16),
                                        borderRadius: BorderRadius.circular(13),
                                      ),
                                      alignment: Alignment.center,
                                      child: const HugeIcon(
                                        icon: HugeIcons.strokeRoundedCoins01,
                                        color: coinGold,
                                        size: 22,
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            '${wallet.balance} AC',
                                            style: TextStyle(
                                              fontSize: 28,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.6,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures(),
                                              ],
                                              color: theme.colorScheme.onSurface,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Text(
                                                'Earned +${wallet.lifetimeEarned}',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  fontFeatures: const [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                  color: successColor,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                '·',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: subtext,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                'Spent −${wallet.lifetimeSpent}',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  fontFeatures: const [
                                                    FontFeature.tabularFigures(),
                                                  ],
                                                  color: errorColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  children: [
                                    AcedexBadge(
                                      label:
                                          'Lv ${wallet.level.level} ${wallet.readinessTier}',
                                      variant: AcedexBadgeVariant.primary,
                                    ),
                                    AcedexBadge(
                                      label: '${wallet.masteryXp} XP',
                                      variant: AcedexBadgeVariant.neutral,
                                    ),
                                    if (wallet.aiPlanPasses > 0)
                                      AcedexBadge(
                                        label:
                                            '${wallet.aiPlanPasses} AI Pass',
                                        variant: AcedexBadgeVariant.success,
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                AcedexBounceable(
                                  onTap: wallet.dailyCoinAdsLimit > 0 &&
                                          wallet.dailyCoinAdsRemaining <= 0
                                      ? null
                                      : _watchAdForCoins,
                                  child: Opacity(
                                    opacity: wallet.dailyCoinAdsLimit > 0 &&
                                            wallet.dailyCoinAdsRemaining <= 0
                                        ? 0.5
                                        : 1.0,
                                    child: Container(
                                      height: 46,
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                      ),
                                      decoration: BoxDecoration(
                                        color: accent,
                                        borderRadius:
                                            BorderRadius.circular(14),
                                      ),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          HugeIcon(
                                            icon: HugeIcons
                                                .strokeRoundedPlayCircle,
                                            color: onAccent,
                                            size: 18,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            wallet.dailyCoinAdsLimit > 0 &&
                                                    wallet
                                                            .dailyCoinAdsRemaining <=
                                                        0
                                                ? 'Daily Limit Reached'
                                                : 'Watch Ad',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              color: onAccent,
                                            ),
                                          ),
                                          if (!(wallet.dailyCoinAdsLimit > 0 &&
                                              wallet.dailyCoinAdsRemaining <=
                                                  0)) ...[
                                            const SizedBox(width: 8),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 7,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: onAccent.withValues(
                                                  alpha: 0.16,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                              ),
                                              child: Text(
                                                '+${wallet.coinsPerAd} AC',
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w800,
                                                  color: onAccent,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                if (wallet.dailyCoinAdsLimit > 0) ...[
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      for (int i = 0;
                                          i <
                                              wallet.dailyCoinAdsLimit
                                                  .clamp(0, 10);
                                          i++) ...[
                                        if (i > 0) const SizedBox(width: 4),
                                        Container(
                                          width: 6,
                                          height: 6,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: i <
                                                    wallet.dailyCoinAdsRemaining
                                                ? accent
                                                : line,
                                          ),
                                        ),
                                      ],
                                      const SizedBox(width: 8),
                                      Text(
                                        '${wallet.dailyCoinAdsRemaining} of ${wallet.dailyCoinAdsLimit} left',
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
                                ],
                              ],
                            ),
                          ),

                          if (_error != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              _error!,
                              style: TextStyle(fontSize: 11.5, color: subtext),
                            ),
                          ],

                          const SizedBox(height: 18),

                          // 2. Bank-Statement Transaction Logs Header + Filters
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Activity',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                              ),
                              _FilterChip(
                                label: 'All',
                                selected: _filter == _LedgerFilter.all,
                                accent: accent,
                                onAccent: onAccent,
                                raised: raised,
                                line: line,
                                subtext: subtext,
                                onTap: () =>
                                    setState(() => _filter = _LedgerFilter.all),
                              ),
                              const SizedBox(width: 6),
                              _FilterChip(
                                label: 'Earn',
                                selected: _filter == _LedgerFilter.earn,
                                accent: accent,
                                onAccent: onAccent,
                                raised: raised,
                                line: line,
                                subtext: subtext,
                                onTap: () =>
                                    setState(() => _filter = _LedgerFilter.earn),
                              ),
                              const SizedBox(width: 6),
                              _FilterChip(
                                label: 'Spend',
                                selected: _filter == _LedgerFilter.spend,
                                accent: accent,
                                onAccent: onAccent,
                                raised: raised,
                                line: line,
                                subtext: subtext,
                                onTap: () => setState(
                                    () => _filter = _LedgerFilter.spend),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),

                          if (filteredTransactions.isEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 20,
                              ),
                              decoration: BoxDecoration(
                                color: surface,
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(color: line),
                              ),
                              child: Column(
                                children: [
                                  HugeIcon(
                                    icon: HugeIcons.strokeRoundedExchange01,
                                    color: subtext,
                                    size: 24,
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    _filter == _LedgerFilter.spend
                                        ? 'No spending yet'
                                        : _filter == _LedgerFilter.earn
                                            ? 'No earnings yet'
                                            : 'No activity yet',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            ..._buildDailyLogCards(
                              theme: theme,
                              surface: surface,
                              raised: raised,
                              line: line,
                              subtext: subtext,
                              accent: accent,
                              transactions: filteredTransactions,
                            ),
                        ],
                      ),
                    ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color accent;
  final Color onAccent;
  final Color raised;
  final Color line;
  final Color subtext;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.accent,
    required this.onAccent,
    required this.raised,
    required this.line,
    required this.subtext,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AcedexBounceable(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? accent : raised,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: selected ? accent : line),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: selected ? onAccent : subtext,
          ),
        ),
      ),
    );
  }
}
