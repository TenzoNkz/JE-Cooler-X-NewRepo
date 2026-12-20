package com.horizontalzzz.jexfyz.ui.theme

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.material3.lightColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import com.horizontalzzz.jexfyz.data.storage.JeAppearance

private val JeDarkColors = darkColorScheme(
    primary = JeDesignTokens.Cyan,
    secondary = JeDesignTokens.Violet,
    tertiary = JeDesignTokens.Blue,
    background = JeDesignTokens.Navy,
    surface = JeDesignTokens.Panel,
    onPrimary = JeDesignTokens.Navy,
    onBackground = JeDesignTokens.TextPrimary,
    onSurface = JeDesignTokens.TextPrimary
)

private val JeLightColors = lightColorScheme(
    primary = JeDesignTokens.Blue,
    secondary = JeDesignTokens.Violet,
    tertiary = JeDesignTokens.Cyan,
    background = JeDesignTokens.PanelLight,
    surface = Color.White,
    onPrimary = Color.White,
    onBackground = JeDesignTokens.LightText,
    onSurface = JeDesignTokens.LightText
)

@Composable
fun JeTheme(appearance: JeAppearance = JeAppearance.DEFAULT, content: @Composable () -> Unit) {
    val colors = when (appearance) {
        JeAppearance.LIGHT -> JeLightColors
        JeAppearance.DEFAULT, JeAppearance.DARK -> JeDarkColors
    }
    MaterialTheme(colorScheme = colors, content = content)
}
