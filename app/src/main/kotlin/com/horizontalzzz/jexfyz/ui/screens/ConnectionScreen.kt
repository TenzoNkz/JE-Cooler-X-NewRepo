package com.horizontalzzz.jexfyz.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.Text
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.horizontalzzz.jexfyz.data.ble.BleDeviceInfo
import com.horizontalzzz.jexfyz.domain.model.DeviceState

@Composable
fun ConnectionScreen(
    state: DeviceState,
    devices: List<BleDeviceInfo>,
    scanning: Boolean,
    language: String,
    message: String?,
    onScan: () -> Unit,
    onConnect: (BleDeviceInfo) -> Unit,
    onDisconnect: () -> Unit,
    onBluetoothSettings: () -> Unit,
) {
    val id = language == "INDONESIA"
    Column(Modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(if (id) "Koneksi Bluetooth" else "Bluetooth connection", style = MaterialTheme.typography.headlineSmall)
        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text("Adapter: ${if (id) if (state.linkState.name == "DISCONNECTED") "Status perangkat" else state.linkState else state.linkState}")
                Text(if (state.sessionReady) (if (id) "Handshake P1 siap" else "P1 handshake ready") else (if (id) "Sesi belum siap" else "Session not ready"))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Button(onClick = onScan, enabled = !scanning) {
                        Text(if (scanning) (if (id) "Memindai…" else "Scanning…") else (if (id) "Pindai" else "Scan"))
                    }
                    OutlinedButton(onClick = onBluetoothSettings) { Text(if (id) "Pengaturan Bluetooth" else "Bluetooth settings") }
                    if (state.isConnected) OutlinedButton(onClick = onDisconnect) { Text(if (id) "Putuskan" else "Disconnect") }
                }
                if (scanning) CircularProgressIndicator()
                if (message != null) Text(message, color = MaterialTheme.colorScheme.error)
                if (state.lastError != null) Text(state.lastError!!, color = MaterialTheme.colorScheme.error)
            }
        }
        Text(if (id) "Perangkat yang ditemukan" else "Discovered devices", style = MaterialTheme.typography.titleMedium)
        if (devices.isEmpty()) {
            Text(if (id) "Pindai perangkat BLE yang menyediakan layanan JE Cooler." else "Scan for BLE devices advertising the JE Cooler service.", style = MaterialTheme.typography.bodyMedium)
        } else {
            LazyColumn(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                items(devices, key = { it.address }) { device ->
                    Card(Modifier.fillMaxWidth()) {
                        Row(Modifier.padding(12.dp), horizontalArrangement = Arrangement.SpaceBetween) {
                            Column(Modifier.weight(1f), verticalArrangement = Arrangement.spacedBy(2.dp)) {
                                Text(device.name, style = MaterialTheme.typography.titleMedium)
                                Text(device.address, style = MaterialTheme.typography.bodySmall)
                                Text("RSSI ${device.rssi} dBm", style = MaterialTheme.typography.labelSmall)
                            }
                            Button(onClick = { onConnect(device) }, enabled = !state.isConnected) {
                                Text(if (id) "Hubungkan" else "Connect")
                            }
                        }
                    }
                }
            }
        }
        Text(
            if (id) "Auto Connect tidak meminta izin dan tidak menyalakan Bluetooth. Koneksi otomatis hanya dicoba jika perangkat tersimpan, Bluetooth aktif, dan izin sudah diberikan."
            else "Auto Connect never requests permissions or enables Bluetooth. It is attempted only when a saved device exists, Bluetooth is already on and permissions are already granted.",
            style = MaterialTheme.typography.bodySmall,
        )
    }
}
