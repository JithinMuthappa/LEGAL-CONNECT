import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  static final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  static Future<void> initialize() async {
    // Initialize local notifications
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initSettings =
        InitializationSettings(android: androidSettings);
    await _localNotifications.initialize(initSettings);

    // Request FCM permission
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // Get token
    final token = await _messaging.getToken();
    print('FCM Token: $token');

    // Handle foreground messages
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      print('Foreground message: ${message.notification?.title}');
      if (message.notification != null) {
        showSystemNotification(
          title: message.notification!.title ?? 'LegalConnect',
          body: message.notification!.body ?? '',
        );
      }
    });
  }

  static Future<void> showSystemNotification({
    required String title,
    required String body,
  }) async {
    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      'legalconnect_channel',
      'LegalConnect Notifications',
      channelDescription: 'Notifications from LegalConnect',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      playSound: true,
      enableVibration: true,
    );

    const NotificationDetails details =
        NotificationDetails(android: androidDetails);

    await _localNotifications.show(
      DateTime.now().millisecondsSinceEpoch ~/ 1000,
      title,
      body,
      details,
    );
  }

  static Future<void> scheduleCalendarReminder({
    required int eventId,
    required String title,
    required DateTime scheduledFor,
  }) async {
    if (!scheduledFor.isAfter(DateTime.now())) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'calendar_reminders',
        'Calendar Reminders',
        channelDescription: 'Reminders for your LegalConnect calendar events',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    await _localNotifications.zonedSchedule(
      eventId,
      'Calendar reminder',
      title,
      tz.TZDateTime.from(scheduledFor, tz.local),
      details,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
  }

  static Future<void> cancelCalendarReminder(int eventId) =>
      _localNotifications.cancel(eventId);

  static void showMessageNotification({
    required String senderName,
    required String message,
  }) {
    showSystemNotification(
      title: '💬 New Message from $senderName',
      body: message,
    );
  }

  static Future<String?> getToken() async {
    return await _messaging.getToken();
  }
}
