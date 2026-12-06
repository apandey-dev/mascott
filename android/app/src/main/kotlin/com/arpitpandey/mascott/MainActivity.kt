package com.arpitpandey.mascott

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {

    companion object {
        private const val CHANNEL = "com.arpitpandey.mascott/focus_live"
        private const val NOTIFICATION_PERMISSION_REQUEST = 1001
    }

    private var methodChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
        methodChannel = channel

        FocusActionReceiver.onAction = { action ->
            runOnUiThread {
                when (action) {
                    FocusActionReceiver.ACTION_PAUSE -> channel.invokeMethod("onNotificationPause", null)
                    FocusActionReceiver.ACTION_RESUME -> channel.invokeMethod("onNotificationResume", null)
                    FocusActionReceiver.ACTION_FINISH -> channel.invokeMethod("onNotificationFinish", null)
                }
            }
        }

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "hasNotificationPermission" -> {
                    val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.POST_NOTIFICATIONS
                        ) == PackageManager.PERMISSION_GRANTED
                    } else {
                        true
                    }
                    result.success(granted)
                }

                "requestNotificationPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                        val granted = ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.POST_NOTIFICATIONS
                        ) == PackageManager.PERMISSION_GRANTED
                        if (!granted) {
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                NOTIFICATION_PERMISSION_REQUEST
                            )
                        }
                    }
                    result.success(true)
                }

                "startOrUpdateLive" -> {
                    val title = call.argument<String>("title") ?: "Focus Session"
                    val isPaused = call.argument<Boolean>("isPaused") ?: false
                    val elapsedMs = (call.argument<Number>("elapsedMs")?.toLong()) ?: 0L
                    val isDark = call.argument<Boolean>("isDark") ?: false

                    val serviceIntent = Intent(this, FocusLiveService::class.java).apply {
                        action = FocusLiveService.ACTION_UPDATE
                        putExtra(FocusLiveService.EXTRA_TITLE, title)
                        putExtra(FocusLiveService.EXTRA_IS_PAUSED, isPaused)
                        putExtra(FocusLiveService.EXTRA_ELAPSED_MS, elapsedMs)
                        putExtra(FocusLiveService.EXTRA_DARK, isDark)
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(serviceIntent)
                    } else {
                        startService(serviceIntent)
                    }
                    result.success(true)
                }

                "stopLive" -> {
                    val stopIntent = Intent(this, FocusLiveService::class.java).apply {
                        action = FocusLiveService.ACTION_STOP
                    }
                    startService(stopIntent)
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        FocusActionReceiver.onAction = null
        super.onDestroy()
    }
}
