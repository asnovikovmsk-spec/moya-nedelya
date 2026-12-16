import 'extras_store.dart';
import 'platform_services_stub.dart'
    if (dart.library.io) 'platform_services_io.dart'
    if (dart.library.html) 'platform_services_web.dart'
    as platform;
import 'progress_store.dart';
import 'reminder_service.dart';
import 'task_store.dart';
import 'widget_sync_service.dart';

class PlatformAppServices {
  const PlatformAppServices({
    required this.taskStore,
    required this.progressStore,
    required this.extrasStore,
    required this.reminders,
    required this.widgetSync,
  });

  final TaskStore taskStore;
  final ProgressStore progressStore;
  final ExtrasStore extrasStore;
  final ReminderScheduler reminders;
  final WidgetSyncService widgetSync;
}

PlatformAppServices createPlatformAppServices() =>
    platform.createPlatformAppServices();
