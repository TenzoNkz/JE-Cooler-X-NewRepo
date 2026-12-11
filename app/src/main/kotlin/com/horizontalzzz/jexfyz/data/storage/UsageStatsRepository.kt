package com.horizontalzzz.jexfyz.data.storage

import android.content.Context
import java.util.concurrent.TimeUnit

data class UsageSession(
    val id: Long,
    val coolerId: String,
    val startedAtMillis: Long,
    val endedAtMillis: Long?,
    val lastHotSeenAtMillis: Long?,
    val lastBatterySeenAtMillis: Long?,
)

data class UsagePoint(val metric: String, val value: String?, val timestampMillis: Long, val sessionId: Long)

class UsageStatsRepository(context: Context) {
    private val prefs = context.getSharedPreferences("je_usage_stats_v1", Context.MODE_PRIVATE)

    fun record(metric: String, value: String?, sessionId: Long, timestampMillis: Long = System.currentTimeMillis()) {
        require(metric in setOf("HOT", "BATTERY", "VOLTAGE", "FAN", "PELTIER", "ADAPTIVE"))
        val current = prefs.getStringSet("samples", emptySet())?.toMutableSet() ?: mutableSetOf()
        val row = listOf(sessionId.toString(), timestampMillis.toString(), metric, value ?: "").joinToString("|")
        current += row
        val cutoff = timestampMillis - TimeUnit.DAYS.toMillis(30)
        val retained = current.filter { it.split('|').getOrNull(1)?.toLongOrNull()?.let { ts -> ts >= cutoff } == true }.toSet()
        prefs.edit().putStringSet("samples", retained).apply()
    }

    fun readAll(): List<UsagePoint> = prefs.getStringSet("samples", emptySet()).orEmpty().mapNotNull { row ->
        val p = row.split('|', limit = 4)
        if (p.size != 4) null else UsagePoint(p[2], p[3].ifEmpty { null }, p[1].toLongOrNull() ?: return@mapNotNull null, p[0].toLongOrNull() ?: return@mapNotNull null)
    }.sortedBy { it.timestampMillis }

    fun clear() { prefs.edit().remove("samples").apply() }
}
