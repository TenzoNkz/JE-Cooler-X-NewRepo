# JE Cooler X — Android Architecture

## Dependency direction

Compose screens depend on domain models and explicit callbacks. The application state owner in `JeCoolerApp.kt` coordinates repository state, permission requests, settings, notifications and optional overlay lifecycle. Platform and storage APIs remain outside pure P1/domain contracts.

| Layer | Main components | Responsibility |
|---|---|---|
| Presentation | `JeNavigation.kt`, `ui/screens/**`, `JeTheme.kt` | Accessible Compose surfaces for Home, Control, Temperature, Connection, Lighting, Floating Monitor and Settings |
| Application coordination | `JeCoolerApp.kt`, `MainActivity.kt` | One active BLE repository/session, lifecycle collection, user intent routing, permission launcher and notification/overlay coordination |
| Domain | `DeviceState.kt`, `DeviceStateReducer.kt`, `P1*Contract.kt`, `P1AckWaiters.kt` | Immutable state, typed events, deterministic readiness and protocol parsing/command rules |
| BLE data | `BleScanCoordinator.kt`, `JeBleRepository.kt` | BLE scan, GATT lifecycle, P1 notifications, command writes, ACK waits and disconnect cleanup |
| Storage | `SettingsRepository.kt`, `UsageStatsRepository.kt` | Local settings/known-device metadata and 30-day telemetry history |
| Android platform | `JeForegroundService.kt`, `JeNotification*.kt`, `FloatingMonitorService.kt` | Foreground connected-device notification, notification channels and explicit opt-in overlay |

## BLE / P1 session lifecycle

1. Request Android scan/connect permissions only when the user initiates a flow requiring them. Respect adapter state and do not silently turn Bluetooth on.
2. Scan the JE service UUID and arbitrate background/manual attempts using generation tokens; stop scanning in `finally`.
3. Open one GATT client. Require the expected service and RX/TX characteristics, enable local notifications and write the CCCD successfully.
4. Wait with finite deadlines for GATT connection, service discovery and CCCD completion.
5. Send P1 `SYNC`, receive an atomic full snapshot, send `SYNC_READY`, and require protocol P1 plus accepted readiness ACK before exposing a READY session.
6. Serialize writes, correlate ACKs by item, cap ACK waits and complete/cancel outstanding waiters on disconnect/write failure.
7. Close GATT, clear characteristic references and reset the decoder on teardown. The overlay consumes the same state and never opens another GATT connection.

## Firmware contract source

`firmware/sketches/JEXFYZ-V7.3/JEXFYZ-V7.3.ino` is the byte-identical device contract, copied from `TenzoNkz/JEXFYZ-App` at commit `40a9fa2a` and pinned in `firmware/README.md`. It is read-only reference; the legacy repository remains the authority.

Rails, fan-speed range and steps, brightness range, LED mode IDs, adaptive profiles and every command string are derived from that sketch and live in one place, `app/lib/domain/p1_contract.dart`, guarded by `app/test/domain/p1_contract_test.dart`. Do not hardcode protocol values in UI code, and do not invent values the firmware would answer with `INVALID`.

## Trust boundary

`DeviceAuthorization` returns false and identifies its state as NOT IMPLEMENTED. The app does not manufacture secrets or enrollment state. A future official-App authorization protocol requires separate firmware/backend design and explicit acceptance.

## Android battery telemetry

The app reads phone battery temperature from the sticky `ACTION_BATTERY_CHANGED` intent via `BatteryManager.EXTRA_TEMPERATURE` (tenths of a degree Celsius). A pure formatter returns `PHONE:BT=-1.0` for missing or invalid local readings; this Android-local value is not substituted for Firmware P1 telemetry.

## Storage and presentation boundaries

Settings and known-device metadata use SharedPreferences. Local usage records are timestamped, ordered for display and expired beyond 30 days. Platform notification and overlay code are isolated under `platform/**`; the overlay is started only after the owner grants system overlay permission and is stopped on its explicit stop path or application teardown.

The reducer applies a strict allowlist to P1 keys that it maps into device state. Unknown keys are ignored without mutating raw telemetry or freshness timestamps; the decoder/parser can still parse generic key/value lines for protocol-level inspection.

`PROTOCOL` and `BLE_SESSION` are control metadata used to validate the SYNC handshake; they are not persisted as sensor telemetry. A line-level event cannot use those keys to mark a device session ready.
