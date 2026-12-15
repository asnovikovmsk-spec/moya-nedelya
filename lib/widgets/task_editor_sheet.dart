import 'package:flutter/material.dart';

import '../design/planner_design.dart';
import '../design/planner_glyphs.dart';
import '../models/planner_task.dart';
import '../models/planner_extras.dart';
import 'task_visuals.dart';
import 'tag_visuals.dart';

class TaskDraft {
  const TaskDraft({
    required this.title,
    required this.description,
    required this.priority,
    required this.scheduledDay,
    required this.reminderAt,
    required this.subtasks,
    required this.recurrence,
    this.tagId,
  });

  final String title;
  final String description;
  final TaskPriority priority;
  final DateTime? scheduledDay;
  final DateTime? reminderAt;
  final List<PlannerSubtask> subtasks;
  final TaskRecurrence? recurrence;
  final String? tagId;
}

class TaskEditorResult {
  const TaskEditorResult.save(this.draft) : delete = false;
  const TaskEditorResult.delete() : draft = null, delete = true;

  final TaskDraft? draft;
  final bool delete;
}

typedef TaskScheduleValidator = String? Function(
  TaskPriority priority,
  DateTime? scheduledDay,
);

Future<TaskEditorResult?> showTaskEditor(
  BuildContext context, {
  PlannerTask? task,
  DateTime? initialDay,
  TaskScheduleValidator? validateSchedule,
  List<TaskTag> tags = const <TaskTag>[],
}) {
  return showModalBottomSheet<TaskEditorResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: true,
    backgroundColor: Colors.transparent,
    builder: (_) => DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.94,
      minChildSize: 0.28,
      maxChildSize: 0.98,
      shouldCloseOnMinExtent: true,
      snap: true,
      snapSizes: const <double>[0.55, 0.94],
      builder: (_, controller) => TaskEditorSheet(
        task: task,
        initialDay: initialDay,
        validateSchedule: validateSchedule,
        tags: tags,
        scrollController: controller,
      ),
    ),
  );
}

class TaskEditorSheet extends StatefulWidget {
  const TaskEditorSheet({
    super.key,
    this.task,
    this.initialDay,
    this.validateSchedule,
    this.tags = const <TaskTag>[],
    this.scrollController,
  });

  final PlannerTask? task;
  final DateTime? initialDay;
  final TaskScheduleValidator? validateSchedule;
  final List<TaskTag> tags;
  final ScrollController? scrollController;

  @override
  State<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends State<TaskEditorSheet> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  late TaskPriority _priority;
  late bool _addToWeek;
  late bool _remind;
  late DateTime _date;
  late TimeOfDay _time;
  late List<PlannerSubtask> _subtasks;
  RecurrencePattern? _recurrencePattern;
  Set<int> _customWeekdays = <int>{};
  String? _error;
  String? _tagId;

  @override
  void initState() {
    super.initState();
    final task = widget.task;
    final initialDate =
        task?.scheduledDay ?? widget.initialDay ?? DateTime.now();
    _titleController = TextEditingController(text: task?.title ?? '');
    _descriptionController = TextEditingController(
      text: task?.description ?? '',
    );
    _priority = task?.priority ?? TaskPriority.medium;
    _addToWeek = task?.scheduledDay != null || widget.initialDay != null;
    _remind = task?.reminderAt != null;
    _date = DateTime(initialDate.year, initialDate.month, initialDate.day);
    final reminder = task?.reminderAt;
    _time = reminder == null
        ? TimeOfDay.now()
        : TimeOfDay(hour: reminder.hour, minute: reminder.minute);
    _subtasks = List<PlannerSubtask>.of(task?.subtasks ?? const []);
    _recurrencePattern = task?.recurrence?.pattern;
    _customWeekdays = task?.recurrence?.weekdays.toSet() ?? <int>{};
    _tagId = task?.tagId;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  DateTime get _latestAllowedDate {
    final currentDay = widget.task?.scheduledDay;
    final limit = _movementPriority.maxForwardMoveDays;
    if (currentDay == null || limit == null) {
      return DateTime(DateTime.now().year + 10, 12, 31);
    }
    return DateTime(currentDay.year, currentDay.month, currentDay.day + limit);
  }

  TaskPriority get _movementPriority =>
      widget.task?.scheduledDay == null ? _priority : widget.task!.priority;

  String? get _restrictionText {
    if (widget.task?.scheduledDay == null) return null;
    final limit = _movementPriority.maxForwardMoveDays;
    if (limit == null) return null;
    return 'Перенос вперёд: максимум $limit '
        '${limit == 1 ? 'день' : 'дня'} — до ${_formatDate(_latestAllowedDate)}';
  }

  void _changePriority(TaskPriority priority) {
    setState(() {
      _priority = priority;
      if (_date.isAfter(_latestAllowedDate)) _date = _latestAllowedDate;
      _error = null;
    });
  }

  Future<void> _pickDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2000),
      lastDate: _latestAllowedDate,
      helpText: 'Выберите день',
      cancelText: 'Отмена',
      confirmText: 'Выбрать',
    );
    if (selected != null && mounted) setState(() => _date = selected);
  }

  Future<void> _pickTime() async {
    final selected = await showTimePicker(
      context: context,
      initialTime: _time,
      helpText: 'Время напоминания',
      cancelText: 'Отмена',
      confirmText: 'Выбрать',
    );
    if (selected != null && mounted) setState(() => _time = selected);
  }

  Future<void> _addOrEditSubtask([PlannerSubtask? current]) async {
    final controller = TextEditingController(text: current?.title ?? '');
    final title = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(current == null ? 'Новый пункт' : 'Изменить пункт'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(hintText: 'Что нужно сделать?'),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Готово'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (title == null || title.isEmpty || !mounted) return;
    setState(() {
      if (current == null) {
        _subtasks.add(
          PlannerSubtask(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            title: title,
          ),
        );
      } else {
        final index = _subtasks.indexWhere((item) => item.id == current.id);
        if (index >= 0) _subtasks[index] = current.copyWith(title: title);
      }
    });
  }

  void _submit() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _error = 'Введите название задачи');
      return;
    }
    final currentDay = widget.task?.scheduledDay;
    if (_addToWeek &&
        currentDay != null &&
        !isTaskMoveAllowed(_movementPriority, currentDay, _date)) {
      setState(() {
        _error = _movementPriority == TaskPriority.critical
            ? 'Критичную задачу можно перенести только на 1 день вперёд'
            : 'Важную задачу можно перенести только на 2 дня вперёд';
      });
      return;
    }
    if (_recurrencePattern == RecurrencePattern.custom &&
        _customWeekdays.isEmpty) {
      setState(() => _error = 'Выберите хотя бы один день повторения');
      return;
    }
    final validationError = widget.validateSchedule?.call(
      _priority,
      _addToWeek ? _date : null,
    );
    if (validationError != null) {
      setState(() => _error = validationError);
      return;
    }
    final reminderAt = _remind
        ? DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute)
        : null;
    if (reminderAt != null && !reminderAt.isAfter(DateTime.now())) {
      setState(() => _error = 'Выберите будущее время для напоминания');
      return;
    }
    Navigator.of(context).pop(
      TaskEditorResult.save(
        TaskDraft(
          title: title,
          description: _descriptionController.text.trim(),
          priority: _priority,
          scheduledDay: _addToWeek ? _date : null,
          reminderAt: reminderAt,
          subtasks: List<PlannerSubtask>.of(_subtasks),
          recurrence: _recurrencePattern == null
              ? null
              : TaskRecurrence(
                  pattern: _recurrencePattern!,
                  weekdays: _recurrencePattern == RecurrencePattern.custom
                      ? (_customWeekdays.toList()..sort())
                      : const <int>[],
                ),
          tagId: _tagId,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset =
        MediaQuery.viewInsetsOf(context).bottom +
        MediaQuery.viewPaddingOf(context).bottom;
    return Material(
      color: context.planner.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        key: const ValueKey<String>('task_editor_scroll'),
        controller: widget.scrollController,
        padding: EdgeInsets.fromLTRB(20, 12, 20, 72 + bottomInset),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Center(
              child: Container(
                key: const ValueKey<String>('task_editor_handle'),
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: context.planner.line,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: context.planner.sageSoft,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(20),
                      topRight: Radius.circular(12),
                      bottomLeft: Radius.circular(12),
                      bottomRight: Radius.circular(20),
                    ),
                  ),
                  child: Icon(
                    widget.task == null
                        ? Icons.add_task_rounded
                        : Icons.tune_rounded,
                    color: context.planner.sage,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.task == null ? 'Новая задача' : 'Редактирование',
                        style: theme.textTheme.headlineMedium,
                      ),
                      Text(
                        'Соберите понятный следующий шаг',
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _titleController,
              autofocus: widget.task == null,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                labelText: 'Название',
                prefixIcon: Icon(Icons.edit_note_rounded),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _descriptionController,
              minLines: 2,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Заметка',
                prefixIcon: Icon(Icons.notes_rounded),
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 22),
            _SectionTitle(title: 'Приоритет', icon: Icons.flag_rounded),
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (context, constraints) {
                final width = (constraints.maxWidth - 9) / 2;
                return Wrap(
                  spacing: 9,
                  runSpacing: 9,
                  children: TaskPriority.values
                      .map(
                        (priority) => SizedBox(
                          width: width,
                          child: _PriorityOption(
                            priority: priority,
                            selected: _priority == priority,
                            onTap: () => _changePriority(priority),
                          ),
                        ),
                      )
                      .toList(),
                );
              },
            ),
            if (widget.tags.isNotEmpty) ...[
              const SizedBox(height: 17),
              _SectionTitle(title: 'Направление', icon: Icons.label_rounded),
              const SizedBox(height: 8),
              SizedBox(
                height: 82,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    _TagOption(
                      label: 'Без тега',
                      icon: Icons.remove_rounded,
                      color: theme.colorScheme.outline,
                      selected: _tagId == null,
                      onTap: () => setState(() => _tagId = null),
                    ),
                    for (final tag in widget.tags)
                      _TagOption(
                        label: tag.name,
                        icon: tag.icon,
                        color: Color(tag.colorValue),
                        selected: _tagId == tag.id,
                        onTap: () => setState(() => _tagId = tag.id),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
            _SettingTile(
              icon: Icons.calendar_month_rounded,
              title: 'Добавить в план',
              subtitle: _addToWeek
                  ? _formatDate(_date)
                  : 'Оставить в общем списке',
              trailing: Switch(
                value: _addToWeek,
                onChanged: (value) => setState(() {
                  _addToWeek = value;
                  if (!value) {
                    _remind = false;
                    _recurrencePattern = null;
                  }
                }),
              ),
              onTap: _addToWeek ? _pickDate : null,
            ),
            if (_addToWeek) ...[
              if (_restrictionText != null) ...[
                const SizedBox(height: 7),
                Text(
                  _restrictionText!,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: _movementPriority.color,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              const SizedBox(height: 7),
              _SettingTile(
                icon: Icons.notifications_active_outlined,
                title: 'Напомнить',
                subtitle: _remind
                    ? 'В ${_time.format(context)}'
                    : 'Без уведомления',
                trailing: Switch(
                  value: _remind,
                  onChanged: (value) => setState(() => _remind = value),
                ),
                onTap: _remind ? _pickTime : null,
              ),
              const SizedBox(height: 16),
              _SectionTitle(title: 'Повторение', icon: Icons.repeat_rounded),
              const SizedBox(height: 8),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: [
                  PlannerChoicePill(
                    label: 'Не повторять',
                    selected: _recurrencePattern == null,
                    onTap: () => setState(() => _recurrencePattern = null),
                  ),
                  for (final pattern in RecurrencePattern.values)
                    PlannerChoicePill(
                      label: pattern.label,
                      selected: _recurrencePattern == pattern,
                      onTap: () => setState(() => _recurrencePattern = pattern),
                    ),
                ],
              ),
              if (_recurrencePattern == RecurrencePattern.custom) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  children: List<Widget>.generate(7, (index) {
                    final weekday = index + 1;
                    return PlannerChoicePill(
                      label: const [
                        'Пн',
                        'Вт',
                        'Ср',
                        'Чт',
                        'Пт',
                        'Сб',
                        'Вс',
                      ][index],
                      selected: _customWeekdays.contains(weekday),
                      onTap: () => setState(() {
                        final selected = !_customWeekdays.contains(weekday);
                        selected
                            ? _customWeekdays.add(weekday)
                            : _customWeekdays.remove(weekday);
                      }),
                    );
                  }),
                ),
              ],
            ],
            const SizedBox(height: 17),
            Row(
              children: [
                const Expanded(
                  child: _SectionTitle(
                    title: 'Чек-лист',
                    icon: Icons.checklist_rounded,
                  ),
                ),
                TextButton.icon(
                  onPressed: _addOrEditSubtask,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Пункт'),
                ),
              ],
            ),
            if (_subtasks.isEmpty)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  'Разбейте большую задачу на небольшие понятные шаги.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              ..._subtasks.map(
                (subtask) => _SubtaskEditorRow(
                  subtask: subtask,
                  onChanged: (completed) => setState(() {
                    final index = _subtasks.indexWhere(
                      (item) => item.id == subtask.id,
                    );
                    if (index >= 0) {
                      _subtasks[index] = subtask.copyWith(
                        isCompleted: completed,
                      );
                    }
                  }),
                  onEdit: () => _addOrEditSubtask(subtask),
                  onDelete: () => setState(
                    () =>
                        _subtasks.removeWhere((item) => item.id == subtask.id),
                  ),
                ),
              ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 22),
            FilledButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.check_rounded),
              label: Text(
                widget.task == null ? 'Добавить задачу' : 'Сохранить',
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(58),
              ),
            ),
            if (widget.task != null) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () =>
                    Navigator.pop(context, const TaskEditorResult.delete()),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Удалить задачу'),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  foregroundColor: theme.colorScheme.error,
                  side: BorderSide(
                    color: theme.colorScheme.error.withValues(alpha: 0.35),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _PriorityOption extends StatelessWidget {
  const _PriorityOption({
    required this.priority,
    required this.selected,
    required this.onTap,
  });

  final TaskPriority priority;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return PlannerPressable(
      onTap: onTap,
      borderRadius: 22,
      child: AnimatedContainer(
        duration: PlannerMotion.standard,
        curve: PlannerMotion.curve,
        padding: const EdgeInsets.fromLTRB(13, 14, 11, 14),
        decoration: BoxDecoration(
          color: selected
              ? priority.color.withValues(alpha: 0.12)
              : context.planner.surfaceRaised,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(24),
            topRight: Radius.circular(15),
            bottomLeft: Radius.circular(15),
            bottomRight: Radius.circular(24),
          ),
          border: Border.all(
            color: selected ? priority.color : context.planner.line,
            width: selected ? 2 : 1,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: priority.color.withValues(alpha: .12),
                    blurRadius: 18,
                    offset: const Offset(0, 7),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: priority.color.withValues(alpha: .15),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(17),
                  topRight: Radius.circular(11),
                  bottomLeft: Radius.circular(11),
                  bottomRight: Radius.circular(17),
                ),
              ),
              alignment: Alignment.center,
              child: PlannerPriorityGlyph(
                priority: priority,
                color: priority.color,
                size: 21,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                priority.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  color: selected
                      ? priority.color
                      : theme.colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TagOption extends StatelessWidget {
  const _TagOption({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 9),
    child: Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          width: 105,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
          decoration: BoxDecoration(
            color: selected
                ? color.withValues(alpha: .16)
                : Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? color
                  : Theme.of(context).colorScheme.outlineVariant,
              width: selected ? 1.8 : 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 23),
              const SizedBox(height: 5),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 7),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _SubtaskEditorRow extends StatelessWidget {
  const _SubtaskEditorRow({
    required this.subtask,
    required this.onChanged,
    required this.onEdit,
    required this.onDelete,
  });

  final PlannerSubtask subtask;
  final ValueChanged<bool> onChanged;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: [
          Checkbox(
            value: subtask.isCompleted,
            onChanged: (value) => onChanged(value ?? false),
          ),
          Expanded(
            child: InkWell(
              onTap: onEdit,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  subtask.title,
                  style: TextStyle(
                    decoration: subtask.isCompleted
                        ? TextDecoration.lineThrough
                        : null,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: 'Удалить пункт',
            visualDensity: VisualDensity.compact,
            onPressed: onDelete,
            icon: const Icon(Icons.close_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}

class _SettingTile extends StatelessWidget {
  const _SettingTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.trailing,
    this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Widget trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 7, 7, 7),
          child: Row(
            children: [
              Icon(icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              trailing,
            ],
          ),
        ),
      ),
    );
  }
}

String _formatDate(DateTime date) {
  const months = <String>[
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
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}
