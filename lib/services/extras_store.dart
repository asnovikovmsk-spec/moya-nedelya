import '../models/planner_extras.dart';

abstract interface class ExtrasStore {
  Future<PlannerExtras?> load();
  Future<void> save(PlannerExtras extras);
}

class MemoryExtrasStore implements ExtrasStore {
  MemoryExtrasStore([this.extras]);
  PlannerExtras? extras;

  @override
  Future<PlannerExtras?> load() async => extras;

  @override
  Future<void> save(PlannerExtras value) async => extras = value;
}
