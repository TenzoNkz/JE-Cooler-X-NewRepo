package com.horizontalzzz.jexfyz.domain.model

enum class LinkState { DISCONNECTED, SCANNING, CONNECTING, DISCOVERING, SYNCING, READY, ERROR }

data class Telemetry(
    val voltage: String = "--",
    val hotSideC: String = "--",
    val batteryC: String = "--",
    val fan: String = "UNKNOWN",
    val peltier: String = "UNKNOWN",
    val adaptive: String = "UNKNOWN",
    val fanSpeed: String = "--",
    val brightness: String = "--",
    val rgb: String = "UNKNOWN",
    val mode: String = "--",
    val firmwareVersion: String = "--",
    val voltageLock: String = "--",
    val updatedAtMillis: Long? = null,
    val raw: Map<String, String> = emptyMap(),
)

data class DeviceState(
    val linkState: LinkState = LinkState.DISCONNECTED,
    val deviceName: String = "JE Cooler",
    val remoteId: String? = null,
    val syncFrameReceived: Boolean = false,
    val syncReadyAck: Boolean = false,
    val protocolValid: Boolean = false,
    val telemetry: Telemetry = Telemetry(),
    val pendingCommand: String? = null,
    val lastCommandResult: String? = null,
    val lastError: String? = null,
    val notification: String? = null,
    val identityAuthorization: String = "NOT IMPLEMENTED — firmware/backend trust enrollment is unavailable",
) {
    val isConnected: Boolean get() = linkState == LinkState.READY || linkState == LinkState.SYNCING
    val sessionReady: Boolean get() = linkState == LinkState.READY && syncFrameReceived && syncReadyAck && protocolValid
    val runtimeOutputsKnown: Boolean get() = telemetry.fan != "UNKNOWN" && telemetry.peltier != "UNKNOWN"
}
