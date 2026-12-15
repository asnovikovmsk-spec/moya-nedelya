import 'package:flutter/services.dart';

import '../models/planner_task.dart';

class WidgetSyncService {
  const WidgetSyncService();

  static const _channel = MethodChannel('weekly_planner/widget');

  void setQuickAddHandler(Future<void> Function()? handler) {
    _channel.setMethodCallHandler(
      handler == null
          ? null
          : (call) async {
              if (call.method == 'quickAddRequested') await handler();
            },
    );
  }

  Future<bool> consumeQuickAddLaunch() async {
    try {
      return await _channel.invokeMethod<bool>('consumeQuickAddLaunch') ??
          false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> sync(List<PlannerTask> tasks) async {
    final now = DateTime.now();
    final today =
        tasks.where((task) {
          final day = task.scheduledDay;
          return day != null &&
              day.year == now.year &&
              day.month == now.month &&
              day.day == now.day;
        }).toList()..sort((a, b) {
          if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
          return b.priority.index.compareTo(a.priority.index);
        });
    try {
      await _channel.invokeMethod<void>('sync', <String, Object>{
        'titles': today.take(4).map((task) => task.title).toList(),
        'completed': today.where((task) => task.isCompleted).length,
        'total': today.length,
      });
    } on PlatformException {
      // The service is Android-only; other platforms keep working normally.
    }
  }
}
