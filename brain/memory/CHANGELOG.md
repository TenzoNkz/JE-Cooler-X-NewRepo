# Changelog

Newest first. Each entry names the exact commit and the gate evidence behind it. Earlier history is in Git.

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
