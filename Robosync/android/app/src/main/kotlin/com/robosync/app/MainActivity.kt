package com.robosync.app

import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Exposes Android SDK version so runtime permission logic handles
        // Android 12+ (API 31+) vs legacy Android permissions accurately.
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.robosync.app/platform"
        ).setMethodCallHandler { call, result ->
            if (call.method == "getAndroidSdkInt") {
                result.success(Build.VERSION.SDK_INT)
            } else {
                result.notImplemented()
            }
        }
    }
}
