package com.horizontalzzz.jexfyz.domain

import com.horizontalzzz.jexfyz.domain.model.DeviceState
import com.horizontalzzz.jexfyz.domain.model.LinkState
import com.horizontalzzz.jexfyz.domain.model.Telemetry
import com.horizontalzzz.jexfyz.domain.protocol.P1FrameEvent
import com.horizontalzzz.jexfyz.domain.protocol.P1TelemetryContract

sealed interface DeviceEvent {
    data class LinkChanged(val state: LinkState, val name: String? = null, val address: String? = null, val error: String? = null) : DeviceEvent
    data class LineReceived(val line: String, val nowMillis: Long) : DeviceEvent
    data class SyncFrameReceived(val payload: String, val nowMillis: Long) : DeviceEvent
    data class AckReceived(val item: String, val reason: String) : DeviceEvent
    data class CommandStarted(val command: String) : DeviceEvent
    data class CommandFinished(val command: String, val result: String) : DeviceEvent
    data class Notice(val message: String?) : DeviceEvent
}

object DeviceStateReducer {
    private val supportedTelemetryKeys = setOf(
        "VOLTAGE", "HOT", "BATTERY", "FAN", "PELTIER", "ADAPTIVE", "FAN_SPEED",
        "BRIGHTNESS", "RGB", "MODE", "LED_SYNC", "VERSION", "VOLTAGE_LOCK",
        "PROTOCOL", "BLE_SESSION",
    )
    private val protocolControlKeys = setOf("PROTOCOL", "BLE_SESSION")
    fun reduce(state: DeviceState, event: DeviceEvent): DeviceState = when (event) {
        is DeviceEvent.LinkChanged -> {
            val telemetry = if (event.state == LinkState.DISCONNECTED || event.state == LinkState.CONNECTING) Telemetry() else state.telemetry
            state.copy(
                linkState = event.state,
                deviceName = event.name ?: state.deviceName,
                remoteId = event.address ?: if (event.state == LinkState.DISCONNECTED) null else state.remoteId,
                syncFrameReceived = if (event.state == LinkState.DISCONNECTED || event.state == LinkState.CONNECTING) false else state.syncFrameReceived,
                syncReadyAck = if (event.state == LinkState.DISCONNECTED || event.state == LinkState.CONNECTING) false else state.syncReadyAck,
                protocolValid = if (event.state == LinkState.DISCONNECTED || event.state == LinkState.CONNECTING) false else state.protocolValid,
                telemetry = telemetry,
                pendingCommand = null,
                lastError = event.error,
            )
        }
        is DeviceEvent.LineReceived -> applyLine(state, event.line, event.nowMillis)
        is DeviceEvent.SyncFrameReceived -> {
            val values = event.payload.lineSequence().mapNotNull(P1TelemetryContract::parseLine)
                .associate { it.key.trim().uppercase() to it.value }
                .filterKeys { it in supportedTelemetryKeys }
            val next = applyTelemetry(state, values, event.nowMillis).copy(syncFrameReceived = true)
            readiness(next)
        }
        is DeviceEvent.AckReceived -> {
            val accepted = event.reason.uppercase() in setOf("OK", "ACCEPTED", "READY", "STARTING", "ON", "OFF")
            val next = if (event.item == "SYNC_READY" && accepted) state.copy(syncReadyAck = true) else state
            readiness(next)
        }
        is DeviceEvent.CommandStarted -> state.copy(pendingCommand = event.command, lastCommandResult = null, lastError = null)
        is DeviceEvent.CommandFinished -> state.copy(pendingCommand = null, lastCommandResult = event.result)
        is DeviceEvent.Notice -> state.copy(notification = event.message)
    }

    private fun applyLine(state: DeviceState, line: String, now: Long): DeviceState {
        if (line.startsWith("ACK:")) {
            val fields = line.removePrefix("ACK:").split(';')
            val item = fields.firstOrNull()?.substringBefore('=')?.trim()?.uppercase().orEmpty()
            val reason = fields.firstOrNull { it.startsWith("REASON=") }?.substringAfter("REASON=")?.trim()?.uppercase() ?: "UNKNOWN"
            return reduce(state, DeviceEvent.AckReceived(item, reason))
        }
        val entry = P1TelemetryContract.parseLine(line) ?: return state
        val key = entry.key.trim().uppercase()
        if (key !in supportedTelemetryKeys || key in protocolControlKeys) return state
        return applyTelemetry(state, mapOf(key to entry.value), now)
    }

    private fun applyTelemetry(state: DeviceState, values: Map<String, String>, now: Long): DeviceState {
        val supportedValues = values.mapKeys { it.key.trim().uppercase() }
            .filterKeys { it in supportedTelemetryKeys && it !in protocolControlKeys }
        if (supportedValues.isEmpty()) return state
        val merged = state.telemetry.raw + supportedValues
        var t = state.telemetry.copy(raw = merged, updatedAtMillis = now)
        for ((key, value) in supportedValues) {
            t = when (key) {
                "VOLTAGE" -> t.copy(voltage = value)
                "HOT" -> t.copy(hotSideC = value)
                "BATTERY" -> t.copy(batteryC = value)
                "FAN" -> t.copy(fan = value.uppercase())
                "PELTIER" -> t.copy(peltier = value.uppercase())
                "ADAPTIVE" -> t.copy(adaptive = value.uppercase())
                "FAN_SPEED" -> t.copy(fanSpeed = value)
                "BRIGHTNESS" -> t.copy(brightness = value)
                "RGB" -> t.copy(rgb = value.uppercase())
                "MODE", "LED_SYNC" -> t.copy(mode = value)
                "VERSION" -> t.copy(firmwareVersion = value)
                "VOLTAGE_LOCK" -> t.copy(voltageLock = value.uppercase())
                else -> t
            }
        }
        var next = state.copy(telemetry = t)
        if (values["PROTOCOL"] != null) next = next.copy(protocolValid = values["PROTOCOL"]!!.trim().equals("P1", true))
        if (values["BLE_SESSION"] != null) next = next.copy(syncReadyAck = next.syncReadyAck && values["BLE_SESSION"]!!.trim().equals("READY", true))
        return readiness(next)
    }

    private fun readiness(state: DeviceState): DeviceState {
        val ready = state.syncFrameReceived && state.syncReadyAck && state.protocolValid
        return state.copy(linkState = when {
            ready -> LinkState.READY
            state.linkState == LinkState.DISCONNECTED || state.linkState == LinkState.ERROR -> state.linkState
            state.linkState == LinkState.CONNECTING || state.linkState == LinkState.DISCOVERING -> state.linkState
            else -> LinkState.SYNCING
        })
    }
}
