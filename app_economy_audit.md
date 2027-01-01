# Acedex App Economy, Rewards & Monetization Audit

This document audits the live economy, rewards, streak, ads, and monetization systems directly from the Acedex codebase (`apps/api`, `apps/mobile`, `apps/web`). All constants, formulas, conditions, schemas, and line numbers are verified verbatim against current source files.

---

## 1. Currency & Economy Overview

### Currencies, Tokens & Trackers

| Asset / Counter | Code / Field | Storage Location | Purpose |
| :--- | :--- | :--- | :--- |
| **Ace Coins (`AC`)** | `wallet.balance`, `wallet.lifetimeEarned`, `wallet.lifetimeSpent` | MongoDB `student_progress.wallet` + `coin_transactions` ledger; mirrored in Flutter `EconomyService.coinBalanceNotifier` (default `25`) | Primary soft currency used to unlock assessments, mock exams, passes, offline packs, streak repairs, and badges. |
| **Daily Streak** | `streak.currentStreak`, `streak.longestStreak`, `streak.lastActivityDate`, `streak.previousBrokenStreak`, `streak.lastRepairedAt` | MongoDB `student_progress.streak`; offline cache in `SharedPreferences` (`acedex_local_streak_state_v1_<userKey>`, `acedex_last_streak_celebrated_v1_<userKey>`) | Consecutive daily engagement counter; awards `+5 AC/day` and `+50 AC` every 7th consecutive day. |
| **Exam Access Tickets** *(legacy/orphaned)* | `examAccess.ticketsAvailable`, `examAccess.totalAdsWatched`, `examAccess.lastDailyTicketDate` | MongoDB `student_progress.examAccess` | Replenished to `2`/day (`progress.service.ts:563`), **but never actually consumed** in current assessment/mock flows. |
| **AI Plan Passes** | `wallet.aiPlanPasses` | MongoDB `student_progress.wallet.aiPlanPasses` | Consumable bypass token (`100 AC`) allowing extra AI Study Plan generations without watching an ad or waiting for the daily EAT reset. |
| **Assessment Passes** *(legacy)* | `wallet.assessmentPasses` | MongoDB `student_progress.wallet.assessmentPasses` | Legacy consumable checked *before* charging `15 AC` in `consumeUnitAssessmentEntry` (`economy.service.ts:461`). |
| **Permanent Unlocks** | `wallet.unlockedAssessmentUnitCodes[]`, `wallet.unlockedMockExamCodes[]`, `wallet.unlockedBadges[]` | MongoDB `student_progress.wallet`; assessment unlocks mirrored locally in `AuthStorage` | One-time unlock arrays so retakes and PDF downloads cost `0 AC`. |
| **24h Offline Packs** | `offlineAccess.unlockedUnits[{ unitId, unitCode, expiresAt }]` | MongoDB `student_progress.offlineAccess` | Time-limited (24h) offline question/key access records. |

### No Other Currencies
There are **no** gems, XP/levels, hearts/lives, energy bars, or real-money IAP/subscription tiers anywhere in the codebase.

### Storage, Sync & Anti-Cheat Controls
- **MongoDB Schemas:**
  - `student_progress` ([student-progress.model.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/progress/models/student-progress.model.ts#L176-L225)) — enforces `min: 0` on `balance`, `lifetimeEarned`, `lifetimeSpent`.
  - `coin_transactions` ([coin-transaction.model.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/economy/models/coin-transaction.model.ts#L16-L46)) — immutable audit ledger (`earn_welcome | earn_milestone | earn_ad | spend`) with a **partial unique compound index** `{ userId: 1, milestoneKey: 1 }` where `milestoneKey: { $type: 'string' }`.
  - `ad_configs` ([ad-config.model.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/ads/models/ad-config.model.ts#L37-L73)) — singleton (`global_ad_config`) holding Unity IDs, placements, `estimatedEcpmUsd`, and reward policies.
  - `ad_sessions` ([ad-session.model.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/ads/models/ad-session.model.ts#L24-L57)) — tracks `pending | verified | claimed | expired` sessions with a 10-minute TTL (`startedAt + 10 * 60 * 1000`) and a unique sparse index on `unityOrderId`.
- **Server Authority & Atomic Guards:**
  - Spending uses atomic MongoDB `$gte` balance checks inside `findOneAndUpdate` (`economy.service.ts:480`, `542`, `735`), preventing negative balances and concurrent double-spend races.
  - One-time milestones use `$ne: milestoneKey` + `$addToSet` atomically (`economy.service.ts:299-310`) backed by the unique partial index on `coin_transactions`.
  - Assessment/mock grading is strictly server-side against `AnswerKeyModel` (`assessment.service.ts`, `mock-exams.service.ts`).
- **Client Sync (`EconomyService`):**
  - [economy_service.dart](file:///c:/Projects/Mobile%20App/Acedex/apps/mobile/lib/core/economy/services/economy_service.dart) keeps `coinBalanceNotifier` in memory (initialized to `25`), applies optimistic updates (`applyServerBalanceUpdate`), and silently re-fetches `GET /api/v1/economy/wallet` after mutations, ad claims, offline streak flushes, and `AppLifecycleState.resumed`.
  - Offline streak check-ins queue in `OfflineOutboxService` (`id: 'streak_<YYYY-MM-DD>'`) and flush automatically when online ([home_screen.dart](file:///c:/Projects/Mobile%20App/Acedex/apps/mobile/lib/features/home/screens/home_screen.dart#L122-L148), [offline_outbox_service.dart](file:///c:/Projects/Mobile%20App/Acedex/apps/mobile/lib/core/offline/offline_outbox_service.dart#L170-L210)).

---

## 2. Earning Mechanics (Faucets)

All constants are defined in `ACE_COINS_CONFIG` ([economy.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/economy/economy.service.ts#L25-L38)):

| Faucet / Action | Exact Reward | Milestone Key / Idempotency | Multipliers / Threshold | Daily Cap / Cooldown | Effort Type | Source |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Welcome Bonus** | **`+25 AC`** | `WELCOME_BONUS` | None (one-time per account, including legacy backfill) | Once lifetime | Passive | [economy.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/economy/economy.service.ts#L177-L228) |
| **Daily Streak Check-In** | **`+5 AC`** | `STREAK:<YYYY-MM-DD>` (EAT) | None | 1x per calendar day | **Passive** (opening Home tab or marking a unit complete) | [progress.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/progress/progress.service.ts#L1640-L1646), [home_screen.dart](file:///c:/Projects/Mobile%20App/Acedex/apps/mobile/lib/features/home/screens/home_screen.dart#L150-L215) |
| **7-Day Streak Milestone** | **`+50 AC`** | `STREAK_7:<currentStreak>` | Triggers whenever `currentStreak >= 7 && currentStreak % 7 === 0` (Day 7, 14, 21, ...) | Every 7 streak days | **Passive** (accumulated via check-ins) | [progress.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/progress/progress.service.ts#L1650-L1660), [progress.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/progress/progress.service.ts#L764-L774) |
| **Mark Unit Complete** | **`+5 AC`** | `UNIT:<unitCode>` | Also triggers `STREAK:<today>` (+5 AC) and `STREAK_7` (+50 AC) if due | Once per unit | **Passive** (manual status toggle — no quiz/timer required) | [progress.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/progress/progress.service.ts#L743-L775), [topics.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/topics/topics.service.ts#L700-L711) |
| **Complete Topic Module** | **`+30 AC`** | `MODULE:<moduleId>` | Triggered manually via module toggle OR automatically when all referenced units are marked complete | Once per module | **Passive** (no assessment verification required) | [topics.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/topics/topics.service.ts#L591-L601), [topics.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/topics/topics.service.ts#L770-L779) |
| **Unit 15-Q Assessment** | **`+5 AC`** | `ASSESS:<unitCode>` | **No pass threshold enforced!** Paid even on `0%` score (despite constant name `ASSESSMENT_PASS_REWARD`); **only** granted when `user.role === 'student'` | Once per unit | Active (though failing still pays) | [assessment.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/assessments/assessment.service.ts#L229-L241) |
| **Assessment Perfect Bonus** | **`0 AC`** | — | Disabled (`ASSESSMENT_PERFECT_BONUS: 0`) | — | — | [economy.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/economy/economy.service.ts#L29) |
| **Pass Mock Exam** | **`+15 AC`** | `MOCK:<examCode>` | Requires **`percentage >= 70.0`** | Once per mock exam version | **Active effort** | [mock-exams.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/mock-exams/mock-exams.service.ts#L297), [mock-exams.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/mock-exams/mock-exams.service.ts#L356-L368) |
| **Watch Rewarded Ad (`bonus_coins`)** | **`+10 AC`** *(configurable in `ad_configs.policies.bonusCoins.coinsPerAd`)* | None (non-milestone `earn_ad` log) | Auto-migrates legacy `40` down to `10` | **Unlimited** (`dailyLimit: 0`, `remaining: 999999`) | Passive (ad view, ≥15s elapsed) | [economy.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/economy/economy.service.ts#L256-L281), [economy.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/economy/economy.service.ts#L369-L426) |
| **Daily Study Tasks / Challenges** | **`0 AC`** | — | None | — | Active (no coin reward wired) | `apps/api/src/modules/challenges/*` |
| **Referrals** | **Not implemented** | — | — | — | — | — |

### Passive vs. Active Balance
- **Majority of faucets are passive:** A new user gets `25 AC` on signup, `+5 AC` just for opening the app daily, `+50 AC` every 7 days of opening it, `+5 AC` per unit checkbox toggle, `+30 AC` per module toggle, and unlimited `+10 AC` per rewarded ad.
- **Only Mock Exams (`+15 AC` at `>= 70%`) truly require mastery.** Unit assessments currently pay `+5 AC` even on a failed attempt.

---

## 3. Spending Mechanics (Sinks)

Defined in `BASE_STORE_CATALOG` and `ACE_COINS_CONFIG` ([economy.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/economy/economy.service.ts#L35-L110)):

| Item Key | Title | Exact Cost | Purchase Type | Alternative Ad Unlock? | Current Status in App |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `unit_assessment` | Unit 15-Q Assessment Unlock | **`15 AC`** *(copy bug still prints `-10 AC` in confirmation messages)* | **One-time permanent unlock per unit** (retakes are free) | Indirect (`bonus_coins` ad gives `+10 AC`) | Active (`study_screen.dart`, `syllabus_unit_accordion.dart`, `unit_action_sheet.dart`) |
| `mock_exam` *(separate endpoint `/mock-exams/:code/unlock`)* | Mock Exam Version Unlock | **`50 AC`** | **One-time permanent unlock per version** (retakes + PDF exports free) | **No** (coins only) | Active ([economy.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/economy/economy.service.ts#L521-L576)) |
| `exam_ticket` | Extra Exam Access Ticket | **`30 AC`** | Consumable (`examAccess.ticketsAvailable +1`) | Yes (`exam_access` ad) | **Orphaned** — `consumeExamTicket()` is never called |
| `offline_pack` | 24-Hour Offline Unit Pack | **`45 AC`** | Consumable / **24-hour expiring** unlock per unit | Yes (`offline_pack` ad) | **Partially redundant** — `OfflineVaultService` already caches full curriculum offline |
| `streak_repair` | Streak Repair Shield | **`60 AC`** | Consumable (requires `previousBrokenStreak > 0`) | Yes (`streak_repair` ad) | Active on backend; restores `previousBrokenStreak + 1` |
| `ai_plan_pass` | AI Study Program Pass | **`100 AC`** | Consumable (`wallet.aiPlanPasses +1`; bypasses daily limit & ad) | Yes (`ai_study_plan` ad) | Active ([topics.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/topics/topics.service.ts#L285-L301)) |
| `badge_euee_gold` | EUEE Gold Scholar Badge | **`120 AC`** | One-time cosmetic | No | **Dead sink** — saved to DB, **never rendered** in UI |
| `badge_stem_master` | Honors Stream Master Crest | **`180 AC`** | One-time cosmetic | No | **Dead sink** — saved to DB, **never rendered** in UI |
| `badge_midnight_scholar` | Night Owl Merit Emblem | **`250 AC`** | One-time cosmetic | No | **Dead sink** — saved to DB, **never rendered** in UI |

**Not implemented:** hints, hearts/extra retries, UI themes/cosmetics, ad-removal passes, or paid bundles.

---

## 4. Ads & Monetization Integration

- **Ad Network & Formats:** **Unity Ads** (`unity_ads_plugin: ^0.6.0`) — **Rewarded Video only**. There are **zero** banner ads, **zero** interstitial ads, and **zero** paid/premium subscriptions or IAPs.
- **Configuration:** Managed dynamically from `/admin/ads` and stored in `ad_configs` ([ad-config.model.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/ads/models/ad-config.model.ts)). Supports multi-placement arrays (`androidPlacements[]`, `iosPlacements[]`) raced in parallel by `AcedexAdsService` ([acedex_ads_service.dart](file:///c:/Projects/Mobile%20App/Acedex/apps/mobile/lib/core/ads/services/acedex_ads_service.dart)).
- **Estimated eCPM:** Stored as manual admin field `estimatedEcpmUsd` (default `$1.50`), used for projected revenue analytics only.
- **Test Mode:** `testMode: kDebugMode` (`false` in release/beta builds).

### Rewarded Ad Types & Payouts ([ads.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/ads/ads.service.ts#L297-L330))

| `rewardType` | Reward Granted | Policy Defaults | UI Entry Points |
| :--- | :--- | :--- | :--- |
| `bonus_coins` | **`+10 AC`** | `enabled: true`, `coinsPerAd: 10`, **`dailyLimit: 0` (unlimited)** | `AcedexWalletSheet`, `AcedexUnlockChoiceSheet` |
| `exam_access` | `+1` exam ticket | `enabled: true`, `ticketsPerAd: 1`, `starterTickets: 1` | `AcedexRewardedAdSheet` |
| `offline_pack` | 24h offline unlock for `targetUnitId` | `enabled: true`, `durationHours: 24` | `AcedexRewardedAdSheet` |
| `streak_repair` | Restores `currentStreak = previousBrokenStreak + 1` | `enabled: true`, `cooldownHours: 24` *(stored but **not enforced**!)* | `AcedexRewardedAdSheet` |
| `ai_study_plan` | Marks session `usedForAiPlan` consumable for 1 AI plan generation | Gated by global `isAdsEnabled`; 1 generation/day (EAT) unless bypassed with `100 AC` AI Plan Pass | [ai_calibration_flow.dart](file:///c:/Projects/Mobile%20App/Acedex/apps/mobile/lib/features/ai_study/widgets/ai_calibration_flow.dart#L198) |

### Verification & Timing Rules
- **Session TTL:** `10 minutes` from `POST /api/v1/ads/session/start` (`ads.service.ts:177`).
- **Minimum Watch Time:** Server enforces `elapsedSeconds >= 15` unless `session.status === 'verified'` via Unity S2S callback, `NODE_ENV === 'test'`, or `BYPASS_AD_TIMER === 'true'` (`ads.service.ts:285-290`). Client enforces `minimumWatchSeconds = 16` ([acedex_ads_service.dart](file:///c:/Projects/Mobile%20App/Acedex/apps/mobile/lib/core/ads/services/acedex_ads_service.dart#L99)).
- **Bypass Roles:** `beta_tester`, `admin`, and `super_admin` bypass `unit_assessment` `15 AC` gating and study-completion lock in `assessment.service.ts:76` (`if (user && user.role === 'student')`).

---

## 5. Failure, Difficulty & Struggle Handling

| Scenario | Economic Effect | Progress / Streak Effect | Comeback / Second-Chance Mechanic |
| :--- | :--- | :--- | :--- |
| **Wrong answer** | `0 AC` penalty | Recorded in `answers[].isCorrect = false` | Explanations returned immediately after submission |
| **Failed Unit Assessment (`< 70%`)** | **`0 AC` penalty — still pays `+5 AC` once!** (`assessment.service.ts:231-239`) | `passed = false`, `attemptsCount += 1`; best score preserved | **Unlimited free retakes** once unlocked (`15 AC` is one-time) |
| **Failed Mock Exam (`< 70%`)** | `0 AC` penalty; no `+15 AC` reward (`mock-exams.service.ts:358`) | `passed = false`; attempt saved | **Unlimited free retakes** once unlocked (`50 AC` is one-time) |
| **Abandoning a quiz / lesson** | `0 AC` penalty (unit assessment `15 AC` is charged on **submission**, not on start!) | No attempt recorded | Retry freely at no additional cost |
| **Breaking a Daily Streak (`diffDays > 1`)** | `0 AC` coin deduction; resets `currentStreak = 1` | Stores old count in `streak.previousBrokenStreak` | **Streak Repair Shield:** pay **`60 AC`** OR watch **1 rewarded ad** (`streak_repair`) to restore `previousBrokenStreak + 1` (no expiry window) |
| **Low Balance (`< 15 AC` / `< 50 AC`)** | Blocked with `403 INSUFFICIENT_COINS` | Assessment/mock remains locked | Watch unlimited `+10 AC` rewarded ads or toggle units/modules complete |

---

## 6. Current Gaps, Exploits & Bottlenecks (Code Observations)

1. **CRITICAL — Literal `'test_valid_hmac'` Bypass in Production S2S Callback** ([ads.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/ads/ads.service.ts#L225-L234)):
   - `if (expectedHmac !== hmac && hmac !== 'test_valid_hmac')` allows anyone who knows an `adSessionId` to hit the S2S endpoint with `hmac=test_valid_hmac` and bypass the 15s timer (and if `UNITY_ADS_SECRET_KEY` is empty, **any** call marks a session `verified`).
2. **CRITICAL — Backdating Daily Streak Claims for `+155 AC` Instantly** ([progress.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/progress/progress.service.ts#L1614-L1622)):
   - `POST /api/v1/progress/streak/check-in` accepts client-supplied `dateKey` up to **30 days in the past** (`ageDays >= -1 && ageDays <= 30`). A script can send 31 distinct date strings and immediately farm `31 × 5 AC = 155 AC` via separate `STREAK:<date>` milestone keys.
3. **Passive Coin Farming (Zero Mastery Check):**
   - Marking every syllabus unit `completed` (manual toggle, no quiz required) pays `+5 AC` each **and** auto-completes parent Topic Modules for **`+30 AC` each** without ever answering a question.
   - `ASSESSMENT_PASS_REWARD` (`+5 AC`) in [assessment.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/assessments/assessment.service.ts#L231-L239) has **no `if (passed)` guard** — submitting 15 blank/wrong answers still pays `+5 AC`.
   - `bonus_coins` rewarded ads have **`dailyLimit: 0` (unlimited)** with zero cooldown, enabling infinite `+10 AC` farming.
4. **Dead / Unrendered / Orphaned Sinks Cause Coin Inflation:**
   - All 3 honor badges (`120`, `180`, `250 AC`) are **never rendered** anywhere in `apps/mobile/lib/`.
   - `exam_ticket` (`30 AC`) and `consumeExamTicket()` are completely unused by active exam flows.
   - `offline_pack` (`45 AC`) overlaps with `OfflineVaultService` free offline syncing.
5. **Unenforced `streak_repair` Cooldown & Expiry:**
   - `ad_configs.policies.streakRepair.cooldownHours` (`24h`) is configurable in admin but **never checked** in `AdsService.claimReward` or `EconomyService.spendCoins`.
   - `previousBrokenStreak` never expires — a student can repair a streak broken months ago for `60 AC` or 1 ad.
6. **UTC vs. EAT (UTC+3) Date-Key Split:**
   - `recordAttempt()` (`progress.service.ts:152`), `updateUnitStudyStatus()` (`progress.service.ts:716`), and `replenishDailyFreeTickets()` (`progress.service.ts:564`) use **UTC**, while `checkInDailyStreak()` (`progress.service.ts:1612`), `awardAdCoins()`, and `logDailyActivity()` use **EAT (UTC+3)**. Activity between `00:00` and `03:00 EAT` writes to different calendar dates.
7. **Hardcoded Stale Cost Strings & Role Mismatch:**
   - `UNIT_ASSESSMENT_COST` is **`15 AC`**, but [economy.service.ts](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/economy/economy.service.ts#L767) and [L776](file:///c:/Projects/Mobile%20App/Acedex/apps/api/src/modules/economy/economy.service.ts#L776) return `"(-10 AC)"` toast strings.
   - `assessment.service.ts:76` checks `user.role === 'student'` (ignoring multi-role `user.roles`), so a `beta_tester` or `admin` bypasses the `15 AC` fee and study-completion lock (and earns `0 AC`).
   - `unit_assessment` `15 AC` fee is deducted inside `submitAssessment` (`assessment.service.ts:86`) rather than upfront when starting if not pre-unlocked via `/economy/spend`.
