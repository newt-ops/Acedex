enum ChallengeStatus { active, completed, archived }

enum ChallengeMood { low, good, sharp }

class ChallengeTaskTemplate {
  final String id;
  final String title;
  final String? subject;

  const ChallengeTaskTemplate({
    required this.id,
    required this.title,
    this.subject,
  });

  factory ChallengeTaskTemplate.fromJson(Map<String, dynamic> json) {
    return ChallengeTaskTemplate(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      subject: json['subject'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        if (subject != null && subject!.isNotEmpty) 'subject': subject,
      };
}

class ChallengeDayEntry {
  final int dayNumber;
  final String dateKey;
  final bool completed;
  final List<String> completedTaskIds;
  final String? note;
  final ChallengeMood? mood;
  final String? updatedAt;

  const ChallengeDayEntry({
    required this.dayNumber,
    required this.dateKey,
    this.completed = false,
    this.completedTaskIds = const [],
    this.note,
    this.mood,
    this.updatedAt,
  });

  ChallengeDayEntry copyWith({
    bool? completed,
    List<String>? completedTaskIds,
    String? note,
    bool clearNote = false,
    ChallengeMood? mood,
    bool clearMood = false,
    String? updatedAt,
  }) {
    return ChallengeDayEntry(
      dayNumber: dayNumber,
      dateKey: dateKey,
      completed: completed ?? this.completed,
      completedTaskIds: completedTaskIds ?? this.completedTaskIds,
      note: clearNote ? null : (note ?? this.note),
      mood: clearMood ? null : (mood ?? this.mood),
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory ChallengeDayEntry.fromJson(Map<String, dynamic> json) {
    final moodRaw = json['mood'] as String?;
    ChallengeMood? parsedMood;
    if (moodRaw == 'low') parsedMood = ChallengeMood.low;
    if (moodRaw == 'good') parsedMood = ChallengeMood.good;
    if (moodRaw == 'sharp') parsedMood = ChallengeMood.sharp;

    return ChallengeDayEntry(
      dayNumber: (json['dayNumber'] as num?)?.toInt() ?? 1,
      dateKey: (json['dateKey'] as String?) ?? '',
      completed: json['completed'] == true,
      completedTaskIds: (json['completedTaskIds'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
      note: json['note'] as String?,
      mood: parsedMood,
      updatedAt: json['updatedAt'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'dayNumber': dayNumber,
        'dateKey': dateKey,
        'completed': completed,
        'completedTaskIds': completedTaskIds,
        if (note != null && note!.trim().isNotEmpty) 'note': note!.trim(),
        if (mood != null) 'mood': mood!.name,
        if (updatedAt != null) 'updatedAt': updatedAt,
      };
}

class StudyChallenge {
  final String id;
  final String? clientId;
  final String title;
  final int totalDays;
  final String startDateKey;
  final bool reminderEnabled;
  final int reminderHour;
  final int reminderMinute;
  final bool silentBypassEnabled;
  final List<ChallengeTaskTemplate> dailyTasks;
  final List<ChallengeDayEntry> days;
  final ChallengeStatus status;
  final String createdAt;
  final String updatedAt;

  const StudyChallenge({
    required this.id,
    this.clientId,
    required this.title,
    required this.totalDays,
    required this.startDateKey,
    this.reminderEnabled = true,
    this.reminderHour = 19,
    this.reminderMinute = 30,
    this.silentBypassEnabled = false,
    this.dailyTasks = const [],
    this.days = const [],
    this.status = ChallengeStatus.active,
    this.createdAt = '',
    this.updatedAt = '',
  });

  static String formatDateKey(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}-'
        '${dt.month.toString().padLeft(2, '0')}-'
        '${dt.day.toString().padLeft(2, '0')}';
  }

  static String todayKey([DateTime? now]) => formatDateKey(now ?? DateTime.now());

  static DateTime parseDateKey(String key) {
    final parsed = DateTime.tryParse('${key}T00:00:00');
    if (parsed != null) return parsed;
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  String dateKeyForDay(int dayNumber) {
    final start = parseDateKey(startDateKey);
    return formatDateKey(start.add(Duration(days: dayNumber - 1)));
  }

  int currentDayNumber([DateTime? now]) {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final start = parseDateKey(startDateKey);
    final diff = today.difference(start).inDays + 1;
    if (diff < 1) return 1;
    if (diff > totalDays) return totalDays;
    return diff;
  }

  bool isFutureDay(int dayNumber, [DateTime? now]) {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final start = parseDateKey(startDateKey);
    final target = start.add(Duration(days: dayNumber - 1));
    return target.isAfter(today);
  }

  bool isTodayDay(int dayNumber, [DateTime? now]) {
    return dateKeyForDay(dayNumber) == todayKey(now);
  }

  bool isPastDay(int dayNumber, [DateTime? now]) {
    final n = now ?? DateTime.now();
    final today = DateTime(n.year, n.month, n.day);
    final start = parseDateKey(startDateKey);
    final target = start.add(Duration(days: dayNumber - 1));
    return target.isBefore(today);
  }

  bool isMissedDay(int dayNumber, [DateTime? now]) {
    return isPastDay(dayNumber, now) && !entryForDay(dayNumber).completed;
  }

  int missedDaysCount([DateTime? now]) {
    var count = 0;
    for (var d = 1; d <= totalDays; d++) {
      if (isMissedDay(d, now)) count++;
    }
    return count;
  }

  int get remainingDaysCount {
    final left = totalDays - currentDayNumber();
    return left < 0 ? 0 : left;
  }

  ChallengeDayEntry entryForDay(int dayNumber) {
    for (final d in days) {
      if (d.dayNumber == dayNumber) return d;
    }
    return ChallengeDayEntry(
      dayNumber: dayNumber,
      dateKey: dateKeyForDay(dayNumber),
    );
  }

  int get completedDaysCount => days.where((d) => d.completed).length;

  double get progressFraction {
    if (totalDays <= 0) return 0;
    return (completedDaysCount / totalDays).clamp(0.0, 1.0);
  }

  int get progressPercent => (progressFraction * 100).round();

  bool isDoneToday([DateTime? now]) {
    final tk = todayKey(now);
    return days.any((d) => d.dateKey == tk && d.completed);
  }

  String? get lastCompletedDateKey {
    String? latest;
    for (final d in days) {
      if (!d.completed || d.dateKey.isEmpty) continue;
      if (latest == null || d.dateKey.compareTo(latest) > 0) {
        latest = d.dateKey;
      }
    }
    return latest;
  }

  String get formattedReminderTime {
    final isPm = reminderHour >= 12;
    final h12 = reminderHour % 12 == 0 ? 12 : reminderHour % 12;
    final hh = h12.toString().padLeft(2, '0');
    final mm = reminderMinute.toString().padLeft(2, '0');
    return '$hh:$mm ${isPm ? 'PM' : 'AM'}';
  }

  StudyChallenge copyWith({
    String? id,
    String? clientId,
    String? title,
    int? totalDays,
    String? startDateKey,
    bool? reminderEnabled,
    int? reminderHour,
    int? reminderMinute,
    bool? silentBypassEnabled,
    List<ChallengeTaskTemplate>? dailyTasks,
    List<ChallengeDayEntry>? days,
    ChallengeStatus? status,
    String? updatedAt,
  }) {
    return StudyChallenge(
      id: id ?? this.id,
      clientId: clientId ?? this.clientId,
      title: title ?? this.title,
      totalDays: totalDays ?? this.totalDays,
      startDateKey: startDateKey ?? this.startDateKey,
      reminderEnabled: reminderEnabled ?? this.reminderEnabled,
      reminderHour: reminderHour ?? this.reminderHour,
      reminderMinute: reminderMinute ?? this.reminderMinute,
      silentBypassEnabled: silentBypassEnabled ?? this.silentBypassEnabled,
      dailyTasks: dailyTasks ?? this.dailyTasks,
      days: days ?? this.days,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  factory StudyChallenge.fromJson(Map<String, dynamic> json) {
    final st = json['status'] as String? ?? 'active';
    final status = st == 'completed'
        ? ChallengeStatus.completed
        : st == 'archived'
            ? ChallengeStatus.archived
            : ChallengeStatus.active;

    return StudyChallenge(
      id: (json['id'] as String?) ?? (json['_id'] as String?) ?? '',
      clientId: json['clientId'] as String?,
      title: (json['title'] as String?) ?? 'Challenge',
      totalDays: (json['totalDays'] as num?)?.toInt() ?? 30,
      startDateKey: (json['startDateKey'] as String?) ?? todayKey(),
      reminderEnabled: json['reminderEnabled'] != false,
      reminderHour: (json['reminderHour'] as num?)?.toInt() ?? 19,
      reminderMinute: (json['reminderMinute'] as num?)?.toInt() ?? 30,
      silentBypassEnabled: json['silentBypassEnabled'] == true,
      dailyTasks: (json['dailyTasks'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(ChallengeTaskTemplate.fromJson)
          .where((t) => t.title.isNotEmpty)
          .toList(),
      days: (json['days'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .map(ChallengeDayEntry.fromJson)
          .toList(),
      status: status,
      createdAt: (json['createdAt'] as String?) ?? '',
      updatedAt: (json['updatedAt'] as String?) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        if (clientId != null) 'clientId': clientId,
        'title': title,
        'totalDays': totalDays,
        'startDateKey': startDateKey,
        'reminderEnabled': reminderEnabled,
        'reminderHour': reminderHour,
        'reminderMinute': reminderMinute,
        'silentBypassEnabled': silentBypassEnabled,
        'dailyTasks': dailyTasks.map((t) => t.toJson()).toList(),
        'days': days.map((d) => d.toJson()).toList(),
        'status': status.name,
        'createdAt': createdAt,
        'updatedAt': updatedAt,
      };
}
