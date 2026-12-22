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

## Release hardening and identity rotation — 2026-12-22

- Flutter is the application framework (DEC-BRAIN-033); the Compose lines above are historical.
- Release builds are minified, resource-shrunk and Dart-obfuscated; the lane also emits a universal APK.
- The signing identity exposed in the public Brain-Memory repository is retired and purged from history. The replacement `je-cooler-x-2026` (RSA 4096, SHA-256 `30:E8:65:…:7F:4A:0A`) lives only in repository Actions secrets.
- Distribution is private sale: no Play Store lane, no store credentials, no backend.
- Obfuscation raises reverse-engineering cost; it is not a claim of tamper-proofing.
