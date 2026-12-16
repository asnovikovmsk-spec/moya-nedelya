import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../design/planner_design.dart';
import '../design/planner_glyphs.dart';
import '../models/planner_task.dart';
import '../models/player_progress.dart';
import '../models/planner_extras.dart';
import 'focus_mode_screen.dart';
import '../services/progress_store.dart';
import '../services/pwa_install_service.dart';
import '../services/reminder_service.dart';
import '../services/task_store.dart';
import '../services/extras_store.dart';
import '../services/backup_service.dart';
import '../services/cloud_sync_service.dart';
import '../services/widget_sync_service.dart';
import '../widgets/task_editor_sheet.dart';
import '../widgets/task_visuals.dart';
import '../widgets/achievements_sheet.dart';
import '../widgets/planner_guide_sheet.dart';
import '../widgets/planner_features_sheet.dart';
import '../widgets/tag_visuals.dart';
import '../widgets/reward_shop_sheet.dart';
import '../widgets/cloud_sync_sheet.dart';

enum _PlannerView { week, month }

class WeeklyPlannerScreen extends StatefulWidget {
  const WeeklyPlannerScreen({
    super.key,
    required this.initialTasks,
    required this.initialProgress,
    required this.store,
    required this.progressStore,
    required this.reminders,
    required this.initialExtras,
    required this.extrasStore,
    required this.widgetSync,
    required this.cloudSync,
    required this.onThemeChanged,
  });

  final List<PlannerTask> initialTasks;
  final PlayerProgress initialProgress;
  final TaskStore store;
  final ProgressStore progressStore;
  final ReminderScheduler reminders;
  final PlannerExtras initialExtras;
  final ExtrasStore extrasStore;
  final WidgetSyncService widgetSync;
  final CloudSyncService cloudSync;
  final ValueChanged<bool> onThemeChanged;

  @override
  State<WeeklyPlannerScreen> createState() => _WeeklyPlannerScreenState();
}

class _WeeklyPlannerScreenState extends State<WeeklyPlannerScreen> {
  late List<PlannerTask> _tasks;
  late PlayerProgress _progress;
  late PlannerExtras _extras;
  late DateTime _weekStart;
  late DateTime _monthStart;
  DateTime? _pinnedDate;
  Timer? _dayChangeTimer;
  Timer? _cloudPushTimer;
  StreamSubscription<PlannerBackup>? _remoteBackupSubscription;
  StreamSubscription<CloudAuthSnapshot>? _authSubscription;
  bool _backlogExpanded = true;
  _PlannerView _view = _PlannerView.week;
  String? _tagFilterId;

  @override
  void initState() {
    super.initState();
    _tasks = List<PlannerTask>.of(widget.initialTasks);
    _progress = widget.initialProgress;
    _extras = widget.initialExtras;
    _weekStart = _startOfWeek(DateTime.now());
    _monthStart = DateTime(DateTime.now().year, DateTime.now().month);
    _scheduleDayRefresh();
    widget.widgetSync.setQuickAddHandler(() async {
      if (mounted) await _quickAdd();
    });
    unawaited(widget.widgetSync.sync(_tasks));
    _remoteBackupSubscription = widget.cloudSync.remoteBackups.listen(
      _applyCloudBackup,
    );
    _authSubscription = widget.cloudSync.authChanges.listen((auth) {
      if (auth.signedIn && mounted) unawaited(_syncNow());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (await widget.widgetSync.consumeQuickAddLaunch() && mounted) {
        await _quickAdd();
      }
      if (mounted && shouldShowPwaInstallHint()) {
        await _showPwaInstallHint();
      }
    });
  }

  @override
  void dispose() {
    _dayChangeTimer?.cancel();
    _cloudPushTimer?.cancel();
    _remoteBackupSubscription?.cancel();
    _authSubscription?.cancel();
    widget.widgetSync.setQuickAddHandler(null);
    super.dispose();
  }

  void _scheduleDayRefresh() {
    _dayChangeTimer?.cancel();
    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _dayChangeTimer = Timer(tomorrow.difference(now), () {
      if (!mounted) return;
      final previousDay = DateTime.now().subtract(const Duration(seconds: 1));
      final wasFollowingToday =
          (_view == _PlannerView.week ? _weekDays : _monthDays).any(
            (day) => _sameDay(day, previousDay),
          );
      setState(() {
        _pinnedDate = null;
        if (wasFollowingToday) {
          _weekStart = _startOfWeek(DateTime.now());
          _monthStart = DateTime(DateTime.now().year, DateTime.now().month);
        }
      });
      _scheduleDayRefresh();
    });
  }

  Future<void> _showPwaInstallHint() async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 66,
              height: 66,
              decoration: BoxDecoration(
                color: context.planner.sageSoft,
                borderRadius: BorderRadius.circular(22),
              ),
              child: Icon(
                Icons.install_mobile_rounded,
                color: context.planner.sage,
                size: 32,
              ),
            ),
            const SizedBox(height: 15),
            Text(
              'Установите «Мою неделю»',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            Text(
              'В Safari нажмите «Поделиться», затем «На экран Домой». Планнер будет открываться как отдельное приложение и работать без интернета.',
              textAlign: TextAlign.center,
              style: TextStyle(color: context.planner.inkMuted, height: 1.4),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.ios_share_rounded),
                label: const Text('Понятно'),
              ),
            ),
          ],
        ),
      ),
    );
    markPwaInstallHintSeen();
  }

  List<DateTime> get _weekDays => List<DateTime>.generate(
    7,
    (index) => _weekStart.add(Duration(days: index)),
  );

  List<DateTime> get _monthDays => List<DateTime>.generate(
    DateTime(_monthStart.year, _monthStart.month + 1, 0).day,
    (index) => _monthStart.add(Duration(days: index)),
  );

  List<DateTime> get _visibleDays {
    final days = List<DateTime>.of(
      _view == _PlannerView.week ? _weekDays : _monthDays,
    );
    final today = _dateOnly(DateTime.now());
    final containsToday = days.any((day) => _sameDay(day, today));
    final anchor = containsToday
        ? today
        : _pinnedDate != null && days.any((day) => _sameDay(day, _pinnedDate!))
        ? _dateOnly(_pinnedDate!)
        : null;
    if (anchor == null) return days;
    days.sort((a, b) {
      int group(DateTime day) {
        if (_sameDay(day, anchor)) return 0;
        return day.isAfter(anchor) ? 1 : 2;
      }

      final byGroup = group(a).compareTo(group(b));
      return byGroup != 0 ? byGroup : a.compareTo(b);
    });
    return days;
  }

  List<PlannerTask> get _backlog {
    final tasks = _tasks
        .where((task) => task.scheduledDay == null && _matchesTag(task))
        .toList();
    tasks.sort(_compareTasks);
    return tasks;
  }

  List<PlannerTask> _tasksForDay(DateTime day) {
    final tasks = _tasks
        .where(
          (task) =>
              task.scheduledDay != null &&
              _sameDay(task.scheduledDay!, day) &&
              _matchesTag(task),
        )
        .toList();
    tasks.sort(_compareTasks);
    return tasks;
  }

  bool _matchesTag(PlannerTask task) =>
      _tagFilterId == null || task.tagId == _tagFilterId;

  TaskTag? _tagFor(PlannerTask task) {
    for (final tag in _extras.tags) {
      if (tag.id == task.tagId) return tag;
    }
    return null;
  }

  int _compareTasks(PlannerTask a, PlannerTask b) {
    if (a.isCompleted != b.isCompleted) return a.isCompleted ? 1 : -1;
    final priority = b.priority.index.compareTo(a.priority.index);
    if (priority != 0) return priority;
    final aTime = a.reminderAt;
    final bTime = b.reminderAt;
    if (aTime != null && bTime != null) return aTime.compareTo(bTime);
    if (aTime != null) return -1;
    if (bTime != null) return 1;
    return a.createdAt.compareTo(b.createdAt);
  }

  Future<void> _addTask({DateTime? initialDay}) async {
    final result = await showTaskEditor(
      context,
      initialDay: initialDay,
      validateSchedule: (priority, day) => _dayCapacityError(day, priority),
      tags: _extras.tags,
    );
    final draft = result?.draft;
    if (draft == null || !mounted) return;
    final now = DateTime.now();
    final task = PlannerTask(
      id: now.microsecondsSinceEpoch.toString(),
      notificationId: now.microsecondsSinceEpoch.remainder(2147483647),
      title: draft.title,
      description: draft.description,
      priority: draft.priority,
      createdAt: now,
      scheduledDay: draft.scheduledDay == null
          ? null
          : _dateOnly(draft.scheduledDay!),
      reminderAt: draft.reminderAt,
      subtasks: draft.subtasks,
      recurrence: draft.recurrence,
      tagId: draft.tagId,
    );
    setState(() => _tasks.add(task));
    unawaited(_persistTasks());
    await _scheduleIfNeeded(task);
  }

  Future<void> _editTask(PlannerTask task) async {
    final result = await showTaskEditor(
      context,
      task: task,
      validateSchedule: (priority, day) =>
          _dayCapacityError(day, priority, excludeTaskId: task.id),
      tags: _extras.tags,
    );
    if (result == null || !mounted) return;
    if (result.delete) {
      await _deleteTask(task);
      return;
    }
    final draft = result.draft!;
    final updated = task.copyWith(
      title: draft.title,
      description: draft.description,
      priority: draft.priority,
      scheduledDay: draft.scheduledDay == null
          ? null
          : _dateOnly(draft.scheduledDay!),
      reminderAt: draft.reminderAt,
      subtasks: draft.subtasks,
      recurrence: draft.recurrence,
      tagId: draft.tagId,
    );
    if (task.scheduledDay != null &&
        updated.scheduledDay != null &&
        !isTaskMoveAllowed(
          task.priority,
          task.scheduledDay!,
          updated.scheduledDay!,
        )) {
      _showMoveRestriction(task.priority);
      return;
    }
    final wasMoved =
        task.scheduledDay != null &&
        !_sameNullableDay(task.scheduledDay, updated.scheduledDay);
    if (wasMoved && !await _confirmMove(task)) return;
    _replaceTask(updated);
    unawaited(_persistTasks());
    if (wasMoved) {
      await _recordMove(task.priority);
    }
    await widget.reminders.cancel(task.notificationId);
    await _scheduleIfNeeded(updated);
  }

  Future<void> _deleteTask(PlannerTask task) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить задачу?'),
        content: Text('«${task.title}» будет удалена безвозвратно.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Отмена'),
          ),
          FilledButton.tonal(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Удалить'),
          ),
        ],
      ),
    );
    if (shouldDelete != true || !mounted) return;
    setState(() => _tasks.removeWhere((item) => item.id == task.id));
    unawaited(_persistTasks());
    await widget.reminders.cancel(task.notificationId);
  }

  Future<void> _toggleTask(PlannerTask task, bool completed) async {
    var nextSubtasks = task.subtasks;
    if (completed && task.subtasks.any((item) => !item.isCompleted)) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Завершить весь чек-лист?'),
          content: const Text(
            'Некоторые пункты ещё не отмечены. Они будут завершены вместе с задачей.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Завершить'),
            ),
          ],
        ),
      );
      if (confirm != true || !mounted) return;
      nextSubtasks = task.subtasks
          .map((item) => item.copyWith(isCompleted: true))
          .toList();
    }
    final shouldReward = completed && !task.rewardClaimed;
    final previousProgress = _progress;
    final completedAt = shouldReward ? DateTime.now() : task.completedAt;
    var updated = task.copyWith(
      isCompleted: completed,
      rewardClaimed: task.rewardClaimed || shouldReward,
      subtasks: nextSubtasks,
      completedAt: completedAt,
    );
    PlannerTask? nextOccurrence;
    String? recurrenceCapacityError;
    if (completed && task.recurrence != null && !task.nextOccurrenceCreated) {
      nextOccurrence = _buildNextOccurrence(task);
      if (nextOccurrence != null && nextOccurrence.scheduledDay != null) {
        recurrenceCapacityError = _dayCapacityError(
          nextOccurrence.scheduledDay,
          nextOccurrence.priority,
        );
        if (recurrenceCapacityError != null) {
          nextOccurrence = nextOccurrence.copyWith(
            scheduledDay: null,
            reminderAt: null,
          );
        }
      }
      updated = updated.copyWith(nextOccurrenceCreated: true);
    }
    var nextProgress = shouldReward
        ? _progress.award(
            task.priority,
            completedAt: completedAt,
            completionMinutes: completedAt
                ?.difference(task.createdAt)
                .inMinutes,
          )
        : _progress;
    final index = _tasks.indexWhere((item) => item.id == task.id);
    if (index < 0) return;
    final nextTasks = List<PlannerTask>.of(_tasks)..[index] = updated;
    if (nextOccurrence != null) nextTasks.add(nextOccurrence);
    if (completed && task.scheduledDay != null) {
      final dayTasks = nextTasks.where(
        (item) =>
            item.scheduledDay != null &&
            _sameDay(item.scheduledDay!, task.scheduledDay!),
      );
      if (dayTasks.isNotEmpty && dayTasks.every((item) => item.isCompleted)) {
        nextProgress = nextProgress.recordProductiveDay(task.scheduledDay!);
      }
    }
    if (shouldReward) {
      final beforeAchievements = unlockedAchievementIds(previousProgress);
      final newlyUnlocked = unlockedAchievementIds(nextProgress)
          .difference(beforeAchievements);
      nextProgress = nextProgress
          .addUnreadAchievements(newlyUnlocked.length)
          .recordAchievementUnlocks(newlyUnlocked, at: completedAt);
    }
    setState(() {
      _tasks = nextTasks;
      _progress = nextProgress;
    });
    unawaited(_persistTasks());
    unawaited(_persistProgress());
    if (completed) {
      await widget.reminders.cancel(task.notificationId);
      if (nextOccurrence != null) await _scheduleIfNeeded(nextOccurrence);
    } else {
      await _scheduleIfNeeded(updated);
    }
    if (recurrenceCapacityError != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Следующее повторение добавлено в общий список: '
            '$recurrenceCapacityError',
          ),
        ),
      );
    }
    if (shouldReward && mounted) {
      await _showRewardResult(
        priority: task.priority,
        before: previousProgress,
        after: nextProgress,
      );
    }
  }

  PlannerTask? _buildNextOccurrence(PlannerTask task) {
    final recurrence = task.recurrence;
    final currentDay = task.scheduledDay;
    if (recurrence == null || currentDay == null) return null;
    final nextDay = nextRecurrenceDate(currentDay, recurrence);
    final now = DateTime.now();
    final reminderAt = task.reminderAt == null
        ? null
        : DateTime(
            nextDay.year,
            nextDay.month,
            nextDay.day,
            task.reminderAt!.hour,
            task.reminderAt!.minute,
          );
    return PlannerTask(
      id: now.microsecondsSinceEpoch.toString(),
      notificationId: now.microsecondsSinceEpoch.remainder(2147483647),
      title: task.title,
      description: task.description,
      priority: task.priority,
      createdAt: now,
      scheduledDay: nextDay,
      reminderAt: reminderAt,
      recurrence: recurrence,
      subtasks: task.subtasks
          .map(
            (item) => PlannerSubtask(
              id: '${now.microsecondsSinceEpoch}_${item.id}',
              title: item.title,
            ),
          )
          .toList(),
      tagId: task.tagId,
    );
  }

  Future<void> _quickAdd() async {
    final parsed = await showQuickAddSheet(context);
    if (parsed == null || !mounted) return;
    var day = parsed.scheduledDay;
    var reminder = parsed.reminderAt;
    final error = _dayCapacityError(day, parsed.priority);
    if (error != null) {
      day = null;
      reminder = null;
      _showCapacityError('$error. Задача добавлена в общий список.');
    }
    final now = DateTime.now();
    final task = PlannerTask(
      id: now.microsecondsSinceEpoch.toString(),
      notificationId: now.microsecondsSinceEpoch.remainder(2147483647),
      title: parsed.title,
      priority: parsed.priority,
      createdAt: now,
      scheduledDay: day == null ? null : _dateOnly(day),
      reminderAt: reminder,
    );
    setState(() => _tasks.add(task));
    await _persistTasks();
    await _scheduleIfNeeded(task);
  }

  Future<void> _openTemplates() async {
    final selection = await showTemplatePicker(context);
    if (selection == null || !mounted) return;
    final added = <PlannerTask>[];
    var sentToBacklog = 0;
    for (var index = 0; index < selection.template.tasks.length; index++) {
      final spec = selection.template.tasks[index];
      final day = _dateOnly(
        selection.startDay.add(Duration(days: spec.dayOffset)),
      );
      final error = validateDayCapacity(
        tasks: <PlannerTask>[..._tasks, ...added],
        day: day,
        priority: spec.priority,
      );
      final now = DateTime.now().add(Duration(microseconds: index));
      if (error != null) sentToBacklog++;
      added.add(
        PlannerTask(
          id: now.microsecondsSinceEpoch.toString(),
          notificationId: now.microsecondsSinceEpoch.remainder(2147483647),
          title: spec.title,
          priority: spec.priority,
          createdAt: now,
          scheduledDay: error == null ? day : null,
          tagId: _extras.tags.any((tag) => tag.id == spec.tagId)
              ? spec.tagId
              : null,
        ),
      );
    }
    setState(() => _tasks.addAll(added));
    await _persistTasks();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          sentToBacklog == 0
              ? 'Шаблон «${selection.template.title}» добавлен'
              : 'Шаблон добавлен. $sentToBacklog задач помещено в общий список из-за лимитов.',
        ),
      ),
    );
  }

  Future<void> _openTags() async {
    final tags = await showTagManager(context, _extras.tags, _tasks);
    if (tags == null || !mounted) return;
    setState(() {
      _extras = _extras.copyWith(tags: tags);
      if (_tagFilterId != null && !tags.any((tag) => tag.id == _tagFilterId)) {
        _tagFilterId = null;
      }
    });
    await _persistExtras();
  }

  Future<void> _openRewardShop() async {
    final result = await showModernRewardShop(
      context,
      _progress.rewardBalance,
      _extras,
    );
    if (result == null || !mounted) return;
    setState(() {
      _extras = result.extras;
      _progress = _progress.spendPoints(result.spent);
    });
    await Future.wait(<Future<void>>[_persistExtras(), _persistProgress()]);
  }

  Future<void> _toggleTheme(bool darkMode) async {
    setState(() => _extras = _extras.copyWith(darkMode: darkMode));
    widget.onThemeChanged(darkMode);
    await _persistExtras();
  }

  PlannerBackup get _currentBackup => PlannerBackup(
    tasks: List<PlannerTask>.of(_tasks),
    progress: _progress,
    extras: _extras,
  );

  void _queueCloudSync() {
    if (!widget.cloudSync.signedIn) return;
    _cloudPushTimer?.cancel();
    _cloudPushTimer = Timer(const Duration(milliseconds: 650), () {
      unawaited(widget.cloudSync.push(_currentBackup));
    });
  }

  Future<void> _syncNow() async {
    if (!widget.cloudSync.signedIn) return;
    final remote = await widget.cloudSync.pull();
    if (!mounted) return;
    if (remote == null) {
      await widget.cloudSync.push(_currentBackup);
      return;
    }
    await _applyCloudBackup(remote);
  }

  Future<void> _applyCloudBackup(PlannerBackup backup) async {
    if (!mounted) return;
    for (final task in _tasks) {
      await widget.reminders.cancel(task.notificationId);
    }
    if (!mounted) return;
    setState(() {
      _tasks = List<PlannerTask>.of(backup.tasks);
      _progress = backup.progress;
      _extras = backup.extras;
      _tagFilterId = null;
    });
    widget.onThemeChanged(backup.extras.darkMode);
    await Future.wait([
      widget.store.save(_tasks),
      widget.progressStore.save(_progress),
      widget.extrasStore.save(_extras),
      widget.widgetSync.sync(_tasks),
    ]);
    for (final task in _tasks) {
      await _scheduleIfNeeded(task);
    }
  }

  Future<void> _exportBackup() async {
    try {
      await const BackupService().share(
        PlannerBackup(tasks: _tasks, progress: _progress, extras: _extras),
      );
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось создать резервную копию')),
        );
      }
    }
  }

  Future<void> _importBackup() async {
    try {
      final backup = await const BackupService().pickAndRead();
      if (backup == null || !mounted) return;
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Восстановить данные?'),
          content: Text(
            'Текущие данные будут заменены. В копии: ${backup.tasks.length} задач.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Восстановить'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
      for (final task in _tasks) {
        await widget.reminders.cancel(task.notificationId);
      }
      setState(() {
        _tasks = backup.tasks;
        _progress = backup.progress;
        _extras = backup.extras;
        _tagFilterId = null;
      });
      widget.onThemeChanged(backup.extras.darkMode);
      await Future.wait(<Future<void>>[
        _persistTasks(),
        _persistProgress(),
        _persistExtras(),
      ]);
      for (final task in _tasks) {
        await _scheduleIfNeeded(task);
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Резервная копия восстановлена')),
        );
      }
    } on FormatException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Не удалось прочитать файл копии')),
        );
      }
    }
  }

  Future<void> _moveToDay(String taskId, DateTime day) async {
    final task = _taskById(taskId);
    if (task == null ||
        (task.scheduledDay != null && _sameDay(task.scheduledDay!, day))) {
      return;
    }
    if (task.scheduledDay != null &&
        !isTaskMoveAllowed(task.priority, task.scheduledDay!, day)) {
      HapticFeedback.vibrate();
      _showMoveRestriction(task.priority);
      return;
    }
    final capacityError = _dayCapacityError(
      day,
      task.priority,
      excludeTaskId: task.id,
    );
    if (capacityError != null) {
      _showCapacityError(capacityError);
      return;
    }
    final isReschedule = task.scheduledDay != null;
    if (isReschedule && !await _confirmMove(task)) return;
    DateTime? reminderAt;
    if (task.reminderAt != null) {
      reminderAt = DateTime(
        day.year,
        day.month,
        day.day,
        task.reminderAt!.hour,
        task.reminderAt!.minute,
      );
    }
    final updated = task.copyWith(
      scheduledDay: _dateOnly(day),
      reminderAt: reminderAt,
    );
    _replaceTask(updated);
    unawaited(_persistTasks());
    if (isReschedule) await _recordMove(task.priority);
    HapticFeedback.selectionClick();
    await widget.reminders.cancel(task.notificationId);
    await _scheduleIfNeeded(updated);
  }

  Future<void> _moveToBacklog(String taskId) async {
    final task = _taskById(taskId);
    if (task == null || task.scheduledDay == null) return;
    if (!await _confirmMove(task)) return;
    final updated = task.copyWith(scheduledDay: null, reminderAt: null);
    _replaceTask(updated);
    unawaited(_persistTasks());
    await _recordMove(task.priority);
    HapticFeedback.selectionClick();
    await widget.reminders.cancel(task.notificationId);
  }

  void _replaceTask(PlannerTask task) {
    final index = _tasks.indexWhere((item) => item.id == task.id);
    if (index < 0) return;
    setState(() => _tasks[index] = task);
  }

  PlannerTask? _taskById(String id) {
    for (final task in _tasks) {
      if (task.id == id) return task;
    }
    return null;
  }

  String? _dayCapacityError(
    DateTime? day,
    TaskPriority priority, {
    String? excludeTaskId,
  }) {
    return validateDayCapacity(
      tasks: _tasks,
      day: day,
      priority: priority,
      excludeTaskId: excludeTaskId,
    );
  }

  void _showCapacityError(String message) {
    HapticFeedback.vibrate();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.event_busy_rounded, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }

  Future<bool> _confirmMove(PlannerTask task) async {
    final penalty = task.priority.movePenalty;
    if (penalty == 0) return true;
    final balanceAfter = (_progress.points - penalty).clamp(0, 1 << 31);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            color: task.priority.color.withValues(alpha: 0.13),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.swap_horiz_rounded,
            color: task.priority.color,
            size: 31,
          ),
        ),
        title: const Text('Перенести задачу?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'За перенос задачи с приоритетом «${task.priority.label}» '
              'спишется $penalty ${_pointWord(penalty)}.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.stars_rounded, color: Color(0xFFE6A52D)),
                  const SizedBox(width: 8),
                  Text(
                    '${_progress.points} → $balanceAfter',
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Не переносить'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Перенести'),
          ),
        ],
      ),
    );
    return confirmed == true;
  }

  Future<void> _recordMove(TaskPriority priority) async {
    final before = _progress;
    final beforeAchievements = unlockedAchievementIds(before);
    var after = before.penalizeMove(priority);
    final newlyUnlocked = unlockedAchievementIds(after)
        .difference(beforeAchievements);
    after = after
        .addUnreadAchievements(newlyUnlocked.length)
        .recordAchievementUnlocks(newlyUnlocked);
    setState(() => _progress = after);
    await _persistProgress();
    if (!mounted) return;
    final unlocked = achievementsFor(after)
        .where(
          (achievement) =>
              achievement.unlocked &&
              !beforeAchievements.contains(achievement.id),
        )
        .toList();
    if (unlocked.isNotEmpty) {
      await _showCelebration(
        title: 'Новое достижение!',
        pointsText: priority.movePenalty == 0
            ? 'Перенос учтён'
            : '−${priority.movePenalty} ${_pointWord(priority.movePenalty)}',
        achievements: unlocked,
      );
    } else if (priority.movePenalty > 0) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '−${priority.movePenalty} ${_pointWord(priority.movePenalty)} · '
              'Баланс: ${after.points}',
            ),
          ),
        );
    }
  }

  Future<void> _openAchievements() async {
    if (_progress.unreadAchievements > 0) {
      setState(() => _progress = _progress.markAchievementsSeen());
      unawaited(_persistProgress());
    }
    await showAchievementsSheet(context, _progress, _tasks);
  }

  Future<void> _startFocus(PlannerTask task) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (context) => FocusModeScreen(
          task: task,
          onSessionFinished: (minutes) => _recordFocusSession(task, minutes),
        ),
      ),
    );
  }

  Future<void> _recordFocusSession(PlannerTask task, int minutes) async {
    final index = _tasks.indexWhere((item) => item.id == task.id);
    if (index < 0) return;
    final before = _progress;
    var after = before.recordFocusSession(minutes);
    final newlyUnlocked = unlockedAchievementIds(after)
        .difference(unlockedAchievementIds(before));
    after = after
        .addUnreadAchievements(newlyUnlocked.length)
        .recordAchievementUnlocks(newlyUnlocked);
    setState(() {
      _tasks[index] = _tasks[index].copyWith(
        focusMinutes: _tasks[index].focusMinutes + minutes,
      );
      _progress = after;
    });
    await Future.wait([_persistTasks(), _persistProgress()]);
  }

  Future<void> _showRewardResult({
    required TaskPriority priority,
    required PlayerProgress before,
    required PlayerProgress after,
  }) async {
    final beforeLevel = levelStatusFor(before.points).level;
    final afterLevel = levelStatusFor(after.points).level;
    final beforeAchievements = unlockedAchievementIds(before);
    final unlocked = achievementsFor(after)
        .where(
          (achievement) =>
              achievement.unlocked &&
              !beforeAchievements.contains(achievement.id),
        )
        .toList();
    if (afterLevel > beforeLevel || unlocked.isNotEmpty) {
      await _showCelebration(
        title: afterLevel > beforeLevel
            ? 'Новый уровень: $afterLevel!'
            : 'Новое достижение!',
        pointsText:
            '+${priority.completionReward} ${_pointWord(priority.completionReward)}',
        achievements: unlocked,
      );
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.stars_rounded, color: Color(0xFFFFD86B)),
              const SizedBox(width: 9),
              Text(
                '+${priority.completionReward} '
                '${_pointWord(priority.completionReward)} · Баланс: ${after.points}',
              ),
            ],
          ),
        ),
      );
  }

  Future<void> _showCelebration({
    required String title,
    required String pointsText,
    required List<AchievementViewData> achievements,
  }) {
    return showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.72, end: 1),
          duration: const Duration(milliseconds: 520),
          curve: Curves.elasticOut,
          builder: (context, value, child) => Transform.scale(
            scale: value,
            child: Opacity(opacity: value.clamp(0, 1), child: child),
          ),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x331C1830),
                  blurRadius: 30,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Color(0xFFFFC857), Color(0xFFF08A4B)],
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.emoji_events_rounded,
                    color: Colors.white,
                    size: 42,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 5),
                Text(
                  pointsText,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
                for (final achievement in achievements) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: achievement.color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Icon(achievement.icon, color: achievement.color),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            achievement.title,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Продолжить'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _persistTasks() async {
    try {
      await widget.store.save(List<PlannerTask>.of(_tasks));
      await widget.widgetSync.sync(_tasks);
      _queueCloudSync();
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось сохранить изменения')),
      );
    }
  }

  Future<void> _persistExtras() async {
    try {
      await widget.extrasStore.save(_extras);
      _queueCloudSync();
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось сохранить настройки')),
      );
    }
  }

  Future<void> _persistProgress() async {
    try {
      await widget.progressStore.save(_progress);
      _queueCloudSync();
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось сохранить прогресс')),
      );
    }
  }

  Future<void> _scheduleIfNeeded(PlannerTask task) async {
    if (task.reminderAt == null || task.isCompleted) return;
    try {
      final scheduled = await widget.reminders.schedule(task);
      if (!scheduled && mounted && task.reminderAt!.isAfter(DateTime.now())) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Задача сохранена. Разрешите уведомления в настройках телефона.',
            ),
          ),
        );
      }
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Не удалось создать напоминание')),
      );
    }
  }

  void _changeWeek(int weeks) {
    setState(() {
      _pinnedDate = null;
      _weekStart = _weekStart.add(Duration(days: weeks * 7));
      _monthStart = DateTime(_weekStart.year, _weekStart.month);
    });
  }

  void _changeMonth(int months) {
    setState(() {
      _pinnedDate = null;
      _monthStart = DateTime(_monthStart.year, _monthStart.month + months);
      _weekStart = _startOfWeek(_monthStart);
    });
  }

  void _changeView(_PlannerView view) {
    setState(() {
      _pinnedDate = null;
      _view = view;
      if (view == _PlannerView.month) {
        final middleOfWeek = _weekStart.add(const Duration(days: 3));
        _monthStart = DateTime(middleOfWeek.year, middleOfWeek.month);
      } else {
        _weekStart = _startOfWeek(_monthStart);
      }
    });
  }

  Future<void> _jumpToDate() async {
    final initial =
        _pinnedDate ?? (_view == _PlannerView.week ? _weekStart : _monthStart);
    final selected = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(DateTime.now().year + 10, 12, 31),
      helpText: 'Перейти к дате',
      cancelText: 'Отмена',
      confirmText: 'Перейти',
    );
    if (selected == null || !mounted) return;
    setState(() {
      _pinnedDate = _dateOnly(selected);
      _weekStart = _startOfWeek(selected);
      _monthStart = DateTime(selected.year, selected.month);
    });
  }

  void _showMoveRestriction(TaskPriority priority) {
    final message = priority == TaskPriority.critical
        ? 'Критичную задачу можно перенести вперёд максимум на 1 день'
        : 'Важную задачу можно перенести вперёд максимум на 2 дня';
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(priority.icon, color: Colors.white),
              const SizedBox(width: 10),
              Expanded(child: Text(message)),
            ],
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final visibleDays = _visibleDays;
    final periodTasks = visibleDays.expand(_tasksForDay).toList();
    final completed = periodTasks.where((task) => task.isCompleted).length;
    const drawerHeaderStart = Color(0xFF20291F);
    const drawerHeaderEnd = Color(0xFF4A5E45);
    const drawerHeaderText = Color(0xFFFFFCF4);
    const drawerHeaderMuted = Color(0xFFE2E9DD);

    return Scaffold(
      drawerEdgeDragWidth: 42,
      drawer: Drawer(
        width: MediaQuery.sizeOf(context).width.clamp(280, 368).toDouble(),
        backgroundColor: context.planner.surface,
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.horizontal(right: Radius.circular(34)),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(22, 22, 22, 24),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [drawerHeaderStart, drawerHeaderEnd],
                  ),
                  borderRadius: const BorderRadius.only(
                    bottomRight: Radius.circular(38),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const PlannerBrandMark(size: 48),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 7,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .12),
                            ),
                          ),
                          child: Text(
                            'УР. ${levelStatusFor(_progress.points).level}',
                            style: const TextStyle(
                              color: drawerHeaderText,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: .7,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    const Text(
                      'Моя неделя',
                      style: TextStyle(
                        color: drawerHeaderText,
                        fontSize: 29,
                        height: 1.05,
                        letterSpacing: -1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      'Пространство для спокойного фокуса',
                      style: const TextStyle(
                        color: drawerHeaderMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(12, 14, 12, 18),
                  children: [
                    _DrawerTile(
                      icon: Icons.dashboard_customize_rounded,
                      title: 'Шаблоны',
                      onTap: () {
                        Navigator.pop(context);
                        _openTemplates();
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.label_rounded,
                      title: 'Теги и направления',
                      onTap: () {
                        Navigator.pop(context);
                        _openTags();
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.redeem_rounded,
                      title: 'Магазин наград',
                      subtitle:
                          '${_extras.redemptions.where((item) => !item.used).length} доступно',
                      onTap: () {
                        Navigator.pop(context);
                        _openRewardShop();
                      },
                    ),
                    const SizedBox(height: 12),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: PlannerSurface(
                        padding: const EdgeInsets.fromLTRB(14, 8, 10, 8),
                        radius: 20,
                        color: context.planner.surfaceRaised,
                        child: Row(
                          children: [
                            Icon(
                              _extras.darkMode
                                  ? Icons.dark_mode_rounded
                                  : Icons.light_mode_rounded,
                              color: context.planner.sage,
                            ),
                            const SizedBox(width: 11),
                            const Expanded(
                              child: Text(
                                'Тёмная тема',
                                style: TextStyle(fontWeight: FontWeight.w800),
                              ),
                            ),
                            Switch(
                              value: _extras.darkMode,
                              onChanged: _toggleTheme,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Divider(height: 22),
                    Padding(
                      padding: EdgeInsets.fromLTRB(20, 4, 20, 6),
                      child: Text(
                        'ОБЛАКО И КОПИИ',
                        style: TextStyle(
                          fontSize: 11,
                          letterSpacing: .7,
                          fontWeight: FontWeight.w900,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                    _DrawerTile(
                      icon: widget.cloudSync.signedIn
                          ? Icons.cloud_done_rounded
                          : Icons.cloud_sync_rounded,
                      title: 'Синхронизация',
                      subtitle: widget.cloudSync.signedIn
                          ? widget.cloudSync.userEmail ?? 'Аккаунт подключён'
                          : 'iPhone, Android и браузер',
                      onTap: () {
                        Navigator.pop(context);
                        showCloudSyncSheet(
                          context,
                          service: widget.cloudSync,
                          onSyncNow: _syncNow,
                        );
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.cloud_upload_outlined,
                      title: 'Экспортировать JSON',
                      subtitle: 'Сохранить или отправить в облако',
                      onTap: () {
                        Navigator.pop(context);
                        _exportBackup();
                      },
                    ),
                    _DrawerTile(
                      icon: Icons.cloud_download_outlined,
                      title: 'Импортировать JSON',
                      subtitle: 'Восстановить на этом устройстве',
                      onTap: () {
                        Navigator.pop(context);
                        _importBackup();
                      },
                    ),
                    const Divider(height: 22),
                    _DrawerTile(
                      icon: Icons.help_outline_rounded,
                      title: 'Инструкция',
                      onTap: () {
                        Navigator.pop(context);
                        showPlannerGuide(context);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        toolbarHeight: 82,
        titleSpacing: 6,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Мой план',
              style: TextStyle(
                fontSize: 29,
                height: 1.05,
                fontWeight: FontWeight.w800,
                letterSpacing: -1,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              _headerDate(DateTime.now()),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                color: context.planner.inkMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        actions: [
          _HeaderActionButton(
            tooltip: 'Достижения и уровень',
            onPressed: _openAchievements,
            icon: Icons.emoji_events_rounded,
            badgeCount: _progress.unreadAchievements,
          ),
          const SizedBox(width: 8),
          _HeaderActionButton(
            tooltip: 'Перейти к дате',
            onPressed: _jumpToDate,
            icon: Icons.calendar_month_rounded,
          ),
          const SizedBox(width: 14),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(44),
          child: _PlayerLevelBar(progress: _progress, onTap: _openAchievements),
        ),
      ),
      body: PlannerAmbientBackground(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final backlogTasks = _backlog;
            final backlogOpen = _backlogExpanded && backlogTasks.isNotEmpty;
            final expandedHeight = (98 + backlogTasks.length * 70)
                .clamp(126, 310)
                .toDouble();
            final backlogHeight = backlogOpen ? expandedHeight : 96.0;
            final backlog = _BacklogPanel(
              tasks: backlogTasks,
              expanded: backlogOpen,
              onToggle: () =>
                  setState(() => _backlogExpanded = !_backlogExpanded),
              onAdd: () => _addTask(),
              onAccept: _moveToBacklog,
              taskBuilder: _buildDraggableTask,
            );
            final planner = Column(
              children: [
                if (DateTime.now().weekday == DateTime.sunday)
                  _WeeklySummaryCard(tasks: _tasks, progress: _progress),
                if (_extras.tags.isNotEmpty)
                  SizedBox(
                    height: 45,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.fromLTRB(14, 6, 14, 4),
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: PlannerChoicePill(
                            label: 'Все',
                            icon: Icons.grid_view_rounded,
                            selected: _tagFilterId == null,
                            onTap: () => setState(() => _tagFilterId = null),
                          ),
                        ),
                        for (final tag in _extras.tags)
                          Padding(
                            padding: const EdgeInsets.only(right: 6),
                            child: PlannerChoicePill(
                              label: tag.name,
                              icon: tag.icon,
                              color: Color(tag.colorValue),
                              selected: _tagFilterId == tag.id,
                              onTap: () =>
                                  setState(() => _tagFilterId = tag.id),
                            ),
                          ),
                      ],
                    ),
                  ),
                _ViewSwitcher(value: _view, onChanged: _changeView),
                if (_view == _PlannerView.week)
                  _WeekNavigator(
                    start: _weekStart,
                    completed: completed,
                    total: periodTasks.length,
                    onPrevious: () => _changeWeek(-1),
                    onNext: () => _changeWeek(1),
                    onPickDate: _jumpToDate,
                  )
                else
                  _MonthNavigator(
                    month: _monthStart,
                    completed: completed,
                    total: periodTasks.length,
                    onPrevious: () => _changeMonth(-1),
                    onNext: () => _changeMonth(1),
                    onPickDate: _jumpToDate,
                  ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(14, 2, 14, 170),
                    itemCount: visibleDays.length,
                    itemBuilder: (context, index) {
                      final day = visibleDays[index];
                      return _DayPanel(
                        day: day,
                        tasks: _tasksForDay(day),
                        onAccept: (id) => _moveToDay(id, day),
                        onAdd: () => _addTask(initialDay: day),
                        taskBuilder: _buildDraggableTask,
                      );
                    },
                  ),
                ),
              ],
            );

            if (constraints.maxWidth >= 820) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(width: 340, height: backlogHeight, child: backlog),
                    const SizedBox(width: 14),
                    Expanded(
                      child: SizedBox(
                        height: constraints.maxHeight,
                        child: planner,
                      ),
                    ),
                  ],
                ),
              );
            }
            return Column(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  height: backlogHeight,
                  child: backlog,
                ),
                Expanded(child: planner),
              ],
            );
          },
        ),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Tooltip(
            message: 'Новая задача в общий список',
            child: PlannerPressable(
              key: const ValueKey<String>('add_to_backlog_fab'),
              onTap: () => _addTask(),
              borderRadius: 22,
              semanticLabel: 'Добавить задачу в общий список',
              child: Container(
                width: 58,
                height: 58,
                decoration: BoxDecoration(
                  color: context.planner.ink,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.transparent),
                  boxShadow: [
                    BoxShadow(
                      color: context.planner.shadow,
                      blurRadius: 22,
                      offset: const Offset(0, 9),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.add_rounded,
                  size: 29,
                  color: context.planner.surface,
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Tooltip(
            message: 'Быстро добавить',
            child: PlannerPressable(
              onTap: _quickAdd,
              borderRadius: 22,
              semanticLabel: 'Быстро добавить задачу',
              child: Container(
                height: 58,
                padding: const EdgeInsets.symmetric(horizontal: 19),
                decoration: BoxDecoration(
                  color: context.planner.ink,
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: context.planner.shadow,
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.bolt_rounded, color: context.planner.surface),
                    const SizedBox(width: 9),
                    Text(
                      'Быстро',
                      style: TextStyle(
                        color: context.planner.surface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDraggableTask(PlannerTask task, {bool compact = false}) {
    return _DraggableTask(
      task: task,
      compact: compact,
      onChanged: (value) => _toggleTask(task, value ?? false),
      onEdit: () => _editTask(task),
      onFocus: () => _startFocus(task),
      tag: _tagFor(task),
    );
  }
}

class _DrawerTile extends StatelessWidget {
  const _DrawerTile({
    required this.icon,
    required this.title,
    required this.onTap,
    this.subtitle,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 2),
    child: PlannerPressable(
      onTap: onTap,
      borderRadius: 19,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: context.planner.sageSoft,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(17),
                  topRight: Radius.circular(12),
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(17),
                ),
              ),
              child: Icon(icon, size: 20, color: context.planner.sage),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
            Icon(
              Icons.arrow_outward_rounded,
              size: 17,
              color: context.planner.inkMuted,
            ),
          ],
        ),
      ),
    ),
  );
}

class _HeaderActionButton extends StatelessWidget {
  const _HeaderActionButton({
    required this.tooltip,
    required this.onPressed,
    required this.icon,
    this.badgeCount = 0,
  });

  final String tooltip;
  final VoidCallback onPressed;
  final IconData icon;
  final int badgeCount;

  @override
  Widget build(BuildContext context) => PlannerIconButton(
    tooltip: tooltip,
    onPressed: onPressed,
    icon: icon,
    badge: badgeCount,
  );
}

typedef TaskWidgetBuilder = Widget Function(
  PlannerTask task, {
  required bool compact,
});

class _BacklogPanel extends StatelessWidget {
  const _BacklogPanel({
    required this.tasks,
    required this.expanded,
    required this.onToggle,
    required this.onAdd,
    required this.onAccept,
    required this.taskBuilder,
  });

  final List<PlannerTask> tasks;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onAdd;
  final ValueChanged<String> onAccept;
  final TaskWidgetBuilder taskBuilder;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final palette = context.planner;
    return DragTarget<String>(
      onAcceptWithDetails: (details) => onAccept(details.data),
      builder: (context, candidates, _) {
        final active = candidates.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.fromLTRB(14, 12, 14, 5),
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          decoration: BoxDecoration(
            color: active ? palette.sageSoft : palette.surface,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(30),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(30),
            ),
            border: Border.all(
              color: active
                  ? palette.sage
                  : palette.line.withValues(alpha: 0.8),
              width: active ? 1.8 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: palette.shadow,
                blurRadius: 26,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onToggle,
                  borderRadius: BorderRadius.circular(14),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: palette.ink,
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(18),
                            topRight: Radius.circular(12),
                            bottomLeft: Radius.circular(12),
                            bottomRight: Radius.circular(18),
                          ),
                        ),
                        child: Icon(
                          Icons.inbox_rounded,
                          size: 20,
                          color: palette.surface,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Row(
                              children: [
                                const Flexible(
                                  child: Text(
                                    'Общий список',
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      letterSpacing: -0.15,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 7),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: palette.sageSoft,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    '${tasks.length}',
                                    style: TextStyle(
                                      color: palette.sage,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Text(
                              active
                                  ? 'Отпустите, чтобы вернуть задачу'
                                  : expanded
                                  ? 'Задачи без назначенной даты'
                                  : 'Нажмите, чтобы развернуть',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(
                                    fontSize: 10.5,
                                    color: colors.onSurfaceVariant,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Добавить в общий список',
                        visualDensity: VisualDensity.compact,
                        onPressed: onAdd,
                        icon: Icon(
                          Icons.add_circle_rounded,
                          color: palette.sage,
                        ),
                      ),
                      AnimatedRotation(
                        turns: expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 240),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 2),
                    ],
                  ),
                ),
              ),
              if (expanded) ...[
                const SizedBox(height: 8),
                Divider(height: 1, color: colors.outlineVariant),
                const SizedBox(height: 8),
                Expanded(
                  child: tasks.isEmpty
                      ? _EmptyBacklog(active: active)
                      : Scrollbar(
                          child: ListView.separated(
                            padding: EdgeInsets.zero,
                            itemCount: tasks.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 7),
                            itemBuilder: (context, index) =>
                                taskBuilder(tasks[index], compact: false),
                          ),
                        ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _EmptyBacklog extends StatelessWidget {
  const _EmptyBacklog({required this.active});

  final bool active;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset(
            'assets/illustrations/planner_orbit.png',
            width: 58,
            height: 58,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.medium,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              active
                  ? 'Переместить сюда'
                  : 'Свободное пространство\nдля новых идей',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: context.planner.inkMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlayerLevelBar extends StatelessWidget {
  const _PlayerLevelBar({required this.progress, required this.onTap});

  final PlayerProgress progress;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = levelStatusFor(progress.points);
    final palette = context.planner;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 5),
      child: PlannerPressable(
        onTap: onTap,
        borderRadius: 18,
        child: Container(
          height: 39,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: palette.line),
          ),
          child: Row(
            children: [
              Icon(Icons.hexagon_rounded, size: 17, color: palette.sage),
              const SizedBox(width: 6),
              Text(
                'Ур. ${status.level}',
                style: TextStyle(
                  color: palette.sage,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: status.progress),
                    duration: const Duration(milliseconds: 520),
                    curve: Curves.easeOutCubic,
                    builder: (context, value, _) => LinearProgressIndicator(
                      value: value,
                      minHeight: 6,
                      backgroundColor: palette.surfaceStrong,
                      valueColor: AlwaysStoppedAnimation(palette.sage),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Icon(Icons.stars_rounded, size: 16, color: palette.amber),
              const SizedBox(width: 4),
              Text(
                '${progress.points}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WeeklySummaryCard extends StatelessWidget {
  const _WeeklySummaryCard({required this.tasks, required this.progress});

  final List<PlannerTask> tasks;
  final PlayerProgress progress;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final start = _startOfWeek(now);
    final end = start.add(const Duration(days: 7));
    final weekTasks = tasks.where((task) {
      final day = task.scheduledDay;
      return day != null && !day.isBefore(start) && day.isBefore(end);
    }).toList();
    final completed = weekTasks.where((task) => task.isCompleted).toList();
    final earned = completed
        .where((task) {
          final at = task.completedAt;
          return at != null && !at.isBefore(start) && at.isBefore(end);
        })
        .fold<int>(0, (sum, task) => sum + task.priority.completionReward);
    final achievements = progress.achievementUnlockedAt.values.where((value) {
      final at = DateTime.tryParse(value);
      return at != null && !at.isBefore(start) && at.isBefore(end);
    }).length;
    return Container(
      margin: const EdgeInsets.fromLTRB(14, 8, 14, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF5F7655), Color(0xFF8A8058)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: const [
          BoxShadow(
            color: Color(0x1C33412E),
            blurRadius: 18,
            offset: Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.insights_rounded, color: Colors.white),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Итоги недели',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Text(
                  'Выполнено ${completed.length} из ${weekTasks.length} · '
                  '+$earned очков · $achievements достиж.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewSwitcher extends StatelessWidget {
  const _ViewSwitcher({required this.value, required this.onChanged});

  final _PlannerView value;
  final ValueChanged<_PlannerView> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 2),
      child: Container(
        height: 50,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: context.planner.surfaceStrong.withValues(alpha: .66),
          borderRadius: BorderRadius.circular(21),
        ),
        child: Row(
          children: [
            Expanded(
              child: _ViewOption(
                key: const ValueKey<String>('view_segment_week'),
                selected: value == _PlannerView.week,
                icon: Icons.view_week_outlined,
                label: 'Неделя',
                onTap: () => onChanged(_PlannerView.week),
              ),
            ),
            Expanded(
              child: _ViewOption(
                key: const ValueKey<String>('view_segment_month'),
                selected: value == _PlannerView.month,
                icon: Icons.calendar_view_month_rounded,
                label: 'Месяц',
                onTap: () => onChanged(_PlannerView.month),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ViewOption extends StatelessWidget {
  const _ViewOption({
    super.key,
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => PlannerPressable(
    onTap: onTap,
    borderRadius: 16,
    child: AnimatedContainer(
      key: ValueKey<String>('view_selection_surface_$label'),
      width: double.infinity,
      height: double.infinity,
      duration: PlannerMotion.standard,
      curve: PlannerMotion.curve,
      decoration: BoxDecoration(
        color: selected ? context.planner.surfaceRaised : Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: context.planner.shadow,
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            icon,
            size: 17,
            color: selected ? context.planner.sage : context.planner.inkMuted,
          ),
          const SizedBox(width: 7),
          Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: selected ? context.planner.ink : context.planner.inkMuted,
            ),
          ),
        ],
      ),
    ),
  );
}

class _WeekNavigator extends StatelessWidget {
  const _WeekNavigator({
    required this.start,
    required this.completed,
    required this.total,
    required this.onPrevious,
    required this.onNext,
    required this.onPickDate,
  });

  final DateTime start;
  final int completed;
  final int total;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    final end = start.add(const Duration(days: 6));
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 2),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Предыдущая неделя',
            visualDensity: VisualDensity.compact,
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: _PeriodLabel(
              title: _weekRange(start, end),
              subtitle: total == 0
                  ? 'План пока свободен'
                  : 'Выполнено $completed из $total',
              onTap: onPickDate,
            ),
          ),
          IconButton(
            tooltip: 'Следующая неделя',
            visualDensity: VisualDensity.compact,
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _MonthNavigator extends StatelessWidget {
  const _MonthNavigator({
    required this.month,
    required this.completed,
    required this.total,
    required this.onPrevious,
    required this.onNext,
    required this.onPickDate,
  });

  final DateTime month;
  final int completed;
  final int total;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onPickDate;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 2),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Предыдущий месяц',
            visualDensity: VisualDensity.compact,
            onPressed: onPrevious,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: _PeriodLabel(
              title: _monthTitle(month),
              subtitle: total == 0
                  ? 'В этом месяце задач нет'
                  : 'Выполнено $completed из $total',
              onTap: onPickDate,
            ),
          ),
          IconButton(
            tooltip: 'Следующий месяц',
            visualDensity: VisualDensity.compact,
            onPressed: onNext,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _PeriodLabel extends StatelessWidget {
  const _PeriodLabel({
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Перейти к дате',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      title,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  const Icon(Icons.calendar_month_rounded, size: 16),
                ],
              ),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: 10.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DayPanel extends StatelessWidget {
  const _DayPanel({
    required this.day,
    required this.tasks,
    required this.onAccept,
    required this.onAdd,
    required this.taskBuilder,
  });

  final DateTime day;
  final List<PlannerTask> tasks;
  final ValueChanged<String> onAccept;
  final VoidCallback onAdd;
  final TaskWidgetBuilder taskBuilder;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final palette = context.planner;
    final today = _sameDay(day, DateTime.now());
    final past = _dateOnly(day).isBefore(_dateOnly(DateTime.now()));
    final completed = tasks.where((task) => task.isCompleted).length;
    return DragTarget<String>(
      onAcceptWithDetails: (details) => onAccept(details.data),
      builder: (context, candidates, _) {
        final active = candidates.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          margin: const EdgeInsets.only(bottom: 11),
          padding: const EdgeInsets.fromLTRB(13, 13, 13, 12),
          decoration: BoxDecoration(
            color: active ? palette.sageSoft : palette.surface,
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(28),
              topRight: Radius.circular(today ? 15 : 22),
              bottomLeft: Radius.circular(today ? 15 : 22),
              bottomRight: const Radius.circular(28),
            ),
            border: Border.all(
              color: active
                  ? palette.sage
                  : today
                  ? palette.sage.withValues(alpha: 0.5)
                  : palette.line,
              width: active ? 2 : 1,
            ),
            boxShadow: today
                ? [
                    BoxShadow(
                      color: palette.shadow,
                      blurRadius: 24,
                      offset: const Offset(0, 9),
                    ),
                  ]
                : null,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: today ? palette.ink : palette.surfaceStrong,
                      borderRadius: const BorderRadius.only(
                        topLeft: Radius.circular(19),
                        topRight: Radius.circular(12),
                        bottomLeft: Radius.circular(12),
                        bottomRight: Radius.circular(19),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${day.day}',
                          style: TextStyle(
                            color: today ? palette.surface : palette.ink,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            height: 1,
                          ),
                        ),
                        Text(
                          _shortMonth(day.month),
                          style: TextStyle(
                            color: today
                                ? palette.surface.withValues(alpha: 0.7)
                                : palette.inkMuted,
                            fontSize: 9,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                _weekday(day.weekday),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                  letterSpacing: -.25,
                                ),
                              ),
                            ),
                            if (today) ...[
                              const SizedBox(width: 8),
                              _TodayBadge(color: colors.primary),
                            ] else if (past) ...[
                              const SizedBox(width: 8),
                              const _PastBadge(),
                            ],
                          ],
                        ),
                        Text(
                          active
                              ? 'Отпустите, чтобы назначить'
                              : tasks.isEmpty
                              ? 'День открыт для планов'
                              : '$completed выполнено · ${tasks.length} в плане',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(
                                fontSize: 10.5,
                                color: palette.inkMuted,
                              ),
                        ),
                      ],
                    ),
                  ),
                  PlannerPressable(
                    onTap: tasks.length >= 5 ? null : onAdd,
                    semanticLabel: 'Добавить на этот день',
                    borderRadius: 15,
                    child: Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: palette.surfaceRaised,
                        borderRadius: BorderRadius.circular(15),
                        border: Border.all(color: palette.line),
                      ),
                      child: Icon(
                        Icons.add_rounded,
                        size: 20,
                        color: tasks.length >= 5
                            ? palette.inkMuted
                            : palette.sage,
                      ),
                    ),
                  ),
                ],
              ),
              if (tasks.isEmpty)
                Container(
                  height: 38,
                  alignment: Alignment.center,
                  margin: const EdgeInsets.only(top: 6),
                  decoration: BoxDecoration(
                    color: palette.surfaceRaised.withValues(alpha: .58),
                    borderRadius: BorderRadius.circular(15),
                    border: Border.all(
                      color: palette.line,
                      style: BorderStyle.solid,
                    ),
                  ),
                  child: Text(
                    active
                        ? 'Добавить задачу сюда'
                        : 'Перетащите задачу на этот день',
                    style: Theme.of(context).textTheme.bodySmall
                        ?.copyWith(fontSize: 11, color: palette.inkMuted),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.only(top: 7),
                  child: Column(
                    children: [
                      for (var index = 0; index < tasks.length; index++) ...[
                        taskBuilder(tasks[index], compact: false),
                        if (index < tasks.length - 1) const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _TodayBadge extends StatelessWidget {
  const _TodayBadge({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        'СЕГОДНЯ',
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}

class _PastBadge extends StatelessWidget {
  const _PastBadge();

  @override
  Widget build(BuildContext context) {
    const color = Color(0xFF9A8061);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Text(
        'ЗАВЕРШЁН',
        style: TextStyle(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.45,
        ),
      ),
    );
  }
}

class _DraggableTask extends StatelessWidget {
  const _DraggableTask({
    required this.task,
    required this.compact,
    required this.onChanged,
    required this.onEdit,
    required this.onFocus,
    this.tag,
  });

  final PlannerTask task;
  final bool compact;
  final ValueChanged<bool?> onChanged;
  final VoidCallback onEdit;
  final VoidCallback onFocus;
  final TaskTag? tag;

  @override
  Widget build(BuildContext context) {
    final card = _TaskCard(
      task: task,
      compact: compact,
      onChanged: onChanged,
      onEdit: onEdit,
      onFocus: onFocus,
      tag: tag,
    );
    return LongPressDraggable<String>(
      data: task.id,
      delay: const Duration(milliseconds: 260),
      hapticFeedbackOnStart: true,
      feedback: Material(
        color: Colors.transparent,
        child: SizedBox(
          width: compact ? 270 : 330,
          child: _TaskCard(
            task: task,
            compact: true,
            isPreview: true,
            onChanged: null,
            onEdit: null,
            onFocus: null,
            tag: tag,
          ),
        ),
      ),
      childWhenDragging: Opacity(opacity: 0.28, child: card),
      child: card,
    );
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.compact,
    required this.onChanged,
    required this.onEdit,
    required this.onFocus,
    this.isPreview = false,
    this.tag,
  });

  final PlannerTask task;
  final bool compact;
  final ValueChanged<bool?>? onChanged;
  final VoidCallback? onEdit;
  final VoidCallback? onFocus;
  final bool isPreview;
  final TaskTag? tag;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final palette = context.planner;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final content = AnimatedContainer(
      duration: PlannerMotion.standard,
      curve: PlannerMotion.curve,
      padding: EdgeInsets.fromLTRB(compact ? 8 : 9, 8, 6, 8),
      decoration: BoxDecoration(
        color: task.isCompleted
            ? palette.successSurface
            : palette.surfaceRaised,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(13),
          bottomLeft: Radius.circular(13),
          bottomRight: Radius.circular(20),
        ),
        border: Border.all(
          color: task.isCompleted
              ? palette.sage.withValues(alpha: .42)
              : task.priority.color.withValues(alpha: 0.24),
        ),
        boxShadow: isPreview
            ? [
                BoxShadow(
                  color: palette.shadow,
                  blurRadius: 28,
                  offset: const Offset(0, 12),
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          PlannerPressable(
            onTap: null,
            semanticLabel: task.isCompleted
                ? 'Вернуть задачу в работу'
                : 'Отметить выполненной',
            borderRadius: 14,
            child: AnimatedContainer(
              duration: PlannerMotion.standard,
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: task.isCompleted ? palette.sage : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: task.isCompleted ? palette.sage : palette.line,
                  width: 1.6,
                ),
              ),
              child: Transform.scale(
                scale: .92,
                child: Checkbox(
                  value: task.isCompleted,
                  onChanged: onChanged,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  side: BorderSide(
                    color: task.isCompleted ? palette.sage : palette.line,
                    width: 1.6,
                  ),
                  fillColor: WidgetStatePropertyAll(
                    task.isCompleted ? palette.sage : Colors.transparent,
                  ),
                  checkColor: palette.surface,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: task.priority.color.withValues(alpha: 0.12),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(14),
                topRight: Radius.circular(9),
                bottomLeft: Radius.circular(9),
                bottomRight: Radius.circular(14),
              ),
            ),
            alignment: Alignment.center,
            child: PlannerPriorityGlyph(
              priority: task.priority,
              color: task.priority.color,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  task.title,
                  maxLines: compact ? 1 : 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13.8,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    decoration: task.isCompleted
                        ? TextDecoration.lineThrough
                        : null,
                    color: task.isCompleted
                        ? (dark
                              ? const Color(0xFF9AD5AA)
                              : const Color(0xFF337446))
                        : palette.ink,
                  ),
                ),
                if (!compact && task.description.isNotEmpty)
                  Text(
                    task.description,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 10.5,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                Wrap(
                  spacing: 7,
                  runSpacing: 2,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      task.priority.label,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: task.priority.color,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (task.reminderAt != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.notifications_none_rounded,
                            size: 12,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${_two(task.reminderAt!.hour)}:'
                            '${_two(task.reminderAt!.minute)}',
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    if (task.recurrence != null)
                      Icon(Icons.repeat_rounded, size: 12, color: palette.sage),
                    if (task.subtasks.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.checklist_rounded,
                            size: 12,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 2),
                          Text(
                            '${task.subtasks.where((item) => item.isCompleted).length}'
                            '/${task.subtasks.length}',
                            style: TextStyle(
                              color: colors.onSurfaceVariant,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    if (tag != null)
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 86),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              tag!.icon,
                              size: 12,
                              color: Color(tag!.colorValue),
                            ),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                tag!.name,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Color(tag!.colorValue),
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          if (!isPreview)
            SizedBox(
              width: 36,
              height: 36,
              child: IconButton(
                tooltip: 'Фокус-режим',
                visualDensity: VisualDensity.compact,
                onPressed: onFocus,
                icon: Icon(
                  Icons.center_focus_strong_rounded,
                  size: 19,
                  color: palette.sage,
                ),
              ),
            ),
        ],
      ),
    );
    return Semantics(
      label: '${task.title}, приоритет ${task.priority.label}',
      hint: 'Нажмите, чтобы изменить; удерживайте, чтобы переместить',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onEdit,
          borderRadius: BorderRadius.circular(20),
          child: content,
        ),
      ),
    );
  }
}

DateTime _startOfWeek(DateTime date) {
  final day = DateTime(date.year, date.month, date.day);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}

DateTime _dateOnly(DateTime date) => DateTime(date.year, date.month, date.day);

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

bool _sameNullableDay(DateTime? a, DateTime? b) {
  if (a == null || b == null) return a == b;
  return _sameDay(a, b);
}

String _weekday(int weekday) => const <String>[
  'Понедельник',
  'Вторник',
  'Среда',
  'Четверг',
  'Пятница',
  'Суббота',
  'Воскресенье',
][weekday - 1];

String _shortMonth(int month) => const <String>[
  'ЯНВ',
  'ФЕВ',
  'МАР',
  'АПР',
  'МАЙ',
  'ИЮН',
  'ИЮЛ',
  'АВГ',
  'СЕН',
  'ОКТ',
  'НОЯ',
  'ДЕК',
][month - 1];

String _monthName(int month) => const <String>[
  'января',
  'февраля',
  'марта',
  'апреля',
  'мая',
  'июня',
  'июля',
  'августа',
  'сентября',
  'октября',
  'ноября',
  'декабря',
][month - 1];

String _monthTitle(DateTime date) {
  final month = const <String>[
    'Январь',
    'Февраль',
    'Март',
    'Апрель',
    'Май',
    'Июнь',
    'Июль',
    'Август',
    'Сентябрь',
    'Октябрь',
    'Ноябрь',
    'Декабрь',
  ][date.month - 1];
  return '$month ${date.year}';
}

String _headerDate(DateTime date) =>
    '${_weekday(date.weekday)}, ${date.day} ${_monthName(date.month)}';

String _weekRange(DateTime start, DateTime end) {
  if (start.year != end.year) {
    return '${start.day} ${_monthName(start.month)} ${start.year} — '
        '${end.day} ${_monthName(end.month)} ${end.year}';
  }
  if (start.month == end.month) {
    return '${start.day}–${end.day} ${_monthName(end.month)} ${end.year}';
  }
  return '${start.day} ${_monthName(start.month)} — '
      '${end.day} ${_monthName(end.month)} ${end.year}';
}

String _pointWord(int count) {
  final mod100 = count % 100;
  if (mod100 >= 11 && mod100 <= 14) return 'баллов';
  return switch (count % 10) {
    1 => 'балл',
    2 || 3 || 4 => 'балла',
    _ => 'баллов',
  };
}

String _two(int value) => value.toString().padLeft(2, '0');
