package com.horizontalzzz.jexfyz.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable

private val JeColors = darkColorScheme(
    primary = JeDesignTokens.Cyan,
    secondary = JeDesignTokens.Violet,
    tertiary = JeDesignTokens.Blue,
    background = JeDesignTokens.Navy,
    surface = JeDesignTokens.Panel,
    onPrimary = JeDesignTokens.Navy,
    onBackground = JeDesignTokens.TextPrimary,
    onSurface = JeDesignTokens.TextPrimary,
)

@Composable
fun JeTheme(content: @Composable () -> Unit) {
    MaterialTheme(colorScheme = JeColors, content = content)
}
