package com.horizontalzzz.jexfyz.platform.battery

import java.util.Locale

/** Formats Android's ACTION_BATTERY_CHANGED temperature extra (tenths of °C). */
internal fun phoneBatteryTemperatureCommand(tenths: Int?): String {
    val celsius = tenths?.takeIf { it > 0 }?.div(10.0)
    return celsius?.let { "PHONE:BT=" + String.format(Locale.US, "%.1f", it) }
        ?: "PHONE:BT=-1.0"
}
