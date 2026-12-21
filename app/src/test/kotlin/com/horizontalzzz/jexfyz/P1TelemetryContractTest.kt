package com.horizontalzzz.jexfyz

import com.horizontalzzz.jexfyz.domain.protocol.P1TelemetryContract
import org.junit.Assert.*
import org.junit.Test

class P1TelemetryContractTest {
    @Test fun splitsOnlyAtFirstColonAndPreservesValue() {
        assertEquals("SSID", P1TelemetryContract.parseLine("SSID:network:name")?.key)
        assertEquals("network:name", P1TelemetryContract.parseLine("SSID:network:name")?.value)
    }

    @Test fun rejectsEmptyLinesMalformedKeysAndAcknowledgements() {
        assertNull(P1TelemetryContract.parseLine(""))
        assertNull(P1TelemetryContract.parseLine(":value"))
        assertNull(P1TelemetryContract.parseLine("ACK:FAN;REASON=ON"))
        assertNull(P1TelemetryContract.parseLine("malformed"))
    }
}
