import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AppBlockService {
  static const _channel = MethodChannel(
    'com.example.freeze_scheduler/blocking',
  );

  /// Send the current blocked package list to the native accessibility service.
  static Future<void> updateBlockedApps(List<String> packages) async {
    try {
      await _channel.invokeMethod('updateBlockedApps', {'packages': packages});
    } on PlatformException catch (e) {
      // Accessibility service may not be running yet — that's OK.
      debugPrint('AppBlockService.updateBlockedApps error: ${e.message}');
    }
  }

  /// Send the current schedules JSON to Native Android for background parsing.
  static Future<void> updateSchedules(String json) async {
    try {
      await _channel.invokeMethod('updateSchedules', {'json': json});
    } on PlatformException catch (e) {
      debugPrint('AppBlockService.updateSchedules error: ${e.message}');
    }
  }

  /// Tells the native side to forcefully snooze any pre-existing notifications for blocked apps
  static Future<void> snoozeExistingNotifications() async {
    try {
      await _channel.invokeMethod('snoozeExisting');
    } on PlatformException catch (e) {
      debugPrint('AppBlockService.snoozeExisting error: ${e.message}');
    }
  }

  /// Check whether the accessibility service is enabled.
  static Future<bool> isAccessibilityEnabled() async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'isAccessibilityEnabled',
      );
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Check whether the Notification Listener is enabled.
  static Future<bool> isNotificationListenerEnabled() async {
    try {
      final result = await _channel.invokeMethod<bool>(
        'isNotificationListenerEnabled',
      );
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Open Android accessibility settings so the user can enable the service.
  static Future<void> openAccessibilitySettings() async {
    try {
      await _channel.invokeMethod('openAccessibilitySettings');
    } on PlatformException catch (e) {
      debugPrint(
        'AppBlockService.openAccessibilitySettings error: ${e.message}',
      );
    }
  }

  /// Open Android notification listener settings so the user can enable the service.
  static Future<void> openNotificationSettings() async {
    try {
      await _channel.invokeMethod('openNotificationSettings');
    } on PlatformException catch (e) {
      debugPrint(
        'AppBlockService.openNotificationSettings error: ${e.message}',
      );
    }
  }

  /// Get weekly foreground usage time for all apps (in milliseconds)
  static Future<Map<String, int>> getWeeklyUsage({int? startTime}) async {
    try {
      final Map<dynamic, dynamic>? usage = await _channel.invokeMethod('getWeeklyUsage', {'startTime': startTime});
      if (usage == null) return {};
      final Map<String, int> result = {};
      usage.forEach((key, value) {
        result[key.toString()] = (value as num).toInt();
      });
      return result;
    } catch (e) {
      debugPrint('Error getWeeklyUsage: $e');
      return {};
    }
  }

  /// Open Android Usage Access settings
  static Future<void> openUsageSettings() async {
    try {
      await _channel.invokeMethod('openUsageSettings');
    } catch (e) {
      debugPrint('Error openUsageSettings: $e');
    }
  }

  /// Check whether the app is currently an active Device Admin.
  static Future<bool> isDeviceAdminActive() async {
    try {
      final result = await _channel.invokeMethod<bool>('isDeviceAdminActive');
      return result ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Launch the system Device Admin activation prompt.
  static Future<void> activateDeviceAdmin() async {
    try {
      await _channel.invokeMethod('activateDeviceAdmin');
    } on PlatformException catch (e) {
      debugPrint('AppBlockService.activateDeviceAdmin error: ${e.message}');
    }
  }

  /// Remove Device Admin rights (allows uninstall after PIN verified in app).
  static Future<void> deactivateDeviceAdmin() async {
    try {
      await _channel.invokeMethod('deactivateDeviceAdmin');
    } on PlatformException catch (e) {
      debugPrint('AppBlockService.deactivateDeviceAdmin error: ${e.message}');
    }
  }
}
