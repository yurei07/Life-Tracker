package com.prizrak.life_tracker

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
            if (call.method != "update") {
                result.notImplemented()
                return@setMethodCallHandler
            }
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
    }
}
