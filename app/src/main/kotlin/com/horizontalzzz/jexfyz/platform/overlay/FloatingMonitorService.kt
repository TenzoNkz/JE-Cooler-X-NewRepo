package com.horizontalzzz.jexfyz.platform.overlay

import android.app.Service
import android.content.Intent
import android.graphics.PixelFormat
import android.os.Build
import android.os.IBinder
import android.provider.Settings
import android.view.Gravity
import android.view.WindowManager
import android.widget.TextView
import android.view.View
import android.graphics.Color
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.view.WindowManager.LayoutParams
import com.horizontalzzz.jexfyz.platform.notifications.JeNotificationUtils

class FloatingMonitorService : Service() {
    private var windowManager: WindowManager? = null
    private var overlayView: TextView? = null

    override fun onCreate() {
        super.onCreate()
        windowManager = getSystemService(WINDOW_SERVICE) as WindowManager
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                removeOverlay()
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf(startId)
            }
            ACTION_UPDATE -> updateOverlay(intent.getStringExtra(EXTRA_DATA).orEmpty())
            ACTION_START, null -> {
                if (Build.VERSION.SDK_INT >= 23 && !Settings.canDrawOverlays(this)) {
                    stopSelf(startId)
                    return START_NOT_STICKY
                }
                startForeground(
                    JeNotificationUtils.FOREGROUND_NOTIFICATION_ID + 1,
                    JeNotificationUtils.buildForeground(this),
                )
                attachOverlay(intent?.getStringExtra(EXTRA_DATA).orEmpty())
            }
        }
        return START_NOT_STICKY
    }

    private fun attachOverlay(value: String) {
        if (overlayView != null) {
            updateOverlay(value)
            return
        }
        val view = TextView(this).apply {
            text = value
            textSize = 12f
            setTextColor(Color.WHITE)
            typeface = Typeface.DEFAULT_BOLD
            setPadding(16, 12, 16, 12)
            background = GradientDrawable().apply {
                setColor(0xE6101A2B.toInt())
                cornerRadius = 24f
                setStroke(1, 0xFF49C7E8.toInt())
            }
            contentDescription = "JE Cooler floating telemetry monitor"
        }
        val type = if (Build.VERSION.SDK_INT >= 26) {
            LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION") LayoutParams.TYPE_PHONE
        }
        val params = LayoutParams(
            LayoutParams.WRAP_CONTENT,
            LayoutParams.WRAP_CONTENT,
            type,
            LayoutParams.FLAG_NOT_FOCUSABLE or LayoutParams.FLAG_NOT_TOUCH_MODAL,
            PixelFormat.TRANSLUCENT,
        ).apply {
            gravity = Gravity.TOP or Gravity.END
            x = 20
            y = 140
        }
        runCatching {
            windowManager?.addView(view, params)
            overlayView = view
        }.onFailure {
            removeOverlay()
            stopSelf()
        }
    }

    private fun updateOverlay(value: String) {
        if (value.isBlank()) return
        overlayView?.text = value
    }

    private fun removeOverlay() {
        val view = overlayView ?: return
        runCatching { windowManager?.removeView(view) }
        overlayView = null
    }

    override fun onDestroy() {
        removeOverlay()
        windowManager = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    companion object {
        const val ACTION_START = "com.horizontalzzz.jexfyz.action.FLOATING_START"
        const val ACTION_UPDATE = "com.horizontalzzz.jexfyz.action.FLOATING_UPDATE"
        const val ACTION_STOP = "com.horizontalzzz.jexfyz.action.FLOATING_STOP"
        const val EXTRA_DATA = "telemetry_text"
    }
}
