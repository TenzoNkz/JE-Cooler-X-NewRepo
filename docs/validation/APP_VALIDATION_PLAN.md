# JE Cooler X — Validation Plan and Traceability

## Required exact-SHA CI gates

The documentation, Android Source Validation and guarded Debug workflows each initialise Git with SHA-256 object format before checkout using the exact job environment:
`GIT_CONFIG_COUNT=1`, `GIT_CONFIG_KEY_0=init.defaultObjectFormat`, `GIT_CONFIG_VALUE_0=sha256`. The source workflow verifies both the checked-out SHA and `git rev-parse --show-object-format == sha256`.
The Compose tooling artifact is declared as an explicit version-catalog dependency (`compose-ui-tooling`) so Gradle resolves the concrete `androidx.compose.ui:ui-tooling` module rather than a nested catalog accessor. AndroidX/Compose AAR metadata requires compileSdk API 37 extension 2; the targetSdk remains 35 to avoid a runtime behavior opt-in. The source and guarded Debug jobs install the same compile platform and Build Tools 36.0.0.

Android Source Validation uses JDK 17, compileSdk API 37 extension 2, targetSdk 35, Build Tools 36.0.0 and an API 35 emulator; it verifies the official Gradle wrapper distribution checksum, then runs:
Plugin management resolves Android's AGP marker from Google Maven before Plugin Portal/Maven Central. Source and Debug jobs run a bounded three-attempt Gradle `help` preflight to tolerate transient plugin-repository resolution failures without retrying failed tests or weakening the task gates.
- Android lint.
- JVM unit tests.
- non-publishing Debug compilation.
- API 35 emulator startup with finite readiness and boot deadlines.
- Compose instrumentation via `connectedDebugAndroidTest`.
The API 35 emulator uses explicit ANDROID_AVD_HOME / ANDROID_SDK_HOME settings, a verified AVD metadata/config path and bounded per-command ADB readiness/boot checks; diagnostics and cleanup are finite and instrumentation is run before cleanup.
A skipped/cancelled emulator or instrumentation step is not success.

Documentation Validation runs repository layout, tracked inventory, Markdown link/fragment checks and all Python repository contract tests on the identical final SHA. Each repair requires a fresh workflow run on the new commit.

## Requirement-to-source-to-test map

| Requirement | Implementation source | Test / evidence |
|---|---|---|
| Partial-line buffering, newline frames, atomic SYNC frame and bounded memory | `P1FrameDecoder.kt` | `P1FrameDecoderTest.kt` |
| Session gating, command ACK item, expected telemetry and accepted ACK reasons | `P1CommandContract.kt` | `P1CommandContractTest.kt` |
| Parse P1 keys at first colon; reject empty/malformed/ACK lines | `P1TelemetryContract.kt` | `P1TelemetryContractTest.kt` |
| ACK FIFO, cancellation, timeout and disconnect completion | `P1AckWaiters.kt` | `P1AckWaitersTest.kt` |
| Manual scan sheet, passive scan and one-shot arbitration | `BleScanCoordinator.kt` | `BleScanCoordinatorTest.kt` |
| READY requires SYNC snapshot + P1 marker + SYNC_READY ACK; reconnect clears stale state | `DeviceStateReducer.kt`, `DeviceState.kt` | `DeviceStateReducerTest.kt` |
| Preference defaults, settings persistence, known-device save/forget | `SettingsRepository.kt` | `SettingsRepositoryTest.kt` |
| Local sample persistence, ordering, metric allowlist and 30-day expiry | `UsageStatsRepository.kt` | `UsageStatsRepositoryTest.kt` |
| MainActivity renders Compose application | `MainActivity.kt`, `JeCoolerApp.kt` | `AppLaunchSmokeTest.kt` |
| Home shows honest disconnected/unavailable state and identity warning | `HomeScreen.kt`, `DeviceAuthorization.kt` | `HomeScreenTest.kt` |
| BLE scan/permissions/GATT/CCCD/foreground service/notification/overlay lifecycle | `JeBleRepository.kt`, `JeCoolerApp.kt`, `JeForegroundService.kt`, `JeNotificationUtils.kt`, `FloatingMonitorService.kt` | API 35 instrumentation run + code review; do not infer actual device/firmware validation |

## Evidence limits

CI proves compilation, static checks, pure JVM contracts and the emulator/Compose tests that actually completed on the exact source SHA. It does not establish connected-device interoperability, official-App identity authorization, Firmware/BIN identity, OTA security, OEM behavior or physical cooling/electrical safety. Those remain NOT VERIFIED until separate corresponding acceptance evidence exists.

The API 35 emulator step validates `/dev/kvm`, assigns the ephemeral runner user ownership of that device node, verifies read/write access, and requests hardware acceleration explicitly. An unavailable KVM device is a hard failure; emulator instrumentation is never skipped or treated as success.

The `DeviceStateReducerTest` also verifies unknown P1 keys are ignored both as standalone lines and within a SYNC snapshot; unsupported keys must not enter `Telemetry.raw` or advance the telemetry timestamp.

## AndroidX dependency baseline — 2026-12-21

- Core KTX is pinned to stable 1.20.0 (released 16 December 2026); Activity Compose is pinned to stable 1.13.1 (released 18 December 2026).
- Lifecycle is pinned to stable 2.11.1 (released 18 November 2026); kotlinx.coroutines is pinned to stable 1.11.0.
- The existing toolchain remains AGP 9.4.1, Kotlin Gradle Plugin 2.5.0, Compose BOM 2026.12.00, Gradle Wrapper 9.8.1, JDK 17, compile SDK 37.2 / Build Tools 36.0.0, target SDK 35 and min SDK 26.
- Kotlin Gradle Plugin 2.5.0 fully supports Gradle 8.14–9.8.1 and AGP 8.8.2–9.4.1. Retain this tested upper bound; do not raise AGP or Gradle independently of the Kotlin plugin compatibility matrix.
- Official release and compatibility references: https://developer.android.com/jetpack/androidx/releases/core ; https://developer.android.com/jetpack/androidx/releases/activity ; https://developer.android.com/jetpack/androidx/releases/lifecycle ; https://github.com/Kotlin/kotlinx.coroutines/releases/tag/1.11.0 ; https://kotlinlang.org/docs/gradle-configure-project.html#apply-the-plugin ; https://developer.android.com/build/releases/gradle-plugin .
- This dependency-only update does not alter the JE P1/BLE protocol, application identity, permissions, storage behavior, foreground service, overlay, notification or fail-closed official-App identity boundary.
