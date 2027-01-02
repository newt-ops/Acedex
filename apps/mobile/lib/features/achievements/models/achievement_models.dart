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

  String get categoryLabel {
    switch (category) {
      case 'time':
        return 'Time';
      case 'streak':
        return 'Streak';
      case 'ads':
        return 'Ads';
      default:
        return 'Units';
    }
  }

  static String _formatMinutes(int minutes) {
    final safe = minutes < 0 ? 0 : minutes;
    if (safe < 60) return '${safe}m';
    final hrs = safe ~/ 60;
    final rem = safe % 60;
    return rem == 0 ? '${hrs}h' : '${hrs}h ${rem}m';
  }

  String get progressLabel {
    if (category == 'time') {
      return '${_formatMinutes(current)} / ${_formatMinutes(target)}';
    }
    if (category == 'streak') {
      return '$current / $target days';
    }
    if (category == 'ads') {
      return '$current / $target ads';
    }
    return '$current / $target';
  }

  String get remainingLabel {
    if (claimed) return 'Reward added to balance';
    if (unlocked) return 'Ready to claim';
    final left = (target - current).clamp(0, target);
    if (category == 'time') {
      return '${_formatMinutes(left)} remaining';
    }
    if (category == 'streak') {
      return '$left ${left == 1 ? 'day' : 'days'} remaining';
    }
    if (category == 'ads') {
      return '$left ${left == 1 ? 'ad' : 'ads'} remaining';
    }
    return '$left ${left == 1 ? 'unit' : 'units'} remaining';
  }

  String get description {
    switch (category) {
      case 'time':
        return 'Spend ${_formatMinutes(target)} actively studying in Acedex.';
      case 'streak':
        return 'Keep an active daily streak for $target consecutive days.';
      case 'ads':
        return 'Watch $target optional rewarded ads to unlock bonus rewards.';
      default:
        return 'Complete $target syllabus ${target == 1 ? 'unit' : 'units'} across your subjects.';
    }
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
