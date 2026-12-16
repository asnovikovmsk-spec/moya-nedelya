import 'file_stores.dart';
import 'platform_services.dart';
import 'reminder_service_native.dart';
import 'widget_sync_service.dart';

PlatformAppServices createPlatformAppServices() => PlatformAppServices(
  taskStore: FileTaskStore(),
  progressStore: FileProgressStore(),
  extrasStore: FileExtrasStore(),
  reminders: LocalReminderScheduler(),
  widgetSync: const WidgetSyncService(),
);
