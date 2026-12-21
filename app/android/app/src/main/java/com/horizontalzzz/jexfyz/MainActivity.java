package com.horizontalzzz.jexfyz;

import android.content.Intent;
import android.content.IntentFilter;
import android.net.Uri;
import android.os.BatteryManager;
import android.provider.Settings;
import android.content.Context;

import androidx.annotation.NonNull;

import com.horizontalzzz.jexfyz.platform.FloatingMonitorService;
import com.horizontalzzz.jexfyz.platform.JeForegroundService;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodChannel;

/**
 * Flutter host for JE Cooler X.
 *
 * The App is Flutter-first; this Activity only bridges the few platform
 * capabilities that no maintained Flutter plugin satisfies: the sticky phone
 * battery temperature broadcast, the connected-device foreground service, and
 * the user-enabled floating monitor overlay.
 */
public class MainActivity extends FlutterActivity {
    private static final String CHANNEL = "com.horizontalzzz.jexfyz/platform";

    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), CHANNEL)
                .setMethodCallHandler((call, result) -> {
                    switch (call.method) {
                        case "phoneBatteryTemperatureC":
                            result.success(phoneBatteryTemperatureC());
                            break;
                        case "canDrawOverlays":
                            result.success(Settings.canDrawOverlays(this));
                            break;
                        case "requestOverlayPermission":
                            startActivity(new Intent(
                                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                    Uri.parse("package:" + getPackageName())));
                            result.success(true);
                            break;
                        case "startForeground":
                            startPlatformService(text(JeForegroundService.class, call.argument("text"),
                                    JeForegroundService.ACTION_START));
                            result.success(true);
                            break;
                        case "updateForeground":
                            startPlatformService(text(JeForegroundService.class, call.argument("text"),
                                    JeForegroundService.ACTION_UPDATE));
                            result.success(true);
                            break;
                        case "stopForeground":
                            startPlatformService(new Intent(this, JeForegroundService.class)
                                    .setAction(JeForegroundService.ACTION_STOP));
                            result.success(true);
                            break;
                        case "startOverlay":
                            if (!Settings.canDrawOverlays(this)) {
                                result.error("OVERLAY_DENIED",
                                        "The floating monitor needs the display-over-other-apps permission.",
                                        null);
                                break;
                            }
                            startPlatformService(text(FloatingMonitorService.class, call.argument("text"),
                                    FloatingMonitorService.ACTION_START));
                            result.success(true);
                            break;
                        case "updateOverlay":
                            startPlatformService(text(FloatingMonitorService.class, call.argument("text"),
                                    FloatingMonitorService.ACTION_UPDATE));
                            result.success(true);
                            break;
                        case "stopOverlay":
                            startPlatformService(new Intent(this, FloatingMonitorService.class)
                                    .setAction(FloatingMonitorService.ACTION_STOP));
                            result.success(true);
                            break;
                        default:
                            result.notImplemented();
                    }
                });
    }

    private Intent text(Class<?> service, String value, String action) {
        return new Intent(this, service)
                .setAction(action)
                .putExtra(JeForegroundService.EXTRA_TEXT, value);
    }

    private void startPlatformService(Intent intent) {
        Context context = getApplicationContext();
        if (android.os.Build.VERSION.SDK_INT >= android.os.Build.VERSION_CODES.O) {
            context.startForegroundService(intent);
        } else {
            context.startService(intent);
        }
    }

    /** Sticky battery broadcast; the value is tenths of a degree Celsius. */
    private String phoneBatteryTemperatureC() {
        Intent battery = registerReceiver(null, new IntentFilter(Intent.ACTION_BATTERY_CHANGED));
        if (battery == null) return null;
        int tenths = battery.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, Integer.MIN_VALUE);
        if (tenths == Integer.MIN_VALUE) return null;
        return String.format(java.util.Locale.US, "%.1f", tenths / 10.0);
    }
}
