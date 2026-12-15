enum TaskPriority { unimportant, medium, important, critical }

extension TaskPriorityData on TaskPriority {
  String get label => switch (this) {
    TaskPriority.unimportant => 'Неважно',
    TaskPriority.medium => 'Средний',
    TaskPriority.important => 'Важно',
    TaskPriority.critical => 'Критичный',
  };

  int? get maxForwardMoveDays => switch (this) {
    TaskPriority.critical => 1,
    TaskPriority.important => 2,
    TaskPriority.medium || TaskPriority.unimportant => null,
  };

  int get completionReward => switch (this) {
    TaskPriority.critical => 10,
    TaskPriority.important => 8,
    TaskPriority.medium => 6,
    TaskPriority.unimportant => 4,
  };

  int get movePenalty => switch (this) {
    TaskPriority.critical => 2,
    TaskPriority.important || TaskPriority.medium => 1,
    TaskPriority.unimportant => 0,
  };
}

bool isTaskMoveAllowed(
  TaskPriority priority,
  DateTime currentDay,
  DateTime targetDay,
) {
  final limit = priority.maxForwardMoveDays;
  if (limit == null) return true;
  final current = DateTime(currentDay.year, currentDay.month, currentDay.day);
  final target = DateTime(targetDay.year, targetDay.month, targetDay.day);
  return !target.isAfter(current.add(Duration(days: limit)));
}

enum RecurrencePattern { daily, weekly, weekdays, custom }

extension RecurrencePatternData on RecurrencePattern {
  String get label => switch (this) {
    RecurrencePattern.daily => 'Ежедневно',
    RecurrencePattern.weekly => 'Еженедельно',
    RecurrencePattern.weekdays => 'По будням',
    RecurrencePattern.custom => 'Свои дни',
  };
}

class TaskRecurrence {
  const TaskRecurrence({required this.pattern, this.weekdays = const <int>[]});

  final RecurrencePattern pattern;
  final List<int> weekdays;

  Map<String, Object?> toJson() => <String, Object?>{
    'pattern': pattern.name,
    'weekdays': weekdays,
  };

  factory TaskRecurrence.fromJson(Map<String, Object?> json) {
    return TaskRecurrence(
      pattern: RecurrencePattern.values.firstWhere(
        (value) => value.name == json['pattern'],
        orElse: () => RecurrencePattern.weekly,
      ),
      weekdays:
          (json['weekdays'] as List<Object?>? ?? const <Object?>[])
              .whereType<num>()
              .map((value) => value.toInt())
              .where((value) => value >= 1 && value <= 7)
              .toSet()
              .toList()
            ..sort(),
    );
  }
}

DateTime nextRecurrenceDate(DateTime current, TaskRecurrence recurrence) {
  DateTime dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
  switch (recurrence.pattern) {
    case RecurrencePattern.daily:
      return dateOnly(current.add(const Duration(days: 1)));
    case RecurrencePattern.weekly:
      return dateOnly(current.add(const Duration(days: 7)));
    case RecurrencePattern.weekdays:
      var next = dateOnly(current.add(const Duration(days: 1)));
      while (next.weekday > DateTime.friday) {
        next = next.add(const Duration(days: 1));
      }
      return next;
    case RecurrencePattern.custom:
      final weekdays = recurrence.weekdays.toSet();
      if (weekdays.isEmpty) {
        return dateOnly(current.add(const Duration(days: 7)));
      }
      var next = dateOnly(current.add(const Duration(days: 1)));
      while (!weekdays.contains(next.weekday)) {
        next = next.add(const Duration(days: 1));
      }
      return next;
  }
}

class PlannerSubtask {
  const PlannerSubtask({
    required this.id,
    required this.title,
    this.isCompleted = false,
  });

  final String id;
  final String title;
  final bool isCompleted;

  PlannerSubtask copyWith({String? title, bool? isCompleted}) => PlannerSubtask(
    id: id,
    title: title ?? this.title,
    isCompleted: isCompleted ?? this.isCompleted,
  );

  Map<String, Object> toJson() => <String, Object>{
    'id': id,
    'title': title,
    'isCompleted': isCompleted,
  };

  factory PlannerSubtask.fromJson(Map<String, Object?> json) => PlannerSubtask(
    id: json['id'] as String? ?? '',
    title: json['title'] as String? ?? '',
    isCompleted: json['isCompleted'] as bool? ?? false,
  );
}

class PlannerTask {
  const PlannerTask({
    required this.id,
    required this.notificationId,
    required this.title,
    required this.priority,
    required this.createdAt,
    this.description = '',
    this.scheduledDay,
    this.reminderAt,
    this.isCompleted = false,
    this.rewardClaimed = false,
    this.subtasks = const <PlannerSubtask>[],
    this.recurrence,
    this.nextOccurrenceCreated = false,
    this.completedAt,
    this.focusMinutes = 0,
    this.tagId,
  });

  final String id;
  final int notificationId;
  final String title;
  final String description;
  final TaskPriority priority;
  final DateTime createdAt;
  final DateTime? scheduledDay;
  final DateTime? reminderAt;
  final bool isCompleted;
  final bool rewardClaimed;
  final List<PlannerSubtask> subtasks;
  final TaskRecurrence? recurrence;
  final bool nextOccurrenceCreated;
  final DateTime? completedAt;
  final int focusMinutes;
  final String? tagId;

  PlannerTask copyWith({
    String? title,
    String? description,
    TaskPriority? priority,
    Object? scheduledDay = _notSet,
    Object? reminderAt = _notSet,
    bool? isCompleted,
    bool? rewardClaimed,
    List<PlannerSubtask>? subtasks,
    Object? recurrence = _notSet,
    bool? nextOccurrenceCreated,
    Object? completedAt = _notSet,
    int? focusMinutes,
    Object? tagId = _notSet,
  }) {
    return PlannerTask(
      id: id,
      notificationId: notificationId,
      title: title ?? this.title,
      description: description ?? this.description,
      priority: priority ?? this.priority,
      createdAt: createdAt,
      scheduledDay: identical(scheduledDay, _notSet)
          ? this.scheduledDay
          : scheduledDay as DateTime?,
      reminderAt: identical(reminderAt, _notSet)
          ? this.reminderAt
          : reminderAt as DateTime?,
      isCompleted: isCompleted ?? this.isCompleted,
      rewardClaimed: rewardClaimed ?? this.rewardClaimed,
      subtasks: subtasks ?? this.subtasks,
      recurrence: identical(recurrence, _notSet)
          ? this.recurrence
          : recurrence as TaskRecurrence?,
      nextOccurrenceCreated:
          nextOccurrenceCreated ?? this.nextOccurrenceCreated,
      completedAt: identical(completedAt, _notSet)
          ? this.completedAt
          : completedAt as DateTime?,
      focusMinutes: focusMinutes ?? this.focusMinutes,
      tagId: identical(tagId, _notSet) ? this.tagId : tagId as String?,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'notificationId': notificationId,
    'title': title,
    'description': description,
    'priority': priority.name,
    'createdAt': createdAt.toIso8601String(),
    'scheduledDay': scheduledDay?.toIso8601String(),
    'reminderAt': reminderAt?.toIso8601String(),
    'isCompleted': isCompleted,
    'rewardClaimed': rewardClaimed,
    'subtasks': subtasks.map((subtask) => subtask.toJson()).toList(),
    'recurrence': recurrence?.toJson(),
    'nextOccurrenceCreated': nextOccurrenceCreated,
    'completedAt': completedAt?.toIso8601String(),
    'focusMinutes': focusMinutes,
    'tagId': tagId,
  };

  factory PlannerTask.fromJson(Map<String, Object?> json) {
    return PlannerTask(
      id: json['id']! as String,
      notificationId: (json['notificationId']! as num).toInt(),
      title: json['title']! as String,
      description: json['description'] as String? ?? '',
      priority: TaskPriority.values.firstWhere(
        (value) => value.name == json['priority'],
        orElse: () => TaskPriority.medium,
      ),
      createdAt: DateTime.parse(json['createdAt']! as String),
      scheduledDay: _dateFromJson(json['scheduledDay']),
      reminderAt: _dateFromJson(json['reminderAt']),
      isCompleted: json['isCompleted'] as bool? ?? false,
      rewardClaimed: json['rewardClaimed'] as bool? ?? false,
      subtasks: (json['subtasks'] as List<Object?>? ?? const <Object?>[])
          .whereType<Map<Object?, Object?>>()
          .map(
            (value) => PlannerSubtask.fromJson(
              value.map((key, item) => MapEntry(key.toString(), item)),
            ),
          )
          .where((subtask) => subtask.title.trim().isNotEmpty)
          .toList(),
      recurrence: json['recurrence'] is Map<Object?, Object?>
          ? TaskRecurrence.fromJson(
              (json['recurrence']! as Map<Object?, Object?>).map(
                (key, value) => MapEntry(key.toString(), value),
              ),
            )
          : null,
      nextOccurrenceCreated: json['nextOccurrenceCreated'] as bool? ?? false,
      completedAt: _dateFromJson(json['completedAt']),
      focusMinutes: (json['focusMinutes'] as num?)?.toInt() ?? 0,
      tagId: json['tagId'] as String?,
    );
  }

  static DateTime? _dateFromJson(Object? value) {
    return value is String ? DateTime.tryParse(value) : null;
  }
}

const Object _notSet = Object();

String? validateDayCapacity({
  required Iterable<PlannerTask> tasks,
  required DateTime? day,
  required TaskPriority priority,
  String? excludeTaskId,
}) {
  if (day == null) return null;
  final dayTasks = tasks.where((task) {
    final scheduled = task.scheduledDay;
    return task.id != excludeTaskId &&
        scheduled != null &&
        scheduled.year == day.year &&
        scheduled.month == day.month &&
        scheduled.day == day.day;
  }).toList();
  if (dayTasks.length >= 5) {
    return 'На день можно запланировать не более 5 задач';
  }
  if (priority == TaskPriority.critical &&
      dayTasks.any((task) => task.priority == TaskPriority.critical)) {
    return 'На день можно запланировать только одну критичную задачу';
  }
  if (priority == TaskPriority.important &&
      dayTasks.any((task) => task.priority == TaskPriority.important)) {
    return 'На день можно запланировать только одну важную задачу';
  }
  return null;
}
