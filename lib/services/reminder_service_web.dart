// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:html' as html;

import '../models/planner_task.dart';
import 'reminder_service.dart';

class WebReminderScheduler implements ReminderScheduler {
  final Map<int, Timer> _timers = <int, Timer>{};
  final Map<int, PlannerTask> _tasks = <int, PlannerTask>{};

  @override
  Future<void> initialize() async {}

  @override
  Future<void> restore(Iterable<PlannerTask> tasks) async {
    if (html.Notification.permission != 'granted') return;
    for (final task in tasks) {
      if (task.reminderAt?.isAfter(DateTime.now()) == true &&
          !task.isCompleted) {
        await schedule(task);
      }
    }
  }

  @override
  Future<bool> schedule(PlannerTask task) async {
    await cancel(task.notificationId);
    final reminderAt = task.reminderAt;
    if (reminderAt == null ||
        task.isCompleted ||
        !reminderAt.isAfter(DateTime.now()) ||
        !html.Notification.supported) {
      return false;
    }

    var permission = html.Notification.permission;
    if (permission == 'default') {
      permission = await html.Notification.requestPermission();
    }
    if (permission != 'granted') return false;

    _tasks[task.notificationId] = task;
    _arm(task.notificationId);
    return true;
  }

  void _arm(int notificationId) {
    final task = _tasks[notificationId];
    final reminderAt = task?.reminderAt;
    if (task == null || reminderAt == null) return;
    final remaining = reminderAt.difference(DateTime.now());
    if (remaining <= Duration.zero) {
      _timers.remove(notificationId);
      _tasks.remove(notificationId);
      unawaited(_showNotification(task, notificationId));
      return;
    }

    const maximumSlice = Duration(hours: 12);
    final delay = remaining > maximumSlice ? maximumSlice : remaining;
    _timers[notificationId] = Timer(delay, () => _arm(notificationId));
  }

  Future<void> _showNotification(PlannerTask task, int notificationId) async {
    try {
      final serviceWorker = html.window.navigator.serviceWorker;
      if (serviceWorker != null) {
        final registration = await serviceWorker.ready;
        await registration.showNotification('Пора выполнить задачу', {
          'body': task.title,
          'icon': 'icons/Icon-192.png',
          'badge': 'icons/Icon-192.png',
          'tag': 'planner-$notificationId',
          'data': {'url': './'},
        });
      } else {
        final notification = html.Notification(
          'Пора выполнить задачу',
          body: task.title,
          icon: 'icons/Icon-192.png',
          tag: 'planner-$notificationId',
        );
        notification.onClick.listen((_) {
          notification.close();
        });
      }
    } on Object {
      // The task remains saved even if the browser blocks notifications.
    }
  }

  @override
  Future<void> cancel(int notificationId) async {
    _timers.remove(notificationId)?.cancel();
    _tasks.remove(notificationId);
  }
}
