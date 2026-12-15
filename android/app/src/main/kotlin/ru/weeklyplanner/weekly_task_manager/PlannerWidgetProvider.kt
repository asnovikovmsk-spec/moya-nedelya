package ru.weeklyplanner.weekly_task_manager

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews

class PlannerWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        updateAll(context, manager, ids)
    }

    companion object {
        const val PREFS_NAME = "planner_widget"

        fun updateAll(context: Context, manager: AppWidgetManager, ids: IntArray) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val titles = prefs.getString("titles", "")
                ?.split("\u001F")
                ?.filter { it.isNotBlank() }
                ?: emptyList()
            val completed = prefs.getInt("completed", 0)
            val total = prefs.getInt("total", 0)
            for (id in ids) {
                val views = RemoteViews(context.packageName, R.layout.planner_widget)
                views.setTextViewText(R.id.widget_progress_text, "$completed из $total")
                views.setProgressBar(R.id.widget_progress, if (total == 0) 1 else total, completed, false)
                val titleIds = intArrayOf(R.id.widget_task_1, R.id.widget_task_2, R.id.widget_task_3, R.id.widget_task_4)
                for (index in titleIds.indices) {
                    val text = titles.getOrNull(index)
                    views.setViewVisibility(titleIds[index], if (text == null) View.GONE else View.VISIBLE)
                    if (text != null) views.setTextViewText(titleIds[index], "• $text")
                }
                views.setViewVisibility(R.id.widget_empty, if (titles.isEmpty()) View.VISIBLE else View.GONE)

                val openIntent = Intent(context, MainActivity::class.java)
                val openPending = PendingIntent.getActivity(
                    context,
                    id,
                    openIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                views.setOnClickPendingIntent(R.id.widget_root, openPending)

                val quickIntent = Intent(context, MainActivity::class.java).putExtra("quick_add", true)
                val quickPending = PendingIntent.getActivity(
                    context,
                    10000 + id,
                    quickIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                views.setOnClickPendingIntent(R.id.widget_add, quickPending)
                manager.updateAppWidget(id, views)
            }
        }
    }
}
