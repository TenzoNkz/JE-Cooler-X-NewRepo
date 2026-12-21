package com.horizontalzzz.jexfyz

import com.horizontalzzz.jexfyz.domain.DeviceEvent
import com.horizontalzzz.jexfyz.domain.DeviceStateReducer
import com.horizontalzzz.jexfyz.domain.model.DeviceState
import com.horizontalzzz.jexfyz.domain.model.LinkState
import org.junit.Assert.*
import org.junit.Test

class DeviceStateReducerTest {
    @Test fun sessionIsNotReadyUntilSyncFrameProtocolAndReadyAckExist() {
        var state = DeviceStateReducer.reduce(DeviceState(), DeviceEvent.LinkChanged(LinkState.SYNCING))
        state = DeviceStateReducer.reduce(state, DeviceEvent.SyncFrameReceived("PROTOCOL:P1\nFAN:ON", 1))
        assertFalse(state.sessionReady)
        state = DeviceStateReducer.reduce(state, DeviceEvent.AckReceived("SYNC_READY", "READY"))
        assertTrue(state.sessionReady)
        assertEquals(LinkState.READY, state.linkState)
    }

    @Test fun reconnectClearsPriorTelemetryAndProtocolTrustSignals() {
        var state = DeviceState(syncFrameReceived = true, syncReadyAck = true, protocolValid = true)
        state = DeviceStateReducer.reduce(state, DeviceEvent.LineReceived("HOT:32", 100))
        state = DeviceStateReducer.reduce(state, DeviceEvent.LinkChanged(LinkState.CONNECTING))
        assertFalse(state.syncFrameReceived)
        assertFalse(state.syncReadyAck)
        assertFalse(state.protocolValid)
        assertEquals("--", state.telemetry.hotSideC)
    }

    @Test fun onlyRecognizedTelemetryUpdatesState() {
        val initial = DeviceState()
        val unchanged = DeviceStateReducer.reduce(initial, DeviceEvent.LineReceived("NOT_A_FIELD:1", 1))
        assertEquals(initial, unchanged)
        val syncWithUnknown = DeviceStateReducer.reduce(
            initial,
            DeviceEvent.SyncFrameReceived("NOT_A_FIELD:1\nPROTOCOL:P1", 2),
        )
        assertTrue(syncWithUnknown.syncFrameReceived)
        assertEquals(initial.telemetry, syncWithUnknown.telemetry)
        assertTrue("SYNC protocol metadata must not enter telemetry raw", syncWithUnknown.telemetry.raw.isEmpty())
        val updated = DeviceStateReducer.reduce(initial, DeviceEvent.LineReceived("FAN:ON", 2))
        assertEquals("ON", updated.telemetry.fan)
    }

    @Test fun phoneBatteryTemperatureUsesTenthsAndMissingIsNotInvented() {
        assertEquals("PHONE:BT=37.5", phoneBatteryTemperatureCommand(375))
        assertEquals("PHONE:BT=0.1", phoneBatteryTemperatureCommand(1))
        assertEquals("PHONE:BT=-1.0", phoneBatteryTemperatureCommand(0))
        assertEquals("PHONE:BT=-1.0", phoneBatteryTemperatureCommand(-1))
        assertEquals("PHONE:BT=-1.0", phoneBatteryTemperatureCommand(null))
    }

}
