package com.horizontalzzz.jexfyz.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.material3.Card
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.horizontalzzz.jexfyz.data.storage.UsageStatsRepository
import com.horizontalzzz.jexfyz.domain.model.DeviceState

@Composable
fun TemperatureScreen(
    state: DeviceState,
    language: String,
    usageStats: UsageStatsRepository,
) {
    val id = language == "INDONESIA"
    val samples = usageStats.readAll().takeLast(80).asReversed()
    Column(Modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(if (id) "Suhu dan riwayat" else "Temperature and history", style = MaterialTheme.typography.headlineSmall)
        TemperatureValueCard(if (id) "Sisi panas" else "Hotside", state.telemetry.hotSideC, "°C")
        TemperatureValueCard(if (id) "Baterai" else "Battery", state.telemetry.batteryC, "°C")
        Text(if (id) "Sampel telemetri tersimpan" else "Stored telemetry samples", style = MaterialTheme.typography.titleMedium)
        if (samples.isEmpty()) {
            Text(if (id) "Belum ada sampel P1." else "No P1 samples have been recorded.", style = MaterialTheme.typography.bodyMedium)
        } else {
            LazyColumn(verticalArrangement = Arrangement.spacedBy(6.dp)) {
                items(samples) { sample ->
                    Card(Modifier.fillMaxWidth()) {
                        Text(
                            "${sample.metric}: ${sample.value ?: "--"}  •  ${java.text.DateFormat.getDateTimeInstance().format(java.util.Date(sample.timestampMillis))}",
                            modifier = Modifier.padding(12.dp),
                            style = MaterialTheme.typography.bodySmall,
                        )
                    }
                }
            }
        }
        Text(
            if (id) "Nilai hanya ditampilkan dari telemetri perangkat P1 yang diterima. Data kosong tidak diganti dengan nilai simulasi."
            else "Values are shown only from received device P1 telemetry. Missing readings are not replaced with simulated values.",
            style = MaterialTheme.typography.bodySmall,
        )
    }
}

@Composable
private fun TemperatureValueCard(title: String, raw: String, unit: String) {
    val value = if (raw == "--" || raw.isBlank()) "—" else "$raw $unit"
    Card(Modifier.fillMaxWidth()) {
        Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(4.dp)) {
            Text(title, style = MaterialTheme.typography.labelLarge)
            Text(value, style = MaterialTheme.typography.headlineMedium)
        }
    }
}
