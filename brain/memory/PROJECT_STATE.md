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
