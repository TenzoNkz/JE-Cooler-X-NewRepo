package com.horizontalzzz.jexfyz.platform;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.Service;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.graphics.Color;
import android.graphics.PixelFormat;
import android.graphics.drawable.GradientDrawable;
import android.os.Build;
import android.os.IBinder;
import android.util.TypedValue;
import android.view.Gravity;
import android.view.WindowManager;
import android.widget.TextView;

/**
 * User-enabled floating monitor overlay.
 *
 * Shows one compact, read-only status line; it never intercepts input and is
 * removed as soon as the owner stops it.
 */
public class FloatingMonitorService extends Service {
    public static final String ACTION_START = "com.horizontalzzz.jexfyz.OVERLAY_START";
    public static final String ACTION_UPDATE = "com.horizontalzzz.jexfyz.OVERLAY_UPDATE";
    public static final String ACTION_STOP = "com.horizontalzzz.jexfyz.OVERLAY_STOP";
    public static final String EXTRA_TEXT = "text";

    private static final String CHANNEL_ID = "je_overlay";
    private static final int NOTIFICATION_ID = 4102;

    private WindowManager windowManager;
    private TextView view;
    private WindowManager.LayoutParams params;

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent == null || intent.getAction() == null) return START_NOT_STICKY;
        switch (intent.getAction()) {
            case ACTION_START:
                startInForeground();
                show(text(intent));
                break;
            case ACTION_UPDATE:
                if (view != null) view.setText(text(intent));
                break;
            case ACTION_STOP:
                hide();
                stopForeground(true);
                stopSelf();
                break;
            default:
                break;
        }
        return START_NOT_STICKY;
    }

    private void show(String text) {
        if (view != null) {
            view.setText(text);
            return;
        }
        windowManager = (WindowManager) getSystemService(WINDOW_SERVICE);
        view = new TextView(this);
        view.setText(text);
        view.setTextColor(Color.WHITE);
        view.setTextSize(TypedValue.COMPLEX_UNIT_SP, 12f);
        view.setGravity(Gravity.CENTER);
        view.setPadding(28, 14, 28, 14);
        GradientDrawable background = new GradientDrawable();
        background.setColor(Color.parseColor("#E6111213"));
        background.setCornerRadius(28);
        view.setBackground(background);
        params = new WindowManager.LayoutParams(
                WindowManager.LayoutParams.WRAP_CONTENT,
                WindowManager.LayoutParams.WRAP_CONTENT,
                WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
                WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE
                        | WindowManager.LayoutParams.FLAG_NOT_TOUCHABLE
                        | WindowManager.LayoutParams.FLAG_LAYOUT_NO_LIMITS,
                PixelFormat.TRANSLUCENT);
        params.gravity = Gravity.TOP | Gravity.CENTER_HORIZONTAL;
        params.y = 120;
        if (windowManager != null) windowManager.addView(view, params);
    }

    private void hide() {
        if (view != null && windowManager != null) {
            windowManager.removeView(view);
        }
        view = null;
        windowManager = null;
    }

    private void startInForeground() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationManager manager = getSystemService(NotificationManager.class);
            if (manager != null && manager.getNotificationChannel(CHANNEL_ID) == null) {
                manager.createNotificationChannel(new NotificationChannel(
                        CHANNEL_ID, "JE floating monitor", NotificationManager.IMPORTANCE_MIN));
            }
        }
        Notification.Builder builder = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
                ? new Notification.Builder(this, CHANNEL_ID)
                : new Notification.Builder(this);
        Notification notification = builder
                .setContentTitle("JE floating monitor")
                .setContentText("Showing a read-only telemetry overlay")
                .setSmallIcon(android.R.drawable.ic_menu_view)
                .setOngoing(true)
                .build();
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(NOTIFICATION_ID, notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE);
        } else {
            startForeground(NOTIFICATION_ID, notification);
        }
    }

    private String text(Intent intent) {
        String value = intent.getStringExtra(EXTRA_TEXT);
        return value == null || value.isEmpty() ? "JE Cooler" : value;
    }

    @Override
    public void onDestroy() {
        hide();
        super.onDestroy();
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}
