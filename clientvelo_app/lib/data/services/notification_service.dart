import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import '../models/realtime_event.dart';

/// Handles native OS pop-up notifications via flutter_local_notifications
/// and exposes an in-app alert banner stream for cross-platform reliability.
class NotificationService {
  final FlutterLocalNotificationsPlugin _plugin;
  final _inAppAlertController = StreamController<RealtimeEvent>.broadcast();
  bool _initialized = false;
  int _nextNotificationId = 100;

  NotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  Stream<RealtimeEvent> get inAppAlerts => _inAppAlertController.stream;
  bool get isNativeInitialized => _initialized;

  Future<void> init() async {
    if (_initialized || kIsWeb) return;
    try {
      const androidSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const windowsSettings = WindowsInitializationSettings(
        appName: 'ClientVelo',
        appUserModelId: 'com.clientvelo.app',
        guid: 'c1e4a8b0-5d6f-4e8a-9c2d-1f3b5a7c9e01',
      );
      const linuxSettings =
          LinuxInitializationSettings(defaultActionName: 'Open ClientVelo');

      const settings = InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
        windows: windowsSettings,
        linux: linuxSettings,
      );

      await _plugin.initialize(settings: settings);
      _initialized = true;
    } catch (_) {
      // Headless tests or unsupported environments fall back to in-app alerts
      _initialized = false;
    }
  }

  Future<void> showEventNotification(RealtimeEvent event) async {
    // Always emit to the in-app banner stream so UI responds immediately
    if (!_inAppAlertController.isClosed) {
      _inAppAlertController.add(event);
    }

    if (!_initialized || kIsWeb) return;

    try {
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          'clientvelo_realtime',
          'ClientVelo Alerts',
          channelDescription: 'Real-time client reply and job notifications',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
        macOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
      );
      await _plugin.show(
        id: _nextNotificationId++,
        title: event.title,
        body: event.message,
        notificationDetails: details,
      );
    } catch (_) {
      // Ignore native OS notification failures in test/restricted sandboxes
    }
  }

  Future<void> dispose() async {
    await _inAppAlertController.close();
  }
}
