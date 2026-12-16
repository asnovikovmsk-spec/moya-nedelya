import '../models/planner_task.dart';

abstract interface class ReminderScheduler {
  Future<void> initialize();

  Future<void> restore(Iterable<PlannerTask> tasks);

  Future<bool> schedule(PlannerTask task);

  Future<void> cancel(int notificationId);
}

class NoopReminderScheduler implements ReminderScheduler {
  const NoopReminderScheduler();

  @override
  Future<void> initialize() async {}

  @override
  Future<void> restore(Iterable<PlannerTask> tasks) async {}

  @override
  Future<bool> schedule(PlannerTask task) async => true;

  @override
  Future<void> cancel(int notificationId) async {}
}
