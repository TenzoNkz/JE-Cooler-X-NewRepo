package com.horizontalzzz.jexfyz.ui.screens

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Card
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.Button
import androidx.compose.material3.TextButton
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.runtime.Composable
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.getValue
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import com.horizontalzzz.jexfyz.data.storage.JeAppearance
import com.horizontalzzz.jexfyz.data.storage.JeLanguage
import com.horizontalzzz.jexfyz.data.storage.JeSettings

@Composable
fun SettingsScreen(
    settings: JeSettings,
    language: String,
    knownDevice: String?,
    onSettingsChanged: (JeSettings) -> Unit,
    onForgetDevice: () -> Unit,
) {
    val id = language == "INDONESIA"
    Column(Modifier.fillMaxSize().padding(16.dp), verticalArrangement = Arrangement.spacedBy(12.dp)) {
        Text(if (id) "Pengaturan" else "Settings", style = MaterialTheme.typography.headlineSmall)
        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(10.dp)) {
                Text(if (id) "Umum" else "General", style = MaterialTheme.typography.titleMedium)
                Text(if (id) "Bahasa" else "Language")
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    Button(onClick = { onSettingsChanged(settings.copy(language = JeLanguage.ENGLISH)) }) { Text("English") }
                    Button(onClick = { onSettingsChanged(settings.copy(language = JeLanguage.INDONESIA)) }) { Text("Indonesia") }
                }
                Text(if (id) "Tampilan" else "Appearance")
                Row(horizontalArrangement = Arrangement.spacedBy(6.dp)) {
                    listOf(JeAppearance.DEFAULT, JeAppearance.LIGHT, JeAppearance.DARK).forEach { appearance ->
                        TextButton(onClick = { onSettingsChanged(settings.copy(appearance = appearance)) }) {
                            Text(when (appearance) {
                                JeAppearance.DEFAULT -> if (id) "Bawaan" else "Default"
                                JeAppearance.LIGHT -> if (id) "Terang" else "Light"
                                JeAppearance.DARK -> if (id) "Gelap" else "Dark"
                            })
                        }
                    }
                }
                SettingsToggle(if (id) "Auto Connect" else "Auto Connect", settings.autoConnect) {
                    onSettingsChanged(settings.copy(autoConnect = it))
                }
            }
        }
        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(8.dp)) {
                Text(if (id) "Notifikasi" else "Notifications", style = MaterialTheme.typography.titleMedium)
                SettingsToggle(if (id) "Peringatan keselamatan" else "Safety alerts", settings.notifySafety) { onSettingsChanged(settings.copy(notifySafety = it)) }
                SettingsToggle(if (id) "Firmware" else "Firmware updates", settings.notifyFirmware) { onSettingsChanged(settings.copy(notifyFirmware = it)) }
                SettingsToggle(if (id) "Koneksi Bluetooth" else "Bluetooth connection", settings.notifyBluetooth) { onSettingsChanged(settings.copy(notifyBluetooth = it)) }
            }
        }
        Card(Modifier.fillMaxWidth()) {
            Column(Modifier.padding(14.dp), verticalArrangement = Arrangement.spacedBy(6.dp)) {
                Text(if (id) "Perangkat tersimpan" else "Saved device", style = MaterialTheme.typography.titleMedium)
                Text(knownDevice ?: (if (id) "Tidak ada perangkat tersimpan" else "No saved device"))
                Button(onClick = onForgetDevice, enabled = knownDevice != null) {
                    Text(if (id) "Lupakan perangkat" else "Forget device")
                }
            }
        }
        Text(
            if (id) "Autentikasi identitas aplikasi resmi belum diimplementasikan. Jangan anggap bonding BLE atau SYNC_READY sebagai otorisasi resmi."
            else "Official-App identity authentication is not implemented. BLE bonding or SYNC_READY must not be treated as official authorization.",
            style = MaterialTheme.typography.bodySmall,
        )
    }
}

@Composable
private fun SettingsToggle(label: String, value: Boolean, onChange: (Boolean) -> Unit) {
    Row(Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.SpaceBetween) {
        Text(label, modifier = Modifier.padding(top = 14.dp))
        Switch(checked = value, onCheckedChange = onChange)
    }
}
