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

## Hardened release lane — 2026-12-22 (DEC-BRAIN-034)

The release lane now produces an artefact that is deliberately harder to reverse
engineer, and a single universal APK for private distribution.

| Gate | How it is proven |
|---|---|
| R8 code and resource shrinking | `isMinifyEnabled` and `isShrinkResources` in the release build type, with `app/android/app/proguard-rules.pro` |
| Dart AOT obfuscation | `--obfuscate --split-debug-info` on the bundle and both APK builds |
| Universal APK covers every ABI | `unzip -l` asserts `lib/arm64-v8a`, `lib/armeabi-v7a` and `lib/x86_64` |
| Signing identity | keystore decoded from repository secrets only; the workflow fails closed when a secret is missing; `apksigner verify --print-certs` must match the fingerprint derived from that keystore |
| De-obfuscation symbols | uploaded as a 7-day workflow artefact, never attached to the release |

Signing identity for `v1.1.1` and later: alias `je-cooler-x-2026`, RSA 4096,
SHA256withRSA, valid 2026-12-22 to 2056-12-14, SHA-256 fingerprint
`30:E8:65:19:E2:29:D7:80:D5:35:E6:8D:AE:83:72:3B:D1:AC:A8:D2:52:07:F9:4A:9F:5D:9C:28:9E:7F:4A:0A`.

The previous identity (`je-cooler-x`) is retired: its keystore and passwords were
exposed in a public repository and purged from history on 2026-12-22. Android
refuses to update an install signed by a different key, so an existing `v1.0.0` or
`v1.1.0` install must be removed before installing `v1.1.1`.

Obfuscation raises the cost of reverse engineering; it does not make a delivered
APK impossible to decompile or patch. No anti-debug, root-detection, tamper-check
or licensing mechanism is implemented, and none is claimed.

Still NOT RUN: install and run on a real device, and a BLE session against real
hardware. CI proves compilation, static analysis, tests and artefact integrity on
the exact source SHA only.

## Flutter UI validation (current app)

The shipped app is Flutter. The Kotlin/Compose section above describes the
predecessor and is scheduled for rewrite; it is not evidence for this app.

Local UI gates, run on the exact commit before any build:

- `flutter analyze` with zero issues.
- `flutter test`: the full widget and unit suite.
- Golden surfaces in `app/test/ui/golden/goldens/` rendered through
  `pumpJeApp`, whose default is a 1080p phone surface: 1080 x 2400 physical
  pixels at device pixel ratio 3, that is a 360 x 800 dp logical canvas. A view
  sized in physical pixels with a ratio of 1 would render a 1080 dp canvas and
  misrepresent the layout.
- `app/test/ui/metrics_test.dart` proves the design is not pinned to 360 dp: at
  320, 360, 412 and 430 dp the telemetry row stays 45 dp and the icon frame
  42 dp multiplied by the clamped `JeMetrics` factor, so proportions are
  identical on every phone width.
- The bundled Roboto static instances are loaded once through
  `app/test/flutter_test_config.dart`, so goldens draw real text.

A layout that overflows at 320 dp with 200% text is a failure, not a cosmetic
issue. Rows use a minimum height instead of a fixed height so the user's font
scale is never clipped.

## Current Flutter status-indicator and Bluetooth popup acceptance

For BRAIN-JE-COOLER-X-INDICATOR-POPUP-001, run flutter pub get --enforce-lockfile, then the exact-SHA Android Source Validation workflow checks Dart formatting with `dart format --output=none --set-exit-if-changed` for the five changed Dart files (connection_sheet.dart, dashboard_home_tab.dart, main.dart, connection_sheet_test.dart and widget_test.dart), followed by flutter analyze --no-fatal-infos, the complete flutter test --reporter expanded suite, repository layout/inventory/Markdown and Python contract checks. The formatter is fail-closed and does not rewrite files. All gates must refer to one exact source SHA. The suite includes all ten 30 dp glyphs in dark/light mode, 8 deterministic phases, Home/atlas and phase-sheet goldens, raster bounds/optical-centre/stroke/contrast guards, motion/state gates, reduced-motion and ticker lifecycle.

The connected Connection modal test must prove the active platform device name and connected status are exposed accessibly, no scan is requested on open, no disconnect occurs on open, and the explicit Disconnect control invokes the existing callback once. The Home Bluetooth action must route to the modal in either link state. Disconnected scan/permission handling, handoff guards, scanner arbitration and modal-close cleanup remain regression-tested; no second scanner owner is permitted.

The Debug workflow is a separate non-publishing phase. It may build only when the triggering Source Validation commit contains the exact checkpoint marker BUILD_APP_TASK=JE-COOLER-X-INDICATOR-DEBUG-001, the matching Android Source Validation and Documentation Validation jobs and every step are SUCCESS on that same SHA, and the current main head is still the event SHA. Unrelated Source Validation runs must not build an APK. Build output must remain exactly one app-debug.apk, application ID com.horizontalzzz.jexfyz.debug, minimum size 1 MB, with recorded APK/archive hashes and an independent byte-for-byte round trip. No Release or signing gate is implied.

The DEC-BRAIN-028 amendment RECOVERY-JE-COOLER-X-FORMAT-GATE-001 adds the explicit Dart formatter step to Android Source Validation. The workflow contract test pins its five-file scope and fail-closed options.
