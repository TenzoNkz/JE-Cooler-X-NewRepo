package com.horizontalzzz.jexfyz.platform.notifications

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import com.horizontalzzz.jexfyz.MainActivity

object JeNotificationUtils {
    const val CHANNEL_ID = "je_notifications_v1"
    const val SERVICE_CHANNEL_ID = "je_service_v1"
    const val CONNECTION_NOTIFICATION_ID = 701
    const val FOREGROUND_NOTIFICATION_ID = 702

    fun ensureChannels(context: Context, language: String = "ENGLISH") {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java)
        val title = if (language == "INDONESIA") "Peringatan JE" else "JE Notifications"
        manager.createNotificationChannel(NotificationChannel(CHANNEL_ID, title, NotificationManager.IMPORTANCE_DEFAULT))
        manager.createNotificationChannel(NotificationChannel(
            SERVICE_CHANNEL_ID,
            if (language == "INDONESIA") "Layanan koneksi perangkat" else "Device connection service",
            NotificationManager.IMPORTANCE_LOW,
        ))
    }

    fun buildForeground(context: Context, language: String = "ENGLISH"): Notification {
        ensureChannels(context, language)
        val intent = PendingIntent.getActivity(
            context, 0, Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
            }, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        return NotificationCompat.Builder(context, SERVICE_CHANNEL_ID)
            .setSmallIcon(android.R.drawable.stat_sys_data_bluetooth)
            .setContentTitle("JE Cooler")
            .setContentText(if (language == "INDONESIA") "Sesi Bluetooth aktif" else "Bluetooth session active")
            .setContentIntent(intent)
            .setOngoing(true)
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .build()
    }

    fun show(context: Context, title: String, body: String): Boolean {
        if (Build.VERSION.SDK_INT >= 33 &&
            ContextCompat.checkSelfPermission(context, Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) return false
        return runCatching {
            ensureChannels(context)
            val intent = PendingIntent.getActivity(
                context, 1, Intent(context, MainActivity::class.java).apply {
                    flags = Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP
                }, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val notification = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(android.R.drawable.stat_sys_data_bluetooth)
                .setContentTitle(title)
                .setContentText(body)
                .setContentIntent(intent)
                .setAutoCancel(true)
                .build()
            context.getSystemService(NotificationManager::class.java).notify(CONNECTION_NOTIFICATION_ID, notification)
            true
        }.getOrDefault(false)
    }
}
