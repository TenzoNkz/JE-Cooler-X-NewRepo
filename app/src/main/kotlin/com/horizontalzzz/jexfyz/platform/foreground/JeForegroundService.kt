package com.horizontalzzz.jexfyz.platform.foreground

import android.app.Service
import android.content.Intent
import android.os.IBinder
import com.horizontalzzz.jexfyz.platform.notifications.JeNotificationUtils

class JeForegroundService : Service() {
    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf(startId)
            return START_NOT_STICKY
        }
        startForeground(
            JeNotificationUtils.FOREGROUND_NOTIFICATION_ID,
            JeNotificationUtils.buildForeground(this),
        )
        return START_NOT_STICKY
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        const val ACTION_START = "com.horizontalzzz.jexfyz.action.BLE_SESSION_START"
        const val ACTION_STOP = "com.horizontalzzz.jexfyz.action.BLE_SESSION_STOP"
    }
}
