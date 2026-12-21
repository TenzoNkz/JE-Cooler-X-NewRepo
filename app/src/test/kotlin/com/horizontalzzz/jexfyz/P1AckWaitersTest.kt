package com.horizontalzzz.jexfyz

import com.horizontalzzz.jexfyz.domain.protocol.P1AckWaiters
import kotlinx.coroutines.runBlocking
import org.junit.Assert.*
import org.junit.Test

class P1AckWaitersTest {
    @Test fun matchesAcknowledgementsInFifoOrder() = runBlocking {
        val waiters = P1AckWaiters()
        val first = waiters.register("FAN")
        val second = waiters.register("FAN")
        assertTrue(waiters.completeNext("FAN", "ON"))
        assertEquals("ON", waiters.waitFor(first, 20))
        assertTrue(waiters.completeNext("FAN", "OFF"))
        assertEquals("OFF", waiters.waitFor(second, 20))
    }

    @Test fun cancellationAndTimeoutRemovePendingWaiters() = runBlocking {
        val waiters = P1AckWaiters()
        val cancelled = waiters.register("Peltier")
        assertTrue(waiters.cancel(cancelled, "DISCONNECTED"))
        assertEquals("DISCONNECTED", waiters.waitFor(cancelled, 20))
        val expired = waiters.register("FAN")
        assertEquals("TIMEOUT", waiters.waitFor(expired, 10))
        assertFalse(waiters.completeNext("FAN", "ON"))
    }

    @Test fun disconnectCompletesEveryOutstandingWaiter() = runBlocking {
        val waiters = P1AckWaiters()
        val a = waiters.register("A")
        val b = waiters.register("B")
        assertEquals(2, waiters.completeAll("DISCONNECTED"))
        assertEquals("DISCONNECTED", waiters.waitFor(a, 20))
        assertEquals("DISCONNECTED", waiters.waitFor(b, 20))
    }
}
