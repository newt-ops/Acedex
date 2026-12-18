import 'package:flutter/services.dart';

/// Native Android AlarmManager & NotificationChannel bridge (`com.aymen.acedex/reminders`).
class DailyReminderService {
  DailyReminderService._internal();
  static final DailyReminderService instance = DailyReminderService._internal();

  static const MethodChannel _channel = MethodChannel('com.aymen.acedex/reminders');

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
}
