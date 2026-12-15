import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/planner_task.dart';

abstract interface class TaskStore {
  Future<List<PlannerTask>> load();

  Future<void> save(List<PlannerTask> tasks);
}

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
          .whereType<Map<String, Object?>>()
          .map(PlannerTask.fromJson)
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
