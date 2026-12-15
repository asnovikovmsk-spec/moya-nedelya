import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/planner_extras.dart';
import '../models/planner_task.dart';
import '../models/player_progress.dart';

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
    final directory = await getTemporaryDirectory();
    final stamp = DateTime.now().toIso8601String().substring(0, 10);
    final file = File(
      '${directory.path}${Platform.pathSeparator}moya_nedelya_$stamp.json',
    );
    await file.writeAsString(encode(backup), flush: true);
    await SharePlus.instance.share(
      ShareParams(
        files: <XFile>[XFile(file.path, mimeType: 'application/json')],
        subject: 'Резервная копия «Моя неделя»',
        text: 'Сохраните файл в облако или отправьте на другое устройство.',
      ),
    );
  }

  Future<PlannerBackup?> pickAndRead() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['json'],
      withData: false,
    );
    final path = result?.files.single.path;
    if (path == null) return null;
    return decode(await File(path).readAsString());
  }
}
