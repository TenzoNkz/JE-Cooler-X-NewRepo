# DEC-JE-001 — Firmware V7.3 reference snapshot inside the successor repository

- Date: 2026-12-22 (Asia/Jakarta).
- Status: OWNER-DECIDED — the owner instructed that firmware V7.3 be copied into this repository so app work cannot drift from the device contract.
- Scope: `firmware/sketches/JEXFYZ-V7.3/` and `firmware/README.md` in `TenzoNkz/JE-Cooler-X-NewRepo`.

## Decision

1. `firmware/sketches/JEXFYZ-V7.3/` holds a byte-identical copy of the legacy sketch at `TenzoNkz/JEXFYZ-App` commit `40a9fa2a333da0bea21509ea9eb109fa0d81f0d3`, legacy SHA-1 blob `b891086129888ad79d7c510271dcca1c2c675187`, content SHA-256 `0e32ccf77e6086f99af9e4f7e69e0997bc32fb5998ad20a39fe83615dad0d752`. The legacy repository stores SHA-1 objects and this repository stores SHA-256 objects, so the local blob ID is `e48cc12b2981baaef781873826cfe1584c58901877d1c49f9e89463ffde7219c`; identity is asserted on the content hash, not the blob ID.
2. The legacy repository remains the single source of truth for firmware source, version history and release. This copy is a read-only reference, never a fork.
3. Files under `firmware/sketches/` are not edited here. A refresh copies the exact legacy blob and updates the provenance table in `firmware/README.md` in the same commit.
4. V7.2 stays in legacy history and is not copied; V7.3 is the only active sketch.

## Why

App work had no in-repository device contract. That gap already produced real defects: 15 V and 20 V rails that the selector cannot produce, `VOLTAGE_LOCK:<rail>` where the firmware expects a boolean, LED mode names where it expects IDs 1, 2, 4, 5, 6 and 7, invented adaptive profile names, and a fan-speed range the firmware rejects outside 12 V. The app now derives its contract from this sketch through `app/lib/domain/p1_contract.dart`.

## Boundaries

- No firmware compile, flash, OTA, BLE session, USB/serial/GPIO, energized load or physical test is authorized by this snapshot.
- Firmware telemetry stays authoritative; the app does not fabricate device readings.
- Official-App identity authorization stays fail-closed and NOT IMPLEMENTED.
- Copying source does not transfer firmware ownership to this repository.
