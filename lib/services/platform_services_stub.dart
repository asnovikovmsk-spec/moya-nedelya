import 'extras_store.dart';
import 'platform_services.dart';
import 'progress_store.dart';
import 'reminder_service.dart';
import 'task_store.dart';
import 'widget_sync_service.dart';

PlatformAppServices createPlatformAppServices() => PlatformAppServices(
  taskStore: MemoryTaskStore(),
  progressStore: MemoryProgressStore(),
  extrasStore: MemoryExtrasStore(),
  reminders: const NoopReminderScheduler(),
  widgetSync: const WidgetSyncService(enabled: false),
);
