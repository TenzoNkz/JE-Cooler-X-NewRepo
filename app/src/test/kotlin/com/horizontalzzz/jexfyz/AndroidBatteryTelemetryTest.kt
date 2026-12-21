package com.horizontalzzz.jexfyz

import com.horizontalzzz.jexfyz.platform.battery.phoneBatteryTemperatureCommand
import org.junit.Assert.assertEquals
import org.junit.Test

class AndroidBatteryTelemetryTest {
    @Test fun convertsTenthsOfDegreeToCelsiusWithoutInventingMissingValues() {
        assertEquals("PHONE:BT=37.5", phoneBatteryTemperatureCommand(375))
        assertEquals("PHONE:BT=0.1", phoneBatteryTemperatureCommand(1))
        assertEquals("PHONE:BT=-1.0", phoneBatteryTemperatureCommand(0))
        assertEquals("PHONE:BT=-1.0", phoneBatteryTemperatureCommand(-1))
        assertEquals("PHONE:BT=-1.0", phoneBatteryTemperatureCommand(null))
    }
}
