import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Wires up push notifications for new messages.
///
/// FCM alone delivers the push, but doesn't show a visible banner while
/// the app is in the foreground on Android — `flutter_local_notifications`
/// handles displaying that case. Background/terminated notifications are
/// shown by the OS directly from the FCM payload, no code needed for that.
class FcmService {
  FcmService({
    required FirebaseMessaging messaging,
    required FirebaseFirestore firestore,
  }) : _messaging = messaging,
       _firestore = firestore;

  final FirebaseMessaging _messaging;
  final FirebaseFirestore _firestore;
  final _localNotifications = FlutterLocalNotificationsPlugin();

  static const _channel = AndroidNotificationDetails(
    'chat_messages',
    'Chat messages',
    channelDescription: 'New message notifications.',
    importance: Importance.high,
    priority: Priority.high,
  );

  Future<void> initialize({required String userId}) async {
    await _localNotifications.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );

    await _messaging.requestPermission();

    final token = await _messaging.getToken();
    if (token != null) await _saveToken(userId, token);
    _messaging.onTokenRefresh.listen((newToken) => _saveToken(userId, newToken));

    FirebaseMessaging.onMessage.listen(_showForegroundNotification);
  }

  Future<void> _saveToken(String userId, String token) {
    return _firestore.collection('users').doc(userId).set({
      'fcmToken': token,
    }, SetOptions(merge: true));
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;
    await _localNotifications.show(
      id: message.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: const NotificationDetails(
        android: _channel,
        iOS: DarwinNotificationDetails(),
      ),
    );
  }
}
