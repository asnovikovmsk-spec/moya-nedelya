package ru.weeklyplanner.weekly_task_manager

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var quickAddLaunch = false
    private var widgetChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: android.os.Bundle?) {
        quickAddLaunch = intent?.getBooleanExtra("quick_add", false) == true
        super.onCreate(savedInstanceState)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        if (intent.getBooleanExtra("quick_add", false)) {
            quickAddLaunch = true
            if (widgetChannel != null) {
                widgetChannel?.invokeMethod("quickAddRequested", null)
                quickAddLaunch = false
                intent.removeExtra("quick_add")
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        widgetChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "weekly_planner/widget")
        widgetChannel?.setMethodCallHandler { call, result ->
                when (call.method) {
                    "consumeQuickAddLaunch" -> {
                        val value = quickAddLaunch || intent?.getBooleanExtra("quick_add", false) == true
                        quickAddLaunch = false
                        intent?.removeExtra("quick_add")
                        result.success(value)
                    }
                    "sync" -> {
                        val titles = call.argument<List<String>>("titles") ?: emptyList()
                        val completed = call.argument<Int>("completed") ?: 0
                        val total = call.argument<Int>("total") ?: 0
                        getSharedPreferences(PlannerWidgetProvider.PREFS_NAME, MODE_PRIVATE)
                            .edit()
                            .putString("titles", titles.joinToString("\u001F"))
                            .putInt("completed", completed)
                            .putInt("total", total)
                            .apply()
                        val manager = AppWidgetManager.getInstance(this)
                        val component = ComponentName(this, PlannerWidgetProvider::class.java)
                        PlannerWidgetProvider.updateAll(this, manager, manager.getAppWidgetIds(component))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
