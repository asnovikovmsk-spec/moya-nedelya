import 'package:flutter/material.dart';

import '../design/planner_design.dart';
import '../models/planner_extras.dart';
import '../models/planner_task.dart';
import '../services/quick_add_parser.dart';
import 'task_visuals.dart';
import 'tag_visuals.dart';

const _tagColorOptions = <int>[
  0xFF4F78A8,
  0xFFC17A4A,
  0xFF4F9368,
  0xFF8A65A8,
  0xFFB05A67,
  0xFF5C8D92,
  0xFFD19A3E,
  0xFF5B67B0,
  0xFFD66C5C,
  0xFF567A55,
  0xFF3B8E9E,
  0xFF9A5F88,
  0xFF3D5A80,
  0xFF808A4E,
  0xFFC88B2E,
  0xFFBE5652,
  0xFF7C69B5,
  0xFF4F9B8B,
  0xFF647C8A,
  0xFF8A6755,
  0xFFC06179,
  0xFF78944A,
  0xFF3F78C5,
  0xFF6D7167,
];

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
    backgroundColor: Colors.transparent,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .82,
        minChildSize: .5,
        maxChildSize: .95,
        builder: (context, controller) => Material(
          color: context.planner.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
          clipBehavior: Clip.antiAlias,
          child: ListView(
            controller: controller,
            padding: EdgeInsets.fromLTRB(
              18,
              12,
              18,
              48 + MediaQuery.viewPaddingOf(context).bottom,
            ),
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: context.planner.line,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Шаблоны',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 5),
              Text(
                'Готовые ритуалы, которые легко сделать своими',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 18),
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
                label: Text('Начать ${_date(start)}'),
              ),
              const SizedBox(height: 14),
              for (final template in plannerTemplates)
                Padding(
                  padding: const EdgeInsets.only(bottom: 11),
                  child: PlannerPressable(
                    onTap: () => Navigator.pop(
                      context,
                      TemplateSelection(template, start),
                    ),
                    borderRadius: 26,
                    child: PlannerSurface(
                      radius: 26,
                      padding: const EdgeInsets.all(16),
                      color: context.planner.surfaceRaised,
                      child: Row(
                        children: [
                          Container(
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: context.planner.sageSoft,
                              borderRadius: const BorderRadius.only(
                                topLeft: Radius.circular(21),
                                topRight: Radius.circular(13),
                                bottomLeft: Radius.circular(13),
                                bottomRight: Radius.circular(21),
                              ),
                            ),
                            child: Icon(
                              template.icon,
                              color: context.planner.sage,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  template.title,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${template.subtitle} · ${template.tasks.length} задач',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.arrow_outward_rounded, size: 19),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<ParsedQuickTask?> showQuickAddSheet(BuildContext context) {
  return showModalBottomSheet<ParsedQuickTask>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const _QuickAddSheet(),
  );
}

class _QuickAddSheet extends StatefulWidget {
  const _QuickAddSheet();

  @override
  State<_QuickAddSheet> createState() => _QuickAddSheetState();
}

class _QuickAddSheetState extends State<_QuickAddSheet> {
  final TextEditingController _controller = TextEditingController();

  ParsedQuickTask? get _parsed =>
      _controller.text.trim().isEmpty ? null : parseQuickTask(_controller.text);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final parsed = _parsed;
    return Material(
      color: context.planner.surface,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
      clipBehavior: Clip.antiAlias,
      child: AnimatedPadding(
        duration: PlannerMotion.standard,
        curve: PlannerMotion.curve,
        padding: EdgeInsets.only(
          bottom:
              MediaQuery.viewInsetsOf(context).bottom +
              MediaQuery.viewPaddingOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Быстрое добавление',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 5),
              const Text('Например: «Позвонить клиенту завтра в 14:30 важно»'),
              const SizedBox(height: 14),
              TextField(
                controller: _controller,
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
                    color: context.planner.surfaceRaised,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: context.planner.line),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 7,
                    children: [
                      _PreviewChip(
                        icon: parsed.priority.icon,
                        text: parsed.priority.label,
                        color: parsed.priority.color,
                      ),
                      if (parsed.scheduledDay != null)
                        _PreviewChip(
                          icon: Icons.event_rounded,
                          text: _date(parsed.scheduledDay!),
                        ),
                      if (parsed.reminderAt != null)
                        _PreviewChip(
                          icon: Icons.alarm_rounded,
                          text:
                              '${parsed.reminderAt!.hour.toString().padLeft(2, '0')}:${parsed.reminderAt!.minute.toString().padLeft(2, '0')}',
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
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(58),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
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
                padding: EdgeInsets.fromLTRB(
                  14,
                  14,
                  14,
                  14 + MediaQuery.viewPaddingOf(context).bottom,
                ),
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
  return showModalBottomSheet<List<TaskTag>>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: .86,
        maxChildSize: .94,
        builder: (context, controller) => Material(
          color: context.planner.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(36)),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Направления',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          Text(
                            'Цвет и символ для каждой сферы жизни',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    PlannerIconButton(
                      onPressed: () async {
                        final tag = await _showTagEditor(
                          context,
                          initialColor:
                              _tagColorOptions[tags.length %
                                  _tagColorOptions.length],
                        );
                        if (tag != null) setState(() => tags.add(tag));
                      },
                      icon: Icons.add_rounded,
                      tooltip: 'Новое направление',
                      emphasized: true,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  controller: controller,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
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
                padding: EdgeInsets.fromLTRB(
                  16,
                  16,
                  16,
                  16 + MediaQuery.viewPaddingOf(context).bottom,
                ),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.pop(context, tags),
                    child: const Text('Сохранить направления'),
                  ),
                ),
              ),
            ],
          ),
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
                  runSpacing: 9,
                  children: _tagColorOptions
                      .map(
                        (value) => GestureDetector(
                          key: ValueKey<String>('tag_color_$value'),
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
      child: PlannerPressable(
        onTap: onTap,
        borderRadius: 26,
        child: Container(
          height: 104,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withValues(alpha: .23),
                color.withValues(alpha: .08),
              ],
            ),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(28),
              topRight: Radius.circular(18),
              bottomLeft: Radius.circular(18),
              bottomRight: Radius.circular(28),
            ),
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
                        borderRadius: const BorderRadius.only(
                          topLeft: Radius.circular(22),
                          topRight: Radius.circular(13),
                          bottomLeft: Radius.circular(13),
                          bottomRight: Radius.circular(22),
                        ),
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
                              fontWeight: FontWeight.w800,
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
