package com.horizontalzzz.jexfyz.data.ble

import android.Manifest
import android.annotation.SuppressLint
import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothDevice
import android.bluetooth.BluetoothGatt
import android.bluetooth.BluetoothGattCallback
import android.bluetooth.BluetoothGattCharacteristic
import android.bluetooth.BluetoothGattDescriptor
import android.bluetooth.BluetoothManager
import android.bluetooth.BluetoothProfile
import android.bluetooth.le.ScanCallback
import android.bluetooth.le.ScanFilter
import android.bluetooth.le.ScanResult
import android.bluetooth.le.ScanSettings
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.ParcelUuid
import androidx.core.content.ContextCompat
import com.horizontalzzz.jexfyz.data.storage.SettingsRepository
import com.horizontalzzz.jexfyz.domain.DeviceEvent
import com.horizontalzzz.jexfyz.domain.DeviceStateReducer
import com.horizontalzzz.jexfyz.domain.model.DeviceState
import com.horizontalzzz.jexfyz.domain.model.LinkState
import com.horizontalzzz.jexfyz.domain.protocol.P1AckWaiters
import com.horizontalzzz.jexfyz.domain.protocol.P1CommandContract
import com.horizontalzzz.jexfyz.domain.protocol.P1FrameDecoder
import com.horizontalzzz.jexfyz.domain.protocol.P1FrameEvent
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.TimeoutCancellationException
import kotlinx.coroutines.flow.MutableStateFlow
import kotlinx.coroutines.flow.StateFlow
import kotlinx.coroutines.flow.asStateFlow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.sync.Mutex
import kotlinx.coroutines.sync.withLock
import kotlinx.coroutines.withContext
import kotlinx.coroutines.withTimeout
import kotlinx.coroutines.delay
import java.io.Closeable
import java.nio.charset.StandardCharsets
import java.util.UUID

data class BleDeviceInfo(val name: String, val address: String, val rssi: Int)

class JeBleRepository(context: Context) : Closeable {
    companion object {
        val SERVICE_UUID: UUID = UUID.fromString("6f1c0001-7f35-4d0f-9b9a-7e9b2f5c1001")
        val RX_UUID: UUID = UUID.fromString("6f1c0002-7f35-4d0f-9b9a-7e9b2f5c1001")
        val TX_UUID: UUID = UUID.fromString("6f1c0003-7f35-4d0f-9b9a-7e9b2f5c1001")
        private val CCCD_UUID: UUID = UUID.fromString("00002902-0000-1000-8000-00805f9b34fb")
    }

    private val appContext = context.applicationContext
    private val bluetoothManager = appContext.getSystemService(BluetoothManager::class.java)
    private val settings = SettingsRepository(appContext)
    private val _state = MutableStateFlow(DeviceState())
    val state: StateFlow<DeviceState> = _state.asStateFlow()
    private val scanMutex = Mutex()
    private val writeMutex = Mutex()
    private val ackWaiters = P1AckWaiters()
    private val decoder = P1FrameDecoder()

    @Volatile private var gatt: BluetoothGatt? = null
    @Volatile private var rxCharacteristic: BluetoothGattCharacteristic? = null
    @Volatile private var txCharacteristic: BluetoothGattCharacteristic? = null
    @Volatile private var pendingWrite: CompletableDeferred<Boolean>? = null
    @Volatile private var pendingServices: CompletableDeferred<Unit>? = null
    @Volatile private var pendingNotifications: CompletableDeferred<Unit>? = null
    @Volatile private var currentDevice: BluetoothDevice? = null

    val adapter: BluetoothAdapter? get() = bluetoothManager?.adapter

    @get:SuppressLint("MissingPermission")
    val bluetoothEnabled: Boolean
        get() = hasConnectPermission() && runCatching { adapter?.isEnabled == true }.getOrDefault(false)

    fun hasScanPermission(): Boolean =
        if (Build.VERSION.SDK_INT >= 31) hasPermission(Manifest.permission.BLUETOOTH_SCAN)
        else hasPermission(Manifest.permission.ACCESS_FINE_LOCATION) || hasPermission(Manifest.permission.ACCESS_COARSE_LOCATION)

    fun hasConnectPermission(): Boolean =
        Build.VERSION.SDK_INT < 31 || hasPermission(Manifest.permission.BLUETOOTH_CONNECT)

    private fun hasPermission(permission: String) =
        ContextCompat.checkSelfPermission(appContext, permission) == PackageManager.PERMISSION_GRANTED

    private fun connectPermissionRevoked(): SecurityException =
        SecurityException("Bluetooth connect permission was revoked during the GATT operation.")

    @SuppressLint("MissingPermission")
    suspend fun scan(timeoutMillis: Long = 10_000): List<BleDeviceInfo> = scanMutex.withLock {
        check(hasScanPermission()) { "Bluetooth scan permission is required." }
        val scanner = adapter?.bluetoothLeScanner ?: error("Bluetooth scanner is unavailable.")
        val found = linkedMapOf<String, BleDeviceInfo>()
        val callback = object : ScanCallback() {
            override fun onScanResult(callbackType: Int, result: ScanResult) {
                val device = result.device
                val scanIdentityPermissionGranted =
                    Build.VERSION.SDK_INT < 31 ||
                        ContextCompat.checkSelfPermission(
                            appContext,
                            Manifest.permission.BLUETOOTH_CONNECT,
                        ) == PackageManager.PERMISSION_GRANTED
                if (!scanIdentityPermissionGranted) return
                val address = runCatching { device.address }.getOrNull() ?: return
                val name = runCatching { device.name }.getOrNull()
                    ?: result.scanRecord?.deviceName
                    ?: "JE Cooler"
                found[address] = BleDeviceInfo(name, address, result.rssi)
            }
            override fun onBatchScanResults(results: MutableList<ScanResult>) {
                results.forEach { onScanResult(ScanSettings.CALLBACK_TYPE_ALL_MATCHES, it) }
            }
        }
        val filters = listOf(ScanFilter.Builder().setServiceUuid(ParcelUuid(SERVICE_UUID)).build())
        val scanSettings = ScanSettings.Builder()
            .setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY)
            .setCallbackType(ScanSettings.CALLBACK_TYPE_ALL_MATCHES)
            .build()
        try {
            withContext(Dispatchers.Main) { scanner.startScan(filters, scanSettings, callback) }
            delay(timeoutMillis)
            found.values.sortedByDescending { it.rssi }
        } finally {
            runCatching { withContext(Dispatchers.Main) { scanner.stopScan(callback) } }
        }
    }

    @SuppressLint("MissingPermission")
    suspend fun connect(address: String, displayName: String = "JE Cooler") {
        check(hasConnectPermission()) { "Bluetooth connect permission is required." }
        disconnect()
        val device = adapter?.getRemoteDevice(address) ?: error("Bluetooth adapter is unavailable.")
        currentDevice = device
        decoder.clear()
        update(DeviceEvent.LinkChanged(LinkState.CONNECTING, displayName, address))
        val connected = CompletableDeferred<Unit>()
        val services = CompletableDeferred<Unit>()
        val notifications = CompletableDeferred<Unit>()
        pendingServices = services
        pendingNotifications = notifications

        val callback = object : BluetoothGattCallback() {
            @SuppressLint("MissingPermission")
            override fun onConnectionStateChange(callbackGatt: BluetoothGatt, status: Int, newState: Int) {
                if (newState == BluetoothProfile.STATE_CONNECTED) gatt = callbackGatt
                if (newState == BluetoothProfile.STATE_CONNECTED && !hasConnectPermission()) {
                    val permissionError = connectPermissionRevoked()
                    connected.completeExceptionally(permissionError)
                    services.completeExceptionally(permissionError)
                    notifications.completeExceptionally(permissionError)
                    update(DeviceEvent.LinkChanged(LinkState.ERROR, displayName, address, permissionError.message))
                    return
                }
                if (status == BluetoothGatt.GATT_SUCCESS && newState == BluetoothProfile.STATE_CONNECTED) {
                    update(DeviceEvent.LinkChanged(LinkState.DISCOVERING, displayName, address))
                    try {
                        if (!callbackGatt.discoverServices()) {
                            connected.completeExceptionally(IllegalStateException("GATT service discovery could not start."))
                        } else connected.complete(Unit)
                    } catch (error: SecurityException) {
                        connected.completeExceptionally(error)
                    }
                } else if (newState == BluetoothProfile.STATE_DISCONNECTED) {
                    ackWaiters.completeAll("DISCONNECTED")
                    pendingWrite?.complete(false)
                    pendingWrite = null
                    update(DeviceEvent.LinkChanged(LinkState.DISCONNECTED, error = if (status == BluetoothGatt.GATT_SUCCESS) null else "GATT disconnected ($status)."))
                    if (!connected.isCompleted) connected.completeExceptionally(IllegalStateException("Bluetooth connection failed ($status)."))
                } else if (status != BluetoothGatt.GATT_SUCCESS) {
                    connected.completeExceptionally(IllegalStateException("GATT connection error ($status)."))
                }
            }

            @SuppressLint("MissingPermission")
            override fun onServicesDiscovered(callbackGatt: BluetoothGatt, status: Int) {
                if (!hasConnectPermission()) {
                    val permissionError = connectPermissionRevoked()
                    services.completeExceptionally(permissionError)
                    notifications.completeExceptionally(permissionError)
                    return
                }
                try {
                    if (status != BluetoothGatt.GATT_SUCCESS) {
                        services.completeExceptionally(IllegalStateException("GATT service discovery failed ($status)."))
                        return
                    }
                    val service = callbackGatt.getService(SERVICE_UUID)
                    val write = service?.getCharacteristic(RX_UUID)
                    val notify = service?.getCharacteristic(TX_UUID)
                    if (write == null || notify == null) {
                        services.completeExceptionally(IllegalStateException("JE Cooler P1 service or RX/TX characteristic was not found."))
                        return
                    }
                    rxCharacteristic = write
                    txCharacteristic = notify
                    val notificationEnabled = callbackGatt.setCharacteristicNotification(notify, true)
                    if (!notificationEnabled) {
                        services.completeExceptionally(IllegalStateException("P1 notifications could not be enabled."))
                        return
                    }
                    val cccd = notify.getDescriptor(CCCD_UUID)
                    if (cccd == null) {
                        services.completeExceptionally(IllegalStateException("P1 notification descriptor is missing."))
                        return
                    }
                    services.complete(Unit)
                    val value = if (notify.properties and BluetoothGattCharacteristic.PROPERTY_INDICATE != 0)
                        BluetoothGattDescriptor.ENABLE_INDICATION_VALUE else BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE
                    val statusCode = if (Build.VERSION.SDK_INT >= 33) callbackGatt.writeDescriptor(cccd, value)
                        else {
                            @Suppress("DEPRECATION")
                            cccd.value = value
                            @Suppress("DEPRECATION")
                            if (callbackGatt.writeDescriptor(cccd)) BluetoothGatt.GATT_SUCCESS else BluetoothGatt.GATT_FAILURE
                        }
                    if (statusCode != BluetoothGatt.GATT_SUCCESS) {
                        notifications.completeExceptionally(IllegalStateException("P1 notification registration failed ($statusCode)."))
                    }
                } catch (error: SecurityException) {
                    services.completeExceptionally(error)
                    notifications.completeExceptionally(error)
                }
            }

            override fun onDescriptorWrite(callbackGatt: BluetoothGatt, descriptor: BluetoothGattDescriptor, status: Int) {
                if (descriptor.uuid == CCCD_UUID) {
                    if (status == BluetoothGatt.GATT_SUCCESS) {
                        notifications.complete(Unit)
                        update(DeviceEvent.LinkChanged(LinkState.SYNCING, displayName, address))
                    } else notifications.completeExceptionally(IllegalStateException("P1 notification registration failed ($status)."))
                }
            }

            @Suppress("OVERRIDE_DEPRECATION")
            override fun onCharacteristicChanged(callbackGatt: BluetoothGatt, characteristic: BluetoothGattCharacteristic) {
                @Suppress("DEPRECATION")
                consumeNotification(characteristic.value ?: byteArrayOf())
            }

            override fun onCharacteristicChanged(callbackGatt: BluetoothGatt, characteristic: BluetoothGattCharacteristic, value: ByteArray) {
                consumeNotification(value)
            }

            override fun onCharacteristicWrite(callbackGatt: BluetoothGatt, characteristic: BluetoothGattCharacteristic, status: Int) {
                if (characteristic.uuid == RX_UUID) pendingWrite?.complete(status == BluetoothGatt.GATT_SUCCESS)
            }
        }

        try {
            gatt = device.connectGatt(appContext, false, callback, BluetoothDevice.TRANSPORT_LE)
                ?: error("Android did not create a GATT client.")
            withTimeout(8_000) { connected.await() }
            withTimeout(8_000) { services.await() }
            withTimeout(6_000) { notifications.await() }
            completeP1Handshake()
            settings.saveKnownCoolerId(address)
        } catch (error: Throwable) {
            update(DeviceEvent.LinkChanged(LinkState.ERROR, displayName, address, error.message ?: "Connection failed."))
            disconnect()
            throw error
        } finally {
            pendingServices = null
            pendingNotifications = null
        }
    }

    private suspend fun completeP1Handshake() {
        var snapshotReady = false
        repeat(5) {
            if (!snapshotReady) {
                check(P1CommandContract.canSendCommand(true, rxCharacteristic != null, false, "SYNC"))
                writeCommand("SYNC", awaitAck = false)
                snapshotReady = runCatching { withTimeout(1_500) { state.first { it.syncFrameReceived } } }.isSuccess
            }
        }
        check(snapshotReady) { "P1 full SYNC snapshot was not received." }
        writeCommand("SYNC_READY", awaitAck = true)
        withTimeout(3_500) { state.first { it.sessionReady } }
        update(DeviceEvent.Notice("Connected to JE Cooler. Firmware telemetry is authoritative."))
    }

    @SuppressLint("MissingPermission")
    suspend fun sendCommand(command: String): Boolean = writeMutex.withLock {
        if (!hasConnectPermission()) {
            update(DeviceEvent.CommandFinished(command, "BLOCKED — Bluetooth connect permission is unavailable."))
            return@withLock false
        }
        val current = state.value
        val tx = rxCharacteristic
        if (!P1CommandContract.canSendCommand(current.linkState in setOf(LinkState.SYNCING, LinkState.READY), tx != null, current.sessionReady, command)) {
            update(DeviceEvent.CommandFinished(command, "BLOCKED — P1 session is not ready."))
            return@withLock false
        }
        writeCommand(command, awaitAck = P1CommandContract.ackItemForCommand(command) != null && P1CommandContract.requiresResponse(command))
    }

    @SuppressLint("MissingPermission")
    private suspend fun writeCommand(command: String, awaitAck: Boolean): Boolean {
        if (!hasConnectPermission()) return false
        val characteristic = rxCharacteristic ?: return false
        val item = if (awaitAck) P1CommandContract.ackItemForCommand(command) else null
        val waiter = item?.let(ackWaiters::register)
        update(DeviceEvent.CommandStarted(command))
        val sent = try {
            val supportedNoResponse = characteristic.properties and BluetoothGattCharacteristic.PROPERTY_WRITE_NO_RESPONSE != 0
            val writeType = if (supportedNoResponse && !P1CommandContract.requiresResponse(command))
                BluetoothGattCharacteristic.WRITE_TYPE_NO_RESPONSE else BluetoothGattCharacteristic.WRITE_TYPE_DEFAULT
            val completion = CompletableDeferred<Boolean>()
            pendingWrite = completion
            val bytes = (command + "\n").toByteArray(StandardCharsets.UTF_8)
            val result = if (Build.VERSION.SDK_INT >= 33) {
                gatt?.writeCharacteristic(characteristic, bytes, writeType) ?: BluetoothGatt.GATT_FAILURE
            } else {
                @Suppress("DEPRECATION")
                characteristic.writeType = writeType
                @Suppress("DEPRECATION")
                characteristic.value = bytes
                @Suppress("DEPRECATION")
                if (gatt?.writeCharacteristic(characteristic) == true) BluetoothGatt.GATT_SUCCESS else BluetoothGatt.GATT_FAILURE
            }
            if (result != BluetoothGatt.GATT_SUCCESS) false
            else withTimeout(5_000) { completion.await() }
        } catch (_: SecurityException) {
            false
        } catch (_: TimeoutCancellationException) {
            false
        } finally {
            pendingWrite = null
        }
        if (!sent) {
            waiter?.let { ackWaiters.cancel(it, "WRITE_FAILED") }
            update(DeviceEvent.CommandFinished(command, "WRITE_FAILED"))
            return false
        }
        val ack = waiter?.let { ackWaiters.waitFor(it, 3_000) }
        val success = ack == null || P1CommandContract.isAckSuccessReason(ack)
        update(DeviceEvent.CommandFinished(command, ack ?: "WRITE_ACCEPTED"))
        return success
    }

    private fun consumeNotification(bytes: ByteArray) {
        if (bytes.isEmpty()) return
        val input = String(bytes, StandardCharsets.UTF_8)
        decoder.addChunk(input).forEach { event ->
            when (event) {
                is P1FrameEvent.Line -> update(DeviceEvent.LineReceived(event.value, System.currentTimeMillis()))
                is P1FrameEvent.Sync -> update(DeviceEvent.SyncFrameReceived(event.payload, System.currentTimeMillis()))
            }
            if (event is P1FrameEvent.Line && event.value.startsWith("ACK:")) {
                val parts = event.value.removePrefix("ACK:").split(';')
                val item = parts.firstOrNull()?.substringBefore('=')?.trim()?.uppercase().orEmpty()
                val reason = parts.firstOrNull { it.startsWith("REASON=") }?.substringAfter("REASON=")?.trim()?.uppercase() ?: "UNKNOWN"
                ackWaiters.completeNext(item, reason)
            }
        }
    }

    private fun update(event: DeviceEvent) {
        _state.value = DeviceStateReducer.reduce(_state.value, event)
    }

    @SuppressLint("MissingPermission")
    fun currentDeviceName(): String? = if (hasConnectPermission()) currentDevice?.let { runCatching { it.name }.getOrNull() } else null

    @SuppressLint("MissingPermission")
    fun disconnect() {
        ackWaiters.completeAll("DISCONNECTED")
        pendingWrite?.complete(false)
        pendingWrite = null
        rxCharacteristic = null
        txCharacteristic = null
        decoder.clear()
        val activeGatt = gatt
        if (activeGatt != null) {
            if (hasConnectPermission()) runCatching { activeGatt.disconnect() }
            runCatching { activeGatt.close() }
        }
        gatt = null
        currentDevice = null
        update(DeviceEvent.LinkChanged(LinkState.DISCONNECTED))
    }

    override fun close() = disconnect()
}
