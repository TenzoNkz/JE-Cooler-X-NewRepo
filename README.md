# JE Cooler X — Native Android Successor

Kotlin and Jetpack Compose successor for the JE X FYZ cooler application. The legacy Flutter repository `TenzoNkz/JEXFYZ-App` remains the read-only behavior authority until a separate migration/cutover decision is accepted. This repository does not modify it.

## Product and identity boundary

The Android namespace and production application ID remain `com.horizontalzzz.jexfyz`. The Debug variant adds `.debug` so it installs side-by-side and is explicitly non-publishing. No official package cutover, production signer, store upload, AAB, Release or signing-key operation is included.

Device authorization is intentionally fail-closed. The UI and domain model say **NOT IMPLEMENTED** because trusted owner enrollment and Firmware-side signature verification are not deployed. BLE bonding/encryption, P1 frames and `SYNC_READY` are not official-App identity proof.

## Architecture

- **Compose presentation:** Home, Control, Temperature, Connection, Lighting, Floating Monitor and Settings.
- **Domain:** immutable device state, typed events, deterministic reducer, P1 frame/telemetry/command contracts and ACK waiter queue.
- **BLE data boundary:** scan and connection, GATT service/RX/TX checks, CCCD notification registration, P1 synchronization, command writes and bounded ACK waits.
- **Storage boundary:** SharedPreferences settings and known-device metadata; local usage samples are retained for at most 30 days.
- **Android platform boundary:** Bluetooth permissions, foreground connected-device service, notification channels and explicitly permission-gated floating overlay.

Firmware P1 telemetry is the only source for device readings. Missing telemetry remains unavailable; the App does not invent live measurements. The floating monitor reuses the current session and does not create a second BLE connection.

## Validation

The pinned Android workflows initialize Git's SHA-256 object format before checkout, verify the triggering commit and repository object format, and run same-source validation gates. Android validation includes lint, JVM unit tests, Debug compilation and Compose instrumentation on a bounded API 35 emulator.

Run locally with JDK 17 and Android SDK Platform API 37 extension 2, Build Tools 36.0.0:

```bash
./gradlew --no-daemon lint testDebugUnitTest assembleDebug
```

Compose instrumentation requires a running API 35 emulator:

```bash
./gradlew --no-daemon connectedDebugAndroidTest
```

## Requirement-to-source-to-test traceability

| Requirement | Source boundary | Verification |
|---|---|---|
| Incremental newline and atomic SYNC frame parsing; bounded memory | `P1FrameDecoder.kt` | `P1FrameDecoderTest.kt` |
| Command gating, ACK mapping and telemetry expectations | `P1CommandContract.kt` | `P1CommandContractTest.kt` |
| P1 telemetry key/value parsing without fabricated values | `P1TelemetryContract.kt` | `P1TelemetryContractTest.kt` |
| FIFO ACK matching, cancellation, timeout and disconnect completion | `P1AckWaiters.kt`, `JeBleRepository.kt` | `P1AckWaitersTest.kt` |
| Manual scan/connection-handoff arbitration | `BleScanCoordinator.kt` | `BleScanCoordinatorTest.kt` |
| READY requires a full SYNC frame, P1 protocol marker and SYNC_READY ACK | `DeviceStateReducer.kt`, `DeviceState.kt` | `DeviceStateReducerTest.kt` |
| BLE permissions, GATT UUID/characteristics, CCCD, reconnect and cleanup | `JeBleRepository.kt`, `JeCoolerApp.kt`, `AndroidManifest.xml` | Android integration review; emulator UI smoke coverage |
| Persisted preferences and saved device identity | `SettingsRepository.kt` | `SettingsRepositoryTest.kt` |
| Local usage history and 30-day retention | `UsageStatsRepository.kt` | `UsageStatsRepositoryTest.kt` |
| Foreground connected-device notification and opt-in overlay lifecycle | `JeForegroundService.kt`, `JeNotificationManager.kt`, `JeNotificationUtils.kt`, `FloatingMonitorService.kt` | `AppLaunchSmokeTest.kt`, `HomeScreenTest.kt`; emulator service/permission review |
| Official-App identity authorization remains unimplemented/fail-closed | `DeviceAuthorization.kt`, `DeviceState.kt` | `HomeScreenTest.kt` and static policy checks |
| All primary screens launch and expose semantic UI | `JeCoolerApp.kt`, `JeNavigation.kt`, `ui/screens/**` | `AppLaunchSmokeTest.kt`, `HomeScreenTest.kt` |

The test suite separates pure JVM protocol/domain contracts from Android/Compose instrumentation. Emulator success is required; skipped or cancelled instrumentation is not accepted as validation.

Emulator device readiness and Android boot have independent finite deadlines. Failure diagnostics are time-bounded, and the emulator/ADB processes are cleaned up in an `always()` step after instrumentation.

## Repository authority

Before changing source, load `AGENTS.md`, the current Brain policies, task checkpoint and exact Parent package. Preserve the BLE/P1 trust boundary, app identity, persisted user state, safety interlocks, firmware authority and the exclusions recorded by Parent Brain.
