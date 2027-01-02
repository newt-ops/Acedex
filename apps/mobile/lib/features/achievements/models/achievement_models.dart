import 'package:flutter/foundation.dart';

@immutable
class LevelProgressData {
  final int level;
  final String title;
  final int totalXp;
  final int xpIntoLevel;
  final int xpForNextLevel;
  final int progressPct;

  const LevelProgressData({
    this.level = 1,
    this.title = 'Starter',
    this.totalXp = 0,
    this.xpIntoLevel = 0,
    this.xpForNextLevel = 100,
    this.progressPct = 0,
  });

  factory LevelProgressData.fromJson(Map<String, dynamic> json) {
    return LevelProgressData(
      level: (json['level'] as num?)?.toInt() ?? 1,
      title: json['title'] as String? ?? 'Starter',
      totalXp: (json['totalXp'] as num?)?.toInt() ?? 0,
      xpIntoLevel: (json['xpIntoLevel'] as num?)?.toInt() ?? 0,
      xpForNextLevel: (json['xpForNextLevel'] as num?)?.toInt() ?? 100,
      progressPct: (json['progressPct'] as num?)?.toInt() ?? 0,
    );
  }
}

@immutable
class AchievementItem {
  final String key;
  final String category; // 'time' | 'units' | 'streak' | 'ads'
  final String title;
  final int target;
  final int current;
  final int progressPct;
  final int coinReward;
  final int xpReward;
  final bool unlocked;
  final bool claimed;

  const AchievementItem({
    required this.key,
    required this.category,
    required this.title,
    required this.target,
    required this.current,
    required this.progressPct,
    required this.coinReward,
    required this.xpReward,
    required this.unlocked,
    required this.claimed,
  });

  String get progressLabel {
    if (category == 'time') {
      final curHrs = current >= 60 ? '${(current / 60).toStringAsFixed(current % 60 == 0 ? 0 : 1)}h' : '${current}m';
      final tgtHrs = target >= 60 ? '${(target / 60).toStringAsFixed(0)}h' : '${target}m';
      return '$curHrs / $tgtHrs';
    }
    return '$current / $target';
  }

  factory AchievementItem.fromJson(Map<String, dynamic> json) {
    return AchievementItem(
      key: json['key'] as String? ?? '',
      category: json['category'] as String? ?? 'units',
      title: json['title'] as String? ?? '',
      target: (json['target'] as num?)?.toInt() ?? 1,
      current: (json['current'] as num?)?.toInt() ?? 0,
      progressPct: (json['progressPct'] as num?)?.toInt() ?? 0,
      coinReward: (json['coinReward'] as num?)?.toInt() ?? 0,
      xpReward: (json['xpReward'] as num?)?.toInt() ?? 0,
      unlocked: json['unlocked'] as bool? ?? false,
      claimed: json['claimed'] as bool? ?? false,
    );
  }
}

@immutable
class AchievementsResponse {
  final LevelProgressData level;
  final List<AchievementItem> items;
  final int claimableCount;

  const AchievementsResponse({
    this.level = const LevelProgressData(),
    this.items = const [],
    this.claimableCount = 0,
  });

  factory AchievementsResponse.fromJson(Map<String, dynamic> json) {
    final rawLevel = json['level'];
    return AchievementsResponse(
      level: rawLevel is Map<String, dynamic>
          ? LevelProgressData.fromJson(rawLevel)
          : const LevelProgressData(),
      items: (json['items'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(AchievementItem.fromJson)
          .toList(),
      claimableCount: (json['claimableCount'] as num?)?.toInt() ?? 0,
    );
  }
}
