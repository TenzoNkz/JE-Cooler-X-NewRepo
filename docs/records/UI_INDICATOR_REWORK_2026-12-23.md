# UI indicator and Bluetooth popup execution — 2026-12-23

## Authority and baseline

- Parent package: BRAIN-JE-COOLER-X-INDICATOR-POPUP-001.
- Code task: JE-COOLER-X-INDICATOR-REWORK-001.
- Build task: JE-COOLER-X-INDICATOR-DEBUG-001 (one non-publishing Debug APK only).
- Repository: TenzoNkz/JE-Cooler-X-NewRepo, branch main.
- Package baseline: 74ef6e041581591a391ea504473e3c0cdaaf34e81a32382e7acae5ffcc09a0f2, complete recursive tree of 386 entries.
- The live Flutter source already contains ten dedicated glyph geometry builders, per-kind layered motion, a 30 dp raster guard, 3:1 contrast assertions and eight-phase light/dark goldens. This execution retains that measured baseline; no geometry or golden PNG is rewritten without the Flutter renderer. The source/test/doc gates below re-run those controls on the resulting task SHA.

## Connected modal behavior

- Home Bluetooth tap opens the guarded Connection modal in both connected and disconnected states. It no longer calls disconnect directly.
- Connected mode displays only the user-facing platform/advertised device name and connected state; it does not create a scan subscription or request discovery.
- Disconnect occurs only through the explicit connected-panel button and delegates to the existing Dashboard BLE owner.
- Disconnected mode retains the existing permission-aware scanner, location checks, device selection, GATT/P1 handoff and scan coordinator cleanup.
- Syncing, handoff and already-open manual-sheet guards remain in force. No remote identifier is displayed, no second BLE client is introduced, and no protocol/permission/dependency changes are made.

## Validation requirements

- flutter pub get --enforce-lockfile, formatter, flutter analyze --no-fatal-infos, complete flutter test --reporter expanded, and repository layout/inventory/Markdown/Python contract tests must pass on one exact code SHA.
- The connected-modal widget test checks name/status/accessibility, zero scan requests on open, zero implicit disconnects, and one explicit disconnect callback.
- The guarded Debug workflow requires the exact checkpoint marker, successful Android Source Validation and Documentation Validation (all jobs/steps) on the identical SHA, and a final main-head equality check before build.
- Debug artifact acceptance is limited to exactly one com.horizontalzzz.jexfyz.debug app-debug.apk, size/hash and archive metadata, independent download, and byte-for-byte comparison.
- No Release, signing, AAB, Firebase production deployment, Firmware, OTA, BLE hardware session, device test or physical operation is authorized here.

## Evidence classification

- SOURCE-INSPECTED: ten-kind geometry, motion specs, existing golden and raster test contracts, BLE scanner coordinator, modal lifecycle and current Home action.
- TEST-VERIFIED / CI-VERIFIED: to be recorded only after the exact task SHA's jobs and steps reach terminal SUCCESS.
- OWNER VISUAL ACCEPTANCE: remains separate; hosted goldens and APK integrity do not establish OEM/device rendering or real BLE behavior.

## Interim CI history — 2026-12-23

- Source Validation run 51370727326 / job 158714583466: SUCCESS on SHA 23f77ad094cc30a7aeb3a196c193207e73458a1290d4ac5b84f23d9951415954, all steps passed after the stale Home action test contract was repaired. This is interim evidence only because the later formatter-gate amendment was not yet present.
- Documentation Validation run 51370727387 / job 158714582953: SUCCESS on the same interim SHA, all steps passed.
- Debug preflight run 51371222079 / job 158716320962: FAILED at the exact checkout/event SHA comparison after main advanced to d9192e9555342309c70da41cbacf8d096c2b10d7f631aeb10c9ae842b9f46b5c. All APK build, verification, upload and round-trip steps were SKIPPED; no artifact exists. This trigger is not repeated. The non-publishing build operation was never entered; only a new event from the final fully validated source SHA may qualify.
