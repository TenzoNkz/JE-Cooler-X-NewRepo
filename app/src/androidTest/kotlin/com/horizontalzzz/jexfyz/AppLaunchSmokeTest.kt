package com.horizontalzzz.jexfyz

import androidx.compose.ui.test.assertIsDisplayed
import androidx.compose.ui.test.junit4.createAndroidComposeRule
import androidx.compose.ui.test.onNodeWithText
import org.junit.Rule
import org.junit.Test

class AppLaunchSmokeTest {
    @get:Rule val compose = createAndroidComposeRule<MainActivity>()

    @Test fun launchesNativeComposeActivity() {
        compose.onNodeWithText("JE X FYZ").assertIsDisplayed()
    }
}
