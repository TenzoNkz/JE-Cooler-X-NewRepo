package com.horizontalzzz.jexfyz

import com.horizontalzzz.jexfyz.data.ble.BleScanCoordinator
import org.junit.Assert.*
import org.junit.Test

class BleScanCoordinatorTest {
    @Test fun passiveAndOneShotAttemptsCannotOverlap() {
        val coordinator = BleScanCoordinator()
        val passive = coordinator.beginPassiveAttempt()!!
        assertNull(coordinator.beginOneShotAttempt())
        assertTrue(coordinator.isPassiveCurrent(passive))
        coordinator.finishPassiveAttempt(passive)
        val oneShot = coordinator.beginOneShotAttempt()!!
        assertNull(coordinator.beginPassiveAttempt())
        coordinator.finishOneShotAttempt(oneShot)
    }

    @Test fun manualSelectionInvalidatesBackgroundScansUntilHandoffCompletes() {
        val coordinator = BleScanCoordinator()
        val token = coordinator.beginPassiveAttempt()!!
        assertTrue(coordinator.openManualSheet())
        assertFalse(coordinator.isPassiveCurrent(token))
        assertNull(coordinator.beginPassiveAttempt())
        coordinator.markManualDeviceSelected()
        assertTrue(coordinator.manualDeviceSelected)
        assertFalse(coordinator.closeManualSheet())
        coordinator.completeConnectionHandoff()
        assertNotNull(coordinator.beginPassiveAttempt())
    }

    @Test fun closingUnselectedManualSheetAllowsPassiveDiscoveryToResume() {
        val coordinator = BleScanCoordinator()
        assertTrue(coordinator.openManualSheet())
        assertTrue(coordinator.closeManualSheet())
        assertNotNull(coordinator.beginPassiveAttempt())
    }
}
