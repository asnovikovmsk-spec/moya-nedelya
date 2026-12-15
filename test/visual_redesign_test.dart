import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:weekly_task_manager/design/planner_design.dart';
import 'package:weekly_task_manager/main.dart';
import 'package:weekly_task_manager/models/planner_extras.dart';
import 'package:weekly_task_manager/models/planner_task.dart';
import 'package:weekly_task_manager/models/player_progress.dart';
import 'package:weekly_task_manager/services/progress_store.dart';
import 'package:weekly_task_manager/services/reminder_service.dart';
import 'package:weekly_task_manager/services/task_store.dart';
import 'package:weekly_task_manager/screens/planner_splash_screen.dart';
import 'package:weekly_task_manager/widgets/planner_features_sheet.dart';
import 'package:weekly_task_manager/widgets/planner_guide_sheet.dart';
import 'package:weekly_task_manager/widgets/task_editor_sheet.dart';

void main() {
  final now = DateTime.now();
  final tasks = <PlannerTask>[
    PlannerTask(
      id: 'critical',
      notificationId: 101,
      title: 'Подготовить квартальный отчёт',
      description: 'Сверить итоговые показатели',
      priority: TaskPriority.critical,
      createdAt: now,
      scheduledDay: now,
      reminderAt: DateTime(now.year, now.month, now.day, 17, 30),
      tagId: 'work',
      subtasks: const [
        PlannerSubtask(id: 'a', title: 'Собрать данные', isCompleted: true),
        PlannerSubtask(id: 'b', title: 'Проверить выводы'),
      ],
    ),
    PlannerTask(
      id: 'medium',
      notificationId: 102,
      title: 'Вечерняя тренировка',
      priority: TaskPriority.medium,
      createdAt: now,
      scheduledDay: now.add(const Duration(days: 1)),
      tagId: 'health',
    ),
    PlannerTask(
      id: 'backlog',
      notificationId: 103,
      title: 'Выбрать книги на январь',
      priority: TaskPriority.unimportant,
      createdAt: now,
      tagId: 'study',
    ),
  ];

  Future<void> pumpPlanner(WidgetTester tester, {bool dark = false}) async {
    await tester.binding.setSurfaceSize(const Size(393, 873));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      WeeklyPlannerApp(
        initialTasks: tasks,
        initialProgress: const PlayerProgress(
          points: 186,
          totalCompleted: 18,
          currentStreak: 6,
          longestStreak: 9,
          focusMinutes: 155,
        ),
        store: MemoryTaskStore(tasks),
        progressStore: MemoryProgressStore(),
        reminders: const NoopReminderScheduler(),
        initialExtras: PlannerExtras(darkMode: dark),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('premium welcome splash', (tester) async {
    await tester.binding.setSurfaceSize(const Size(393, 873));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: PlannerTheme.create(Brightness.light),
        home: PlannerSplashScreen(onFinished: () {}),
      ),
    );
    await tester.runAsync(() async {
      await precacheImage(
        const AssetImage('assets/illustrations/welcome_planner_optimized.png'),
        tester.element(find.byType(PlannerSplashScreen)),
      );
    });
    await tester.pumpAndSettle();

    final screenCenter = tester.getCenter(find.byType(Scaffold));
    final artCenter = tester.getCenter(
      find.byKey(const ValueKey<String>('welcome_art_optical_center')),
    );
    expect(artCenter.dx - screenCenter.dx, closeTo(9.825, .5));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/premium_splash.png'),
    );
  });

  testWidgets('premium light surfaces', (tester) async {
    await pumpPlanner(tester);

    final weekSegment = tester.getSize(
      find.byKey(const ValueKey<String>('view_segment_week')),
    );
    final monthSegment = tester.getSize(
      find.byKey(const ValueKey<String>('view_segment_month')),
    );
    final weekSurface = tester.getSize(
      find.byKey(const ValueKey<String>('view_selection_surface_Неделя')),
    );
    expect(weekSegment.width, closeTo(monthSegment.width, .1));
    expect(weekSegment.width, greaterThan(150));
    expect(weekSurface.height, closeTo(40, .1));

    await tester.tap(find.text('Месяц'));
    await tester.pumpAndSettle();
    final monthSurface = tester.getSize(
      find.byKey(const ValueKey<String>('view_selection_surface_Месяц')),
    );
    expect(monthSurface.height, closeTo(40, .1));
    await tester.tap(find.text('Неделя'));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/premium_main_light.png'),
    );

    await tester.tap(find.byType(DrawerButton));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/premium_drawer.png'),
    );
  });

  testWidgets('premium dark surfaces', (tester) async {
    await pumpPlanner(tester, dark: true);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/premium_main_dark.png'),
    );

    await tester.tap(find.byType(DrawerButton));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/premium_drawer_dark.png'),
    );
    Navigator.of(tester.element(find.byType(Drawer))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Достижения и уровень').first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/premium_achievements_dark.png'),
    );
  });

  testWidgets('editor and focus remain adaptive', (tester) async {
    await pumpPlanner(tester);
    await tester.tap(find.text('Подготовить квартальный отчёт'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/premium_editor.png'),
    );
    Navigator.of(tester.element(find.byType(TaskEditorSheet))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.center_focus_strong_rounded).first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/premium_focus.png'),
    );
  });

  testWidgets('achievements and store visual smoke', (tester) async {
    await pumpPlanner(tester);
    await tester.tap(find.byTooltip('Достижения и уровень').first);
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/premium_achievements.png'),
    );
    Navigator.of(tester.element(find.text('Достижения'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DrawerButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Магазин наград'));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/premium_rewards.png'),
    );
  });

  testWidgets('secondary flows fit small and large phones', (tester) async {
    await pumpPlanner(tester);

    await tester.tap(find.byTooltip('Перейти к дате').first);
    await tester.pumpAndSettle();
    expect(find.text('Перейти к дате'), findsWidgets);
    await tester.tap(find.text('Отмена'));
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DrawerButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Шаблоны'));
    await tester.pumpAndSettle();
    expect(find.text('Рабочая неделя'), findsOneWidget);
    Navigator.of(tester.element(find.text('Шаблоны'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byType(DrawerButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Теги и направления'));
    await tester.pumpAndSettle();
    expect(find.text('Направления'), findsOneWidget);
    Navigator.of(tester.element(find.text('Направления'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Быстро добавить'));
    await tester.pumpAndSettle();
    expect(find.text('Быстрое добавление'), findsOneWidget);
    Navigator.of(tester.element(find.text('Быстрое добавление'))).pop();
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.center_focus_strong_rounded).first);
    await tester.pumpAndSettle();
    await tester.binding.setSurfaceSize(const Size(320, 568));
    await tester.pumpAndSettle();
    expect(find.text('Начать фокус'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('bottom actions and guide ending fit a small phone', (
    tester,
  ) async {
    await pumpPlanner(tester);
    await tester.binding.setSurfaceSize(const Size(320, 568));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Добавить в общий список'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Добавить задачу'),
      260,
      scrollable: find
          .descendant(
            of: find.byKey(const ValueKey<String>('task_editor_scroll')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(
      tester.getBottomRight(find.text('Добавить задачу')).dy,
      lessThan(568),
    );
    Navigator.of(tester.element(find.text('Новая задача'))).pop();
    await tester.pumpAndSettle();

    showPlannerGuide(tester.element(find.byType(Scaffold).first));
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(MaterialApp)), const Size(320, 568));
    const lastGuideLine =
        'Нажмите галочку у задачи, чтобы завершить её: карточка станет нежно-зелёной.';
    await tester.fling(
      find.byKey(const ValueKey<String>('planner_guide_scroll')),
      const Offset(0, -6000),
      9000,
    );
    await tester.pumpAndSettle();
    expect(tester.getBottomRight(find.text(lastGuideLine)).dy, lessThan(568));
    expect(tester.takeException(), isNull);
  });

  testWidgets('new direction offers an extended color palette', (tester) async {
    await pumpPlanner(tester);
    showTagManager(
      tester.element(find.byType(Scaffold).first),
      defaultTaskTags,
      tasks,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Новое направление'));
    await tester.pumpAndSettle();

    final colorOptions = find.byWidgetPredicate(
      (widget) =>
          widget.key is ValueKey<String> &&
          (widget.key! as ValueKey<String>).value.startsWith('tag_color_'),
    );
    expect(colorOptions, findsNWidgets(24));
    expect(tester.takeException(), isNull);
  });
}
