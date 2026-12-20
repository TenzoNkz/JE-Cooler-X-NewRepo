package com.horizontalzzz.jexfyz.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.grid.GridCells
import androidx.compose.foundation.lazy.grid.LazyVerticalGrid
import androidx.compose.foundation.lazy.grid.items
import androidx.compose.material3.Card
import androidx.compose.material3.CardDefaults
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.material3.Button
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.unit.dp
import com.horizontalzzz.jexfyz.domain.model.DeviceState

@Composable
fun HomeScreen(
    state: DeviceState,
    language: String,
    onConnect: () -> Unit,
    onDisconnect: () -> Unit,
    onOpenConnection: () -> Unit,
) {
    val id = language == "INDONESIA"
    val connected = state.sessionReady
    val unknown = if (id) "Belum tersedia" else "Not available"
    val metrics = listOf(
        (if (id) "Suhu baterai" else "Battery temperature") to state.telemetry.batteryC,
        (if (id) "Suhu sisi panas" else "Hotside temperature") to state.telemetry.hotSideC,
        (if (id) "Tegangan" else "Voltage") to state.telemetry.voltage,
        (if (id) "Kipas" else "Fan") to state.telemetry.fan,
        (if (id) "Peltier" else "Peltier") to state.telemetry.peltier,
        (if (id) "Adaptive" else "Adaptive") to state.telemetry.adaptive,
        (if (id) "Kecepatan kipas" else "Fan speed") to state.telemetry.fanSpeed,
        (if (id) "Firmware" else "Firmware") to state.telemetry.firmwareVersion,
    )
    Column(
        modifier = Modifier.fillMaxSize().padding(16.dp),
        verticalArrangement = Arrangement.spacedBy(12.dp),
    ) {
        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(16.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(if (id) "JE Cooler" else "JE Cooler", style = MaterialTheme.typography.headlineSmall)
                Text(
                    if (connected) (if (id) "Sesi P1 siap" else "P1 session ready")
                    else (if (id) "Belum terhubung ke perangkat" else "Not connected to a device"),
                    style = MaterialTheme.typography.titleMedium,
                )
                Text("BLE: ${state.linkState}  •  P1: ${if (state.protocolValid) "VALID" else "NOT READY"}")
                if (state.lastError != null) Text(state.lastError!!, color = MaterialTheme.colorScheme.error)
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Button(onClick = if (connected) onDisconnect else onConnect) {
                        Text(if (connected) (if (id) "Putuskan" else "Disconnect") else (if (id) "Hubungkan" else "Connect"))
                    }
                    Button(onClick = onOpenConnection) { Text(if (id) "Perangkat" else "Devices") }
                }
            }
        }
        Text(if (id) "Telemetri perangkat" else "Device telemetry", style = MaterialTheme.typography.titleLarge)
        LazyVerticalGrid(
            columns = GridCells.Fixed(2),
            verticalArrangement = Arrangement.spacedBy(10.dp),
            horizontalArrangement = Arrangement.spacedBy(10.dp),
            modifier = Modifier.weight(1f),
        ) {
            items(metrics) { (label, raw) ->
                val shown = if (raw.isBlank() || raw == "--" || raw == "UNKNOWN") unknown else raw
                Card(
                    colors = CardDefaults.cardColors(containerColor = MaterialTheme.colorScheme.surfaceVariant),
                    modifier = Modifier.semantics { contentDescription = "$label: $shown" },
                ) {
                    Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                        Text(label, style = MaterialTheme.typography.labelLarge)
                        Text(shown, style = MaterialTheme.typography.headlineSmall)
                    }
                }
            }
        }
        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(12.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
                Text(if (id) "Status identitas aplikasi" else "App identity status", style = MaterialTheme.typography.titleSmall)
                Text(state.identityAuthorization, style = MaterialTheme.typography.bodySmall)
                Text(
                    if (id) "Koneksi BLE terenkripsi dan SYNC_READY tidak membuktikan identitas aplikasi resmi."
                    else "BLE bonding/encryption and SYNC_READY do not authenticate the official App.",
                    style = MaterialTheme.typography.bodySmall,
                )
            }
        }
    }
}
