package com.example.filmcase

import android.app.UiModeManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "filmcase/share").setMethodCallHandler { call, result ->
            if (call.method != "shareText") {
                result.notImplemented()
            } else {
                val text = call.argument<String>("text")
                if (text.isNullOrBlank() || text.length > 4096) {
                    result.error("INVALID_TEXT", "Invalid share text", null)
                } else {
                    try {
                        val intent = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, text)
                        }
                        startActivity(Intent.createChooser(intent, null))
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("SHARE_UNAVAILABLE", "Share unavailable", null)
                    }
                }
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "filmcase/device").setMethodCallHandler { call, result ->
            if (call.method == "isTv") {
                val manager = getSystemService(Context.UI_MODE_SERVICE) as UiModeManager
                val isTv = manager.currentModeType == Configuration.UI_MODE_TYPE_TELEVISION ||
                    packageManager.hasSystemFeature(PackageManager.FEATURE_LEANBACK) ||
                    packageManager.hasSystemFeature("android.hardware.type.television")
                result.success(isTv)
            } else result.notImplemented()
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "filmcase/screen").setMethodCallHandler { call, result ->
            if (call.method != "setKeepScreenOn") {
                result.notImplemented()
            } else {
                val enabled = call.argument<Boolean>("enabled") ?: true
                if (enabled) {
                    window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                } else {
                    window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                }
                result.success(null)
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "filmcase/tv_channels").setMethodCallHandler { call, result ->
            if (call.method != "syncChannels") {
                result.notImplemented()
            } else {
                @Suppress("UNCHECKED_CAST")
                val featured = (call.argument<List<Map<String, Any?>>>("featured")) ?: emptyList()
                @Suppress("UNCHECKED_CAST")
                val latest = (call.argument<List<Map<String, Any?>>>("latest")) ?: emptyList()
                TvChannelsHelper.syncChannels(applicationContext, featured, latest)
                result.success(null)
            }
        }
    }
}
