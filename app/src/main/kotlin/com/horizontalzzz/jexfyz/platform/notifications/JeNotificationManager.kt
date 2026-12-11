package com.horizontalzzz.jexfyz.platform.notifications

import android.app.NotificationChannel
import android.app.NotificationManager
import android.content.Context
import android.os.Build

class JeNotificationManager(private val context: Context) {
    fun ensureChannels(language: String = "ENGLISH") {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = context.getSystemService(NotificationManager::class.java)
        val id = "je_notifications_v1"
        val title = if (language == "INDONESIA") "Peringatan JE" else "JE Notifications"
        manager.createNotificationChannel(NotificationChannel(id, title, NotificationManager.IMPORTANCE_DEFAULT).apply {
            description = if (language == "INDONESIA") "Peringatan suhu, firmware dan koneksi." else "Temperature, firmware and connection notices."
        })
    }
}
