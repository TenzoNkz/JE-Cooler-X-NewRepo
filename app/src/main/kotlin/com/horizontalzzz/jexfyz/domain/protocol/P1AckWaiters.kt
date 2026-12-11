package com.horizontalzzz.jexfyz.domain.protocol

import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.withTimeoutOrNull

class P1AckWaiter internal constructor(val item: String) {
    internal val result = CompletableDeferred<String>()
}

class P1AckWaiters {
    private val queues = mutableMapOf<String, ArrayDeque<P1AckWaiter>>()

    @Synchronized fun register(item: String): P1AckWaiter =
        P1AckWaiter(item).also { queues.getOrPut(item) { ArrayDeque() }.addLast(it) }

    suspend fun waitFor(waiter: P1AckWaiter, timeoutMillis: Long = 3_000): String =
        withTimeoutOrNull(timeoutMillis) { waiter.result.await() } ?: run {
            cancel(waiter, "TIMEOUT")
            "TIMEOUT"
        }

    @Synchronized fun cancel(waiter: P1AckWaiter, reason: String = "CANCELLED"): Boolean {
        val queue = queues[waiter.item] ?: return false
        val removed = queue.remove(waiter)
        if (queue.isEmpty()) queues.remove(waiter.item)
        if (removed) waiter.result.complete(reason)
        return removed
    }

    @Synchronized fun completeNext(item: String, reason: String): Boolean {
        val queue = queues[item] ?: return false
        val waiter = queue.removeFirstOrNull() ?: return false
        if (queue.isEmpty()) queues.remove(item)
        return waiter.result.complete(reason)
    }

    @Synchronized fun completeAll(reason: String): Int {
        val all = queues.values.flatMap { it.toList() }
        queues.clear()
        all.forEach { it.result.complete(reason) }
        return all.size
    }
}
