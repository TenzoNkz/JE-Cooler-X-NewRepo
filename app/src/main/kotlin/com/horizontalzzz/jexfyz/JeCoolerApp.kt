package com.horizontalzzz.jexfyz

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Build
import android.provider.Settings
import android.net.Uri
import android.content.ComponentName
import android.provider.Settings as AndroidSettings
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.DisposableEffect
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateListOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.unit.dp
import androidx.core.content.ContextCompat
import java.util.Locale
import com.horizontalzzz.jexfyz.data.ble.BleDeviceInfo
import com.horizontalzzz.jexfyz.data.ble.JeBleRepository
import com.horizontalzzz.jexfyz.data.storage.JeSettings
import com.horizontalzzz.jexfyz.data.storage.SettingsRepository
import com.horizontalzzz.jexfyz.data.storage.UsageStatsRepository
import com.horizontalzzz.jexfyz.domain.model.LinkState
import com.horizontalzzz.jexfyz.domain.protocol.P1CommandContract
import com.horizontalzzz.jexfyz.navigation.JeDestination
import com.horizontalzzz.jexfyz.navigation.JeNavigationBar
import com.horizontalzzz.jexfyz.platform.foreground.JeForegroundService
import com.horizontalzzz.jexfyz.platform.notifications.JeNotificationManager
import com.horizontalzzz.jexfyz.platform.notifications.JeNotificationUtils
import com.horizontalzzz.jexfyz.platform.overlay.FloatingMonitorService
import com.horizontalzzz.jexfyz.ui.screens.*
import com.horizontalzzz.jexfyz.ui.theme.JeTheme
import kotlinx.coroutines.delay
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.launch
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withTimeoutOrNull

private enum class PermissionAction { NONE, SCAN, CONNECT }

@Composable
fun JeCoolerApp() {
    val context = LocalContext.current
    val repository = remember(context) { JeBleRepository(context) }
    val preferences = remember(context) { SettingsRepository(context) }
    val usageStats = remember(context) { UsageStatsRepository(context) }
    val state by repository.state.collectAsState()
    val scope = rememberCoroutineScope()
    val snackbars = remember { SnackbarHostState() }
    var settings by remember { mutableStateOf(preferences.load()) }
    var knownDevice by remember { mutableStateOf(preferences.knownCoolerId()) }
    var destination by rememberSaveable { mutableStateOf(JeDestination.HOME) }
    var devices by remember { mutableStateOf<List<BleDeviceInfo>>(emptyList()) }
    var scanning by remember { mutableStateOf(false) }
    var connectionMessage by remember { mutableStateOf<String?>(null) }
    var pendingAction by remember { mutableStateOf(PermissionAction.NONE) }
    var pendingAddress by remember { mutableStateOf<String?>(null) }
    var overlayRunning by remember { mutableStateOf(false) }
    var overlayEnabled by remember { mutableStateOf(false) }
    val voltageMutex = remember { Mutex() }
    var lastVoltageCommandAt by remember { mutableStateOf(0L) }

    val permissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions(),
    ) { grants ->
        val action = pendingAction
        pendingAction = PermissionAction.NONE
        val allGranted = grants.values.all { it } &&
            repository.hasScanPermission() && repository.hasConnectPermission()
        if (!allGranted) {
            connectionMessage = if (settings.language.name == "INDONESIA")
                "Izin Bluetooth diperlukan untuk melanjutkan." else "Bluetooth permissions are required to continue."
            return@rememberLauncherForActivityResult
        }
        when (action) {
            PermissionAction.SCAN -> scope.launch { scanForDevices(repository, onStart = { scanning = true }, onFinish = { scanning = false }, onResult = { devices = it }, onError = { connectionMessage = it }) }
            PermissionAction.CONNECT -> pendingAddress?.let { address ->
                scope.launch {
                    runCatching { repository.connect(address) }
                        .onSuccess {
                            knownDevice = address
                            connectionMessage = null
                            if (settings.notifyBluetooth) JeNotificationUtils.show(context, "JE Cooler", "Device connected.")
                        }
                        .onFailure { connectionMessage = it.message ?: "Connection failed." }
                    pendingAddress = null
                }
            }
            PermissionAction.NONE -> Unit
        }
    }

    fun permissionList(): Array<String> = when {
        Build.VERSION.SDK_INT >= 31 -> arrayOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT)
        Build.VERSION.SDK_INT >= 23 -> arrayOf(Manifest.permission.ACCESS_FINE_LOCATION)
        else -> emptyArray()
    }

    fun scan() {
        if (!repository.hasScanPermission() || !repository.hasConnectPermission()) {
            pendingAction = PermissionAction.SCAN
            permissionLauncher.launch(permissionList())
            return
        }
        scope.launch {
            scanForDevices(repository, onStart = { scanning = true }, onFinish = { scanning = false }, onResult = { devices = it }, onError = { connectionMessage = it })
        }
    }

    fun connect(device: BleDeviceInfo) {
        if (!repository.hasConnectPermission()) {
            pendingAddress = device.address
            pendingAction = PermissionAction.CONNECT
            permissionLauncher.launch(permissionList())
            return
        }
        scope.launch {
            connectionMessage = null
            runCatching { repository.connect(device.address, device.name) }
                .onSuccess {
                    knownDevice = device.address
                    if (settings.notifyBluetooth) JeNotificationUtils.show(context, "JE Cooler", "Device connected.")
                }
                .onFailure { connectionMessage = it.message ?: "Connection failed." }
        }
    }

    fun updateSettings(next: JeSettings) {
        settings = next
        preferences.save(next)
    }

    suspend fun sendAndConfirm(command: String, timeoutMillis: Long = 4_000): Boolean {
        val current = repository.state.value
        if (!P1CommandContract.canSendCommand(
                bleReady = current.linkState == LinkState.READY || current.linkState == LinkState.SYNCING,
                hasWriteCharacteristic = current.linkState == LinkState.READY || current.linkState == LinkState.SYNCING,
                sessionReady = current.sessionReady,
                command = command,
            )
        ) return false
        val expected = P1CommandContract.expectedTelemetryForCommand(command)
        val sent = repository.sendCommand(command)
        if (!sent) return false
        if (expected == null) return true
        val already = repository.state.value.telemetry.raw[expected.first]
        if (already.equals(expected.second, ignoreCase = true)) return true
        return withTimeoutOrNull(timeoutMillis) {
            repository.state.first {
                it.telemetry.raw[expected.first].equals(expected.second, ignoreCase = true)
            }
        } != null
    }

    suspend fun sendControlCommand(command: String): Boolean {
        if (command.startsWith("VOLTAGE:")) {
            return voltageMutex.withLock {
                val now = System.currentTimeMillis()
                if (now - lastVoltageCommandAt < 1_000) return@withLock false
                if (state.telemetry.voltageLock == "ON" && command != "VOLTAGE:5V") return@withLock false
                if (state.telemetry.adaptive == "ON") return@withLock false
                lastVoltageCommandAt = now
                sendAndConfirm(command)
            }
        }
        if (command == "ADAPTIVE:ON" && state.telemetry.voltageLock == "ON") return false
        if (command.startsWith("FANSPEED:") &&
            (state.telemetry.adaptive == "ON" || state.telemetry.voltage != "12V" || state.telemetry.fan != "ON")
        ) return false
        if ((command == "FAN:OFF" && state.telemetry.peltier == "ON") ||
            (command.startsWith("PELTIER:") && state.telemetry.adaptive == "ON")
        ) return false
        return sendAndConfirm(command)
    }

    suspend fun setPeltier(enabled: Boolean): Boolean {
        if (!state.sessionReady || state.telemetry.adaptive == "ON") return false
        if (enabled && state.telemetry.fan != "ON") {
            if (!sendAndConfirm("FAN:ON")) return false
            val fanConfirmed = withTimeoutOrNull(4_000) {
                repository.state.first { it.telemetry.fan == "ON" }
            } != null
            if (!fanConfirmed) return false
        }
        return sendAndConfirm(if (enabled) "PELTIER:ON" else "PELTIER:OFF")
    }

    DisposableEffect(repository) {
        onDispose {
            repository.close()
            context.stopService(Intent(context, JeForegroundService::class.java))
            context.stopService(Intent(context, FloatingMonitorService::class.java))
        }
    }

    LaunchedEffect(Unit) {
        JeNotificationManager(context).ensureChannels(settings.language.name)
    }

    LaunchedEffect(state.linkState) {
        if (state.linkState == LinkState.SYNCING || state.linkState == LinkState.READY) {
            runCatching {
                val intent = Intent(context, JeForegroundService::class.java).setAction(JeForegroundService.ACTION_START)
                if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(intent) else context.startService(intent)
            }
        } else {
            context.stopService(Intent(context, JeForegroundService::class.java))
            if (settings.notifyBluetooth && state.linkState == LinkState.DISCONNECTED) {
                JeNotificationUtils.show(context, "JE Cooler", "Device disconnected.")
            }
        }
    }

    LaunchedEffect(settings.autoConnect, knownDevice) {
        // Passive Auto Connect never prompts for permission or enables Bluetooth.
        if (settings.autoConnect && !knownDevice.isNullOrBlank() &&
            repository.hasScanPermission() && repository.hasConnectPermission() && repository.bluetoothEnabled
        ) {
            runCatching { repository.connect(knownDevice!!) }
                .onFailure { connectionMessage = it.message ?: "Auto Connect failed." }
        }
    }

    LaunchedEffect(state.sessionReady) {
        if (!state.sessionReady) return@LaunchedEffect
        while (repository.state.value.sessionReady) {
            val temperatureTenths = runCatching {
                context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
                    ?.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0)
            }.getOrNull()
            val payload = phoneBatteryTemperatureCommand(temperatureTenths)
            repository.sendCommand(payload)
            delay(1_000)
        }
    }

    LaunchedEffect(state.telemetry.updatedAtMillis, state.remoteId) {
        val session = state.remoteId?.hashCode()?.toLong() ?: return@LaunchedEffect
        state.telemetry.raw.forEach { (key, value) ->
            val metric = when (key) {
                "HOT" -> "HOT"
                "BATTERY" -> "BATTERY"
                "VOLTAGE" -> "VOLTAGE"
                "FAN" -> "FAN"
                "PELTIER" -> "PELTIER"
                "ADAPTIVE" -> "ADAPTIVE"
                else -> null
            }
            if (metric != null) usageStats.record(metric, value, session, state.telemetry.updatedAtMillis ?: System.currentTimeMillis())
        }
    }

    LaunchedEffect(state.telemetry.raw) {
        if (overlayRunning) {
            val intent = Intent(context, FloatingMonitorService::class.java)
                .setAction(FloatingMonitorService.ACTION_UPDATE)
                .putExtra(FloatingMonitorService.EXTRA_DATA, overlayText(state))
            runCatching { context.startService(intent) }
        }
    }

    JeTheme(settings.appearance) {
        Scaffold(
            snackbarHost = { SnackbarHost(snackbars) },
            bottomBar = {
                JeNavigationBar(selected = destination, language = settings.language.name) {
                    destination = it
                }
            },
        ) { padding ->
            Column(
                Modifier.fillMaxSize().padding(padding),
                verticalArrangement = Arrangement.spacedBy(0.dp),
            ) {
                Row(Modifier.padding(horizontal = 16.dp, vertical = 10.dp)) {
                    Text("JE X FYZ", style = MaterialTheme.typography.titleLarge)
                }
                when (destination) {
                    JeDestination.HOME -> HomeScreen(
                        state = state,
                        language = settings.language.name,
                        onConnect = { destination = JeDestination.CONNECTION; scan() },
                        onDisconnect = {
                            repository.disconnect()
                            knownDevice = null
                        },
                        onOpenConnection = { destination = JeDestination.CONNECTION },
                    )
                    JeDestination.CONTROL -> ControlScreen(
                        state = state,
                        language = settings.language.name,
                        onCommand = { sendControlCommand(it) },
                        onPeltier = { setPeltier(it) },
                    )
                    JeDestination.TEMPERATURE -> TemperatureScreen(
                        state = state,
                        language = settings.language.name,
                        usageStats = usageStats,
                    )
                    JeDestination.CONNECTION -> ConnectionScreen(
                        state = state,
                        devices = devices,
                        scanning = scanning,
                        language = settings.language.name,
                        message = connectionMessage,
                        onScan = ::scan,
                        onConnect = ::connect,
                        onDisconnect = {
                            repository.disconnect()
                            knownDevice = null
                        },
                        onBluetoothSettings = {
                            runCatching { context.startActivity(Intent(android.provider.Settings.ACTION_BLUETOOTH_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)) }
                        },
                    )
                    JeDestination.LIGHTING -> LightingScreen(
                        state = state,
                        language = settings.language.name,
                        onCommand = { sendControlCommand(it) },
                    )
                    JeDestination.FLOATING -> FloatingMonitorScreen(
                        state = state,
                        language = settings.language.name,
                        overlayAllowed = Build.VERSION.SDK_INT < 23 || Settings.canDrawOverlays(context),
                        overlayRunning = overlayRunning,
                        onRequestOverlayPermission = {
                            if (Build.VERSION.SDK_INT >= 23 && !Settings.canDrawOverlays(context)) {
                                val intent = Intent(
                                    AndroidSettings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                    Uri.parse("package:${context.packageName}"),
                                ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                context.startActivity(intent)
                            }
                        },
                        onStartOverlay = {
                            val intent = Intent(context, FloatingMonitorService::class.java)
                                .setAction(FloatingMonitorService.ACTION_START)
                                .putExtra(FloatingMonitorService.EXTRA_DATA, overlayText(state))
                            runCatching {
                                if (Build.VERSION.SDK_INT >= 26) context.startForegroundService(intent) else context.startService(intent)
                                overlayRunning = true
                            }.onFailure { scope.launch { snackbars.showSnackbar(it.message ?: "Overlay could not start.") } }
                        },
                        onStopOverlay = {
                            context.stopService(Intent(context, FloatingMonitorService::class.java))
                            overlayRunning = false
                        },
                    )
                    JeDestination.SETTINGS -> SettingsScreen(
                        settings = settings,
                        language = settings.language.name,
                        knownDevice = knownDevice,
                        onSettingsChanged = ::updateSettings,
                        onForgetDevice = {
                            preferences.forgetKnownCooler()
                            knownDevice = null
                        },
                    )
                }
            }
        }
    }
}

private suspend fun scanForDevices(
    repository: JeBleRepository,
    onStart: () -> Unit,
    onFinish: () -> Unit,
    onResult: (List<BleDeviceInfo>) -> Unit,
    onError: (String) -> Unit,
) {
    onStart()
    try {
        onResult(repository.scan(timeoutMillis = 10_000))
        onError("")
    } catch (error: Throwable) {
        onError(error.message ?: "Bluetooth scan failed.")
    } finally {
        onFinish()
    }
}

private fun overlayText(state: com.horizontalzzz.jexfyz.domain.model.DeviceState): String =
    listOf(
        "B ${state.telemetry.batteryC} °C",
        "H ${state.telemetry.hotSideC} °C",
        "V ${state.telemetry.voltage}",
        "A ${state.telemetry.adaptive}",
        "P ${state.telemetry.peltier}",
        "F ${state.telemetry.fanSpeed}%",
    ).joinToString("    ")

/** Formats Android's ACTION_BATTERY_CHANGED temperature extra (tenths of °C). */
internal fun phoneBatteryTemperatureCommand(tenths: Int?): String {
    val celsius = tenths?.takeIf { it > 0 }?.div(10.0)
    return celsius?.let { "PHONE:BT=" + String.format(Locale.US, "%.1f", it) }
        ?: "PHONE:BT=-1.0"
}
