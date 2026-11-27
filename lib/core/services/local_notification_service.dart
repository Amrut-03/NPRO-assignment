import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Shows notifications on the device. Used for "order placed" confirmations
/// and for displaying FCM messages that arrive while the app is open
/// (Android does not show those automatically).
abstract interface class LocalNotificationService {
  Future<void> initialize({void Function(String? payload)? onTap});

  Future<void> show({
    required String title,
    required String body,
    String? payload,
  });
}

class LocalNotificationServiceImpl implements LocalNotificationService {
  LocalNotificationServiceImpl(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;

  static const channel = AndroidNotificationChannel(
    'npro_orders',
    'Orders',
    description: 'Order confirmations and store updates',
    importance: Importance.high,
  );

  bool _initialized = false;

  @override
  Future<void> initialize({void Function(String? payload)? onTap}) async {
    if (_initialized) return;
    const settings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      ),
    );
    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: (response) =>
          onTap?.call(response.payload),
    );

    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(channel);
    await android?.requestNotificationsPermission();
    _initialized = true;
  }

  @override
  Future<void> show({
    required String title,
    required String body,
    String? payload,
  }) async {
    try {
      await _plugin.show(
        id: DateTime.now().millisecondsSinceEpoch ~/ 1000 % 100000,
        title: title,
        body: body,
        payload: payload,
        notificationDetails: NotificationDetails(
          android: AndroidNotificationDetails(
            channel.id,
            channel.name,
            channelDescription: channel.description,
            importance: Importance.high,
            priority: Priority.high,
          ),
          iOS: const DarwinNotificationDetails(),
        ),
      );
    } catch (e) {
      // Notifications are a nice-to-have; never crash a flow because of them.
      debugPrint('Notification failed: $e');
    }
  }
}
