import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/player_progress.dart';

abstract interface class ProgressStore {
  Future<PlayerProgress?> load();

  Future<void> save(PlayerProgress progress);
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

class MemoryProgressStore implements ProgressStore {
  MemoryProgressStore([this.progress]);

  PlayerProgress? progress;

  @override
  Future<PlayerProgress?> load() async => progress;

  @override
  Future<void> save(PlayerProgress value) async => progress = value;
}
