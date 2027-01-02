import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:acedex/core/ads/ads.dart';
import 'package:acedex/core/economy/economy.dart';
import 'package:acedex/core/models/user_profile.dart';
import 'package:acedex/core/theme/app_theme.dart';
import 'package:acedex/core/ui/ui.dart';

class _FakeEconomyRepo implements EconomyRepository {
  WalletOverview overview = const WalletOverview(
    balance: 15,
    lifetimeEarned: 25,
    lifetimeSpent: 10,
    dailyCoinAdsRemaining: 1,
    dailyCoinAdsLimit: 10,
    coinsPerAd: 10,
    assessmentCost: 15,
    recentTransactions: [
      CoinTransactionItem(
        id: 'tx2',
        type: 'spend',
        amount: -10,
        balanceAfter: 15,
        reason: 'Unit Assessment Entry',
        subtitle: 'PHY-G09-U01',
        txCategory: 'spend',
        itemKey: 'unit_assessment',
        createdAt: '2026-11-25T05:10:00.000Z',
      ),
      CoinTransactionItem(
        id: 'tx1',
        type: 'earn_welcome',
        amount: 25,
        balanceAfter: 25,
        reason: 'Welcome Bonus',
        subtitle: 'Starter credit',
        txCategory: 'welcome',
        createdAt: '2026-11-25T04:00:00.000Z',
      ),
    ],
  );

  @override
  Future<WalletOverview> fetchWallet() async => overview;

  @override
  Future<SpendCoinsResult> spendCoins({
    required String itemKey,
    String? targetUnitId,
  }) async {
    final cost = itemKey == 'unit_assessment' ? 15 : 10;
    final nextBal = (overview.balance - cost).clamp(0, 9999);
    overview = WalletOverview(
      balance: nextBal,
      lifetimeEarned: overview.lifetimeEarned,
      lifetimeSpent: overview.lifetimeSpent + cost,
      dailyCoinAdsRemaining: overview.dailyCoinAdsRemaining,
      coinsPerAd: overview.coinsPerAd,
      assessmentCost: 15,
      recentTransactions: [
        CoinTransactionItem(
          id: 'tx_spend_${DateTime.now().millisecondsSinceEpoch}',
          type: 'spend',
          amount: -cost,
          balanceAfter: nextBal,
          reason: 'Unit Assessment Entry (${targetUnitId ?? 'UNIT'})',
          itemKey: itemKey,
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
        ...overview.recentTransactions,
      ],
    );
    return SpendCoinsResult(
      itemKey: itemKey,
      coinsSpent: cost,
      newBalance: nextBal,
      message: 'Unit assessment entry unlocked (-$cost AC).',
      assessmentPasses: 1,
    );
  }
}

class _FakeBonusCoinsAdsRepo implements AcedexAdsRepository {
  final _FakeEconomyRepo economyRepo;

  _FakeBonusCoinsAdsRepo(this.economyRepo);

  @override
  int get minimumWatchSeconds => 1;

  @override
  Future<AcedexAdConfig> fetchConfig() async => const AcedexAdConfig();

  @override
  Future<AcedexStudentAdStatus> fetchStudentStatus() async =>
      const AcedexStudentAdStatus();

  @override
  Future<AcedexAdSession> startRewardedSession({
    required AcedexRewardType rewardType,
    String? targetUnitId,
  }) async {
    return AcedexAdSession(
      adSessionId: 'adsess_coins_01',
      rewardType: rewardType,
      gameId: '6220248',
      placementId: 'Reward_Android_Acedex',
      startedAtLocal: DateTime.now(),
    );
  }

  @override
  Future<bool> showUnityRewardedAd(AcedexAdSession session) async => true;

  @override
  Future<AcedexClaimRewardResult> claimReward({
    required String adSessionId,
    required AcedexRewardType rewardType,
  }) async {
    final newBal = economyRepo.overview.balance + 10;
    final remaining = (economyRepo.overview.dailyCoinAdsRemaining - 1).clamp(0, 10);
    economyRepo.overview = WalletOverview(
      balance: newBal,
      lifetimeEarned: economyRepo.overview.lifetimeEarned + 10,
      lifetimeSpent: economyRepo.overview.lifetimeSpent,
      dailyCoinAdsRemaining: remaining,
      dailyCoinAdsLimit: 10,
      coinsPerAd: 10,
      recentTransactions: [
        CoinTransactionItem(
          id: 'tx_ad_1',
          type: 'earn_ad',
          amount: 10,
          balanceAfter: newBal,
          reason: 'Rewarded Ad',
          subtitle: 'Video reward',
          txCategory: 'ad',
          createdAt: DateTime.now().toUtc().toIso8601String(),
        ),
        ...economyRepo.overview.recentTransactions,
      ],
    );
    return AcedexClaimRewardResult(
      rewardType: rewardType,
      adSessionId: adSessionId,
      coinsAwarded: 10,
      newCoinBalance: newBal,
      dailyCoinAdsRemaining: remaining,
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    EconomyService.instance.reset();
  });

  testWidgets('AcedexHeaderBar renders live Ace Coin Pill and updates reactively',
      (tester) async {
    const user = UserProfile(
      id: 'usr_coin',
      acedexId: 'ETH-COIN-1',
      displayName: 'Dawit Tesfaye',
      grade: 12,
      stream: 'natural',
      role: 'student',
      status: 'active',
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          appBar: AcedexHeaderBar(user: user),
          body: SizedBox.shrink(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('header_coin_wallet_button')), findsOneWidget);
    expect(find.text('25'), findsOneWidget);
    // Green status dot is removed from header profile avatar
    final greenDotFinder = find.byWidgetPredicate(
      (w) =>
          w is Container &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).color == const Color(0xFF16A34A),
    );
    expect(greenDotFinder, findsNothing);

    EconomyService.instance.coinBalanceNotifier.value = 65;
    await tester.pumpAndSettle();
    expect(find.text('65'), findsOneWidget);
  });

  testWidgets(
      'AcedexWalletSheet shows bracket-free ledger, Earned/Spent labels, Watch Ad CTA with dot quota, and disables at 0 of 10',
      (tester) async {
    final fakeEconomy = _FakeEconomyRepo();
    final fakeAds = _FakeBonusCoinsAdsRepo(fakeEconomy);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => Center(
              child: ElevatedButton(
                onPressed: () {
                  unawaited(
                    AcedexWalletSheet.show(
                      context,
                      economyRepository: fakeEconomy,
                      adsRepository: fakeAds,
                    ),
                  );
                },
                child: const Text('Open Wallet'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open Wallet'));
    await tester.pumpAndSettle();

    // Balance & clean bracket-free summary
    expect(find.text('Ace Coins Wallet'), findsOneWidget);
    expect(find.text('15 AC'), findsOneWidget);
    expect(find.text('Earned +25'), findsOneWidget);
    expect(find.text('Spent −10'), findsOneWidget);
    expect(find.text('Lv 1 Starter'), findsOneWidget);
    expect(find.text('0 XP'), findsOneWidget);
    expect(find.text('Activity'), findsOneWidget);

    // Bracket-free titles & running balance without colon
    expect(find.text('Unit Assessment Entry'), findsOneWidget);
    expect(find.text('−10 AC'), findsOneWidget);
    expect(find.text('Bal 15 AC'), findsOneWidget);
    expect(find.text('Welcome Bonus'), findsOneWidget);
    expect(find.text('+25 AC'), findsOneWidget);
    expect(find.text('Bal 25 AC'), findsOneWidget);

    // Filter tabs toggle cleanly
    await tester.tap(find.text('Spend'));
    await tester.pumpAndSettle();
    expect(find.text('Unit Assessment Entry'), findsOneWidget);
    expect(find.text('Welcome Bonus'), findsNothing);

    await tester.tap(find.text('All'));
    await tester.pumpAndSettle();

    // Watch final daily Rewarded Ad -> +10 AC (15 -> 25 AC), clean Watch Ad CTA
    expect(find.text('Watch Ad'), findsOneWidget);
    expect(find.text('+10 AC'), findsOneWidget);
    expect(find.text('1 of 10 left'), findsOneWidget);
    await tester.tap(find.text('Watch Ad'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.text('25 AC'), findsOneWidget);
    expect(EconomyService.instance.coinBalanceNotifier.value, 25);
    expect(find.text('Today'), findsOneWidget);
    expect(find.text('Nov 25, 2026'), findsOneWidget);
    expect(find.text('Rewarded Ad'), findsOneWidget);
    expect(find.text('+10 AC'), findsOneWidget);

    // Older day is collapsed by default; tapping its header expands its logs
    await tester.ensureVisible(find.text('Nov 25, 2026'));
    await tester.tap(find.text('Nov 25, 2026'));
    await tester.pumpAndSettle();
    expect(find.text('Unit Assessment Entry'), findsOneWidget);

    // Watch Ad shows daily limit reached at 0 of 10
    expect(find.text('Daily Limit Reached'), findsOneWidget);
    expect(find.text('0 of 10 left'), findsOneWidget);

    // Let AcedexToast auto-dismiss timer complete cleanly before test teardown
    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });

  testWidgets('AcedexUnlockChoiceSheet unlocks assessment for 15 AC with no ad button',
      (tester) async {
    final fakeEconomy = _FakeEconomyRepo();
    bool? unlocked;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                unlocked = await AcedexUnlockChoiceSheet.show(
                  context,
                  title: 'Start U1 Assessment',
                  subtitle: 'Spend 15 AC once.',
                  itemKey: 'unit_assessment',
                  coinCost: 15,
                  economyRepository: fakeEconomy,
                );
              },
              child: const Text('Unlock'),
            ),
          ),
        ),
      ),
    );

    fakeEconomy.overview = WalletOverview(
      balance: 25,
      lifetimeEarned: 25,
      lifetimeSpent: 0,
      coinsPerAd: 10,
      assessmentCost: 15,
      recentTransactions: fakeEconomy.overview.recentTransactions,
    );

    await tester.tap(find.text('Unlock'));
    await tester.pumpAndSettle();

    expect(find.text('Your Balance: 25 AC'), findsOneWidget);
    expect(find.textContaining('Watch 1 Ad'), findsNothing);
    await tester.tap(find.text('Unlock with 15 AC'));
    await tester.pumpAndSettle();

    expect(unlocked, isTrue);
    expect(EconomyService.instance.coinBalanceNotifier.value, 10);
    expect(find.textContaining('-15 AC'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();
  });
}
