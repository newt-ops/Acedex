import 'package:flutter/services.dart';

/// Bridge to the native Android tear-off calendar EUEE countdown widget.
///
/// Gracefully no-ops on non-Android platforms and in unit/widget tests where
/// the platform channel is not registered.
class CountdownWidgetService {
  CountdownWidgetService._internal();
  static final CountdownWidgetService instance =
      CountdownWidgetService._internal();

  static const MethodChannel _channel =
      MethodChannel('com.aymen.acedex/countdown_widget');

  /// Persists the active exam target date and refreshes all pinned widgets.
  Future<void> syncTargetDate(
    DateTime targetDate, {
    String label = 'EUEE',
  }) async {
    try {
      await _channel.invokeMethod<bool>('syncTargetDate', {
        'targetDateMs': targetDate.millisecondsSinceEpoch,
        'label': label,
      });
    } on MissingPluginException {
      // Non-Android / unit test host
    } on PlatformException {
      // Ignore transient platform channel errors
    }
  }

  /// Checks whether at least one Acedex countdown widget is currently pinned
  /// on the user's Android home screen.
  Future<bool> isWidgetAdded() async {
    try {
      final result = await _channel.invokeMethod<bool>('isWidgetAdded');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  /// Requests Android's native "Add to Home screen" pin dialog for the widget.
  ///
  /// Returns `true` when the system accepted the pin request, or `false` when
  /// the current launcher/OS does not support direct pinning.
  Future<bool> requestPinWidget() async {
    try {
      final result = await _channel.invokeMethod<bool>('requestPinWidget');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }
}
