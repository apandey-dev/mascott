package com.arpitpandey.mascott

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.SystemClock
import android.view.View
import android.widget.RemoteViews

class FocusLiveService : Service() {

    companion object {
        const val CHANNEL_ID = "mascott_focus_live_v3"
        const val NOTIFICATION_ID = 4011
        const val ACTION_UPDATE = "com.arpitpandey.mascott.ACTION_LIVE_UPDATE"
        const val ACTION_STOP = "com.arpitpandey.mascott.ACTION_LIVE_STOP"

        const val EXTRA_TITLE = "title"
        const val EXTRA_IS_PAUSED = "isPaused"
        const val EXTRA_ELAPSED_MS = "elapsedMs"
        const val EXTRA_DARK = "isDark"
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        ensureChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return START_NOT_STICKY
        }

        val title = intent?.getStringExtra(EXTRA_TITLE)?.takeIf { it.isNotBlank() } ?: "Focus Session"
        val isPaused = intent?.getBooleanExtra(EXTRA_IS_PAUSED, false) ?: false
        val elapsedMs = intent?.getLongExtra(EXTRA_ELAPSED_MS, 0L) ?: 0L

        val notification = buildNotification(title, isPaused, elapsedMs)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
        return START_STICKY
    }

    private fun ensureChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            if (manager.getNotificationChannel(CHANNEL_ID) == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Mascott Focus Timer",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Live study focus timer notification"
                    setSound(null, null)
                    enableVibration(false)
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                }
                manager.createNotificationChannel(channel)
            }
        }
    }

    private fun buildNotification(
        title: String,
        isPaused: Boolean,
        elapsedMs: Long
    ): Notification {
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val contentPendingIntent = PendingIntent.getActivity(
            this,
            100,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val pauseResumeIntent = Intent(this, FocusActionReceiver::class.java).apply {
            action = if (isPaused) {
                FocusActionReceiver.ACTION_RESUME
            } else {
                FocusActionReceiver.ACTION_PAUSE
            }
        }
        val pauseResumePendingIntent = PendingIntent.getBroadcast(
            this,
            101,
            pauseResumeIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val finishIntent = Intent(this, FocusActionReceiver::class.java).apply {
            action = FocusActionReceiver.ACTION_FINISH
        }
        val finishPendingIntent = PendingIntent.getBroadcast(
            this,
            102,
            finishIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val formattedElapsed = formatCompactClock(elapsedMs)
        val chronometerBase = SystemClock.elapsedRealtime() - elapsedMs

        val collapsedView = RemoteViews(packageName, R.layout.notif_focus_collapsed).apply {
            setTextViewText(R.id.notif_status, if (isPaused) "PAUSED" else "FOCUSING")
            setTextViewText(R.id.notif_title, title)
            if (isPaused) {
                setViewVisibility(R.id.notif_chronometer, View.GONE)
                setViewVisibility(R.id.notif_paused_time, View.VISIBLE)
                setTextViewText(R.id.notif_paused_time, formattedElapsed)
            } else {
                setViewVisibility(R.id.notif_chronometer, View.VISIBLE)
                setViewVisibility(R.id.notif_paused_time, View.GONE)
                setChronometer(R.id.notif_chronometer, chronometerBase, null, true)
            }
        }

        val expandedView = RemoteViews(packageName, R.layout.notif_focus_expanded).apply {
            setTextViewText(R.id.notif_status, if (isPaused) "PAUSED" else "FOCUSING")
            setTextViewText(R.id.notif_title, title)
            setTextViewText(
                R.id.notif_subtitle,
                if (isPaused) "Mascott · Session paused" else "Mascott · Stay in flow"
            )
            if (isPaused) {
                setViewVisibility(R.id.notif_chronometer, View.GONE)
                setViewVisibility(R.id.notif_paused_time, View.VISIBLE)
                setTextViewText(R.id.notif_paused_time, formattedElapsed)
            } else {
                setViewVisibility(R.id.notif_chronometer, View.VISIBLE)
                setViewVisibility(R.id.notif_paused_time, View.GONE)
                setChronometer(R.id.notif_chronometer, chronometerBase, null, true)
            }
        }

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }

        builder
            .setSmallIcon(R.drawable.ic_focus_notif)
            .setContentTitle(title)
            .setContentText(if (isPaused) "Paused · $formattedElapsed" else "Focusing")
            .setContentIntent(contentPendingIntent)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setShowWhen(true)
            .setWhen(System.currentTimeMillis() - elapsedMs)
            .setUsesChronometer(!isPaused)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setCategory(Notification.CATEGORY_STOPWATCH)
            .setCustomContentView(collapsedView)
            .setCustomBigContentView(expandedView)
            .setStyle(Notification.DecoratedCustomViewStyle())
            .addAction(
                Notification.Action.Builder(
                    null,
                    if (isPaused) "Resume" else "Pause",
                    pauseResumePendingIntent
                ).build()
            )
            .addAction(
                Notification.Action.Builder(
                    null,
                    "Finish",
                    finishPendingIntent
                ).build()
            )

        return builder.build()
    }

    private fun formatCompactClock(ms: Long): String {
        val totalSeconds = (ms / 1000L).coerceAtLeast(0L)
        val hours = totalSeconds / 3600L
        val minutes = (totalSeconds % 3600L) / 60L
        val seconds = totalSeconds % 60L
        return if (hours > 0) {
            String.format("%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            String.format("%02d:%02d", minutes, seconds)
        }
    }
}
