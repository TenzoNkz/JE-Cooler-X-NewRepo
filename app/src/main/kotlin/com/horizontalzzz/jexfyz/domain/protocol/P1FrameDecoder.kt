package com.horizontalzzz.jexfyz.domain.protocol

sealed interface P1FrameEvent {
    data class Line(val value: String) : P1FrameEvent
    data class Sync(val payload: String) : P1FrameEvent
}

/** Incremental decoder for the established newline and atomic SYNC wire frames. */
class P1FrameDecoder {
    companion object {
        const val MAX_BUFFER_LENGTH = 16_000
        const val SYNC_START = "<SYNC_START>"
        const val SYNC_END = "<SYNC_END>"
    }

    private var buffer = StringBuilder()
    val pendingCharacters: Int get() = buffer.length

    fun clear() { buffer = StringBuilder() }

    fun addChunk(chunk: String): List<P1FrameEvent> {
        buffer.append(chunk)
        if (buffer.length > MAX_BUFFER_LENGTH) {
            val text = buffer.toString()
            val latest = text.lastIndexOf(SYNC_START)
            buffer = StringBuilder(if (latest >= 0) text.substring(latest) else "")
        }
        val events = mutableListOf<P1FrameEvent>()
        while (true) {
            val text = buffer.toString()
            val start = text.indexOf(SYNC_START)
            if (start < 0) break
            val end = text.indexOf(SYNC_END, start + SYNC_START.length)
            if (end < 0) break
            text.substring(0, start).split('\n').map(String::trim)
                .filter(String::isNotEmpty).forEach { events += P1FrameEvent.Line(it) }
            events += P1FrameEvent.Sync(text.substring(start + SYNC_START.length, end))
            buffer = StringBuilder(text.substring(end + SYNC_END.length))
        }
        while (true) {
            val text = buffer.toString()
            if (text.contains(SYNC_START)) break
            val newline = text.indexOf('\n')
            if (newline < 0) break
            val line = text.substring(0, newline).trim()
            buffer = StringBuilder(text.substring(newline + 1))
            if (line.isNotEmpty()) events += P1FrameEvent.Line(line)
        }
        return events
    }
}
