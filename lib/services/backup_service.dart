import 'dart:convert';

import '../models/planner_extras.dart';
import '../models/planner_task.dart';
import '../models/player_progress.dart';
import 'backup_platform.dart';

class PlannerBackup {
  const PlannerBackup({
    required this.tasks,
    required this.progress,
    required this.extras,
  });

  final List<PlannerTask> tasks;
  final PlayerProgress progress;
  final PlannerExtras extras;
}

class BackupService {
  const BackupService();

  String encode(PlannerBackup backup) =>
      const JsonEncoder.withIndent('  ').convert({
        'format': 'weekly-planner-backup',
        'version': 2,
        'exportedAt': DateTime.now().toIso8601String(),
        'tasks': backup.tasks.map((task) => task.toJson()).toList(),
        'progress': backup.progress.toJson(),
        'extras': backup.extras.toJson(),
      });

  PlannerBackup decode(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<Object?, Object?> ||
        decoded['format'] != 'weekly-planner-backup') {
      throw const FormatException('Это не резервная копия планнера');
    }
    final tasks = (decoded['tasks'] as List<Object?>? ?? const <Object?>[])
        .whereType<Map<Object?, Object?>>()
        .map(
          (item) => PlannerTask.fromJson(
            item.map((key, value) => MapEntry(key.toString(), value)),
          ),
        )
        .toList();
    Map<String, Object?> map(Object? value) => value is Map<Object?, Object?>
        ? value.map((key, item) => MapEntry(key.toString(), item))
        : <String, Object?>{};
    return PlannerBackup(
      tasks: tasks,
      progress: PlayerProgress.fromJson(map(decoded['progress'])),
      extras: PlannerExtras.fromJson(map(decoded['extras'])),
    );
  }

  Future<void> share(PlannerBackup backup) async {
    final stamp = DateTime.now().toIso8601String().substring(0, 10);
    await saveBackupText(encode(backup), fileName: 'moya_nedelya_$stamp.json');
  }

  Future<PlannerBackup?> pickAndRead() async {
    final source = await pickBackupText();
    return source == null ? null : decode(source);
  }
}
