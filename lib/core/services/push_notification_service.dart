import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../constants/app_constants.dart';
import 'local_notification_service.dart';

abstract interface class PushNotificationService {
  Future<void> initialize({required void Function(String route) onNavigate});

  /// Call after sign in.
  Future<void> registerToken(String uid);

  /// Call before sign out, while the user is still authenticated.
  Future<void> unregisterToken();
}

/// Firebase Cloud Messaging integration.
///
/// * Requests notification permission.
/// * Saves the device token to `users/{uid}.fcmTokens` so a backend (or the
///   Firebase console) can target this user.
/// * Foreground messages are shown with a local notification.
/// * Tapping a notification opens the screen named in `data.route`.
class FcmPushNotificationService implements PushNotificationService {
  FcmPushNotificationService({
    required FirebaseMessaging messaging,
    required FirebaseFirestore firestore,
    required LocalNotificationService localNotifications,
  }) : _messaging = messaging,
       _firestore = firestore,
       _localNotifications = localNotifications;

  final FirebaseMessaging _messaging;
  final FirebaseFirestore _firestore;
  final LocalNotificationService _localNotifications;

  final _subscriptions = <StreamSubscription<dynamic>>[];
  StreamSubscription<String>? _tokenRefresh;
  String? _uid;

  @override
  Future<void> initialize({
    required void Function(String route) onNavigate,
  }) async {
    final settings = await _messaging.requestPermission();
    debugPrint('FCM permission: ${settings.authorizationStatus}');

    // iOS: also show alerts while the app is in the foreground.
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    _subscriptions
      ..add(FirebaseMessaging.onMessage.listen(_showForegroundMessage))
      ..add(
        FirebaseMessaging.onMessageOpenedApp.listen(
          (message) => _openRoute(message, onNavigate),
        ),
      );

    // App was launched by tapping a notification while it was terminated.
    final initial = await _messaging.getInitialMessage();
    if (initial != null) _openRoute(initial, onNavigate);
  }

  // `getToken`/`onTokenRefresh` are deprecated in favour of the new
  // installation-id based `register()` API, but the Firebase console's
  // "Send test message" tool still targets registration tokens, so the token
  // API is kept here on purpose.

  @override
  Future<void> registerToken(String uid) async {
    _uid = uid;
    try {
      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      if (token != null) await _saveToken(uid, token);
      await _tokenRefresh?.cancel();
      // ignore: deprecated_member_use
      _tokenRefresh = _messaging.onTokenRefresh.listen(
        (token) => _saveToken(uid, token),
      );
    } catch (e) {
      // e.g. no Google Play services on an emulator image.
      debugPrint('FCM token registration failed: $e');
    }
  }

  @override
  Future<void> unregisterToken() async {
    final uid = _uid;
    await _tokenRefresh?.cancel();
    _tokenRefresh = null;
    _uid = null;
    if (uid == null) return;
    try {
      // ignore: deprecated_member_use
      final token = await _messaging.getToken();
      if (token == null) return;
      await _users
          .doc(uid)
          .set({
            'fcmTokens': FieldValue.arrayRemove([token]),
          }, SetOptions(merge: true))
          .timeout(const Duration(seconds: 5));
    } catch (e) {
      debugPrint('FCM token removal failed: $e');
    }
  }

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection(FirestoreCollections.users);

  Future<void> _saveToken(String uid, String token) => _users.doc(uid).set({
    'fcmTokens': FieldValue.arrayUnion([token]),
    'tokenUpdatedAt': FieldValue.serverTimestamp(),
  }, SetOptions(merge: true));

  Future<void> _showForegroundMessage(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    await _localNotifications.show(
      title: notification.title ?? AppConstants.appName,
      body: notification.body ?? '',
      payload: message.data['route'] as String?,
    );
  }

  void _openRoute(RemoteMessage message, void Function(String) onNavigate) {
    final route = message.data['route'];
    if (route is String && route.startsWith('/')) onNavigate(route);
  }

  Future<void> dispose() async {
    for (final s in _subscriptions) {
      await s.cancel();
    }
    await _tokenRefresh?.cancel();
  }
}

/// Runs in a separate isolate when a message arrives while the app is in the
/// background or terminated. Notification messages are displayed by the
/// system automatically, so nothing else is needed here.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('Background FCM message: ${message.messageId}');
}
