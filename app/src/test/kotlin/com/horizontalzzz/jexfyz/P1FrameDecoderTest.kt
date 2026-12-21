package com.horizontalzzz.jexfyz

import com.horizontalzzz.jexfyz.domain.protocol.P1FrameDecoder
import com.horizontalzzz.jexfyz.domain.protocol.P1FrameEvent
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class P1FrameDecoderTest {
    @Test fun decodesLinesAcrossChunks() {
        val decoder = P1FrameDecoder()
        assertTrue(decoder.addChunk("FAN:").isEmpty())
        assertEquals(listOf(P1FrameEvent.Line("FAN:ON")), decoder.addChunk("ON\n"))
    }

    @Test fun emitsAtomicSyncAndSurroundingLinesInOrder() {
        val decoder = P1FrameDecoder()
        val events = decoder.addChunk("VOLTAGE:12V\n<SYNC_START>PROTOCOL:P1\nFAN:ON<SYNC_END>\n")
        assertEquals(2, events.size)
        assertEquals(P1FrameEvent.Line("VOLTAGE:12V"), events[0])
        assertEquals(P1FrameEvent.Sync("PROTOCOL:P1\nFAN:ON"), events[1])
    }

    @Test fun bufferOverflowRetainsOnlyLatestSyncStartOrNothing() {
        val decoder = P1FrameDecoder()
        decoder.addChunk("x".repeat(P1FrameDecoder.MAX_BUFFER_LENGTH + 32))
        assertTrue(decoder.pendingCharacters <= P1FrameDecoder.MAX_BUFFER_LENGTH)
    }
}
