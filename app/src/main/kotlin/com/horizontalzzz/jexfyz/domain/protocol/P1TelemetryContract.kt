package com.horizontalzzz.jexfyz.domain.protocol

data class P1TelemetryEntry(val key: String, val value: String)

object P1TelemetryContract {
    /** Keep protocol key case; split only on the first colon; ACK is routed separately. */
    fun parseLine(line: String): P1TelemetryEntry? {
        if (line.isEmpty() || line.startsWith("ACK:")) return null
        val separator = line.indexOf(':')
        if (separator <= 0) return null
        val key = line.substring(0, separator).trim()
        if (key.isEmpty()) return null
        return P1TelemetryEntry(key, line.substring(separator + 1).trim())
    }
}
