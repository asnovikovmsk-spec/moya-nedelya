import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'design/planner_design.dart';
import 'models/planner_task.dart';
import 'models/player_progress.dart';
import 'models/planner_extras.dart';
import 'screens/weekly_planner_screen.dart';
import 'screens/planner_splash_screen.dart';
import 'services/reminder_service.dart';
import 'services/progress_store.dart';
import 'services/task_store.dart';
import 'services/extras_store.dart';
import 'services/backup_service.dart';
import 'services/cloud_sync_service.dart';
import 'services/platform_services.dart';
import 'services/widget_sync_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: Color(0xFFF4EDDF),
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  final platformServices = createPlatformAppServices();
  final store = platformServices.taskStore;
  var tasks = await store.load();
  final progressStore = platformServices.progressStore;
  final extrasStore = platformServices.extrasStore;
  var extras = await extrasStore.load() ?? const PlannerExtras();
  var progress = await progressStore.load();
  if (progress == null) {
    progress = PlayerProgress.fromCompletedTasks(tasks);
    tasks = tasks
        .map(
          (task) => task.isCompleted && !task.rewardClaimed
              ? task.copyWith(rewardClaimed: true)
              : task,
        )
        .toList();
    await store.save(tasks);
    await progressStore.save(progress);
  }
  final cloudSync = await initializeCloudSyncService();
  if (cloudSync.signedIn) {
    final remote = await cloudSync.pull();
    if (remote != null) {
      tasks = remote.tasks;
      progress = remote.progress;
      extras = remote.extras;
      await Future.wait([
        store.save(tasks),
        progressStore.save(progress),
        extrasStore.save(extras),
      ]);
    } else {
      await cloudSync.push(
        PlannerBackup(tasks: tasks, progress: progress, extras: extras),
      );
    }
  }
  ReminderScheduler reminders = platformServices.reminders;
  try {
    await reminders.initialize();
    await reminders.restore(tasks);
  } on Object {
    reminders = const NoopReminderScheduler();
  }

  runApp(
    WeeklyPlannerApp(
      initialTasks: tasks,
      initialProgress: progress,
      store: store,
      progressStore: progressStore,
      reminders: reminders,
      initialExtras: extras,
      extrasStore: extrasStore,
      widgetSync: platformServices.widgetSync,
      cloudSync: cloudSync,
    ),
  );
}

class WeeklyPlannerApp extends StatefulWidget {
  const WeeklyPlannerApp({
    super.key,
    required this.initialTasks,
    required this.initialProgress,
    required this.store,
    required this.progressStore,
    required this.reminders,
    this.initialExtras = const PlannerExtras(),
    this.extrasStore,
    this.widgetSync = const WidgetSyncService(),
    this.cloudSync,
  });

  final List<PlannerTask> initialTasks;
  final PlayerProgress initialProgress;
  final TaskStore store;
  final ProgressStore progressStore;
  final ReminderScheduler reminders;
  final PlannerExtras initialExtras;
  final ExtrasStore? extrasStore;
  final WidgetSyncService widgetSync;
  final CloudSyncService? cloudSync;

  @override
  State<WeeklyPlannerApp> createState() => _WeeklyPlannerAppState();
}

class _WeeklyPlannerAppState extends State<WeeklyPlannerApp> {
  late bool _darkMode;
  late final CloudSyncService _cloudSync;
  bool _showWelcome = true;

  @override
  void initState() {
    super.initState();
    _cloudSync = widget.cloudSync ?? NoopCloudSyncService();
    _darkMode = widget.initialExtras.darkMode;
    _applySystemTheme();
  }

  void _applySystemTheme() {
    final dark = _darkMode;
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: dark ? Brightness.light : Brightness.dark,
        systemNavigationBarColor: dark
            ? PlannerColors.dark.canvas
            : PlannerColors.light.canvas,
        systemNavigationBarIconBrightness: dark
            ? Brightness.light
            : Brightness.dark,
      ),
    );
  }

  void _changeTheme(bool darkMode) {
    if (_darkMode == darkMode) return;
    setState(() => _darkMode = darkMode);
    _applySystemTheme();
  }

  @override
  void dispose() {
    _cloudSync.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Мой план',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ru', 'RU'),
      supportedLocales: const [Locale('ru', 'RU')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: _plannerTheme(Brightness.light),
      darkTheme: _plannerTheme(Brightness.dark),
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      home: ColoredBox(
        color: _darkMode
            ? PlannerColors.dark.canvas
            : PlannerColors.light.canvas,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 420),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          layoutBuilder: (currentChild, previousChildren) => Stack(
            fit: StackFit.expand,
            children: [...previousChildren, ?currentChild],
          ),
          child: _showWelcome
              ? PlannerSplashScreen(
                  key: const ValueKey<String>('planner_welcome'),
                  onFinished: () {
                    if (mounted) setState(() => _showWelcome = false);
                  },
                )
              : WeeklyPlannerScreen(
                  key: const ValueKey<String>('weekly_planner'),
                  initialTasks: widget.initialTasks,
                  initialProgress: widget.initialProgress,
                  store: widget.store,
                  progressStore: widget.progressStore,
                  reminders: widget.reminders,
                  initialExtras: widget.initialExtras,
                  extrasStore:
                      widget.extrasStore ??
                      MemoryExtrasStore(widget.initialExtras),
                  widgetSync: widget.widgetSync,
                  cloudSync: _cloudSync,
                  onThemeChanged: _changeTheme,
                ),
        ),
      ),
    );
  }

  ThemeData _plannerTheme(Brightness brightness) =>
      PlannerTheme.create(brightness);
}
