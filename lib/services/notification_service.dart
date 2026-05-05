import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final _plugin = FlutterLocalNotificationsPlugin();

  static Future<void> init() async {
    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const initSettings = InitializationSettings(android: androidSettings);
    await _plugin.initialize(initSettings);
  }

  static Future<void> showFreezeStarted(String scheduleName) async {
    const details = AndroidNotificationDetails(
      'freeze_channel',
      'Freeze Notifications',
      channelDescription: 'Notifications for freeze schedule events',
      importance: Importance.high,
      priority: Priority.high,
    );
    await _plugin.show(
      0,
      '🔒 Focus Mode Active',
      '$scheduleName is now active. Stay focused!',
      const NotificationDetails(android: details),
    );
  }

  static Future<void> showFreezeEnded(String scheduleName) async {
    const details = AndroidNotificationDetails(
      'freeze_channel',
      'Freeze Notifications',
      channelDescription: 'Notifications for freeze schedule events',
      importance: Importance.defaultImportance,
      priority: Priority.defaultPriority,
    );
    await _plugin.show(
      1,
      '✅ Focus Mode Ended',
      '$scheduleName has ended. Great job staying focused!',
      const NotificationDetails(android: details),
    );
  }
}
