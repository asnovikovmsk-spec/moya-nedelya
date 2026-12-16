import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/planner_extras.dart';
import '../models/planner_task.dart';
import '../models/player_progress.dart';
import 'extras_store.dart';
import 'progress_store.dart';
import 'task_store.dart';

class FileTaskStore implements TaskStore {
  Future<void> _writeQueue = Future<void>.value();

  Future<File> _dataFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File('${directory.path}${Platform.pathSeparator}planner_tasks.json');
  }

  @override
  Future<List<PlannerTask>> load() async {
    try {
      final file = await _dataFile();
      if (!await file.exists()) return <PlannerTask>[];
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! List<Object?>) return <PlannerTask>[];
      return decoded
          .whereType<Map<Object?, Object?>>()
          .map(
            (value) => PlannerTask.fromJson(
              value.map((key, item) => MapEntry(key.toString(), item)),
            ),
          )
          .toList();
    } on Object {
      return <PlannerTask>[];
    }
  }

  @override
  Future<void> save(List<PlannerTask> tasks) {
    final contents = jsonEncode(tasks.map((task) => task.toJson()).toList());
    _writeQueue = _writeQueue.then((_) async {
      final file = await _dataFile();
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(contents, flush: true);
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
    });
    return _writeQueue;
  }
}

class FileProgressStore implements ProgressStore {
  Future<void> _writeQueue = Future<void>.value();

  Future<File> _dataFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File(
      '${directory.path}${Platform.pathSeparator}player_progress.json',
    );
  }

  @override
  Future<PlayerProgress?> load() async {
    try {
      final file = await _dataFile();
      if (!await file.exists()) return null;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<Object?, Object?>) return null;
      return PlayerProgress.fromJson(
        decoded.map((key, value) => MapEntry(key.toString(), value)),
      );
    } on Object {
      return null;
    }
  }

  @override
  Future<void> save(PlayerProgress progress) {
    final contents = jsonEncode(progress.toJson());
    _writeQueue = _writeQueue.then((_) async {
      final file = await _dataFile();
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(contents, flush: true);
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
    });
    return _writeQueue;
  }
}

class FileExtrasStore implements ExtrasStore {
  Future<void> _writeQueue = Future<void>.value();

  Future<File> _dataFile() async {
    final directory = await getApplicationDocumentsDirectory();
    return File(
      '${directory.path}${Platform.pathSeparator}planner_extras.json',
    );
  }

  @override
  Future<PlannerExtras?> load() async {
    try {
      final file = await _dataFile();
      if (!await file.exists()) return null;
      final decoded = jsonDecode(await file.readAsString());
      if (decoded is! Map<Object?, Object?>) return null;
      return PlannerExtras.fromJson(
        decoded.map((key, value) => MapEntry(key.toString(), value)),
      );
    } on Object {
      return null;
    }
  }

  @override
  Future<void> save(PlannerExtras extras) {
    final contents = jsonEncode(extras.toJson());
    _writeQueue = _writeQueue.then((_) async {
      final file = await _dataFile();
      final temporary = File('${file.path}.tmp');
      await temporary.writeAsString(contents, flush: true);
      if (await file.exists()) await file.delete();
      await temporary.rename(file.path);
    });
    return _writeQueue;
  }
}
