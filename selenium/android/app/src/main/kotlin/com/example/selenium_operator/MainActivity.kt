package com.example.selenium_operator

import android.content.Intent
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channel = "com.selenium.operator/accessibility"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channel).setMethodCallHandler { call, result ->
            when (call.method) {
                "launchApp" -> {
                    val name = call.argument<String>("app") ?: ""
                    val packages = mapOf(
                        "YouTube" to "com.google.android.youtube",
                        "Instagram" to "com.instagram.android",
                        "WhatsApp" to "com.whatsapp",
                        "Chrome" to "com.android.chrome",
                        "Spotify" to "com.spotify.music",
                        "Telegram" to "org.telegram.messenger",
                        "Maps" to "com.google.android.apps.maps",
                        "Gmail" to "com.google.android.gm"
                    )
                    if (name == "Settings") {
                        startActivity(Intent(Settings.ACTION_SETTINGS)); result.success(true)
                    } else {
                        val intent = packages[name]?.let { packageManager.getLaunchIntentForPackage(it) }
                        if (intent == null) result.error("APP_NOT_FOUND", "$name is not installed or cannot be opened.", null)
                        else { intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK); startActivity(intent); result.success(true) }
                    }
                }
                "globalBack" -> result.success(SeleniumAccessibilityService.instance?.performBack() ?: false)
                "tapText" -> result.success(SeleniumAccessibilityService.instance?.tapVisibleText(call.argument<String>("text") ?: "") ?: false)
                "typeText" -> result.success(SeleniumAccessibilityService.instance?.typeIntoFocusedField(call.argument<String>("text") ?: "") ?: false)
                "scroll" -> result.success(SeleniumAccessibilityService.instance?.scroll(call.argument<String>("direction") ?: "forward") ?: false)
                "openAccessibilitySettings" -> { startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS)); result.success(true) }
                else -> result.notImplemented()
            }
        }
    }
}
