# JE Cooler X — Android Architecture

## Dependency direction

The dashboard widgets depend on the P1 contract layer and explicit callbacks; the
state owner in `app/lib/main.dart` coordinates connection state, permissions,
settings, notifications, localization and the optional overlay lifecycle. Firebase
and storage packages stay behind the app-state boundary and never inside the P1
contracts.

The Dart, asset and Android sources are the predecessor application's own, imported
from `TenzoNkz/JEXFYZ-App` under DEC-BRAIN-037. Do not restructure them for taste;
parity is the requirement.

| Layer | Main components | Responsibility |
|---|---|---|
| Presentation | `dashboard_home_tab.dart`, `dashboard_control_tabs.dart`, `dashboard_temperature_tab.dart`, `dashboard_display_menu.dart`, `dashboard_shared_components.dart`, `jex_design_tokens.dart` | Dashboard surfaces, shared components and the measured geometry tokens |
| Application coordination | `main.dart`, `app_root.dart`, `app_bootstrap.dart` | One active BLE session, lifecycle, user intent routing, permissions, notifications, overlay and localization |
| Domain | `p1_command_contract.dart`, `p1_telemetry_contract.dart`, `p1_frame_decoder.dart`, `p1_ack_waiters.dart` | Protocol parsing, command gating, READY readiness and FIFO ACK matching |
| BLE data | `connection_scan_coordinator.dart`, `connection_sheet.dart`, `connection_scan_state.dart` | Scan arbitration, GATT lifecycle over `flutter_blue_plus`, P1 notifications and disconnect cleanup |
| Storage | `app_settings.dart`, `usage_statistics.dart` (`sqflite`) | Persisted settings, saved device identity and local usage history |
| Android platform | `MainActivity.kt`, `JeForegroundService.kt`, `JexNotificationUtils.kt`, `FloatingMonitorService.kt` | Sticky battery broadcast, foreground connected-device service, notification channels and the explicit opt-in overlay |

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

Rails, fan-speed range and steps, brightness range, LED mode IDs, adaptive profiles and every command string are derived from that sketch and live in one place, `app/lib/p1_command_contract.dart`, guarded by `app/test/p1_command_contract_test.dart`. Do not hardcode protocol values in UI code, and do not invent values the firmware would answer with `INVALID`.

## Trust boundary

`app/lib/app_security.dart` asks the native `isOfficialBuild` channel and returns
false on any exception or non-true answer, so the Android gate fails closed. The app
does not manufacture secrets or enrollment state. A future official-App authorization
protocol requires separate firmware/backend design and explicit acceptance.

## Firebase boundary

`firebase_core` and `firebase_app_check` are initialised exactly as the predecessor
did, and `usage_statistics.dart` keeps its local sample store. The Firebase client
configuration is not tracked: every building workflow materialises
`app/android/app/google-services.json` from the `GOOGLE_SERVICES_JSON_BASE64` secret,
and the repository inventory check rejects a committed copy.

## Android battery telemetry

The app reads phone battery temperature from the sticky `ACTION_BATTERY_CHANGED` intent via `BatteryManager.EXTRA_TEMPERATURE` (tenths of a degree Celsius). A pure formatter returns `PHONE:BT=-1.0` for missing or invalid local readings; this Android-local value is not substituted for Firmware P1 telemetry.

## Storage and presentation boundaries

Settings and known-device metadata use SharedPreferences. Local usage records are timestamped, ordered for display and expired beyond 30 days. Platform notification and overlay code are isolated under `platform/**`; the overlay is started only after the owner grants system overlay permission and is stopped on its explicit stop path or application teardown.

The reducer applies a strict allowlist to P1 keys that it maps into device state. Unknown keys are ignored without mutating raw telemetry or freshness timestamps; the decoder/parser can still parse generic key/value lines for protocol-level inspection.

`PROTOCOL` and `BLE_SESSION` are control metadata used to validate the SYNC handshake; they are not persisted as sensor telemetry. A line-level event cannot use those keys to mark a device session ready.

## Connected Bluetooth modal

DashboardScreen remains the only BLE/GATT and P1 session owner. The Home Bluetooth action always enters the existing guarded _showBluetoothMenu modal route. ConnectionSheetContent receives a read-only connected-state snapshot, a user-facing platform/advertised device name and an explicit disconnect callback. In connected mode it renders status and the active device without subscribing to scan results or requesting discovery; only the explicit Disconnect control invokes the existing state-owner callback. In disconnected mode the same widget retains the existing manual scan/permission flow and device-selection handoff. The scan coordinator, _connect, GATT teardown and P1 session lifecycle remain unchanged. Closing the modal continues through _finishManualConnectionSheet; passive rediscovery remains guarded by connected and therefore does not scan while the link is active.
