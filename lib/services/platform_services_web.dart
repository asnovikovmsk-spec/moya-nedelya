import 'browser_stores.dart';
import 'platform_services.dart';
import 'reminder_service_web.dart';
import 'widget_sync_service.dart';

PlatformAppServices createPlatformAppServices() => PlatformAppServices(
  taskStore: BrowserTaskStore(),
  progressStore: BrowserProgressStore(),
  extrasStore: BrowserExtrasStore(),
  reminders: WebReminderScheduler(),
  widgetSync: const WidgetSyncService(enabled: false),
);
