import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../storage/settings_repository.dart';

/// Local-only alert channel. Nothing leaves the device: there is no push,
/// account or backend in JE Cooler X.
class NotificationService {
  NotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String channelId = 'je_alerts';
  static const int _notificationId = 4201;

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    );
    await _plugin.initialize(settings: settings);
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(const AndroidNotificationChannel(
      channelId,
      'JE Cooler alerts',
      description: 'Safety, firmware and Bluetooth alerts from the cooler session',
      importance: Importance.high,
    ));
    _initialized = true;
  }

  Future<void> requestPermission() async {
    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.requestNotificationsPermission();
  }

  /// Shows an alert only when the matching owner setting is enabled.
  Future<void> alert({
    required JeSettings settings,
    required String message,
    required NotificationCategory category,
  }) async {
    final enabled = switch (category) {
      NotificationCategory.safety => settings.notifySafety,
      NotificationCategory.firmware => settings.notifyFirmware,
      NotificationCategory.bluetooth => settings.notifyBluetooth,
    };
    if (!enabled) return;
    await initialize();
    await _plugin.show(
      id: _notificationId,
      title: 'JE Cooler X',
      body: message,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          'JE Cooler alerts',
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
    );
  }
}

enum NotificationCategory { safety, firmware, bluetooth }
