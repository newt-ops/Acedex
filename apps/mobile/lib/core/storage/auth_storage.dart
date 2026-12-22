import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/auth_tokens.dart';
import '../models/student_avatar.dart';
import '../models/user_profile.dart';

class AuthStorage {
  static const String _keyToken = 'acedex_access_token';
  static const String _keyRefreshToken = 'acedex_refresh_token';
  static const String _keyProfile = 'acedex_user_profile';
  static const String _keyHasSeenOnboarding = 'acedex_seen_onboarding';
  static const String _keyAvatar = 'acedex_student_avatar';
  static const String _keyLastPhone = 'acedex_last_phone';
  static const String _keyHasSeenSplash = 'acedex_seen_splash';
  static const String _keyAiTopicOverview = 'acedex_ai_topic_overview';
  static const String _keyAiSubjectModulesPrefix = 'acedex_ai_modules_';
  static const String _keyDailyFocusGoalMinutes = 'acedex_daily_focus_goal_minutes';
  static const String _keyDailyFocusCompletedDate = 'acedex_daily_focus_date';
  static const String _keyDailyFocusCompletedMinutes = 'acedex_daily_focus_completed_minutes';

  static AuthStorage? _instance;
  static AuthStorage get instance => _instance ??= AuthStorage._();

  AuthStorage._();

  String? _cachedToken;
  String? _cachedRefreshToken;
  UserProfile? _cachedProfile;
  StudentAvatar? _cachedAvatar;
  String? _cachedLastPhone;

  static const String _keyCompletedUnits = 'acedex_completed_units';
  static const String _keyUnlockedAssessmentUnits =
      'acedex_unlocked_assessment_units';
  static const String _keyBiometricPinPrefix = 'acedex_bio_pin_v1_';
  static const String _keySessionPinPrefix = 'acedex_session_pin_v1_';
  static const String _keyStudyTasksPrefix = 'acedex_study_tasks_v1_';
  static const String _keyAppPinLockEnabled = 'acedex_app_pin_lock_enabled';
  static const String _keyDailyReminderEnabled = 'acedex_daily_reminder_enabled';
  static const String _keyDailyReminderHour = 'acedex_daily_reminder_hour';
  static const String _keyDailyReminderMinute = 'acedex_daily_reminder_minute';
  static const String _keyNeedsReminderOnboardingPrefix =
      'acedex_needs_reminder_onboarding_v1_';
  static const String _keyNeverAskReminderPrefix =
      'acedex_never_ask_reminder_v1_';
  static const String _keyLastStreakCelebratedPrefix =
      'acedex_last_streak_celebrated_v1_';
  static const String _keyLocalStreakStatePrefix =
      'acedex_local_streak_state_v1_';
  static const String _keyStudyChallengesPrefix =
      'acedex_study_challenges_v1_';

  final ValueNotifier<bool> sessionExpiredNotifier = ValueNotifier<bool>(false);
  final ValueNotifier<bool> appPinLockEnabledNotifier = ValueNotifier<bool>(true);

  final ValueNotifier<StudentAvatar> avatarNotifier =
      ValueNotifier<StudentAvatar>(StudentAvatar.defaultSilhouette);

  final ValueNotifier<Set<String>> completedUnitsNotifier =
      ValueNotifier<Set<String>>({});

  final ValueNotifier<int> dailyFocusGoalMinutesNotifier = ValueNotifier<int>(0);

  final ValueNotifier<int> dailyFocusCompletedMinutesNotifier =
      ValueNotifier<int>(0);

  static String _todayDateKey() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> loadDailyFocus() async {
    final prefs = await SharedPreferences.getInstance();
    final goal = prefs.getInt(_keyDailyFocusGoalMinutes) ?? 0;
    dailyFocusGoalMinutesNotifier.value = goal < 0 ? 0 : goal;

    final today = _todayDateKey();
    final savedDate = prefs.getString(_keyDailyFocusCompletedDate);
    if (savedDate != today) {
      dailyFocusCompletedMinutesNotifier.value = 0;
      await prefs.setString(_keyDailyFocusCompletedDate, today);
      await prefs.setInt(_keyDailyFocusCompletedMinutes, 0);
    } else {
      final done = prefs.getInt(_keyDailyFocusCompletedMinutes) ?? 0;
      dailyFocusCompletedMinutesNotifier.value = done < 0 ? 0 : done;
    }
  }

  Future<void> setDailyFocusGoalMinutes(int minutes) async {
    final clamped = minutes < 0 ? 0 : minutes;
    dailyFocusGoalMinutesNotifier.value = clamped;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_keyDailyFocusGoalMinutes, clamped);
  }

  Future<void> addDailyFocusMinutes(int deltaMinutes) async {
    if (deltaMinutes == 0) return;
    final prefs = await SharedPreferences.getInstance();
    final today = _todayDateKey();
    final savedDate = prefs.getString(_keyDailyFocusCompletedDate);
    final current = savedDate == today
        ? (prefs.getInt(_keyDailyFocusCompletedMinutes) ??
            dailyFocusCompletedMinutesNotifier.value)
        : 0;
    final next = (current + deltaMinutes).clamp(0, 1440);
    dailyFocusCompletedMinutesNotifier.value = next;
    await prefs.setString(_keyDailyFocusCompletedDate, today);
    await prefs.setInt(_keyDailyFocusCompletedMinutes, next);
  }

  Future<Set<String>> getCompletedUnits() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_keyCompletedUnits) ?? [];
    completedUnitsNotifier.value = list.toSet();
    return completedUnitsNotifier.value;
  }

  Future<void> setUnitCompletion(String unitId, bool completed) async {
    await setUnitCompletions([unitId], completed);
  }

  Future<void> setUnitCompletions(Iterable<String> unitIds, bool completed) async {
    final current = Set<String>.from(completedUnitsNotifier.value);
    var changed = false;
    for (final unitId in unitIds) {
      if (unitId.isEmpty) continue;
      if (completed) {
        if (current.add(unitId)) changed = true;
      } else {
        if (current.remove(unitId)) changed = true;
      }
    }
    if (!changed) return;
    completedUnitsNotifier.value = current;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_keyCompletedUnits, current.toList());
  }

  Future<void> saveTokens(AuthTokens tokens) async {
    _cachedToken = tokens.accessToken;
    sessionExpiredNotifier.value = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyToken, tokens.accessToken);
    if (tokens.refreshToken != null) {
      _cachedRefreshToken = tokens.refreshToken;
      await prefs.setString(_keyRefreshToken, tokens.refreshToken!);
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    _cachedProfile = profile;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyProfile, jsonEncode(profile.toJson()));
    if (profile.phone != null && profile.phone!.isNotEmpty) {
      await saveLastPhone(profile.phone!);
    }
  }

  Future<void> saveLastPhone(String phone) async {
    _cachedLastPhone = phone;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLastPhone, phone);
  }

  Future<String?> getLastPhone() async {
    if (_cachedLastPhone != null) return _cachedLastPhone;
    final prefs = await SharedPreferences.getInstance();
    _cachedLastPhone = prefs.getString(_keyLastPhone);
    if (_cachedLastPhone == null && _cachedProfile?.phone != null) {
      _cachedLastPhone = _cachedProfile!.phone;
    }
    return _cachedLastPhone;
  }

  Future<bool> hasSeenSplash() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyHasSeenSplash) ?? false;
  }

  Future<void> setSeenSplash(bool seen) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyHasSeenSplash, seen);
  }

  Future<String?> getToken() async {
    if (_cachedToken != null) return _cachedToken;
    final prefs = await SharedPreferences.getInstance();
    _cachedToken = prefs.getString(_keyToken);
    return _cachedToken;
  }

  Future<String?> getRefreshToken() async {
    if (_cachedRefreshToken != null) return _cachedRefreshToken;
    final prefs = await SharedPreferences.getInstance();
    _cachedRefreshToken = prefs.getString(_keyRefreshToken);
    return _cachedRefreshToken;
  }

  Future<void> expireSession() async {
    _cachedToken = null;
    _cachedRefreshToken = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyRefreshToken);
    sessionExpiredNotifier.value = true;
  }

  Future<UserProfile?> getProfile() async {
    if (_cachedProfile != null) return _cachedProfile;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyProfile);
    if (raw == null) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _cachedProfile = UserProfile.fromJson(map);
      return _cachedProfile;
    } catch (_) {
      return null;
    }
  }

  Future<StudentAvatar> getAvatar() async {
    if (_cachedAvatar != null) return _cachedAvatar!;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyAvatar);
    if (raw == null) {
      _cachedAvatar = StudentAvatar.defaultSilhouette;
      avatarNotifier.value = _cachedAvatar!;
      return _cachedAvatar!;
    }
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _cachedAvatar = StudentAvatar.fromJson(map);
      avatarNotifier.value = _cachedAvatar!;
      return _cachedAvatar!;
    } catch (_) {
      _cachedAvatar = StudentAvatar.defaultSilhouette;
      avatarNotifier.value = _cachedAvatar!;
      return _cachedAvatar!;
    }
  }

  Future<void> saveAvatar(StudentAvatar avatar) async {
    _cachedAvatar = avatar;
    avatarNotifier.value = avatar;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAvatar, jsonEncode(avatar.toJson()));
  }

  Future<bool> hasSeenOnboarding() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyHasSeenOnboarding) ?? false;
  }

  Future<void> setSeenOnboarding(bool seen) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyHasSeenOnboarding, seen);
  }

  Future<void> saveAiTopicOverview(Map<String, dynamic> overviewJson) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyAiTopicOverview, jsonEncode(overviewJson));
  }

  Future<Map<String, dynamic>?> getAiTopicOverview() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_keyAiTopicOverview);
    if (raw == null || raw.isEmpty) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSubjectTopicModules(
    String subjectCode,
    List<Map<String, dynamic>> modulesJson,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_keyAiSubjectModulesPrefix${subjectCode.toUpperCase()}',
      jsonEncode(modulesJson),
    );
  }

  Future<List<Map<String, dynamic>>?> getSubjectTopicModules(String subjectCode) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_keyAiSubjectModulesPrefix${subjectCode.toUpperCase()}');
    if (raw == null || raw.isEmpty) return null;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return null;
    }
  }

  Future<Set<String>> getUnlockedAssessmentUnits() async {
    final prefs = await SharedPreferences.getInstance();
    final list = prefs.getStringList(_keyUnlockedAssessmentUnits) ?? [];
    return list.map((e) => e.toUpperCase().trim()).where((e) => e.isNotEmpty).toSet();
  }

  Future<Set<String>> addUnlockedAssessmentUnits(Iterable<String> unitCodes) async {
    final existing = await getUnlockedAssessmentUnits();
    var changed = false;
    for (final raw in unitCodes) {
      final clean = raw.toUpperCase().trim();
      if (clean.isNotEmpty && existing.add(clean)) {
        changed = true;
      }
    }
    if (changed) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_keyUnlockedAssessmentUnits, existing.toList());
    }
    return existing;
  }

  String _obfuscatePin(String normalizedPhone, String pin) {
    final key = utf8.encode('acedex_pin_seal_$normalizedPhone');
    final bytes = utf8.encode(pin);
    final mixed = List<int>.generate(
      bytes.length,
      (i) => bytes[i] ^ key[i % key.length],
    );
    return base64UrlEncode(mixed);
  }

  String? _deobfuscatePin(String normalizedPhone, String encoded) {
    try {
      final key = utf8.encode('acedex_pin_seal_$normalizedPhone');
      final mixed = base64Url.decode(encoded);
      final bytes = List<int>.generate(
        mixed.length,
        (i) => mixed[i] ^ key[i % key.length],
      );
      final pin = utf8.decode(bytes);
      if (RegExp(r'^\d{6}$').hasMatch(pin)) return pin;
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> saveBiometricPin(String phone, String pin) async {
    final cleanPhone = phone.trim();
    if (cleanPhone.isEmpty || !RegExp(r'^\d{6}$').hasMatch(pin)) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_keyBiometricPinPrefix$cleanPhone',
      _obfuscatePin(cleanPhone, pin),
    );
  }

  Future<String?> getBiometricPin(String phone) async {
    final cleanPhone = phone.trim();
    if (cleanPhone.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_keyBiometricPinPrefix$cleanPhone');
    if (raw == null || raw.isEmpty) return null;
    return _deobfuscatePin(cleanPhone, raw);
  }

  Future<void> saveSessionPin(String phone, String pin) async {
    final cleanPhone = phone.trim();
    if (cleanPhone.isEmpty || !RegExp(r'^\d{6}$').hasMatch(pin)) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_keySessionPinPrefix$cleanPhone',
      _obfuscatePin(cleanPhone, pin),
    );
  }

  Future<String?> getSessionPin(String phone) async {
    final cleanPhone = phone.trim();
    if (cleanPhone.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_keySessionPinPrefix$cleanPhone');
    if (raw == null || raw.isEmpty) return null;
    return _deobfuscatePin(cleanPhone, raw);
  }

  Future<bool> verifyLocalPin(String phone, String candidatePin) async {
    final cleanPhone = phone.trim();
    if (cleanPhone.isEmpty || candidatePin.trim().isEmpty) return false;
    final saved = (await getSessionPin(cleanPhone)) ??
        (await getBiometricPin(cleanPhone));
    if (saved == null) return false;
    return saved == candidatePin.trim();
  }

  Future<bool> isAppPinLockEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    final enabled = prefs.getBool(_keyAppPinLockEnabled) ?? true;
    appPinLockEnabledNotifier.value = enabled;
    return enabled;
  }

  Future<void> setAppPinLockEnabled(bool enabled) async {
    appPinLockEnabledNotifier.value = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyAppPinLockEnabled, enabled);
  }

  Future<bool> isDailyReminderEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyDailyReminderEnabled) ?? false;
  }

  Future<({int hour, int minute})> getDailyReminderTime() async {
    final prefs = await SharedPreferences.getInstance();
    final hour = (prefs.getInt(_keyDailyReminderHour) ?? 19).clamp(0, 23);
    final minute = (prefs.getInt(_keyDailyReminderMinute) ?? 30).clamp(0, 59);
    return (hour: hour, minute: minute);
  }

  Future<void> setDailyReminder({
    required bool enabled,
    int? hour,
    int? minute,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyDailyReminderEnabled, enabled);
    if (hour != null) {
      await prefs.setInt(_keyDailyReminderHour, hour.clamp(0, 23));
    }
    if (minute != null) {
      await prefs.setInt(_keyDailyReminderMinute, minute.clamp(0, 59));
    }
  }

  Future<void> setNeedsReminderOnboarding(String phone, bool needed) async {
    final clean = phone.trim();
    if (clean.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    if (needed) {
      await prefs.setBool('$_keyNeedsReminderOnboardingPrefix$clean', true);
    } else {
      await prefs.remove('$_keyNeedsReminderOnboardingPrefix$clean');
    }
  }

  Future<bool> needsReminderOnboarding(String phone) async {
    final clean = phone.trim();
    if (clean.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_keyNeedsReminderOnboardingPrefix$clean') ?? false;
  }

  Future<void> setNeverAskReminder(String phone, bool neverAsk) async {
    final clean = phone.trim();
    if (clean.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    if (neverAsk) {
      await prefs.setBool('$_keyNeverAskReminderPrefix$clean', true);
    } else {
      await prefs.remove('$_keyNeverAskReminderPrefix$clean');
    }
  }

  Future<bool> isNeverAskReminder(String phone) async {
    final clean = phone.trim();
    if (clean.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool('$_keyNeverAskReminderPrefix$clean') ?? false;
  }

  /// Returns true when the user logs in without an active reminder and has not
  /// tapped 'Never ask again'.
  Future<bool> shouldPromptDailyReminder(String phone) async {
    final enabled = await isDailyReminderEnabled();
    if (enabled) return false;
    final neverAsk = await isNeverAskReminder(phone);
    if (neverAsk) return false;
    return true;
  }

  Future<String?> getLastStreakCelebratedDate(String userKey) async {
    final clean = userKey.trim();
    if (clean.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('$_keyLastStreakCelebratedPrefix$clean');
  }

  Future<void> setLastStreakCelebratedDate(
    String userKey,
    String dateKey,
  ) async {
    final clean = userKey.trim();
    if (clean.isEmpty || dateKey.trim().isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_keyLastStreakCelebratedPrefix$clean',
      dateKey.trim(),
    );
  }

  /// Records a real-time offline daily streak check-in and returns updated streak + 7-day strip.
  Future<({int currentStreak, List<bool> weekDays})> recordOfflineDailyStreak(
    String userKey,
    String dateKey,
  ) async {
    final clean = userKey.trim();
    final prefs = await SharedPreferences.getInstance();
    final storageKey = '$_keyLocalStreakStatePrefix$clean';

    int currentStreak = 0;
    String lastDate = '';
    final activeDates = <String>{};

    final raw = prefs.getString(storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        currentStreak = (map['currentStreak'] as num?)?.toInt() ?? 0;
        lastDate = map['lastDate'] as String? ?? '';
        final list = map['activeDates'] as List<dynamic>? ?? [];
        activeDates.addAll(list.map((e) => e.toString()));
      } catch (_) {}
    }

    if (lastDate.isEmpty) {
      currentStreak = 1;
    } else if (lastDate != dateKey) {
      final prevDt = DateTime.tryParse('${lastDate}T00:00:00Z');
      final todayDt = DateTime.tryParse('${dateKey}T00:00:00Z');
      if (prevDt != null && todayDt != null) {
        final diff = todayDt.difference(prevDt).inDays;
        if (diff == 1) {
          currentStreak += 1;
        } else if (diff > 1) {
          currentStreak = 1;
        }
      } else {
        currentStreak = 1;
      }
    }

    activeDates.add(dateKey);
    final sortedDates = activeDates.toList()..sort();
    final trimmedDates = sortedDates.length > 35
        ? sortedDates.sublist(sortedDates.length - 35)
        : sortedDates;

    await prefs.setString(
      storageKey,
      jsonEncode({
        'currentStreak': currentStreak,
        'lastDate': dateKey,
        'activeDates': trimmedDates,
      }),
    );

    final todayUtc = DateTime.tryParse('${dateKey}T00:00:00Z') ?? DateTime.now().toUtc();
    final weekDays = List<bool>.generate(7, (idx) {
      final d = todayUtc.subtract(Duration(days: 6 - idx));
      final k =
          '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      return trimmedDates.contains(k);
    });

    return (currentStreak: currentStreak, weekDays: weekDays);
  }

  /// Keeps local offline streak cache aligned whenever online server check-in succeeds.
  Future<void> syncLocalStreakFromServer(
    String userKey, {
    required int currentStreak,
    required String dateKey,
  }) async {
    final clean = userKey.trim();
    if (clean.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final storageKey = '$_keyLocalStreakStatePrefix$clean';
    final activeDates = <String>{dateKey};
    final raw = prefs.getString(storageKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        final list = map['activeDates'] as List<dynamic>? ?? [];
        activeDates.addAll(list.map((e) => e.toString()));
      } catch (_) {}
    }
    final sortedDates = activeDates.toList()..sort();
    final trimmedDates = sortedDates.length > 35
        ? sortedDates.sublist(sortedDates.length - 35)
        : sortedDates;
    await prefs.setString(
      storageKey,
      jsonEncode({
        'currentStreak': currentStreak,
        'lastDate': dateKey,
        'activeDates': trimmedDates,
      }),
    );
  }

  Future<void> saveChallenges(
    String userKey,
    List<Map<String, dynamic>> challengesJson,
  ) async {
    final cleanKey = userKey.trim();
    if (cleanKey.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_keyStudyChallengesPrefix$cleanKey',
      jsonEncode(challengesJson),
    );
  }

  Future<List<Map<String, dynamic>>?> getChallenges(String userKey) async {
    final cleanKey = userKey.trim();
    if (cleanKey.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_keyStudyChallengesPrefix$cleanKey');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> saveStudyTasks(
    String userKey,
    List<Map<String, dynamic>> tasksJson,
  ) async {
    final cleanKey = userKey.trim();
    if (cleanKey.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      '$_keyStudyTasksPrefix$cleanKey',
      jsonEncode(tasksJson),
    );
  }

  Future<List<Map<String, dynamic>>?> getStudyTasks(String userKey) async {
    final cleanKey = userKey.trim();
    if (cleanKey.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('$_keyStudyTasksPrefix$cleanKey');
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.whereType<Map<String, dynamic>>().toList();
    } catch (_) {
      return null;
    }
  }

  Future<void> clear() async {
    _cachedToken = null;
    _cachedRefreshToken = null;
    _cachedProfile = null;
    _cachedAvatar = StudentAvatar.defaultSilhouette;
    _cachedLastPhone = null;
    sessionExpiredNotifier.value = false;
    avatarNotifier.value = StudentAvatar.defaultSilhouette;
    dailyFocusGoalMinutesNotifier.value = 0;
    dailyFocusCompletedMinutesNotifier.value = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyToken);
    await prefs.remove(_keyRefreshToken);
    await prefs.remove(_keyProfile);
    await prefs.remove(_keyAvatar);
    await prefs.remove(_keyAiTopicOverview);
    await prefs.remove(_keyDailyFocusGoalMinutes);
    await prefs.remove(_keyDailyFocusCompletedDate);
    await prefs.remove(_keyDailyFocusCompletedMinutes);
    await prefs.remove(_keyUnlockedAssessmentUnits);
    await prefs.remove('acedex_progress_analytics');
    for (final key in prefs
        .getKeys()
        .where(
          (k) =>
              k.startsWith(_keyAiSubjectModulesPrefix) ||
              k.startsWith(_keySessionPinPrefix) ||
              k.startsWith(_keyStudyTasksPrefix),
        )
        .toList()) {
      await prefs.remove(key);
    }
  }
}
