package com.horizontalzzz.jexfyz

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.test.onNodeWithText
import com.horizontalzzz.jexfyz.domain.model.DeviceState
import com.horizontalzzz.jexfyz.ui.screens.HomeScreen
import com.horizontalzzz.jexfyz.ui.theme.JeTheme
import org.junit.Rule
import org.junit.Test

class HomeScreenTest {
    @get:Rule val compose = createComposeRule()

    @Test fun homeShowsUnavailableTelemetryAndHonestIdentityStatus() {
        compose.setContent {
            JeTheme {
                HomeScreen(
                    state = DeviceState(),
                    language = "ENGLISH",
                    onConnect = {},
                    onDisconnect = {},
                    onOpenConnection = {},
                )
            }
        }
        compose.onNodeWithText("Not connected to a device").assertIsDisplayed()
        compose.onNodeWithContentDescription("Battery temperature: Not available").assertIsDisplayed()
        compose.onNodeWithText("NOT IMPLEMENTED — firmware/backend trust enrollment is unavailable").assertIsDisplayed()
    }
}
