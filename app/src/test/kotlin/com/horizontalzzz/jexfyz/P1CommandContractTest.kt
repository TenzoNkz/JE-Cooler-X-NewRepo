package com.horizontalzzz.jexfyz

import com.horizontalzzz.jexfyz.domain.protocol.P1CommandContract
import org.junit.Assert.*
import org.junit.Test

class P1CommandContractTest {
    @Test fun sessionGateAllowsOnlyHandshakeBeforeReady() {
        assertTrue(P1CommandContract.canSendCommand(true, true, false, "SYNC"))
        assertTrue(P1CommandContract.canSendCommand(true, true, false, "SYNC_READY"))
        assertFalse(P1CommandContract.canSendCommand(true, true, false, "FAN:ON"))
        assertFalse(P1CommandContract.canSendCommand(false, true, true, "FAN:ON"))
        assertFalse(P1CommandContract.canSendCommand(true, false, true, "FAN:ON"))
        assertTrue(P1CommandContract.canSendCommand(true, true, true, "FAN:ON"))
    }

    @Test fun commandsMapToTheirAcknowledgementItems() {
        assertEquals("FAN", P1CommandContract.ackItemForCommand("FAN:ON"))
        assertEquals("VOLTAGE", P1CommandContract.ackItemForCommand("VOLTAGE:12V"))
        assertEquals("SYNC_READY", P1CommandContract.ackItemForCommand("SYNC_READY"))
        assertNull(P1CommandContract.ackItemForCommand("UNRECOGNIZED"))
    }

    @Test fun expectedTelemetryIsExplicitAndAckReasonsFailClosed() {
        assertEquals("12V", P1CommandContract.expectedTelemetryForCommand("VOLTAGE:12V")?.second)
        assertEquals("ON", P1CommandContract.expectedTelemetryForCommand("PELTIER:ON")?.second)
        assertTrue(P1CommandContract.isAckSuccessReason("ACCEPTED"))
        assertFalse(P1CommandContract.isAckSuccessReason("ERROR"))
    }
}
