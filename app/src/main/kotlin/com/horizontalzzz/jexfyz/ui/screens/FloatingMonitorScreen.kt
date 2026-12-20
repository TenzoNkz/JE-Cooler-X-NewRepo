package com.horizontalzzz.jexfyz.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Button
import androidx.compose.material3.Card
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.horizontalzzz.jexfyz.domain.model.DeviceState

@Composable
fun FloatingMonitorScreen(
    state: DeviceState,
    language: String,
    overlayAllowed: Boolean,
    overlayRunning: Boolean,
    onRequestOverlayPermission: () -> Unit,
    onStartOverlay: () -> Unit,
    onStopOverlay: () -> Unit,
) {
    val id = language == "INDONESIA"
    Column(Modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(if (id) "Floating Monitor" else "Floating Monitor", style = MaterialTheme.typography.headlineSmall)
        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(if (id) "Pratinjau" else "Preview", style = MaterialTheme.typography.titleMedium)
                Text("B  ${state.telemetry.batteryC} °C")
                Text("H  ${state.telemetry.hotSideC} °C")
                Text("V  ${state.telemetry.voltage}")
                Text("A  ${state.telemetry.adaptive}")
                Text("P  ${state.telemetry.peltier}")
                Text("F  ${state.telemetry.fanSpeed}%")
            }
        }
        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(if (id) "Overlay di atas aplikasi lain" else "Overlay above other apps", style = MaterialTheme.typography.titleMedium)
                Text(if (overlayAllowed) (if (id) "Izin overlay diberikan" else "Overlay permission granted") else (if (id) "Izin overlay belum diberikan" else "Overlay permission not granted"))
                Text(if (overlayRunning) (if (id) "Monitor aktif" else "Monitor is running") else (if (id) "Monitor tidak aktif" else "Monitor is stopped"))
                Button(onClick = if (overlayAllowed) onStartOverlay else onRequestOverlayPermission) {
                    Text(if (overlayAllowed) (if (id) "Mulai overlay" else "Start overlay") else (if (id) "Berikan izin" else "Grant permission"))
                }
                Button(onClick = onStopOverlay, enabled = overlayRunning) { Text(if (id) "Hentikan" else "Stop") }
            }
        }
        Text(
            if (id) "Overlay hanya dimulai setelah izin eksplisit. Monitor menggunakan telemetri sesi yang sama dan tidak membuat koneksi BLE kedua."
            else "The overlay starts only after explicit permission. It uses the same session telemetry and never creates a second BLE connection.",
            style = MaterialTheme.typography.bodySmall,
        )
    }
}
