package com.horizontalzzz.jexfyz.domain.model

data class TelemetrySample(
    val metric: String,
    val value: String?,
    val receivedAtMillis: Long,
    val source: Source = Source.FIRMWARE_P1,
) {
    enum class Source { FIRMWARE_P1, ANDROID_BATTERY }
}
