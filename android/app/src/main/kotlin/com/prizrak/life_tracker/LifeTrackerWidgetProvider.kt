package com.prizrak.life_tracker

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.view.View
import android.widget.RemoteViews
import org.json.JSONObject

class LifeTrackerWidgetProvider : AppWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
    ) {
        appWidgetIds.forEach { appWidgetId ->
            LifeTrackerWidgetUpdater.update(context, appWidgetManager, appWidgetId)
        }
    }

    override fun onEnabled(context: Context) {
        LifeTrackerWidgetUpdater.updateAll(context)
    }
}

object LifeTrackerWidgetUpdater {
    private const val PREFS = "life_tracker_widget"
    private const val SNAPSHOT_KEY = "snapshot"

    fun store(context: Context, snapshot: String) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putString(SNAPSHOT_KEY, snapshot)
            .apply()
        updateAll(context)
    }

    fun updateAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        val component = ComponentName(context, LifeTrackerWidgetProvider::class.java)
        manager.getAppWidgetIds(component).forEach { id ->
            update(context, manager, id)
        }
    }

    fun update(context: Context, manager: AppWidgetManager, widgetId: Int) {
        val views = RemoteViews(context.packageName, R.layout.home_widget)
        val snapshotText = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(SNAPSHOT_KEY, null)

        val taskIds = intArrayOf(
            R.id.widget_task_1,
            R.id.widget_task_2,
            R.id.widget_task_3,
        )

        if (snapshotText == null) {
            views.setTextViewText(R.id.widget_date, context.getString(R.string.widget_default_date))
            views.setTextViewText(R.id.widget_summary, context.getString(R.string.widget_default_title))
            views.setTextViewText(R.id.widget_task_1, context.getString(R.string.widget_default_empty))
            views.setTextViewText(R.id.widget_footer, context.getString(R.string.widget_default_footer))
            views.setViewVisibility(R.id.widget_task_2, View.GONE)
            views.setViewVisibility(R.id.widget_task_3, View.GONE)
        } else {
            runCatching {
                val snapshot = JSONObject(snapshotText)
                views.setTextViewText(
                    R.id.widget_date,
                    snapshot.optString("date", context.getString(R.string.widget_default_date)),
                )
                views.setTextViewText(
                    R.id.widget_summary,
                    snapshot.optString("summary", context.getString(R.string.widget_default_title)),
                )
                views.setTextViewText(
                    R.id.widget_footer,
                    snapshot.optString("footer", context.getString(R.string.widget_default_footer)),
                )
                val tasks = snapshot.optJSONArray("tasks")
                taskIds.forEachIndexed { index, id ->
                    if (tasks != null && index < tasks.length()) {
                        views.setTextViewText(id, tasks.optString(index))
                        views.setViewVisibility(id, View.VISIBLE)
                    } else if (index == 0) {
                        views.setTextViewText(
                            id,
                            snapshot.optString(
                                "empty",
                                context.getString(R.string.widget_default_empty),
                            ),
                        )
                        views.setViewVisibility(id, View.VISIBLE)
                    } else {
                        views.setViewVisibility(id, View.GONE)
                    }
                }
            }.onFailure {
                views.setTextViewText(R.id.widget_summary, context.getString(R.string.widget_default_title))
                views.setTextViewText(R.id.widget_task_1, context.getString(R.string.widget_default_empty))
                views.setViewVisibility(R.id.widget_task_2, View.GONE)
                views.setViewVisibility(R.id.widget_task_3, View.GONE)
            }
        }

        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            context,
            0,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)
        manager.updateAppWidget(widgetId, views)
    }
}
