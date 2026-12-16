// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;

import '../models/planner_extras.dart';
import '../models/planner_task.dart';
import '../models/player_progress.dart';
import 'extras_store.dart';
import 'progress_store.dart';
import 'task_store.dart';

const _tasksKey = 'moya_nedelya.tasks.v2';
const _progressKey = 'moya_nedelya.progress.v2';
const _extrasKey = 'moya_nedelya.extras.v2';

class BrowserTaskStore implements TaskStore {
  Future<void> _writeQueue = Future<void>.value();

  @override
  Future<List<PlannerTask>> load() async {
    try {
      final source = html.window.localStorage[_tasksKey];
      if (source == null) return <PlannerTask>[];
      final decoded = jsonDecode(source);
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
      html.window.localStorage[_tasksKey] = contents;
    });
    return _writeQueue;
  }
}

class BrowserProgressStore implements ProgressStore {
  Future<void> _writeQueue = Future<void>.value();

  @override
  Future<PlayerProgress?> load() async {
    try {
      final source = html.window.localStorage[_progressKey];
      if (source == null) return null;
      final decoded = jsonDecode(source);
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
      html.window.localStorage[_progressKey] = contents;
    });
    return _writeQueue;
  }
}

class BrowserExtrasStore implements ExtrasStore {
  Future<void> _writeQueue = Future<void>.value();

  @override
  Future<PlannerExtras?> load() async {
    try {
      final source = html.window.localStorage[_extrasKey];
      if (source == null) return null;
      final decoded = jsonDecode(source);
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
      html.window.localStorage[_extrasKey] = contents;
    });
    return _writeQueue;
  }
}
