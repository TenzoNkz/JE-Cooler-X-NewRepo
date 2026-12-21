package com.horizontalzzz.jexfyz.platform;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.Service;
import android.content.Intent;
import android.content.pm.ServiceInfo;
import android.os.Build;
import android.os.IBinder;

/** Connected-device foreground service that keeps the P1 link alive while backgrounded. */
public class JeForegroundService extends Service {
    public static final String ACTION_START = "com.horizontalzzz.jexfyz.FOREGROUND_START";
    public static final String ACTION_UPDATE = "com.horizontalzzz.jexfyz.FOREGROUND_UPDATE";
    public static final String ACTION_STOP = "com.horizontalzzz.jexfyz.FOREGROUND_STOP";
    public static final String EXTRA_TEXT = "text";

    private static final String CHANNEL_ID = "je_foreground";
    private static final int NOTIFICATION_ID = 4101;

    @Override
    public int onStartCommand(Intent intent, int flags, int startId) {
        if (intent == null || intent.getAction() == null) return START_NOT_STICKY;
        switch (intent.getAction()) {
            case ACTION_START:
                startInForeground(text(intent));
                break;
            case ACTION_UPDATE:
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    NotificationManager manager = getSystemService(NotificationManager.class);
                    if (manager != null) manager.notify(NOTIFICATION_ID, notification(text(intent)));
                }
                break;
            case ACTION_STOP:
                stopForeground(true);
                stopSelf();
                break;
            default:
                break;
        }
        return START_NOT_STICKY;
    }

    private void startInForeground(String text) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIFICATION_ID, notification(text),
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE);
        } else {
            startForeground(NOTIFICATION_ID, notification(text));
        }
    }

    private Notification notification(String text) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            NotificationManager manager = getSystemService(NotificationManager.class);
            if (manager != null && manager.getNotificationChannel(CHANNEL_ID) == null) {
                manager.createNotificationChannel(new NotificationChannel(
                        CHANNEL_ID, "JE Cooler session", NotificationManager.IMPORTANCE_LOW));
            }
        }
        Notification.Builder builder = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
                ? new Notification.Builder(this, CHANNEL_ID)
                : new Notification.Builder(this);
        return builder
                .setContentTitle("JE Cooler X")
                .setContentText(text)
                .setSmallIcon(android.R.drawable.stat_sys_data_bluetooth)
                .setOngoing(true)
                .build();
    }

    private String text(Intent intent) {
        String value = intent.getStringExtra(EXTRA_TEXT);
        return value == null || value.isEmpty() ? "P1 session active" : value;
    }

    @Override
    public IBinder onBind(Intent intent) {
        return null;
    }
}
