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

## Dashboard type and depth pass — 2026-12-22 (`9e6bbc0`)

- The tab area was rebuilt against the predecessor's treatment at the shared-primitive level, so all five tabs inherit it: uppercase w900 tracked section titles with a lit accent tick, uppercase metric labels and units, cards with a top-lit gradient and deeper shadow, haloed glyph tiles on active rows, readable off-state toggle edges, a filled accent check badge for the selected option, and an accent-tinted selected tab pill.
- LED effects no longer use one generic lightning icon. `je_led_pattern_swatch.dart` paints the eight-dot strip for static, breath, comet, dual chase, left-right and rainbow, so the list shows what each effect does while disconnected. It is presentation only: no state, no commands.
- A disabled slider keeps a ghost track instead of collapsing, which removes the empty-looking brightness card.
- `tests/repository/test_ui_contract.py` pins the type treatment, the depth cues and the swatch wiring. Goldens regenerated for every tab, all three appearances, 360 dp and 412 dp.
- Golden failure images are no longer tracked; they are regenerated on every mismatch.

## Public release — 2026-12-22 (`v1.2.0`, published 10:25:04Z)

- The owner instructed `Eksekusi!` and the `v1.2.0` draft was published. It is now the repository's latest public release at `releases/tag/v1.2.0`.
- Verified anonymously, without credentials: latest release is `v1.2.0` with `draft: false`, the page returns HTTP 200, six assets are attached, `SHA256SUMS` downloads byte-identical, and the arm64 APK downloaded publicly hashes to `8119efa6…f485b`, matching `SHA256SUMS`. All five artifacts verify against `SHA256SUMS`.
- Public release notes were written for this release: artifact choice per ABI, install steps, checksum verification, and the honest limits (official App identity not deployed, fully offline, App only, bonding is not authorization).
- `v1.0.0`, `v1.1.0` and `v1.1.1` stay as unpublished drafts. Google Play upload is still not done and remains owner work.

## Release candidate — 2026-12-22 (`e88fa8f`, tag `v1.2.0`)

- Version name is the owner identity again: `Telegram @horizontalzzz`, pinned in `app/android/app/build.gradle.kts` rather than inherited from the pubspec, mirrored in About and guarded by `app/test/ui/settings_pages_test.dart` and `tests/repository/test_release_contract.py`. Semantic version `1.2.0`, version code `4`.
- Release run `51031106693` on tag `v1.2.0` succeeded end to end and produced a **draft** with six verified assets. Read-back from the downloaded files: universal APK reports `com.horizontalzzz.jexfyz` / `Telegram @horizontalzzz` / code `4`; split APK reports code `2004` (Flutter ABI multiplier); the AAB passes `jarsigner -verify`.
- `docs/validation/RELEASE_READINESS.md` records every gate with its state and separates repository-provable gates from the Play Console work only the owner can do.
- Publishing the draft and every Play Console step remain owner gates. Nothing was made public.

## Structure, retry and rail colour — 2026-12-22 (`676dcba`)

- The repository now satisfies the canonical path contract in `REPOSITORY_ARCHITECTURE_STANDARD.md`: 34 canonical directories and 9 canonical files are enforced by `scripts/check_repository_layout.py`, and `tests/repository/test_skill_mirror.py` fails if the two skill trees diverge.
- The Debug workflow survives transient Maven rate limiting: `app/android/gradle.properties` sets `org.gradle.internal.repository.max.tentatives=6` and `initial.backoff=500`, and the build step retries three times. Contract tests in `tests/repository/test_android_workflows.py` keep both in place and forbid `continue-on-error` or `|| true` on the build step.
- Rail colour now matches the predecessor: 5 V red, 9 V green, 12 V blue, unknown falls back to the 5 V accent. Home, the rail rows, the 5 V lock and the battery limit sliders all consume `JeAccents.voltageFor` or a named rail accent, and `app/test/ui/metric_tile_test.dart` guards the mapping and the placeholder-unit rule.
- Full pipeline verified on `676dcba`: build step success, artifact identity/size/hash success, upload success, round-trip byte comparison success.

## Firmware reference snapshot — 2026-12-22 (`5fb7820`, `0de55e1`)

- `firmware/sketches/JEXFYZ-V7.3/` now holds the device contract, copied byte-identically from `TenzoNkz/JEXFYZ-App` commit `40a9fa2a`, content SHA-256 `0e32ccf77e6086f99af9e4f7e69e0997bc32fb5998ad20a39fe83615dad0d752`, 178698 bytes, 5611 lines, read back from GitHub with the same hash.
- The copy is read-only reference, not a fork. `DEC-JE-001` records that the legacy repository stays the firmware authority, that files under `sketches/` are never edited here, and that a refresh copies the exact legacy blob and updates the provenance table in `firmware/README.md` in the same commit.
- Object formats differ: the legacy repository is SHA-1 and this repository is SHA-256, so identical bytes have different blob IDs (`b8910861` legacy, `e48cc12b` local). Identity is asserted on the content hash. This is recorded in `firmware/README.md` so nobody expects matching blob IDs.
- `docs/architecture/APP_ARCHITECTURE.md` gained a "Firmware contract source" section pointing at the sketch, `p1_contract.dart` and its test, with an explicit instruction not to hardcode protocol values or invent values the firmware answers with `INVALID`.
- V7.2 was deliberately not copied; it stays retired history in the legacy repository.
- Gates: repository layout PASS (37 required files), inventory PASS (143 tracked files), markdown links PASS, 29 repository tests OK, Documentation Validation success on `5fb7820` and `0de55e1`.
- Remaining structural gap against `REPOSITORY_ARCHITECTURE_STANDARD.md`: `.agents/`, `evidence/` and `hardware/` do not exist in this repository yet.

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
- Latest published release: `v1.4.3` at `83dbd82a`, published 2026-12-23T08:28:34Z by run `51285490405`, `draft: false`, six assets, version `1.4.3`, version code 10, record in `docs/records/RELEASE_v1.4.3.md`. Previous: `v1.4.2` at `0ae713dc`, version code 9.
- Release policy since 2026-12-23: no drafts. Every App build publishes a release, and `release.yml` proves it with `gh release view --json isDraft` plus an asset count; `tests/repository/test_release_contract.py` fails if `draft: true` reappears in any workflow. The unpublished `v1.4.1` draft and its tag were deleted on owner order.
- Icon system authority: `docs/design/ICON_SYSTEM.md`, implemented in `app/lib/jex_icon_geometry.dart` and `app/lib/jex_icon_spec.dart`, guarded by `app/test/jex_glyph_ink_guard_test.dart`.
