package com.horizontalzzz.jexfyz.domain.protocol

object P1CommandContract {
    fun ackItemForCommand(command: String): String? {
        val c = command.trim().uppercase()
        return when {
            c == "SYNC_READY" -> "SYNC_READY"
            c == "OTAENTER" -> "OTAENTER"
            c == "CLOUDOTA" -> "CLOUDOTA"
            c == "RGB:ON" || c == "RGB:OFF" -> "RGB"
            c.startsWith("MODE:") -> "MODE"
            c.startsWith("BRIGHTNESS:") -> "BRIGHTNESS"
            c.startsWith("COLOR:") -> "COLOR"
            c.startsWith("HOTLIMIT:") -> "HOTLIMIT"
            c.startsWith("BATT5:") -> "BATT5"
            c.startsWith("BATT12:") -> "BATT12"
            c.startsWith("VOLTAGE_LOCK:") -> "VOLTAGE_LOCK"
            c.startsWith("VOLTAGE:") -> "VOLTAGE"
            c == "FAN:ON" || c == "FAN:OFF" -> "FAN"
            c == "PELTIER:ON" || c == "PELTIER:OFF" -> "PELTIER"
            c == "ADAPTIVE:ON" || c == "ADAPTIVE:OFF" -> "ADAPTIVE"
            c.startsWith("ADAPTIVE_PROFILE:") -> "ADAPTIVE_PROFILE"
            c.startsWith("FANSPEED:") -> "FANSPEED"
            c == "RESET:TEMPERATURE" -> "RESET_TEMPERATURE"
            c.startsWith("SSID:") -> "SSID"
            c.startsWith("PASS:") -> "PASS"
            c.startsWith("URL:") -> "URL"
            c.startsWith("VERSION:") -> "VERSION"
            else -> null
        }
    }

    fun canSendCommand(bleReady: Boolean, hasWriteCharacteristic: Boolean, sessionReady: Boolean, command: String): Boolean {
        if (!bleReady || !hasWriteCharacteristic) return false
        if (sessionReady) return true
        val normalized = command.trim().uppercase()
        return normalized == "SYNC" || normalized == "SYNC_READY"
    }

    fun expectedTelemetryForCommand(command: String): Pair<String, String>? {
        val c = command.trim().uppercase()
        return when {
            c == "FAN:ON" -> "FAN" to "ON"
            c == "FAN:OFF" -> "FAN" to "OFF"
            c == "PELTIER:ON" -> "PELTIER" to "ON"
            c == "PELTIER:OFF" -> "PELTIER" to "OFF"
            c == "ADAPTIVE:ON" -> "ADAPTIVE" to "ON"
            c == "ADAPTIVE:OFF" -> "ADAPTIVE" to "OFF"
            c.startsWith("VOLTAGE_LOCK:") -> "VOLTAGE_LOCK" to c.substring(13)
            c.startsWith("VOLTAGE:") -> "VOLTAGE" to c.substring(8)
            c == "RGB:ON" -> "RGB" to "ON"
            c == "RGB:OFF" -> "RGB" to "OFF"
            c.startsWith("MODE:") -> "MODE" to c.substring(5)
            c.startsWith("BRIGHTNESS:") -> "BRIGHTNESS" to c.substring(11)
            c.startsWith("COLOR:") -> "RGB_COLOR" to c.substring(6)
            c.startsWith("FANSPEED:") -> "FAN_SPEED" to c.substring(9)
            c.startsWith("HOTLIMIT:") -> "TEMP_HOT_LIMIT" to c.substring(9)
            c.startsWith("BATT5:") -> "BATT_5" to c.substring(6)
            c.startsWith("BATT12:") -> "BATT_12" to c.substring(7)
            c.startsWith("ADAPTIVE_PROFILE:") -> "ADAPTIVE_PROFILE" to c.substring(17)
            else -> null
        }
    }

    fun requiresResponse(command: String): Boolean {
        val c = command.trim().uppercase()
        return c == "SYNC" || c == "SYNC_READY" || c == "CLOUDOTA" || c == "OTAENTER" ||
            c.startsWith("VOLTAGE_LOCK:") || c.startsWith("VOLTAGE:") ||
            c.startsWith("SSID:") || c.startsWith("PASS:") || c.startsWith("URL:") ||
            c.startsWith("VERSION:") || c.startsWith("FAN:") || c.startsWith("PELTIER:") ||
            c.startsWith("ADAPTIVE_PROFILE:") || c.startsWith("ADAPTIVE:") ||
            c.startsWith("FANSPEED:") || c.startsWith("HOTLIMIT:") ||
            c.startsWith("BATT5:") || c.startsWith("BATT12:") ||
            c.startsWith("RESET:") || c.startsWith("PHONE:BT=")
    }

    fun isAckSuccessReason(reason: String): Boolean =
        reason.trim().uppercase() in setOf("OK", "ACCEPTED", "READY", "STARTING", "ON", "OFF")
}

class P1WriteSessionFence {
    var current: Int = 0
        private set
    fun beginSession(): Int = ++current
    fun invalidate(): Int = ++current
    fun isCurrent(generation: Int): Boolean = generation == current
}
