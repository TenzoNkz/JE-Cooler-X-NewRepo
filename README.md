# JE Cooler X — Flutter Android application

Flutter application for the JE X FYZ cooler. The shipped Dart, asset and Android
sources are the predecessor application's own, imported from `TenzoNkz/JEXFYZ-App`
under Parent decision DEC-BRAIN-037, so the interface is the predecessor's by
construction rather than a reproduction. The predecessor repository is a read-only
historical reference and is not the distribution channel.

## Product and identity boundary

The Android namespace and production application ID remain `com.horizontalzzz.jexfyz`.
The Debug variant adds `.debug` so it installs side-by-side and is explicitly
non-publishing. Signing material lives only in repository secrets.

Device authorization is intentionally fail-closed. `app/lib/app_security.dart` asks
the native `MainActivity.kt` channel whether this installation carries the official
signing identity and returns `false` on any error or negative answer. BLE bonding,
P1 frames and `SYNC_READY` are not official-App identity proof, and trusted owner
enrollment plus Firmware-side signature verification are still not deployed.

## Architecture

- **Presentation:** `app/lib/main.dart` with the dashboard tabs (`dashboard_home_tab.dart`, `dashboard_control_tabs.dart`, `dashboard_temperature_tab.dart`, `dashboard_display_menu.dart`), shared components, design tokens (`jex_design_tokens.dart`), animated glyphs and the floating monitor surfaces.
- **Application state:** the same `main.dart` state owner coordinates connection, settings, notifications, overlay lifecycle and localization (`app_settings.dart`).
- **Protocol:** `p1_command_contract.dart`, `p1_telemetry_contract.dart`, `p1_frame_decoder.dart` and `p1_ack_waiters.dart` own command gating, telemetry parsing, incremental frame decoding and FIFO ACK matching.
- **BLE:** `connection_scan_coordinator.dart` and `connection_sheet.dart` own scan arbitration and connection UX over `flutter_blue_plus`.
- **Storage:** `sqflite` keeps usage samples and saved device identity locally.
- **Firebase:** `firebase_core` and `firebase_app_check` are initialised as the predecessor did. The client configuration is injected at build time from the `GOOGLE_SERVICES_JSON_BASE64` secret and is never committed.

Firmware P1 telemetry is the only source for device readings. Missing telemetry
stays unavailable; the App does not invent live measurements. The floating monitor
reuses the current session and never opens a second BLE connection.

## Validation

The workflows initialize Git's SHA-256 object format before checkout, verify the
triggering commit, and run same-source gates.

| Workflow | Purpose |
|---|---|
| `android-validation.yml` | locked dependencies, static analysis, the full Dart suite, layout and inventory checks |
| `android-debug-apk.yml` | non-publishing Debug APK from a validated source SHA, with an artifact round trip |
| `android-release-dry-run.yml` | release packaging rehearsal without a keystore |
| `release.yml` | owner-triggered signed release: AAB, universal APK, three per-ABI APKs and `SHA256SUMS` |

Run locally with the pinned Flutter 3.50.3 toolchain:

```bash
cd app
flutter pub get
flutter analyze --no-fatal-infos
flutter test
```

Analysis policy is the predecessor's own: errors and warnings are fatal,
informational lints are tolerated. A local Android build additionally needs
`app/android/app/google-services.json`, which is never committed.

## Requirement-to-source-to-test traceability

| Requirement | Source boundary | Verification |
|---|---|---|
| Incremental newline and atomic SYNC frame parsing | `app/lib/p1_frame_decoder.dart` | `app/test/p1_frame_decoder_test.dart` |
| Command gating, ACK mapping and telemetry expectations | `app/lib/p1_command_contract.dart` | `app/test/p1_command_contract_test.dart` |
| P1 telemetry parsing without fabricated values | `app/lib/p1_telemetry_contract.dart` | `app/test/p1_telemetry_contract_test.dart` |
| FIFO ACK matching, cancellation, timeout and disconnect completion | `app/lib/p1_ack_waiters.dart` | `app/test/p1_ack_waiters_test.dart` |
| Scan arbitration and reconnect handling | `app/lib/connection_scan_coordinator.dart` | `app/test/connection_scan_coordinator_test.dart` |
| Persisted settings and saved device identity | `app/lib/app_settings.dart` | `app/test/app_settings_store_test.dart` |
| Local usage history | `app/lib/usage_statistics.dart` | `app/test/usage_statistics_test.dart` |
| English and Indonesian copy | `app/lib/app_settings.dart` | `app/test/localization_contract_test.dart` |
| Foreground connected-device notification and opt-in overlay | `MainActivity.kt`, `JeForegroundService.kt`, `FloatingMonitorService.kt` | `app/test/widget_test.dart`, `app/test/floating_monitor_bridge_test.dart` |
| Official-App identity stays fail-closed | `app/lib/app_security.dart`, `MainActivity.kt` | `app/test/app_security_test.dart`, `tests/repository/test_brain_master_prompt_adoption.py` |
| Dashboard geometry stays predecessor-faithful | `app/lib/jex_design_tokens.dart` | `app/test/jex_design_tokens_test.dart`, `tests/repository/test_ui_contract.py` |

## Repository authority

Before changing source, load `AGENTS.md`, the current Brain policies, task checkpoint
and exact Parent package. Preserve the BLE/P1 trust boundary, app identity, persisted
user state, safety interlocks, firmware authority and the exclusions recorded by
Parent Brain.
