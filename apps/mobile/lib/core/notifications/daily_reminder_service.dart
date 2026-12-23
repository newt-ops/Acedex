import 'package:flutter/services.dart';

class ReminderReliabilityStatus {
  final bool notificationsEnabled;
  final bool exactAlarmsAllowed;
  final bool batteryUnrestricted;
  final bool dndAccessGranted;
  final bool silentBypassEnabled;

  const ReminderReliabilityStatus({
    this.notificationsEnabled = true,
    this.exactAlarmsAllowed = true,
    this.batteryUnrestricted = true,
    this.dndAccessGranted = false,
    this.silentBypassEnabled = false,
  });

  bool get needsReliabilityAction =>
      !notificationsEnabled || !exactAlarmsAllowed || !batteryUnrestricted;

  factory ReminderReliabilityStatus.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return const ReminderReliabilityStatus();
    return ReminderReliabilityStatus(
      notificationsEnabled: map['notificationsEnabled'] == true,
      exactAlarmsAllowed: map['exactAlarmsAllowed'] == true,
      batteryUnrestricted: map['batteryUnrestricted'] == true,
      dndAccessGranted: map['dndAccessGranted'] == true,
      silentBypassEnabled: map['silentBypassEnabled'] == true,
    );
  }
}

/// Native Android AlarmManager / AlarmClock & NotificationChannel bridge (`com.aymen.acedex/reminders`).
class DailyReminderService {
  DailyReminderService._internal();
  static final DailyReminderService instance = DailyReminderService._internal();

  static const MethodChannel _channel = MethodChannel('com.aymen.acedex/reminders');

  void setNotificationRouteListener(void Function(String route)? onRoute) {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onNotificationRoute') {
        final route = call.arguments as String?;
        if (route != null && route.isNotEmpty) {
          onRoute?.call(route);
        }
      }
    });
  }

  Future<String?> consumeInitialRoute() async {
    try {
      return await _channel.invokeMethod<String>('consumeInitialRoute');
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  Future<bool> hasPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>('hasPermission');
      return result ?? false;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> requestPermission() async {
    try {
      final result = await _channel.invokeMethod<bool>('requestPermission');
      return result ?? false;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<void> openNotificationSettings() async {
    try {
      await _channel.invokeMethod<bool>('openNotificationSettings');
    } on MissingPluginException {
      // No-op on non-Android hosts
    } on PlatformException {
      // No-op on unavailable settings intent
    }
  }

  Future<bool> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'scheduleDailyReminder',
        {'hour': hour, 'minute': minute},
      );
      return result ?? true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> cancelDailyReminder() async {
    try {
      final result = await _channel.invokeMethod<bool>('cancelDailyReminder');
      return result ?? true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<bool> showWelcomeNotification({
    required int hour,
    required int minute,
  }) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'showWelcomeNotification',
        {'hour': hour, 'minute': minute},
      );
      return result ?? true;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<void> syncChallengeReminderMeta({
    String? title,
    String? startDateKey,
    int? totalDays,
    String? lastDoneDateKey,
  }) async {
    try {
      await _channel.invokeMethod<bool>('syncChallengeReminderMeta', {
        'title': title,
        'startDateKey': startDateKey,
        'totalDays': totalDays,
        'lastDoneDateKey': lastDoneDateKey,
      });
    } on MissingPluginException {
      // No-op on non-Android hosts
    } on PlatformException {
      // No-op
    }
  }

  Future<bool> setSilentBypassEnabled(bool enabled) async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'setSilentBypassEnabled',
        {'enabled': enabled},
      );
      return result ?? false;
    } on MissingPluginException {
      return enabled;
    } on PlatformException {
      return false;
    }
  }

  Future<ReminderReliabilityStatus> getReliabilityStatus() async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'getReliabilityStatus',
      );
      return ReminderReliabilityStatus.fromMap(result);
    } on MissingPluginException {
      return const ReminderReliabilityStatus();
    } on PlatformException {
      return const ReminderReliabilityStatus();
    }
  }

  Future<bool> requestBatteryUnrestricted() async {
    try {
      final result = await _channel.invokeMethod<bool>('requestBatteryUnrestricted');
      return result ?? false;
    } on MissingPluginException {
      return true;
    } on PlatformException {
      return false;
    }
  }

  Future<void> openDndSettings() async {
    try {
      await _channel.invokeMethod<bool>('openDndSettings');
    } on MissingPluginException {
      // No-op
    } on PlatformException {
      // No-op
    }
  }

  Future<void> openExactAlarmSettings() async {
    try {
      await _channel.invokeMethod<bool>('openExactAlarmSettings');
    } on MissingPluginException {
      // No-op
    } on PlatformException {
      // No-op
    }
  }
}
