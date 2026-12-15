import '../models/planner_task.dart';

class ParsedQuickTask {
  const ParsedQuickTask({
    required this.title,
    required this.priority,
    this.scheduledDay,
    this.reminderAt,
  });

  final String title;
  final TaskPriority priority;
  final DateTime? scheduledDay;
  final DateTime? reminderAt;
}

ParsedQuickTask parseQuickTask(String input, {DateTime? now}) {
  final reference = now ?? DateTime.now();
  var working = input.trim();
  var lower = working.toLowerCase();
  var priority = TaskPriority.medium;

  final priorityPatterns = <(RegExp, TaskPriority)>[
    (
      RegExp(r'(критично|критичный|критическая)', caseSensitive: false),
      TaskPriority.critical,
    ),
    (
      RegExp(r'(неважно|неважный|неважная)', caseSensitive: false),
      TaskPriority.unimportant,
    ),
    (
      RegExp(r'(важно|важный|важная)', caseSensitive: false),
      TaskPriority.important,
    ),
    (
      RegExp(r'(средний|средняя|обычный|обычная)', caseSensitive: false),
      TaskPriority.medium,
    ),
  ];
  for (final (pattern, value) in priorityPatterns) {
    if (pattern.hasMatch(lower)) {
      priority = value;
      working = working.replaceAll(pattern, ' ');
      lower = working.toLowerCase();
      break;
    }
  }

  DateTime? day;
  final relativeDates = <String, int>{
    'послезавтра': 2,
    'завтра': 1,
    'сегодня': 0,
  };
  for (final entry in relativeDates.entries) {
    final pattern = RegExp(entry.key, caseSensitive: false);
    if (pattern.hasMatch(lower)) {
      day = DateTime(
        reference.year,
        reference.month,
        reference.day + entry.value,
      );
      working = working.replaceAll(pattern, ' ');
      lower = working.toLowerCase();
      break;
    }
  }

  if (day == null) {
    final datePattern = RegExp(r'\b(\d{1,2})[./](\d{1,2})(?:[./](\d{2,4}))?\b');
    final match = datePattern.firstMatch(lower);
    if (match != null) {
      var year = int.tryParse(match.group(3) ?? '') ?? reference.year;
      if (year < 100) year += 2000;
      final candidate = DateTime(
        year,
        int.parse(match.group(2)!),
        int.parse(match.group(1)!),
      );
      if (candidate.year == year &&
          candidate.month == int.parse(match.group(2)!) &&
          candidate.day == int.parse(match.group(1)!)) {
        day = candidate;
        working = working.replaceRange(match.start, match.end, ' ');
        lower = working.toLowerCase();
      }
    }
  }

  if (day == null) {
    const weekdayNames = <String, int>{
      'понедельник': DateTime.monday,
      'вторник': DateTime.tuesday,
      'среду': DateTime.wednesday,
      'среда': DateTime.wednesday,
      'четверг': DateTime.thursday,
      'пятницу': DateTime.friday,
      'пятница': DateTime.friday,
      'субботу': DateTime.saturday,
      'суббота': DateTime.saturday,
      'воскресенье': DateTime.sunday,
    };
    for (final entry in weekdayNames.entries) {
      final pattern = RegExp('(?:в\\s+)?${entry.key}', caseSensitive: false);
      if (!pattern.hasMatch(lower)) continue;
      var delta = (entry.value - reference.weekday) % 7;
      if (delta == 0) delta = 7;
      day = DateTime(reference.year, reference.month, reference.day + delta);
      working = working.replaceAll(pattern, ' ');
      lower = working.toLowerCase();
      break;
    }
  }

  DateTime? reminder;
  final timePattern = RegExp(
    r'(?:в\s*)?([01]?\d|2[0-3])[:.]([0-5]\d)',
    caseSensitive: false,
  );
  final timeMatch = timePattern.firstMatch(lower);
  if (timeMatch != null) {
    day ??= DateTime(reference.year, reference.month, reference.day);
    reminder = DateTime(
      day.year,
      day.month,
      day.day,
      int.parse(timeMatch.group(1)!),
      int.parse(timeMatch.group(2)!),
    );
    if (!reminder.isAfter(reference) &&
        day.year == reference.year &&
        day.month == reference.month &&
        day.day == reference.day) {
      day = day.add(const Duration(days: 1));
      reminder = reminder.add(const Duration(days: 1));
    }
    working = working.replaceRange(timeMatch.start, timeMatch.end, ' ');
  }

  final title = working.replaceAll(RegExp(r'\s+'), ' ').trim();
  return ParsedQuickTask(
    title: title.isEmpty ? input.trim() : title,
    priority: priority,
    scheduledDay: day,
    reminderAt: reminder,
  );
}
