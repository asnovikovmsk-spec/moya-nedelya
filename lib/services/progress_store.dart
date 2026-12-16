import '../models/player_progress.dart';

abstract interface class ProgressStore {
  Future<PlayerProgress?> load();

  Future<void> save(PlayerProgress progress);
}

class MemoryProgressStore implements ProgressStore {
  MemoryProgressStore([this.progress]);

  PlayerProgress? progress;

  @override
  Future<PlayerProgress?> load() async => progress;

  @override
  Future<void> save(PlayerProgress value) async => progress = value;
}
