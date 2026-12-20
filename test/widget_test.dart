import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weekly_task_manager/main.dart';
import 'package:weekly_task_manager/models/planner_task.dart';
import 'package:weekly_task_manager/models/player_progress.dart';
import 'package:weekly_task_manager/models/planner_extras.dart';
import 'package:weekly_task_manager/services/backup_service.dart';
import 'package:weekly_task_manager/services/extras_store.dart';
import 'package:weekly_task_manager/services/quick_add_parser.dart';
import 'package:weekly_task_manager/services/progress_store.dart';
import 'package:weekly_task_manager/services/reminder_service.dart';
import 'package:weekly_task_manager/services/task_store.dart';

void main() {
  test('задача сохраняет все поля при сериализации', () {
    final task = PlannerTask(
      id: '42',
      notificationId: 42,
      title: 'Подготовить отчёт',
      description: 'До совещания',
      priority: TaskPriority.critical,
      createdAt: DateTime(2026, 12, 13, 9),
      scheduledDay: DateTime(2026, 12, 14),
      reminderAt: DateTime(2026, 12, 14, 10, 30),
      isCompleted: true,
      rewardClaimed: true,
      completedAt: DateTime(2026, 12, 14, 11),
      focusMinutes: 25,
      tagId: 'work',
      recurrence: const TaskRecurrence(pattern: RecurrencePattern.weekly),
      subtasks: const [
        PlannerSubtask(id: 's1', title: 'Проверить данные', isCompleted: true),
      ],
    );

    final restored = PlannerTask.fromJson(task.toJson());

    expect(restored.title, task.title);
    expect(restored.priority, TaskPriority.critical);
    expect(restored.reminderAt, DateTime(2026, 12, 14, 10, 30));
    expect(restored.isCompleted, isTrue);
    expect(restored.rewardClaimed, isTrue);
    expect(restored.recurrence?.pattern, RecurrencePattern.weekly);
    expect(restored.subtasks.single.title, 'Проверить данные');
    expect(restored.focusMinutes, 25);
    expect(restored.tagId, 'work');
  });

  test('очки, штрафы и уровни рассчитываются корректно', () {
    var progress = const PlayerProgress();
    progress = progress.award(TaskPriority.critical);
    progress = progress.award(TaskPriority.important);
    progress = progress.award(TaskPriority.medium);
    progress = progress.award(TaskPriority.unimportant);

    expect(progress.points, 28);
    expect(progress.totalCompleted, 4);
    expect(progress.criticalCompleted, 1);

    progress = progress.penalizeMove(TaskPriority.critical);
    progress = progress.penalizeMove(TaskPriority.important);
    progress = progress.penalizeMove(TaskPriority.medium);
    progress = progress.penalizeMove(TaskPriority.unimportant);
    expect(progress.points, 24);
    expect(progress.totalMoves, 4);

    progress = progress.addUnreadAchievements(2);
    expect(progress.unreadAchievements, 2);
    progress = progress.markAchievementsSeen();
    expect(progress.unreadAchievements, 0);

    progress = progress.recordFocusSession(25);
    expect(progress.focusSessions, 1);
    expect(progress.focusMinutes, 25);
    progress = progress.recordProductiveDay(DateTime(2026, 12, 10));
    progress = progress.recordProductiveDay(DateTime(2026, 12, 11));
    expect(progress.currentStreak, 2);
    expect(progress.totalEarnedPoints, 28);
    expect(progress.totalPenaltyPoints, 4);
    final levelBeforePurchase = levelStatusFor(progress.points).level;
    progress = progress.spendPoints(10);
    expect(progress.points, 24);
    expect(progress.rewardBalance, 14);
    expect(levelStatusFor(progress.points).level, levelBeforePurchase);

    final pointsForLevel100 = List<int>.generate(
      99,
      (index) => pointsNeededForLevel(index + 1),
    ).fold<int>(0, (sum, value) => sum + value);
    expect(levelStatusFor(pointsForLevel100).level, 100);
    expect(levelStatusFor(pointsForLevel100 - 1).level, 99);
  });

  test('быстрое добавление распознаёт дату, время и приоритет', () {
    final parsed = parseQuickTask(
      'Позвонить клиенту завтра в 14:30 важно',
      now: DateTime(2026, 12, 15, 10),
    );

    expect(parsed.title, 'Позвонить клиенту');
    expect(parsed.priority, TaskPriority.important);
    expect(parsed.scheduledDay, DateTime(2026, 12, 16));
    expect(parsed.reminderAt, DateTime(2026, 12, 16, 14, 30));
  });

  test('резервная копия сохраняет задачи, прогресс, теги и награды', () {
    final task = PlannerTask(
      id: 'backup-task',
      notificationId: 7,
      title: 'Проверить копию',
      priority: TaskPriority.medium,
      createdAt: DateTime(2026, 12, 15),
      tagId: 'work',
    );
    final extras = PlannerExtras(
      darkMode: true,
      redemptions: <RewardRedemption>[
        RewardRedemption(
          id: 'reward-1',
          rewardId: 'coffee',
          title: 'Кофе',
          cost: 40,
          redeemedAt: DateTime(2026, 12, 15),
        ),
      ],
    );
    const service = BackupService();
    final restored = service.decode(
      service.encode(
        PlannerBackup(
          tasks: <PlannerTask>[task],
          progress: const PlayerProgress(points: 77),
          extras: extras,
        ),
      ),
    );

    expect(restored.tasks.single.tagId, 'work');
    expect(restored.progress.points, 77);
    expect(restored.extras.tags.length, 4);
    expect(restored.extras.tags.first.iconKey, 'work');
    expect(restored.extras.darkMode, isTrue);
    expect(restored.extras.redemptions.single.title, 'Кофе');
    expect(restored.extras.redemptions.single.rewardId, 'coffee');
  });

  test('повторения вычисляют следующую дату', () {
    final friday = DateTime(2026, 12, 18);
    expect(
      nextRecurrenceDate(
        friday,
        const TaskRecurrence(pattern: RecurrencePattern.daily),
      ),
      DateTime(2026, 12, 19),
    );
    expect(
      nextRecurrenceDate(
        friday,
        const TaskRecurrence(pattern: RecurrencePattern.weekdays),
      ),
      DateTime(2026, 12, 21),
    );
    expect(
      nextRecurrenceDate(
        friday,
        const TaskRecurrence(
          pattern: RecurrencePattern.custom,
          weekdays: [DateTime.wednesday, DateTime.sunday],
        ),
      ),
      DateTime(2026, 12, 20),
    );
  });

  test('на день действует лимит задач и приоритетов', () {
    final day = DateTime(2026, 12, 14);
    PlannerTask task(String id, TaskPriority priority) => PlannerTask(
      id: id,
      notificationId: int.parse(id),
      title: 'Задача $id',
      priority: priority,
      createdAt: day,
      scheduledDay: day,
    );

    final tasks = <PlannerTask>[
      task('1', TaskPriority.critical),
      task('2', TaskPriority.important),
    ];
    expect(
      validateDayCapacity(
        tasks: tasks,
        day: day,
        priority: TaskPriority.critical,
      ),
      contains('одну критичную'),
    );
    expect(
      validateDayCapacity(
        tasks: tasks,
        day: day,
        priority: TaskPriority.important,
      ),
      contains('одну важную'),
    );
    tasks.addAll([
      task('3', TaskPriority.medium),
      task('4', TaskPriority.medium),
      task('5', TaskPriority.unimportant),
    ]);
    expect(
      validateDayCapacity(
        tasks: tasks,
        day: day,
        priority: TaskPriority.medium,
      ),
      contains('не более 5'),
    );
  });

  test('ограничения переноса зависят от приоритета', () {
    final day = DateTime(2026, 12, 13);

    expect(
      isTaskMoveAllowed(
        TaskPriority.critical,
        day,
        day.add(const Duration(days: 1)),
      ),
      isTrue,
    );
    expect(
      isTaskMoveAllowed(
        TaskPriority.critical,
        day,
        day.add(const Duration(days: 2)),
      ),
      isFalse,
    );
    expect(
      isTaskMoveAllowed(
        TaskPriority.important,
        day,
        day.add(const Duration(days: 2)),
      ),
      isTrue,
    );
    expect(
      isTaskMoveAllowed(
        TaskPriority.important,
        day,
        day.add(const Duration(days: 3)),
      ),
      isFalse,
    );
    expect(
      isTaskMoveAllowed(
        TaskPriority.medium,
        day,
        day.add(const Duration(days: 365)),
      ),
      isTrue,
    );
    expect(
      isTaskMoveAllowed(
        TaskPriority.unimportant,
        day,
        day.add(const Duration(days: 365)),
      ),
      isTrue,
    );
    expect(
      isTaskMoveAllowed(
        TaskPriority.critical,
        day,
        day.subtract(const Duration(days: 30)),
      ),
      isTrue,
    );
  });

  testWidgets('при запуске показывается фирменная заставка', (tester) async {
    await tester.pumpWidget(
      WeeklyPlannerApp(
        initialTasks: const <PlannerTask>[],
        initialProgress: const PlayerProgress(),
        store: MemoryTaskStore(),
        progressStore: MemoryProgressStore(),
        reminders: const NoopReminderScheduler(),
      ),
    );
    await tester.pump();

    expect(
      find.byKey(const ValueKey<String>('planner_welcome')),
      findsOneWidget,
    );
    expect(find.text('Спокойный план. Видимый прогресс.'), findsOneWidget);
    expect(find.text('ПЛАН · ФОКУС · РИТМ'), findsNothing);
    expect(
      find.image(
        const AssetImage('assets/illustrations/welcome_planner_optimized.png'),
      ),
      findsOneWidget,
    );

    await tester.pump(const Duration(milliseconds: 1500));
    expect(
      find.byKey(const ValueKey<String>('planner_welcome')),
      findsOneWidget,
    );

    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey<String>('weekly_planner')),
      findsOneWidget,
    );
  });

  testWidgets('главный экран показывает неделю и общий список', (tester) async {
    await tester.pumpWidget(
      WeeklyPlannerApp(
        initialTasks: const <PlannerTask>[],
        initialProgress: const PlayerProgress(),
        store: MemoryTaskStore(),
        progressStore: MemoryProgressStore(),
        reminders: const NoopReminderScheduler(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Мой план'), findsOneWidget);
    expect(find.text('Общий список'), findsOneWidget);
    expect(find.text('СЕГОДНЯ'), findsOneWidget);
    expect(find.byTooltip('Быстро добавить'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('add_to_backlog_fab')),
      findsOneWidget,
    );
    expect(
      tester
          .getTopLeft(find.byKey(const ValueKey<String>('add_to_backlog_fab')))
          .dy,
      lessThan(tester.getTopLeft(find.byTooltip('Быстро добавить')).dy),
    );
    final plusBottom = tester
        .getBottomRight(
          find.byKey(const ValueKey<String>('add_to_backlog_fab')),
        )
        .dy;
    final quickTop = tester.getTopLeft(find.byTooltip('Быстро добавить')).dy;
    expect(quickTop - plusBottom, greaterThanOrEqualTo(18));

    await tester.tap(find.byTooltip('Перейти к дате').first);
    await tester.pumpAndSettle();
    expect(find.text('Перейти к дате'), findsWidgets);
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Месяц'));
    await tester.pumpAndSettle();
    expect(find.text('В этом месяце задач нет'), findsOneWidget);

    expect(find.byTooltip('Инструкция'), findsNothing);
    await tester.tap(find.byType(DrawerButton));
    await tester.pumpAndSettle();
    expect(find.text('Быстро добавить'), findsNothing);
    await tester.drag(find.byType(Drawer), const Offset(0, -450));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Инструкция'));
    await tester.pumpAndSettle();
    expect(find.text('Как пользоваться планнером'), findsOneWidget);
  });

  testWidgets(
    'приоритет выбирается современной карточкой без галочки и очков',
    (tester) async {
      await tester.pumpWidget(
        WeeklyPlannerApp(
          initialTasks: const <PlannerTask>[],
          initialProgress: const PlayerProgress(),
          store: MemoryTaskStore(),
          progressStore: MemoryProgressStore(),
          reminders: const NoopReminderScheduler(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Добавить в общий список'));
      await tester.pumpAndSettle();

      expect(find.text('Критичный'), findsOneWidget);
      expect(find.text('Важно'), findsOneWidget);
      expect(
        find.ancestor(
          of: find.text('Критичный'),
          matching: find.byType(ChoiceChip),
        ),
        findsNothing,
      );
      expect(find.textContaining('+10'), findsNothing);
      expect(find.textContaining('+8'), findsNothing);
    },
  );

  testWidgets(
    'плюс рядом с быстрым добавлением открывает задачу для общего списка',
    (tester) async {
      await tester.pumpWidget(
        WeeklyPlannerApp(
          initialTasks: const <PlannerTask>[],
          initialProgress: const PlayerProgress(),
          store: MemoryTaskStore(),
          progressStore: MemoryProgressStore(),
          reminders: const NoopReminderScheduler(),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey<String>('add_to_backlog_fab')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Новая задача'), findsOneWidget);
      expect(find.text('Добавить задачу'), findsOneWidget);
    },
  );

  testWidgets('общий список сворачивается даже с одной задачей', (
    tester,
  ) async {
    final task = PlannerTask(
      id: 'backlog',
      notificationId: 99,
      title: 'Задача без даты',
      priority: TaskPriority.medium,
      createdAt: DateTime.now(),
    );
    await tester.pumpWidget(
      WeeklyPlannerApp(
        initialTasks: [task],
        initialProgress: const PlayerProgress(),
        store: MemoryTaskStore([task]),
        progressStore: MemoryProgressStore(),
        reminders: const NoopReminderScheduler(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Задача без даты'), findsOneWidget);
    await tester.tap(find.text('Общий список'));
    await tester.pumpAndSettle();
    expect(find.text('Задача без даты'), findsNothing);
  });

  testWidgets('тёмная тема переключается из левого меню и сохраняется', (
    tester,
  ) async {
    final extrasStore = MemoryExtrasStore(const PlannerExtras());
    await tester.pumpWidget(
      WeeklyPlannerApp(
        initialTasks: const <PlannerTask>[],
        initialProgress: const PlayerProgress(),
        store: MemoryTaskStore(),
        progressStore: MemoryProgressStore(),
        reminders: const NoopReminderScheduler(),
        extrasStore: extrasStore,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DrawerButton));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    final scaffoldContext = tester.element(find.byType(Scaffold).first);
    expect(Theme.of(scaffoldContext).brightness, Brightness.dark);
    expect(extrasStore.extras?.darkMode, isTrue);
  });

  testWidgets('магазин списывает кошелёк, но не снижает уровень', (
    tester,
  ) async {
    final progressStore = MemoryProgressStore();
    final extrasStore = MemoryExtrasStore(const PlannerExtras());
    await tester.pumpWidget(
      WeeklyPlannerApp(
        initialTasks: const <PlannerTask>[],
        initialProgress: const PlayerProgress(points: 100, highestLevel: 4),
        store: MemoryTaskStore(),
        progressStore: progressStore,
        reminders: const NoopReminderScheduler(),
        extrasStore: extrasStore,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DrawerButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Магазин наград'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Кофе'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Получить за 40'));
    await tester.pumpAndSettle();

    expect(find.text('До понедельника'), findsOneWidget);
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();

    expect(progressStore.progress?.points, 100);
    expect(progressStore.progress?.rewardBalance, 60);
    expect(progressStore.progress?.highestLevel, 4);
    expect(extrasStore.extras?.redemptions.single.rewardId, 'coffee');
  });

  testWidgets('индикатор достижений исчезает после просмотра', (tester) async {
    final progressStore = MemoryProgressStore();
    await tester.pumpWidget(
      WeeklyPlannerApp(
        initialTasks: const [],
        initialProgress: const PlayerProgress(unreadAchievements: 1),
        store: MemoryTaskStore(),
        progressStore: progressStore,
        reminders: const NoopReminderScheduler(),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester
          .widgetList<Badge>(find.byType(Badge))
          .any((badge) => badge.isLabelVisible),
      isTrue,
    );
    await tester.tap(find.byTooltip('Достижения и уровень'));
    await tester.pumpAndSettle();

    expect(
      tester
          .widgetList<Badge>(find.byType(Badge))
          .every((badge) => !badge.isLabelVisible),
      isTrue,
    );
    expect(progressStore.progress?.unreadAchievements, 0);
  });

  testWidgets('отмеченная задача визуально остаётся в списке', (tester) async {
    final today = DateTime.now();
    final task = PlannerTask(
      id: '1',
      notificationId: 1,
      title: 'Позвонить клиенту',
      priority: TaskPriority.important,
      createdAt: today,
      scheduledDay: today,
      rewardClaimed: true,
    );
    await tester.pumpWidget(
      WeeklyPlannerApp(
        initialTasks: <PlannerTask>[task],
        initialProgress: const PlayerProgress(),
        store: MemoryTaskStore(<PlannerTask>[task]),
        progressStore: MemoryProgressStore(),
        reminders: const NoopReminderScheduler(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();

    expect(find.text('Позвонить клиенту'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox).first).value, isTrue);
  });

  testWidgets('нажатие на карточку открывает редактор', (tester) async {
    final today = DateTime.now();
    final task = PlannerTask(
      id: 'tap-edit',
      notificationId: 123,
      title: 'Открыть редактор',
      priority: TaskPriority.medium,
      createdAt: today,
      scheduledDay: today,
    );
    await tester.pumpWidget(
      WeeklyPlannerApp(
        initialTasks: [task],
        initialProgress: const PlayerProgress(),
        store: MemoryTaskStore([task]),
        progressStore: MemoryProgressStore(),
        reminders: const NoopReminderScheduler(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Открыть редактор'));
    await tester.pumpAndSettle();
    expect(find.text('Удалить задачу'), findsOneWidget);
    expect(find.text('Повторение'), findsOneWidget);
    expect(find.text('Чек-лист'), findsOneWidget);
  });

  testWidgets(
    'редактор адаптируется к маленькому экрану и закрывается свайпом',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final today = DateTime.now();
      final task = PlannerTask(
        id: 'small-screen',
        notificationId: 321,
        title: 'Проверить маленький экран',
        priority: TaskPriority.medium,
        createdAt: today,
        scheduledDay: today,
      );
      await tester.pumpWidget(
        WeeklyPlannerApp(
          initialTasks: <PlannerTask>[task],
          initialProgress: const PlayerProgress(),
          store: MemoryTaskStore(<PlannerTask>[task]),
          progressStore: MemoryProgressStore(),
          reminders: const NoopReminderScheduler(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Проверить маленький экран'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Проверить маленький экран'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Удалить задачу'),
        240,
        scrollable: find
            .descendant(
              of: find.byKey(const ValueKey<String>('task_editor_scroll')),
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Scrollable &&
                    widget.axisDirection == AxisDirection.down,
              ),
            )
            .first,
      );
      expect(
        tester.getBottomRight(find.text('Удалить задачу')).dy,
        lessThan(568),
      );

      await tester.fling(
        find.byKey(const ValueKey<String>('task_editor_scroll')),
        const Offset(0, 1200),
        2500,
      );
      await tester.pumpAndSettle();
      final handle = find.byKey(const ValueKey<String>('task_editor_handle'));
      if (handle.evaluate().isNotEmpty) {
        await tester.drag(handle, const Offset(0, 500));
        await tester.pumpAndSettle();
      }
      expect(find.text('Удалить задачу'), findsNothing);
    },
  );

  testWidgets('завершение повторяющейся задачи создаёт следующий экземпляр', (
    tester,
  ) async {
    final today = DateTime.now();
    final task = PlannerTask(
      id: 'repeat',
      notificationId: 124,
      title: 'Ежедневная тренировка',
      priority: TaskPriority.medium,
      createdAt: today,
      scheduledDay: today,
      rewardClaimed: true,
      recurrence: const TaskRecurrence(pattern: RecurrencePattern.daily),
    );
    final store = MemoryTaskStore([task]);
    await tester.pumpWidget(
      WeeklyPlannerApp(
        initialTasks: [task],
        initialProgress: const PlayerProgress(),
        store: store,
        progressStore: MemoryProgressStore(),
        reminders: const NoopReminderScheduler(),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    final saved = await store.load();
    expect(saved, hasLength(2));
    expect(
      saved.any(
        (item) =>
            item.id != task.id &&
            item.scheduledDay != null &&
            item.scheduledDay!.day == today.add(const Duration(days: 1)).day,
      ),
      isTrue,
    );
  });
}
