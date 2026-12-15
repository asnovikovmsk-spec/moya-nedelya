import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'models/planner_task.dart';
import 'models/player_progress.dart';
import 'models/planner_extras.dart';
import 'screens/weekly_planner_screen.dart';
import 'services/reminder_service.dart';
import 'services/progress_store.dart';
import 'services/task_store.dart';
import 'services/extras_store.dart';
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

  final store = FileTaskStore();
  var tasks = await store.load();
  final progressStore = FileProgressStore();
  final extrasStore = FileExtrasStore();
  final extras = await extrasStore.load() ?? const PlannerExtras();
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
  ReminderScheduler reminders = LocalReminderScheduler();
  try {
    await reminders.initialize();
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
      widgetSync: const WidgetSyncService(),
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
  });

  final List<PlannerTask> initialTasks;
  final PlayerProgress initialProgress;
  final TaskStore store;
  final ProgressStore progressStore;
  final ReminderScheduler reminders;
  final PlannerExtras initialExtras;
  final ExtrasStore? extrasStore;
  final WidgetSyncService widgetSync;

  @override
  State<WeeklyPlannerApp> createState() => _WeeklyPlannerAppState();
}

class _WeeklyPlannerAppState extends State<WeeklyPlannerApp> {
  late bool _darkMode;

  @override
  void initState() {
    super.initState();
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
            ? const Color(0xFF151815)
            : const Color(0xFFF4EDDF),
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
      home: WeeklyPlannerScreen(
        initialTasks: widget.initialTasks,
        initialProgress: widget.initialProgress,
        store: widget.store,
        progressStore: widget.progressStore,
        reminders: widget.reminders,
        initialExtras: widget.initialExtras,
        extrasStore:
            widget.extrasStore ?? MemoryExtrasStore(widget.initialExtras),
        widgetSync: widget.widgetSync,
        onThemeChanged: _changeTheme,
      ),
    );
  }

  ThemeData _plannerTheme(Brightness brightness) {
    const seed = Color(0xFF6F8061);
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      surface: dark ? const Color(0xFF1C211C) : const Color(0xFFFFFCF7),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      visualDensity: VisualDensity.standard,
      scaffoldBackgroundColor: dark
          ? const Color(0xFF151815)
          : const Color(0xFFF4EDDF),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 1.6),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(17)),
        elevation: 3,
        focusElevation: 3,
        hoverElevation: 4,
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.72),
        thickness: 1,
        space: 1,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        surfaceTintColor: Colors.transparent,
      ),
      cardTheme: CardThemeData(
        color: scheme.surfaceContainerLow,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
