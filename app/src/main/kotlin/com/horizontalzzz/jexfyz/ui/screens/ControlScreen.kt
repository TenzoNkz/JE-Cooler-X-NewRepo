package com.horizontalzzz.jexfyz.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.horizontalzzz.jexfyz.domain.model.DeviceState
import kotlinx.coroutines.launch

@Composable
fun ControlScreen(
    state: DeviceState,
    language: String,
    onCommand: suspend (String) -> Boolean,
    onPeltier: suspend (Boolean) -> Boolean,
) {
    val id = language == "INDONESIA"
    val ready = state.sessionReady
    val adaptive = state.telemetry.adaptive == "ON"
    val fan = state.telemetry.fan == "ON"
    val peltier = state.telemetry.peltier == "ON"
    val voltage = state.telemetry.voltage.uppercase()
    val voltageLock = state.telemetry.voltageLock == "ON"
    val scope = rememberCoroutineScope()
    var confirmFanStart by remember { mutableStateOf(false) }
    var speed by remember(state.telemetry.fanSpeed) {
        mutableStateOf(state.telemetry.fanSpeed.toFloatOrNull()?.coerceIn(50f, 100f) ?: 80f)
    }
    Column(
        Modifier.fillMaxSize().padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Text(if (id) "Kontrol perangkat" else "Device controls", style = MaterialTheme.typography.headlineSmall)
        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
                ControlToggleRow(
                    title = if (id) "Mode Adaptive" else "Adaptive mode",
                    value = adaptive,
                    enabled = ready && !voltageLock,
                    onChange = { checked -> scope.launch { onCommand(if (checked) "ADAPTIVE:ON" else "ADAPTIVE:OFF") } },
                )
                ControlToggleRow(
                    title = "Peltier",
                    value = peltier,
                    enabled = ready && !adaptive,
                    onChange = { checked ->
                        if (checked && !fan) confirmFanStart = true
                        else scope.launch { onPeltier(checked) }
                    },
                )
                ControlToggleRow(
                    title = if (id) "Kipas" else "Fan",
                    value = fan,
                    enabled = ready && !adaptive && !peltier,
                    onChange = { checked -> scope.launch { onCommand(if (checked) "FAN:ON" else "FAN:OFF") } },
                )
            }
        }
        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(if (id) "Tegangan" else "Voltage", style = MaterialTheme.typography.titleMedium)
                Text(
                    if (voltageLock) (if (id) "Kunci tegangan aktif: hanya 5V yang dapat dipilih." else "Voltage lock active: only 5V is selectable.")
                    else if (adaptive) (if (id) "Pilihan tegangan dikendalikan oleh Adaptive." else "Voltage is controlled by Adaptive mode.")
                    else (if (id) "Pilih target tegangan" else "Select voltage target"),
                    style = MaterialTheme.typography.bodySmall,
                )
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    listOf("5V", "9V", "12V").forEach { target ->
                        Button(
                            enabled = ready && !adaptive && ( !voltageLock || target == "5V") && target != voltage,
                            onClick = { scope.launch { onCommand("VOLTAGE:$target") } },
                            modifier = Modifier.weight(1f),
                        ) { Text(target) }
                    }
                }
            }
        }
        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(if (id) "Kecepatan kipas" else "Fan speed", style = MaterialTheme.typography.titleMedium)
                Text(if (ready && fan && !adaptive && voltage == "12V") "${speed.toInt()}%" else if (id) "MATI / tidak tersedia" else "OFF / unavailable")
                Slider(
                    value = speed,
                    onValueChange = { speed = ((it / 10f).toInt() * 10f).coerceIn(50f, 100f) },
                    onValueChangeFinished = {
                        scope.launch { onCommand("FANSPEED:${speed.toInt()}") }
                    },
                    valueRange = 50f..100f,
                    steps = 4,
                    enabled = ready && fan && !adaptive && voltage == "12V",
                )
                Text(if (id) "Tersedia pada 12V, Fan ON, dan Adaptive OFF. Rentang 50–100% dalam langkah 10%."
                    else "Available at 12V, Fan ON and Adaptive OFF. Range 50–100% in 10% steps.",
                    style = MaterialTheme.typography.bodySmall)
            }
        }
    }
    if (confirmFanStart) {
        AlertDialog(
            onDismissRequest = { confirmFanStart = false },
            title = { Text(if (id) "Peltier memerlukan kipas" else "Peltier requires the Fan") },
            text = { Text(if (id) "Nyalakan Fan terlebih dahulu. Perintah Peltier hanya akan dikirim setelah telemetri perangkat mengonfirmasi Fan ON."
                else "Start the Fan first. The Peltier command is sent only after device telemetry confirms Fan ON.") },
            confirmButton = {
                TextButton(onClick = {
                    confirmFanStart = false
                    scope.launch { onPeltier(true) }
                }) { Text(if (id) "Nyalakan Fan dan Peltier" else "Start Fan and Peltier") }
            },
            dismissButton = { TextButton(onClick = { confirmFanStart = false }) { Text(if (id) "Batal" else "Cancel") } },
        )
    }
}

@Composable
private fun ControlToggleRow(title: String, value: Boolean, enabled: Boolean, onChange: (Boolean) -> Unit) {
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
        Text(title, modifier = Modifier.padding(top = 14.dp), style = MaterialTheme.typography.titleMedium)
        Switch(checked = value, onCheckedChange = onChange, enabled = enabled)
    }
}
