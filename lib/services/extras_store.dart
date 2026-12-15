import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/planner_extras.dart';

abstract interface class ExtrasStore {
  Future<PlannerExtras?> load();
  Future<void> save(PlannerExtras extras);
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

class MemoryExtrasStore implements ExtrasStore {
  MemoryExtrasStore([this.extras]);
  PlannerExtras? extras;

  @override
  Future<PlannerExtras?> load() async => extras;

  @override
  Future<void> save(PlannerExtras value) async => extras = value;
}
