import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Tiny key-value launch snapshot stored in SharedPreferences (< 5 KB)
/// so Home paints real previous-session data on Frame 1 with zero network blocking.
class HomeLaunchSnapshot {
  final int unitsMastered;
  final int totalUnits;
  final double accuracyPct;
  final String? examDateIso;
  final int walletBalance;
  final int masteryXp;
  final int level;
  final String levelTitle;
  final int currentStreak;
  final List<Map<String, dynamic>> tasks;
  final String cachedAtIso;

  const HomeLaunchSnapshot({
    this.unitsMastered = 0,
    this.totalUnits = 0,
    this.accuracyPct = 0.0,
    this.examDateIso,
    this.walletBalance = 25,
    this.masteryXp = 0,
    this.level = 1,
    this.levelTitle = 'Starter',
    this.currentStreak = 0,
    this.tasks = const [],
    required this.cachedAtIso,
  });

  static String _keyFor(String userKey) => 'acedex_home_snapshot_v1_$userKey';

  static Future<HomeLaunchSnapshot?> load(String userKey) async {
    if (userKey.trim().isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyFor(userKey.trim()));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final rawTasks = decoded['tasks'];
      return HomeLaunchSnapshot(
        unitsMastered: (decoded['unitsMastered'] as num?)?.toInt() ?? 0,
        totalUnits: (decoded['totalUnits'] as num?)?.toInt() ?? 0,
        accuracyPct: (decoded['accuracyPct'] as num?)?.toDouble() ?? 0.0,
        examDateIso: decoded['examDateIso'] as String?,
        walletBalance: (decoded['walletBalance'] as num?)?.toInt() ?? 25,
        masteryXp: (decoded['masteryXp'] as num?)?.toInt() ?? 0,
        level: (decoded['level'] as num?)?.toInt() ?? 1,
        levelTitle: decoded['levelTitle'] as String? ?? 'Starter',
        currentStreak: (decoded['currentStreak'] as num?)?.toInt() ?? 0,
        tasks: rawTasks is List
            ? rawTasks.whereType<Map<String, dynamic>>().toList()
            : const [],
        cachedAtIso: decoded['cachedAtIso'] as String? ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(String userKey, HomeLaunchSnapshot snapshot) async {
    if (userKey.trim().isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _keyFor(userKey.trim()),
        jsonEncode({
          'unitsMastered': snapshot.unitsMastered,
          'totalUnits': snapshot.totalUnits,
          'accuracyPct': snapshot.accuracyPct,
          'examDateIso': snapshot.examDateIso,
          'walletBalance': snapshot.walletBalance,
          'masteryXp': snapshot.masteryXp,
          'level': snapshot.level,
          'levelTitle': snapshot.levelTitle,
          'currentStreak': snapshot.currentStreak,
          'tasks': snapshot.tasks,
          'cachedAtIso': snapshot.cachedAtIso,
        }),
      );
    } catch (_) {
      // Non-critical cache write
    }
  }
}
