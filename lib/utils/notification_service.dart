import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();
  String? _fcmToken;

  String? get fcmToken => _fcmToken;
  Future<void> initialize() async {
    // Request notification permission.
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Initialize local notifications.
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const initializationSettings = InitializationSettings(
      android: androidSettings,
    );

    await _localNotifications.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (response) {
        _handleNotificationTap(response.payload);
      },
    );

    // Foreground notifications.
    FirebaseMessaging.onMessage.listen(
      _handleForegroundMessage,
    );

    // Background notification tap.
    FirebaseMessaging.onMessageOpenedApp.listen(
      (message) {
        _handleMessageNavigation(message.data);
      },
    );

    // Terminated notification tap.
    final initialMessage = await _messaging.getInitialMessage();

    if (initialMessage != null) {
      _handleMessageNavigation(initialMessage.data);
    }

    _fcmToken = await _messaging.getToken();

    debugPrint('FCM Token: $_fcmToken');

    // Listen for token changes.
    _messaging.onTokenRefresh.listen((newToken) {
      _fcmToken = newToken;

      debugPrint('FCM Token refreshed: $newToken');
    });
  }

  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    final notification = message.notification;

    if (notification == null) return;

    await _localNotifications.show(
      title: notification.title,
      body: notification.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          'general_channel',
          'General Notifications',
          channelDescription: 'General app notifications',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      payload: message.data.toString(),
      id: message.hashCode,
    );
  }

  Future<void> registerToken(String token) async {
    // Call your Spring Boot API here.
    // Example:
    // await DioClient().post(
    //   '/api/device/register',
    //   data: {'fcmToken': token},
    // );
  }

  void _handleNotificationTap(String? payload) {
    // Handle local notification tap.
  }

  void _handleMessageNavigation(Map<String, dynamic> data) {
    // Navigate based on notification data.
    //
    // Example:
    // if (data['type'] == 'INCIDENT') {
    //   Open incident details using incidentId.
    // }
  }
}
