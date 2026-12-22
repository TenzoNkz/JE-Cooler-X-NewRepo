# JE Cooler X — Project State

- Repository: TenzoNkz/JE-Cooler-X-NewRepo
- Primary branch: main
- Product: native Kotlin / Jetpack Compose successor for JE X FYZ.
- Namespace / production application ID: com.horizontalzzz.jexfyz
- Debug application ID: com.horizontalzzz.jexfyz.debug
- Legacy behavior authority: TenzoNkz/JEXFYZ-App (read-only).
- Official-App identity authorization: NOT IMPLEMENTED; fail-closed.
- Device/firmware telemetry: only values received through the P1 session are authoritative.
- Production Release/signing, firmware, OTA and physical operations: NOT AUTHORIZED by this package.
- Parent package: BRAIN-JE-LOGOS-UNBLOCK-002; this is a recovery/resumption, not a new package.

## Firmware-truth control surface — 2026-12-22 (`b78ec91`)

- The voltage tab offered 15 V and 20 V and sent `VOLTAGE_LOCK:<rail>`. The V7.3 selector has only 5 V, 9 V and 12 V (GPIO4 = 9 V, GPIO3 = 12 V), and `VOLTAGE_LOCK` is a boolean, so the whole rail section could never work: the firmware answered `INVALID`.
- Rails now send `VOLTAGE:5V|9V|12V`; the lock is a separate `VOLTAGE_LOCK:ON|OFF` toggle. Both are disabled while the other owns the selector, matching the firmware's `VOLTAGE_LOCKED` and `ADAPTIVE_ACTIVE` rejections.
- LED effects were sent as `MODE:STEADY|PULSE|SPECTRUM`. The firmware accepts IDs 1, 2, 4, 5, 6 and 7 only (ID 3 is retired), so the six real effects now send numeric IDs and the selection reads the `MODE`/`LED_SYNC` telemetry.
- Adaptive profiles were sent as `QUIET|BALANCED|PERFORMANCE`; the firmware accepts `HOTSIDE` and `HOTSIDE_BATTERY` only. The tab also read the LED mode as the selected profile. Both fixed, and the reported `ADAPTIVE_CEILING` is shown.
- Fan speed accepted 0–100 everywhere. The firmware accepts 50–100 in 10 % steps and only at 12 V with Adaptive off, so the slider now reflects that and explains why it is disabled.
- Added the missing thermal limit controls: `HOTLIMIT:40–50`, `BATT5:20–30`, `BATT12:30–40`, disabled while Adaptive runs because the firmware rejects them there.
- `lib/domain/p1_contract.dart` is now the single firmware-derived source of truth for rails, ranges, LED IDs and command strings, covered by `test/domain/p1_contract_test.dart`.
- The fake transport now emits the deltas the firmware sends after a command instead of only an ACK, and its sync frame matches the real key set. Widget tests therefore exercise real state transitions.
- Fixed a stray unit: `JeMetricTile` printed "12V" plus a separate "V" for firmware rail values; the suffix is now suppressed when the value already carries it. Limit sliders showed `%` and now show `°C`.
- Gates on `b78ec91`: analyze clean, 107 Flutter tests pass, repository tests OK, Android Source Validation success, Non-publishing Debug APK success.

## UI improvement pass — 2026-12-22 (`d11e4745`)

- Tab strip rebuilt as a segmented control: inset track `#101319` dark / `#E7EAF0` light, raised selected pill `#2B303A` with a 1 px `#3E4450` border and a soft black shadow, muted unselected labels. Selection was previously a near-invisible tint on the dark surface. Visible pill stays at the predecessor's 38 dp while the track keeps a 48 dp tap height.
- Selection animates over 190 ms and fires `HapticFeedback.selectionClick()`. Reduced-motion disables the animation.
- The last 11 Material icons were replaced with Phosphor equivalents, so the app draws one icon family instead of two.
- `JeSectionTitle` gained a 3 dp accent tick and now scales with `JeMetrics`.
- Tab content switches with a fade plus a 2% slide instead of a hard cut.
- `test/ui/dashboard_test.dart` asserts the 48 dp tab target through the `je-tab-CONTROL` key, since the strip no longer uses an InkWell.
- Gates on `d11e4745`: analyze clean, 98 Flutter tests pass, Android Source Validation success, Non-publishing Debug APK success on attempt 2.
- Attempt 1 of the Debug APK failed for an external reason: Maven Central answered HTTP 429 for `kotlin-gradle-plugins-bom:2.2.20`, Gradle disabled the plugin repository and Flutter's single 100 ms retry re-hit it. No code change was needed; the re-run passed. The build step's retry policy is still one attempt after 100 ms, which is weak against rate limiting.

## UI parity and responsive scaling — 2026-12-22 (`9778d0f`)

- The home surface and tab strip were re-ported from the predecessor's measured geometry instead of the flat tinted approximation: gradient status frame, radius `size * 0.28`, accent border, near-black shadow, 30 dp glyph, 45 dp telemetry rows, 210 ms accent tween, and solid tab pills with no icons.
- `JeMetrics` keeps 360 dp as the design reference and applies one clamped factor, `clamp(width / 360, 1.0, 1.16)`, to geometry and type together, so 320 to 430 dp phones show identical proportions. Above the clamp the content column is centred rather than stretched.
- Rows use a minimum height, not a fixed height. The predecessor disabled text scaling; this app honours it and grows instead of clipping.
- Golden surfaces are true 1080p phone renders: 1080 x 2400 physical pixels at DPR 3, that is a 360 x 800 dp canvas. Four static Roboto faces are bundled so goldens draw real text.
- Gates on `9778d0f`: `flutter analyze` clean, 98 Flutter tests pass, 29 repository Python tests OK, Documentation Validation success, Android Source Validation success, Non-publishing Debug APK success.
- Not yet addressed: selected-tab contrast on the dark content surface is faithful to the predecessor but weak, and the improvement layer (motion, iconography, haptics) has not started.

## Release hardening and identity rotation — 2026-12-22

- Flutter is the application framework (DEC-BRAIN-033); the Compose lines above are historical.
- Release builds are minified, resource-shrunk and Dart-obfuscated; the lane also emits a universal APK.
- The signing identity exposed in the public Brain-Memory repository is retired and purged from history. The replacement `je-cooler-x-2026` (RSA 4096, SHA-256 `30:E8:65:…:7F:4A:0A`) lives only in repository Actions secrets.
- Distribution is private sale: no Play Store lane, no store credentials, no backend.
- Obfuscation raises reverse-engineering cost; it is not a claim of tamper-proofing.
