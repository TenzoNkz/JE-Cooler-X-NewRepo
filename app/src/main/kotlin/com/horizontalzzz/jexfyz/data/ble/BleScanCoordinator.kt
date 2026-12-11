package com.horizontalzzz.jexfyz.data.ble

/** Arbitration for passive rediscovery, one-shot discovery and the manual connection sheet. */
class BleScanCoordinator {
    private var generation = 0
    private var passive: Int? = null
    private var oneShot: Int? = null
    private var manualOpen = false
    private var manualSelected = false
    private var handoff = false

    fun beginConnectionHandoff() { handoff = true; invalidate() }
    fun completeConnectionHandoff() { handoff = false; invalidate() }
    fun beginPassiveAttempt(): Int? {
        if (manualOpen || handoff || passive == generation || oneShot == generation) return null
        return generation.also { passive = it }
    }
    fun isPassiveCurrent(token: Int) = !manualOpen && !handoff && token == generation && passive == token
    fun finishPassiveAttempt(token: Int) { if (passive == token) passive = null }
    fun beginOneShotAttempt(): Int? {
        if (manualOpen || handoff || passive == generation || oneShot == generation) return null
        return generation.also { oneShot = it }
    }
    fun isOneShotCurrent(token: Int) = !manualOpen && !handoff && token == generation && oneShot == token
    fun finishOneShotAttempt(token: Int) { if (oneShot == token) oneShot = null }
    fun invalidate() { generation++ }
    fun openManualSheet(): Boolean {
        if (manualOpen || handoff) return false
        manualOpen = true; manualSelected = false; invalidate(); return true
    }
    fun markManualDeviceSelected() {
        if (manualOpen) { manualSelected = true; beginConnectionHandoff() }
    }
    fun closeManualSheet(): Boolean {
        if (!manualOpen) return false
        val resumePassive = !manualSelected
        manualOpen = false; manualSelected = false; invalidate()
        return resumePassive
    }
    val isManualSheetOpen: Boolean get() = manualOpen
    val manualDeviceSelected: Boolean get() = manualOpen && manualSelected
}
