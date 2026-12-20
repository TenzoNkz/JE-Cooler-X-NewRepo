package com.horizontalzzz.jexfyz.ui.screens

import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.launch

private val jeLedPalette = listOf(
    "800000", "8B0000", "B22222", "DC143C", "FF1744", "FF0000", "FF2400", "FF4500",
    "FF6347", "FA8072", "FFA500", "FF8C00", "C68642", "F4A460", "FFBF00", "FFD700",
    "DAA520", "EFFF00", "BFFF00", "7FFF00", "39FF14", "006400", "00C957", "00E676",
    "00A86B", "808000", "008080", "40E0D0", "00FFFF", "29B6F6", "00BFFF", "168CFF",
    "147DFF", "1E90FF", "2455FF", "000080", "4B0082", "5E35B1", "7F00FF", "663399",
    "9C27B0", "BF00FF", "9370DB", "DA70D6", "E6E6FA", "FF00FF", "FF1493", "FF4081",
    "FF69B4", "FFFFFF",
)
private val jeLedModes = listOf(1, 2, 4, 5, 6, 7)

@Composable
fun LightingScreen(
    state: com.horizontalzzz.jexfyz.domain.model.DeviceState,
    language: String,
    onCommand: suspend (String) -> Boolean,
) {
    val id = language == "INDONESIA"
    val scope = rememberCoroutineScope()
    val ready = state.sessionReady
    val rgbOn = state.telemetry.rgb == "ON"
    var brightness by remember(state.telemetry.brightness) {
        mutableStateOf(state.telemetry.brightness.toFloatOrNull()?.coerceIn(1f, 100f) ?: 70f)
    }
    var selected by remember(state.telemetry.rgb, state.telemetry.mode) {
        mutableStateOf(state.telemetry.raw["RGB_COLOR"] ?: "FFFFFF")
    }
    val mode = state.telemetry.mode.toIntOrNull()
    Column(Modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(if (id) "Pencahayaan RGB" else "RGB lighting", style = MaterialTheme.typography.headlineSmall)
        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
                    Text(if (id) "Daya RGB" else "RGB power", style = MaterialTheme.typography.titleMedium)
                    Switch(checked = rgbOn, onCheckedChange = { enabled -> scope.launch { onCommand("RGB:${if (enabled) "ON" else "OFF"}") } }, enabled = ready)
                }
                Text(if (id) "Mode firmware" else "Firmware mode")
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    jeLedModes.forEachIndexed { displayIndex, firmwareId ->
                        Button(
                            onClick = { scope.launch { onCommand("MODE:$firmwareId") } },
                            enabled = ready && mode != firmwareId,
                        ) { Text("${displayIndex + 1}") }
                    }
                }
                Text(if (id) "Kecerahan" else "Brightness")
                Text("${brightness.toInt()}%")
                Slider(
                    value = brightness,
                    onValueChange = { brightness = it.coerceIn(1f, 100f) },
                    onValueChangeFinished = { scope.launch { onCommand("BRIGHTNESS:${brightness.toInt()}") } },
                    valueRange = 1f..100f,
                    enabled = ready,
                )
            }
        }
        Text(if (id) "Warna tetap" else "Static color", style = MaterialTheme.typography.titleMedium)
        LazyVerticalGrid(
            columns = GridCells.Adaptive(minSize = 42.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp),
            horizontalArrangement = Arrangement.spacedBy(8.dp),
            modifier = Modifier.weight(1f),
        ) {
            items(jeLedPalette) { hex ->
                val color = runCatching { Color(android.graphics.Color.parseColor("#$hex")) }.getOrDefault(Color.White)
                Button(
                    onClick = { selected = hex; scope.launch { onCommand("COLOR:$hex") } },
                    enabled = ready && mode != 7,
                    modifier = Modifier.background(color),
                ) { Text(if (selected == hex) "✓" else " ", color = if (color == Color.White) Color.Black else Color.White) }
            }
        }
        Text(
            if (id) "Mode dan warna hanya berubah setelah telemetri perangkat mengonfirmasi perintah."
            else "Mode and color changes are accepted only after device telemetry confirms the command.",
            style = MaterialTheme.typography.bodySmall,
        )
    }
}
