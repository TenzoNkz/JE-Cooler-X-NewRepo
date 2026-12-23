# Changelog

Newest first. Each entry names the exact commit and the gate evidence behind it. Earlier history is in Git.

## 2026-12-23 — `v1.4.3` published: premium icon and motion system (`83dbd82`)

- Motion has a physical model. `app/lib/jex_motion.dart` holds three analytic spring tokens, settle 324 / 295 / 399 ms with overshoot 0 / 0.15 / 3.84 %, plus a retarget that carries velocity so a reversing sensor never snaps; 11 spring tests pin the values.
- Choreography became visible: the breath moves 11.1 % of glyph ink mass while the outline stays at full strength, secondary ink trails by a fixed 48 ms, the peltier barbs form a one-sixth wave, the rotor highlight runs at three times the rotor, and the adaptive sweep walks four 90° legs at a peak 157 °/s. A spring leg measured 727 °/s and a cubic 299 °/s, both rejected against the spec's own 120–240 °/s window.
- The status frame is now a painted continuous-curvature squircle: two shadows from one light direction, a 2.8 % luminance gradient, a top hairline and a corner edge correction, with the accent crossfade on the spring curve.
- State changes acknowledge themselves: a link glyph confirms a connection change once and stops, a warning beats twice and holds instead of pulsing forever, and the shared dashboard colour transition uses the standard spring for both duration and curve, tied together by a token test. Reduced motion resolves all three instantly.
- Motion is tested, not eyeballed: `app/test/jex_icon_phase_sheet_test.dart` adds 16 goldens covering eight phases of all ten glyphs in both themes, proves the phases distinguishable, and gates frame cost at p95 1.33 ms.
- Gates: analyzer 0 errors / 0 warnings, suite 441 passed, Source Validation `51283773754`, Documentation Validation `51283773830`, Non-publishing Debug APK `51284214145`, release run `51285490405` SUCCESS on 19 steps with `isDraft=false assets=6`. Record in `docs/records/RELEASE_v1.4.3.md`.
- Honest limits: the frame gate measures a whole frame rather than the painter alone, and owner-device visual acceptance (gate G9) is still NOT RUN.

## 2026-12-23 — `v1.4.2` published: one icon system, and no more drafts (`0ae713d`)

- Icon system rework shipped: all ten status glyphs come from `app/lib/jex_icon_geometry.dart` plus `app/lib/jex_icon_spec.dart`, one 2.0-unit stroke, no blur inside a glyph, opaque light-mode ink. Measured core ink spans 16.8 % to 31.3 % instead of the audited 8.3 % to 35.4 %, theme drift at most 2.9 % relative, symmetry recall 1.000, rendered contrast 3.31:1 or better in both themes.
- New permanent guard `app/test/jex_glyph_ink_guard_test.dart` (24 tests) asserts keyline, ink band, optical centre, solidity, contrast, symmetry, 30 dp against 90 dp parity, the closed six-effect motion vocabulary and the four-way voltage state distinction. The Home tile, thermal-ramp and row-typography guards stay in `app/test/jex_home_glyph_guard_test.dart`.
- Owner order "Hapus draft! tidak ada draft!" and "setiap bikin app jadikan app release": the unpublished `v1.4.1` draft and its tag were deleted, `release.yml` now publishes with `draft: false` and verifies `isDraft=false` with at least six assets, and a contract test fails if any workflow declares `draft: true` again.
- Release run `51267833150` SUCCESS on all 16 steps; `v1.4.2` is published and `Latest`, version code 9, same signing certificate as `v1.4.0`. Assets re-downloaded and verified with `sha256sum -c`; record in `docs/records/RELEASE_v1.4.2.md`.

## 2026-12-22 — Dashboard type and depth pass (`9e6bbc0`)

- Restored predecessor typography across the shared primitives: uppercase w900 tracked section titles, uppercase metric labels and units, uppercase row and choice titles.
- Added depth and state cues: top-lit card gradient with a deeper shadow, haloed active glyph tiles, readable off-state toggle edges, filled accent check badge, accent-tinted selected tab pill.
- LED effects now show a painted eight-dot pattern swatch instead of one shared icon.
- Disabled sliders keep a ghost track so the card reads as intentional.
- New `tests/repository/test_ui_contract.py`; goldens regenerated for all tabs, appearances and both widths. Golden failure artifacts are now ignored.

## 2026-12-22 — `v1.2.0` published as the first public release

- Owner instruction `Eksekusi!` published the verified draft. `releases/latest` now returns `v1.2.0` with `draft: false`.
- Independent anonymous verification: release page HTTP 200, six assets, `SHA256SUMS` byte-identical over the public URL, arm64 APK SHA-256 `8119efa6…f485b` matching `SHA256SUMS`, all five artifacts `OK`.
- Public release notes describe artifact choice, installation, checksum verification and the honest product limits.
- Google Play publication is not done; earlier drafts remain unpublished.

## 2026-12-22 — Release candidate `v1.2.0` (`e88fa8f`)

- Version name restored to the owner identity `Telegram @horizontalzzz` in Gradle and in About; semantic version `1.2.0`, version code `4`.
- Added `tests/repository/test_release_contract.py` (identity, packaging, signing, publication) and `.github/workflows/android-release-dry-run.yml`, a dispatch-only release compile check that asserts the debug certificate and cannot upload or publish.
- Release run `51031106693` succeeded: signed AAB, three split APKs, universal APK and `SHA256SUMS`, all created as a draft. Verified by reading the downloaded artifacts back, not by trusting the log.
- `docs/validation/RELEASE_READINESS.md` lists every public-release gate and its state. Publishing and Play Console work remain owner gates.

## 2026-12-22 — Structure, retry and rail-colour gaps closed (`676dcba`)

- Structure: added `.agents/skills/` with a byte-identical `.github/skills/` mirror, `brain/integration/`, `brain/registries/`, ten `docs/` categories, `evidence/{app,firmware,hardware,repository}/`, `hardware/` with seven categories and `tests/{app,firmware,integration}/`, plus the six missing governance records and the legacy design, protocol and safety reference set with provenance.
- Retry: Gradle now retries repository requests six times with a 500 ms initial backoff, and the Debug build step retries `flutter pub get` and `flutter build apk` three times with a growing delay. A failed build still fails.
- Visual: Home voltage and rail rows use the predecessor rail accents (5 V `#FF4D5A`, 9 V `#52E6A2`, 12 V `#4D8CFF`), the 5 V lock and battery limit sliders carry their own rail accent, and a placeholder value no longer prints a floating unit.
- Hygiene: `__pycache__` is no longer tracked and the inventory check rejects it.
- Gates on `676dcba`: `flutter analyze` clean, 113 Flutter tests pass, 35 repository tests OK, layout/inventory/link checks PASS, Documentation Validation success (run 51027109266), Android Source Validation success (run 51027109048), Non-publishing Debug APK success with artifact identity, upload and round-trip byte comparison (run 51027588358).

## 2026-12-22 — Repository structure aligned to the architecture standard

- Added the missing canonical paths: `.agents/skills/` with a byte-identical `.github/skills/` mirror, `brain/integration/`, `brain/registries/`, the ten missing `docs/` categories, `evidence/{app,firmware,hardware,repository}/`, `hardware/{components,datasheets,interfaces,pinout,power,thermal,hydraulic}/` and `tests/{app,firmware,integration}/`.
- Added the missing governance records: `brain/operations/SYNC_PROTOCOL.md`, `brain/memory/CHANGELOG.md`, `brain/maps/{REPOSITORY_GUIDE,REPOSITORY_LAYOUT_PROFILE,REPOSITORY_UPGRADE_PLAN}.md` and `brain/integration/PARENT_BRAIN.md`.
- Copied the legacy design, protocol and safety reference set with provenance in `docs/records/LEGACY_REFERENCE_SET.md`, and recorded what was deliberately not copied.
- `tests/repository/test_repository_layout.py` now enforces the canonical path contract, and a new mirror test fails if the two skill trees diverge.

## 2026-12-22 — Firmware reference snapshot (`5fb7820`, `0de55e1`)

- Copied `JEXFYZ-V7.3.ino` byte-identically from `JEXFYZ-App` `40a9fa2a` into `firmware/sketches/JEXFYZ-V7.3/`, content SHA-256 `0e32ccf7…d752`, and recorded `DEC-JE-001` making the legacy repository the firmware authority.
- Corrected a provenance claim: the legacy repository stores SHA-1 objects and this one stores SHA-256 objects, so identical bytes have different blob IDs. Identity is asserted on the content hash.

## 2026-12-22 — Control surface aligned with firmware (`b78ec91`)

- Replaced the invented control contract with one derived from the sketch: rails 5 V, 9 V and 12 V with a boolean lock, LED mode IDs 1, 2, 4, 5, 6 and 7, adaptive profiles `HOTSIDE` and `HOTSIDE_BATTERY`, fan speed 50–100 in 10 % steps at 12 V only, and the `HOTLIMIT`, `BATT5` and `BATT12` limit controls.
- Added `app/lib/domain/p1_contract.dart` and its conformance test; the fake transport now answers commands with the deltas the firmware sends.
- Gates: `flutter analyze` clean, 107 Flutter tests pass, Android Source Validation success, Non-publishing Debug APK success.

## 2026-12-22 — Segmented tab strip (`d11e4745`)

- Rebuilt the tab strip as an inset track with a raised selected pill, 190 ms transition and haptic click; replaced the remaining Material icons with one icon family and added section accent ticks.
- Gates: `flutter analyze` clean, Flutter tests pass, Android Source Validation success, Non-publishing Debug APK success on attempt 2 after an external Maven Central HTTP 429 on attempt 1.
