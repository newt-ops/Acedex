import 'package:flutter/foundation.dart';

@immutable
class NextBestActionItem {
  final String kind; // 'recovery' | 'review' | 'weak' | 'new'
  final String unitId;
  final String unitCode;
  final String subjectCode;
  final int grade;
  final String title;
  final int masteryScore;
  final double priorityScore;
  final int dueMistakeCount;
  final bool isOverdue;

  const NextBestActionItem({
    required this.kind,
    required this.unitId,
    required this.unitCode,
    required this.subjectCode,
    required this.grade,
    required this.title,
    required this.masteryScore,
    required this.priorityScore,
    this.dueMistakeCount = 0,
    this.isOverdue = false,
  });

  String get actionLabel {
    switch (kind) {
      case 'recovery':
        return 'Recover';
      case 'review':
        return 'Review';
      case 'weak':
        return 'Practice';
      default:
        return 'Start';
    }
  }

  factory NextBestActionItem.fromJson(Map<String, dynamic> json) {
    return NextBestActionItem(
      kind: json['kind'] as String? ?? 'new',
      unitId: json['unitId'] as String? ?? '',
      unitCode: json['unitCode'] as String? ?? '',
      subjectCode: json['subjectCode'] as String? ?? '',
      grade: (json['grade'] as num?)?.toInt() ?? 12,
      title: json['title'] as String? ?? '',
      masteryScore: (json['masteryScore'] as num?)?.toInt() ?? 0,
      priorityScore: (json['priorityScore'] as num?)?.toDouble() ?? 0,
      dueMistakeCount: (json['dueMistakeCount'] as num?)?.toInt() ?? 0,
      isOverdue: json['isOverdue'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() => {
        'kind': kind,
        'unitId': unitId,
        'unitCode': unitCode,
        'subjectCode': subjectCode,
        'grade': grade,
        'title': title,
        'masteryScore': masteryScore,
        'priorityScore': priorityScore,
        'dueMistakeCount': dueMistakeCount,
        'isOverdue': isOverdue,
      };
}

@immutable
class NextActionsSummary {
  final List<NextBestActionItem> actions;
  final int dueReviewCount;
  final int dueMistakeCount;
  final int masteryXp;
  final String readinessTier;

  const NextActionsSummary({
    this.actions = const [],
    this.dueReviewCount = 0,
    this.dueMistakeCount = 0,
    this.masteryXp = 0,
    this.readinessTier = 'Starter',
  });

  factory NextActionsSummary.fromJson(Map<String, dynamic> json) {
    return NextActionsSummary(
      actions: (json['actions'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(NextBestActionItem.fromJson)
          .toList(),
      dueReviewCount: (json['dueReviewCount'] as num?)?.toInt() ?? 0,
      dueMistakeCount: (json['dueMistakeCount'] as num?)?.toInt() ?? 0,
      masteryXp: (json['masteryXp'] as num?)?.toInt() ?? 0,
      readinessTier: json['readinessTier'] as String? ?? 'Starter',
    );
  }

  Map<String, dynamic> toJson() => {
        'actions': actions.map((a) => a.toJson()).toList(),
        'dueReviewCount': dueReviewCount,
        'dueMistakeCount': dueMistakeCount,
        'masteryXp': masteryXp,
        'readinessTier': readinessTier,
      };
}
