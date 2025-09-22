import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'dart:io';
import 'package:permission_handler/permission_handler.dart';
import 'package:lifehub/shared/models/task.dart';
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
          // Optionally handle foreground notifications
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    await flutterLocalNotificationsPlugin.initialize(
      initializationSettings,
      onDidReceiveNotificationResponse: (NotificationResponse response) async {
        // handle notification tap if needed
      },
    );
  }

  Future<void> requestPermissions() async {
    if (Platform.isAndroid) {
      // Android 13+ requires runtime permission for notifications
      if (await Permission.notification.isDenied) {
        await Permission.notification.request();
      }
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    } else if (Platform.isIOS) {
      await flutterLocalNotificationsPlugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.requestPermissions(alert: true, badge: true, sound: true);
    }
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) async {
    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
          'default_channel',
          'Default',
          channelDescription: 'Default channel for notifications',
          importance: Importance.max,
          priority: Priority.high,
          showWhen: true,
        );
    const NotificationDetails platformChannelSpecifics = NotificationDetails(
      android: androidPlatformChannelSpecifics,
      iOS: DarwinNotificationDetails(),
    );
    await flutterLocalNotificationsPlugin.show(
      id,
      title,
      body,
      platformChannelSpecifics,
      payload: payload,
    );
  }

  Future<void> scheduleNotification({
    required String id,
    required String title,
    int days = 0,
    int hours = 0,
    int minutes = 0,
    int seconds = 0,
    bool repeatDaily = false,
  }) async {
    final now = tz.TZDateTime.now(tz.local);
    final scheduled = now.add(
      Duration(days: days, hours: hours, minutes: minutes, seconds: seconds),
    );
    // print('Scheduling notification for:');
    // print('  local now:      ${now.toLocal()}');
    // print('  local scheduled:${scheduled.toLocal()}');
    // print('  utc now:        $now');
    // print('  utc scheduled:  $scheduled');
    await flutterLocalNotificationsPlugin.zonedSchedule(
      id.hashCode,
      'Reminder',
      title,
      scheduled,
      const NotificationDetails(
        android: AndroidNotificationDetails('reminder_channel', 'Reminders'),
        iOS: DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      payload: id,
      matchDateTimeComponents: repeatDaily
          ? DateTimeComponents.time
          : DateTimeComponents.dateAndTime,
    );
  }

  Future<void> cancelTaskNotification(String taskId) async {
    final id = taskId.hashCode;
    await flutterLocalNotificationsPlugin.cancel(id);
  }
}
