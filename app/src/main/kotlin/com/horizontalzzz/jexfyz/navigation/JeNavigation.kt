package com.horizontalzzz.jexfyz.navigation

import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.widthIn
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.Bluetooth
import androidx.compose.material.icons.filled.Build
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.Lightbulb
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.Thermostat
import androidx.compose.material.icons.filled.Tune
import androidx.compose.material3.Icon
import androidx.compose.material3.NavigationBarItem
import androidx.compose.material3.NavigationBarItemDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp

enum class JeDestination {
    HOME, CONTROL, TEMPERATURE, CONNECTION, LIGHTING, FLOATING, SETTINGS
}

@Composable
fun JeNavigationBar(
    selected: JeDestination,
    language: String,
    onSelect: (JeDestination) -> Unit,
) {
    val labels = if (language == "INDONESIA") {
        listOf("Beranda", "Kontrol", "Suhu", "Koneksi", "Lampu", "Melayang", "Pengaturan")
    } else {
        listOf("Home", "Control", "Temp", "Connect", "Lighting", "Floating", "Settings")
    }
    val destinations = JeDestination.entries.toList()
    val icons = listOf(
        Icons.Filled.Home,
        Icons.Filled.Tune,
        Icons.Filled.Thermostat,
        Icons.Filled.Bluetooth,
        Icons.Filled.Lightbulb,
        Icons.Filled.Build,
        Icons.Filled.Settings,
    )
    Surface(color = MaterialTheme.colorScheme.surface, tonalElevation = 3.dp) {
        Row(Modifier.horizontalScroll(rememberScrollState())) {
            destinations.forEachIndexed { index, destination ->
                NavigationBarItem(
                    modifier = Modifier.widthIn(min = 72.dp),
                    selected = selected == destination,
                    onClick = { onSelect(destination) },
                    icon = { Icon(icons[index], contentDescription = labels[index]) },
                    label = { Text(labels[index], maxLines = 1) },
                    alwaysShowLabel = true,
                    colors = NavigationBarItemDefaults.colors(
                        selectedIconColor = MaterialTheme.colorScheme.primary,
                        selectedTextColor = MaterialTheme.colorScheme.primary,
                    ),
                )
            }
        }
    }
}
