package com.itsash.panchang

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        MethodChannel(messenger, "com.itsash.panchang/widget")
            .setMethodCallHandler { call, result ->
                val json = call.arguments as? String
                if (call.method == "update" && json != null) {
                    PanchangWidget.save(applicationContext, json)
                    PanchangWidget.updateAll(applicationContext)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        MethodChannel(messenger, "com.itsash.panchang/vrat_widget")
            .setMethodCallHandler { call, result ->
                if (call.method == "update") {
                    VratWidget.save(applicationContext, call.arguments as? String ?: "")
                    VratWidget.updateAll(applicationContext)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}
