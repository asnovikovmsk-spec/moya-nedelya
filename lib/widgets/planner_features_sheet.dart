import 'package:flutter/material.dart';

import '../models/planner_extras.dart';
import '../models/planner_task.dart';
import '../services/quick_add_parser.dart';
import 'task_visuals.dart';
import 'tag_visuals.dart';

class TemplateTaskSpec {
  const TemplateTaskSpec({
    required this.title,
    required this.dayOffset,
    required this.priority,
    required this.tagId,
  });

  final String title;
  final int dayOffset;
  final TaskPriority priority;
  final String tagId;
}

class TaskTemplate {
  const TaskTemplate({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tasks,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<TemplateTaskSpec> tasks;
}

class TemplateSelection {
  const TemplateSelection(this.template, this.startDay);
  final TaskTemplate template;
  final DateTime startDay;
}

const plannerTemplates = <TaskTemplate>[
  TaskTemplate(
    title: 'Рабочая неделя',
    subtitle: '5 задач для спокойного ритма с понедельника по пятницу',
    icon: Icons.work_outline_rounded,
    tasks: <TemplateTaskSpec>[
      TemplateTaskSpec(
        title: 'Спланировать неделю',
        dayOffset: 0,
        priority: TaskPriority.important,
        tagId: 'work',
      ),
      TemplateTaskSpec(
        title: 'Разобрать входящие',
        dayOffset: 1,
        priority: TaskPriority.medium,
        tagId: 'work',
      ),
      TemplateTaskSpec(
        title: 'Проверить ключевой проект',
        dayOffset: 2,
        priority: TaskPriority.important,
        tagId: 'work',
      ),
      TemplateTaskSpec(
        title: 'Закрыть текущие вопросы',
        dayOffset: 3,
        priority: TaskPriority.medium,
        tagId: 'work',
      ),
      TemplateTaskSpec(
        title: 'Подвести итоги недели',
        dayOffset: 4,
        priority: TaskPriority.medium,
        tagId: 'work',
      ),
    ],
  ),
  TaskTemplate(
    title: 'Подготовка к поездке',
    subtitle: 'Документы, вещи, маршрут и последние проверки',
    icon: Icons.luggage_rounded,
    tasks: <TemplateTaskSpec>[
      TemplateTaskSpec(
        title: 'Проверить документы и билеты',
        dayOffset: 0,
        priority: TaskPriority.important,
        tagId: 'home',
      ),
      TemplateTaskSpec(
        title: 'Составить список вещей',
        dayOffset: 0,
        priority: TaskPriority.medium,
        tagId: 'home',
      ),
      TemplateTaskSpec(
        title: 'Собрать аптечку',
        dayOffset: 1,
        priority: TaskPriority.medium,
        tagId: 'health',
      ),
      TemplateTaskSpec(
        title: 'Собрать чемодан',
        dayOffset: 1,
        priority: TaskPriority.important,
        tagId: 'home',
      ),
      TemplateTaskSpec(
        title: 'Проверить маршрут и время выезда',
        dayOffset: 2,
        priority: TaskPriority.medium,
        tagId: 'home',
      ),
    ],
  ),
  TaskTemplate(
    title: 'Уборка',
    subtitle: 'Пять небольших шагов вместо одной большой задачи',
    icon: Icons.cleaning_services_rounded,
    tasks: <TemplateTaskSpec>[
      TemplateTaskSpec(
        title: 'Разобрать вещи по местам',
        dayOffset: 0,
        priority: TaskPriority.medium,
        tagId: 'home',
      ),
      TemplateTaskSpec(
        title: 'Протереть поверхности',
        dayOffset: 0,
        priority: TaskPriority.unimportant,
        tagId: 'home',
      ),
      TemplateTaskSpec(
        title: 'Пропылесосить',
        dayOffset: 0,
        priority: TaskPriority.medium,
        tagId: 'home',
      ),
      TemplateTaskSpec(
        title: 'Вымыть пол',
        dayOffset: 0,
        priority: TaskPriority.medium,
        tagId: 'home',
      ),
      TemplateTaskSpec(
        title: 'Вынести мусор',
        dayOffset: 0,
        priority: TaskPriority.unimportant,
        tagId: 'home',
      ),
    ],
  ),
];

Future<TemplateSelection?> showTemplatePicker(BuildContext context) async {
  var start = DateTime.now();
  return showModalBottomSheet<TemplateSelection>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Шаблоны',
              style: Theme.of(context).textTheme.headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 5),
            Text(
              'Начало: ${_date(start)}',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final value = await showDatePicker(
                  context: context,
                  initialDate: start,
                  firstDate: DateTime.now().subtract(const Duration(days: 1)),
                  lastDate: DateTime(DateTime.now().year + 5),
                );
                if (value != null) setState(() => start = value);
              },
              icon: const Icon(Icons.event_rounded),
              label: const Text('Выбрать дату начала'),
            ),
            const SizedBox(height: 10),
            ...plannerTemplates.map(
              (template) => Card(
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.all(14),
                  leading: CircleAvatar(child: Icon(template.icon)),
                  title: Text(
                    template.title,
                    style: const TextStyle(fontWeight: FontWeight.w900),
                  ),
                  subtitle: Text(
                    '${template.subtitle}\n${template.tasks.length} задач',
                  ),
                  isThreeLine: true,
                  trailing: const Icon(Icons.arrow_forward_rounded),
                  onTap: () => Navigator.pop(
                    context,
                    TemplateSelection(template, start),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<ParsedQuickTask?> showQuickAddSheet(BuildContext context) async {
  final controller = TextEditingController();
  ParsedQuickTask? parsed;
  final result = await showModalBottomSheet<ParsedQuickTask>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        parsed = controller.text.trim().isEmpty
            ? null
            : parseQuickTask(controller.text);
        return Padding(
          padding: EdgeInsets.fromLTRB(
            18,
            16,
            18,
            20 + MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Быстрое добавление',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 5),
              const Text('Например: «Позвонить клиенту завтра в 14:30 важно»'),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) {
                  if (parsed != null) Navigator.pop(context, parsed);
                },
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.bolt_rounded),
                  hintText: 'Что и когда нужно сделать?',
                ),
              ),
              if (parsed != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 7,
                    children: [
                      _PreviewChip(
                        icon: parsed!.priority.icon,
                        text: parsed!.priority.label,
                        color: parsed!.priority.color,
                      ),
                      if (parsed!.scheduledDay != null)
                        _PreviewChip(
                          icon: Icons.event_rounded,
                          text: _date(parsed!.scheduledDay!),
                        ),
                      if (parsed!.reminderAt != null)
                        _PreviewChip(
                          icon: Icons.alarm_rounded,
                          text:
                              '${parsed!.reminderAt!.hour.toString().padLeft(2, '0')}:${parsed!.reminderAt!.minute.toString().padLeft(2, '0')}',
                        ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: parsed == null
                    ? null
                    : () => Navigator.pop(context, parsed),
                icon: const Icon(Icons.add_task_rounded),
                label: const Text('Добавить'),
              ),
            ],
          ),
        );
      },
    ),
  );
  controller.dispose();
  return result;
}

class RewardShopResult {
  const RewardShopResult(this.extras, this.spent);
  final PlannerExtras extras;
  final int spent;
}

Future<RewardShopResult?> showRewardShop(
  BuildContext context,
  int points,
  PlannerExtras source,
) {
  var extras = source;
  var spent = 0;
  return showModalBottomSheet<RewardShopResult>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) {
        final balance = points - spent;
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: .82,
          maxChildSize: .95,
          builder: (context, scrollController) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 10, 8),
                child: Row(
                  children: [
                    const Icon(Icons.redeem_rounded, size: 29),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Магазин наград',
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                    ),
                    Chip(
                      avatar: const Icon(Icons.stars_rounded, size: 18),
                      label: Text('$balance'),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
                  children: [
                    ...extras.rewards.map(
                      (reward) => Card(
                        child: ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.card_giftcard_rounded),
                          ),
                          title: Text(
                            reward.title,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text('${reward.cost} баллов'),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (!defaultUserRewards.any(
                                (item) => item.id == reward.id,
                              ))
                                IconButton(
                                  tooltip: 'Удалить награду',
                                  onPressed: () => setState(() {
                                    extras = extras.copyWith(
                                      rewards: extras.rewards
                                          .where((item) => item.id != reward.id)
                                          .toList(),
                                    );
                                  }),
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 20,
                                  ),
                                ),
                              FilledButton.tonal(
                                onPressed: balance < reward.cost
                                    ? null
                                    : () => setState(() {
                                        spent += reward.cost;
                                        extras = extras.copyWith(
                                          redemptions: <RewardRedemption>[
                                            ...extras.redemptions,
                                            RewardRedemption(
                                              id: DateTime.now()
                                                  .microsecondsSinceEpoch
                                                  .toString(),
                                              title: reward.title,
                                              cost: reward.cost,
                                              redeemedAt: DateTime.now(),
                                            ),
                                          ],
                                        );
                                      }),
                                child: const Text('Получить'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final titleController = TextEditingController();
                        final costController = TextEditingController(
                          text: '100',
                        );
                        final reward = await showDialog<UserReward>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: const Text('Своя награда'),
                            content: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextField(
                                  controller: titleController,
                                  autofocus: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Что себя порадует?',
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: costController,
                                  keyboardType: TextInputType.number,
                                  decoration: const InputDecoration(
                                    labelText: 'Стоимость в баллах',
                                  ),
                                ),
                              ],
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text('Отмена'),
                              ),
                              FilledButton(
                                onPressed: () {
                                  final title = titleController.text.trim();
                                  final cost = int.tryParse(
                                    costController.text,
                                  );
                                  if (title.isEmpty ||
                                      cost == null ||
                                      cost < 1) {
                                    return;
                                  }
                                  Navigator.pop(
                                    context,
                                    UserReward(
                                      id: DateTime.now().microsecondsSinceEpoch
                                          .toString(),
                                      title: title,
                                      cost: cost,
                                    ),
                                  );
                                },
                                child: const Text('Добавить'),
                              ),
                            ],
                          ),
                        );
                        titleController.dispose();
                        costController.dispose();
                        if (reward != null) {
                          setState(() {
                            extras = extras.copyWith(
                              rewards: <UserReward>[...extras.rewards, reward],
                            );
                          });
                        }
                      },
                      icon: const Icon(Icons.add_rounded),
                      label: const Text('Создать свою награду'),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Мои награды',
                      style: Theme.of(context).textTheme.titleLarge
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    if (extras.redemptions.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Здесь появятся купленные награды.'),
                      ),
                    ...extras.redemptions.reversed.map(
                      (item) => CheckboxListTile(
                        value: item.used,
                        title: Text(
                          item.title,
                          style: TextStyle(
                            decoration: item.used
                                ? TextDecoration.lineThrough
                                : null,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          item.used ? 'Использовано' : 'Можно использовать',
                        ),
                        onChanged: (value) => setState(() {
                          extras = extras.copyWith(
                            redemptions: extras.redemptions
                                .map(
                                  (entry) => entry.id == item.id
                                      ? entry.copyWith(used: value)
                                      : entry,
                                )
                                .toList(),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: FilledButton(
                  onPressed: () =>
                      Navigator.pop(context, RewardShopResult(extras, spent)),
                  child: const Text('Готово'),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

Future<List<TaskTag>?> showTagManager(
  BuildContext context,
  List<TaskTag> source,
  List<PlannerTask> tasks,
) {
  var tags = List<TaskTag>.of(source);
  const colors = <int>[
    0xFF4F78A8,
    0xFFC17A4A,
    0xFF4F9368,
    0xFF8A65A8,
    0xFFB05A67,
    0xFF5C8D92,
  ];
  return showModalBottomSheet<List<TaskTag>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .76,
        maxChildSize: .94,
        builder: (context, controller) => Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Теги и направления',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                  ),
                  IconButton(
                    onPressed: () async {
                      final tag = await _showTagEditor(
                        context,
                        initialColor: colors[tags.length % colors.length],
                      );
                      if (tag != null) setState(() => tags.add(tag));
                    },
                    icon: const Icon(Icons.add_circle_outline_rounded),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                controller: controller,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                children: tags.map((tag) {
                  final tagged = tasks
                      .where((task) => task.tagId == tag.id)
                      .toList();
                  final completed = tagged
                      .where((task) => task.isCompleted)
                      .length;
                  final percent = tagged.isEmpty
                      ? 0
                      : (completed * 100 / tagged.length).round();
                  return _TagArtworkCard(
                    tag: tag,
                    taskCount: tagged.length,
                    completionPercent: percent,
                    onTap: () async {
                      final updated = await _showTagEditor(
                        context,
                        current: tag,
                        initialColor: tag.colorValue,
                      );
                      if (updated == null) return;
                      setState(() {
                        final index = tags.indexWhere(
                          (value) => value.id == tag.id,
                        );
                        if (index >= 0) tags[index] = updated;
                      });
                    },
                    onDelete: () => setState(
                      () => tags.removeWhere((value) => value.id == tag.id),
                    ),
                  );
                }).toList(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: FilledButton(
                onPressed: () => Navigator.pop(context, tags),
                child: const Text('Сохранить'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<TaskTag?> _showTagEditor(
  BuildContext context, {
  TaskTag? current,
  required int initialColor,
}) async {
  final controller = TextEditingController(text: current?.name ?? '');
  var color = current?.colorValue ?? initialColor;
  var iconKey = current?.iconKey ?? 'label';
  const colors = <int>[
    0xFF4F78A8,
    0xFFC17A4A,
    0xFF4F9368,
    0xFF8A65A8,
    0xFFB05A67,
    0xFF5C8D92,
  ];
  final result = await showDialog<TaskTag>(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => AlertDialog(
        title: Text(current == null ? 'Новое направление' : 'Оформление тега'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: controller,
                  autofocus: current == null,
                  decoration: const InputDecoration(labelText: 'Название'),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Тематическая иконка',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: tagIconOptions.map((option) {
                    final selected = iconKey == option.key;
                    return Tooltip(
                      message: option.label,
                      child: InkWell(
                        onTap: () => setState(() => iconKey = option.key),
                        borderRadius: BorderRadius.circular(13),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: selected
                                ? Color(color).withValues(alpha: .18)
                                : Theme.of(context)
                                      .colorScheme
                                      .surfaceContainerLow,
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: selected
                                  ? Color(color)
                                  : Theme.of(context)
                                        .colorScheme
                                        .outlineVariant,
                              width: selected ? 1.8 : 1,
                            ),
                          ),
                          child: Icon(
                            option.icon,
                            color: selected
                                ? Color(color)
                                : Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Цвет',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 9,
                  children: colors
                      .map(
                        (value) => GestureDetector(
                          onTap: () => setState(() => color = value),
                          child: CircleAvatar(
                            radius: 19,
                            backgroundColor: Color(value),
                            child: color == value
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  )
                                : null,
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () {
              final name = controller.text.trim();
              if (name.isEmpty) return;
              Navigator.pop(
                context,
                TaskTag(
                  id:
                      current?.id ??
                      DateTime.now().microsecondsSinceEpoch.toString(),
                  name: name,
                  colorValue: color,
                  iconKey: iconKey,
                ),
              );
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    ),
  );
  controller.dispose();
  return result;
}

class _TagArtworkCard extends StatelessWidget {
  const _TagArtworkCard({
    required this.tag,
    required this.taskCount,
    required this.completionPercent,
    required this.onTap,
    required this.onDelete,
  });

  final TaskTag tag;
  final int taskCount;
  final int completionPercent;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final color = Color(tag.colorValue);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(22),
          child: Ink(
            height: 104,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  color.withValues(alpha: .23),
                  color.withValues(alpha: .08),
                ],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: color.withValues(alpha: .34)),
            ),
            child: Stack(
              children: [
                Positioned(
                  right: 44,
                  top: -18,
                  child: Icon(
                    tag.icon,
                    size: 100,
                    color: color.withValues(alpha: .10),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
                  child: Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(19),
                          boxShadow: [
                            BoxShadow(
                              color: color.withValues(alpha: .26),
                              blurRadius: 16,
                              offset: const Offset(0, 7),
                            ),
                          ],
                        ),
                        child: Icon(tag.icon, color: Colors.white, size: 29),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tag.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$taskCount задач · выполнено $completionPercent%',
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Удалить тег',
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline_rounded),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewChip extends StatelessWidget {
  const _PreviewChip({required this.icon, required this.text, this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Chip(
    avatar: Icon(icon, size: 17, color: color),
    label: Text(text),
  );
}

String _date(DateTime value) =>
    '${value.day.toString().padLeft(2, '0')}.${value.month.toString().padLeft(2, '0')}.${value.year}';
