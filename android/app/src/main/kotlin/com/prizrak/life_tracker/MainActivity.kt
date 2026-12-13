package com.prizrak.life_tracker

import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "life_tracker/home_widget",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    val arguments = call.arguments
                    if (arguments !is Map<*, *>) {
                        result.error("bad_arguments", "Widget snapshot must be a map", null)
                        return@setMethodCallHandler
                    }
                    runCatching {
                        LifeTrackerWidgetUpdater.store(
                            applicationContext,
                            JSONObject(arguments).toString(),
                        )
                    }.onSuccess {
                        result.success(null)
                    }.onFailure { error ->
                        result.error("widget_update_failed", error.message, null)
                    }
                }
                "openNotificationSettings" -> {
                    runCatching {
                        val intent = Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                            .putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                        startActivity(intent)
                    }.onSuccess {
                        result.success(null)
                    }.onFailure { error ->
                        result.error("open_settings_failed", error.message, null)
                    }
                }
                "openExactAlarmSettings" -> {
                    runCatching {
                        val intent = Intent(Settings.ACTION_REQUEST_SCHEDULE_EXACT_ALARM)
                        startActivity(intent)
                    }.onSuccess {
                        result.success(null)
                    }.onFailure { error ->
                        result.error("open_settings_failed", error.message, null)
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
}
