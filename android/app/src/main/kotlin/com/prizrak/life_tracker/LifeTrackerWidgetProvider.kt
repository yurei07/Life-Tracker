package com.prizrak.life_tracker

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Typeface
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject

class LifeTrackerWidgetProvider : AppWidgetProvider() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == LifeTrackerWidgetUpdater.ACTION_TOGGLE_TASK) {
            val taskId = intent.getStringExtra(LifeTrackerWidgetUpdater.EXTRA_TASK_ID)
                ?: return
            LifeTrackerWidgetUpdater.toggleTask(context, taskId)
        } else {
            super.onReceive(context, intent)
        }
    }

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

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: android.os.Bundle,
    ) {
        LifeTrackerWidgetUpdater.update(context, appWidgetManager, appWidgetId)
    }
}

object LifeTrackerWidgetUpdater {
    private const val PREFS = "life_tracker_widget"
    private const val SNAPSHOT_KEY = "snapshot"
    const val ACTION_TOGGLE_TASK = "com.prizrak.life_tracker.WIDGET_TOGGLE_TASK"
    const val EXTRA_TASK_ID = "task_id"
    private const val APP_PREFS = "FlutterSharedPreferences"
    private const val TOGGLES_KEY = "flutter.widget.pendingToggles"
    private val ACCENT: Int = 0xFFE1111B.toInt()
    private val TRACK: Int = 0xFF2A2A2A.toInt()
    private val TEXT: Int = 0xFFF7F7F7.toInt()
    private val MUTED: Int = 0xFF9B9B9B.toInt()

    fun store(context: Context, snapshot: String) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putString(SNAPSHOT_KEY, snapshot)
            .apply()
        updateAll(context)
    }

    fun toggleTask(context: Context, taskId: String) {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val snapshotText = prefs.getString(SNAPSHOT_KEY, null) ?: return
        runCatching {
            val snapshot = JSONObject(snapshotText)
            val tasks = snapshot.optJSONArray("tasks") ?: return
            for (i in 0 until tasks.length()) {
                val task = tasks.optJSONObject(i) ?: continue
                if (task.optString("id") == taskId) {
                    val done = !task.optBoolean("done")
                    task.put("done", done)
                    // Запоминаем отметку: приложение применит её при запуске.
                    val appPrefs =
                        context.getSharedPreferences(APP_PREFS, Context.MODE_PRIVATE)
                    val pending =
                        appPrefs.getString(TOGGLES_KEY, null)
                    val array = if (pending != null) JSONArray(pending) else JSONArray()
                    array.put(JSONObject().put("id", taskId).put("done", done))
                    appPrefs.edit().putString(TOGGLES_KEY, array.toString()).apply()
                    break
                }
            }
            prefs.edit().putString(SNAPSHOT_KEY, snapshot.toString()).apply()
        }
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
        val density = context.resources.displayMetrics.density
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
            views.setImageViewBitmap(R.id.widget_ring, ringBitmap(-1, density))
            views.setImageViewBitmap(R.id.widget_week, weekBitmap(IntArray(7) { -1 }, List(7) { "" }, density))
            views.setTextViewText(R.id.widget_task_1, context.getString(R.string.widget_default_empty))
            views.setViewVisibility(R.id.widget_task_2, View.GONE)
            views.setViewVisibility(R.id.widget_task_3, View.GONE)
            views.setViewVisibility(R.id.widget_slot, View.GONE)
            views.setTextViewText(R.id.widget_footer, context.getString(R.string.widget_default_footer))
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
                val slotLine = snapshot.optString("slot", "")
                if (slotLine.isNotEmpty()) {
                    views.setTextViewText(R.id.widget_slot, slotLine)
                    views.setViewVisibility(R.id.widget_slot, View.VISIBLE)
                } else {
                    views.setViewVisibility(R.id.widget_slot, View.GONE)
                }
                views.setImageViewBitmap(
                    R.id.widget_ring,
                    ringBitmap(snapshot.optInt("percent", -1), density),
                )
                views.setImageViewBitmap(
                    R.id.widget_week,
                    weekBitmap(
                        snapshot.optJSONArray("week").toIntArray(),
                        snapshot.optJSONArray("weekLabels").toStringList(),
                        density,
                    ),
                )
                val tasks = snapshot.optJSONArray("tasks")
                taskIds.forEachIndexed { index, id ->
                    val task = tasks?.optJSONObject(index)
                    if (task != null) {
                        val done = task.optBoolean("done")
                        val title = task.optString("title")
                        views.setTextViewText(
                            id,
                            if (done) "✓ $title" else title,
                        )
                        views.setTextColor(id, if (done) MUTED else TEXT)
                        views.setViewVisibility(id, View.VISIBLE)
                        if (task.optString("id").isNotEmpty()) {
                            val toggleIntent = Intent(
                                context,
                                LifeTrackerWidgetProvider::class.java,
                            ).apply {
                                action = ACTION_TOGGLE_TASK
                                putExtra(EXTRA_TASK_ID, task.optString("id"))
                            }
                            views.setOnClickPendingIntent(
                                id,
                                PendingIntent.getBroadcast(
                                    context,
                                    widgetId * 8 + index,
                                    toggleIntent,
                                    PendingIntent.FLAG_UPDATE_CURRENT or
                                        PendingIntent.FLAG_IMMUTABLE,
                                ),
                            )
                        }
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

    private fun JSONArray?.toIntArray(): IntArray =
        if (this == null) IntArray(7) { -1 } else IntArray(length()) { optInt(it, -1) }

    private fun JSONArray?.toStringList(): List<String> =
        if (this == null) emptyList() else List(length()) { optString(it) }

    private fun ringBitmap(percent: Int, density: Float): Bitmap {
        val size = (48 * density).toInt()
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val stroke = 4.5f * density
        val inset = stroke / 2
        val rect = RectF(inset, inset, size - inset, size - inset)
        val arc = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = stroke
            strokeCap = Paint.Cap.ROUND
        }
        arc.color = TRACK
        canvas.drawArc(rect, 0f, 360f, false, arc)
        if (percent >= 0) {
            arc.color = ACCENT
            canvas.drawArc(rect, -90f, 360f * percent.coerceIn(0, 100) / 100f, false, arc)
        }
        val label = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = TEXT
            textSize = 12f * density
            textAlign = Paint.Align.CENTER
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
        }
        val baseline = size / 2f - (label.descent() + label.ascent()) / 2f
        canvas.drawText(if (percent >= 0) "$percent%" else "—", size / 2f, baseline, label)
        return bitmap
    }

    private fun weekBitmap(values: IntArray, labels: List<String>, density: Float): Bitmap {
        val width = (280 * density).toInt()
        val height = (32 * density).toInt()
        val bitmap = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val gap = 7 * density
        val barWidth = (width - gap * 6) / 7
        val labelSize = 9 * density
        val labelArea = labelSize + 3 * density
        val maxBar = height - labelArea
        val fill = Paint(Paint.ANTI_ALIAS_FLAG).apply { style = Paint.Style.FILL }
        val text = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = MUTED
            textSize = labelSize
            textAlign = Paint.Align.CENTER
        }
        for (i in 0 until 7) {
            val left = i * (barWidth + gap)
            val value = values.getOrElse(i) { -1 }
            val barHeight: Float
            if (value < 0) {
                fill.color = TRACK
                barHeight = 4 * density
            } else {
                fill.color = if (i == 6) ACCENT else (ACCENT and 0x00FFFFFF) or 0x80000000.toInt()
                barHeight = maxOf(4 * density, maxBar * value / 100f)
            }
            canvas.drawRoundRect(
                RectF(left, maxBar - barHeight, left + barWidth, maxBar),
                3 * density,
                3 * density,
                fill,
            )
            canvas.drawText(
                labels.getOrElse(i) { "" },
                left + barWidth / 2,
                height - 1 * density,
                text,
            )
        }
        return bitmap
    }
}
