import '../models/planner_task.dart';

abstract interface class TaskStore {
  Future<List<PlannerTask>> load();

  Future<void> save(List<PlannerTask> tasks);
}

class MemoryTaskStore implements TaskStore {
  MemoryTaskStore([List<PlannerTask> initial = const <PlannerTask>[]])
    : _tasks = List<PlannerTask>.of(initial);

  List<PlannerTask> _tasks;

  @override
  Future<List<PlannerTask>> load() async => List<PlannerTask>.of(_tasks);

  @override
  Future<void> save(List<PlannerTask> tasks) async {
    _tasks = List<PlannerTask>.of(tasks);
  }
}
