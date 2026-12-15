import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/planner_task.dart';

abstract interface class ReminderScheduler {
  Future<void> initialize();

  Future<bool> schedule(PlannerTask task);

  Future<void> cancel(int notificationId);
}

class LocalReminderScheduler implements ReminderScheduler {
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  @override
  Future<void> initialize() async {
    tz_data.initializeTimeZones();
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    await _plugin.initialize(
      settings: const InitializationSettings(android: android),
    );
  }

  @override
  Future<bool> schedule(PlannerTask task) async {
    final reminderAt = task.reminderAt;
    if (reminderAt == null ||
        task.isCompleted ||
        !reminderAt.isAfter(DateTime.now())) {
      await cancel(task.notificationId);
      return false;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final notificationsAllowed = await android
          ?.requestNotificationsPermission();
      if (notificationsAllowed == false) return false;

      final exactAllowed = await android?.requestExactAlarmsPermission();
      await _plugin.zonedSchedule(
        id: task.notificationId,
        title: 'Пора выполнить задачу',
        body: task.title,
        scheduledDate: tz.TZDateTime.from(reminderAt.toUtc(), tz.UTC),
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'planner_reminders',
            'Напоминания о задачах',
            channelDescription: 'Уведомления о запланированных задачах',
            importance: Importance.max,
            priority: Priority.high,
            category: AndroidNotificationCategory.reminder,
          ),
        ),
        androidScheduleMode: exactAllowed == true
            ? AndroidScheduleMode.exactAllowWhileIdle
            : AndroidScheduleMode.inexactAllowWhileIdle,
        payload: task.id,
      );
    }
    return true;
  }

  @override
  Future<void> cancel(int notificationId) => _plugin.cancel(id: notificationId);
}

class NoopReminderScheduler implements ReminderScheduler {
  const NoopReminderScheduler();

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> schedule(PlannerTask task) async => true;

  @override
  Future<void> cancel(int notificationId) async {}
}
