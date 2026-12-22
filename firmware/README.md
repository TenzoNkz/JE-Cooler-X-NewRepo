# JE Cooler X Firmware Reference

Status: READ-ONLY REFERENCE SNAPSHOT. The firmware source of truth stays in `TenzoNkz/JEXFYZ-App`.

This directory exists so app work has the device contract next to the code that implements it. The sketch here is a byte-identical copy of the legacy firmware, not a fork, not a modified variant and not a build target.

## Snapshot provenance

| Field | Value |
|---|---|
| Source repository | `TenzoNkz/JEXFYZ-App` |
| Source commit | `40a9fa2a333da0bea21509ea9eb109fa0d81f0d3` |
| Source path | `firmware/sketches/JEXFYZ-V7.3/` |
| Sketch | `JEXFYZ-V7.3.ino`, `FW_VERSION="V7.3"` |
| Source blob SHA-1 | `b891086129888ad79d7c510271dcca1c2c675187` (legacy repository) |
| Local blob SHA-256 | `e48cc12b2981baaef781873826cfe1584c58901877d1c49f9e89463ffde7219c` (this repository) |
| Content SHA-256 | `0e32ccf77e6086f99af9e4f7e69e0997bc32fb5998ad20a39fe83615dad0d752` |
| Sketch lines | 5611 |
| Directory README SHA-256 | `02a28248cf1c4cf31d566ce7f8e1f30355af1339238a3645f89dbbb27e6f91fb` |
| Copied on | 2026-12-22 |

## Object formats

The legacy repository uses SHA-1 objects and this repository uses SHA-256 objects, so the two blob IDs for the same bytes differ by design. Byte identity is proven by the content SHA-256 above, read back from both repositories.

## Rules

- Do not edit files under `sketches/`. A change there would silently fork the device contract.
- Refresh only by copying the exact legacy blob and updating the table above in the same commit.
- `TenzoNkz/JEXFYZ-App` remains the authority for firmware source, version history and release.
- V7.2 was deliberately not copied; it is retired history in the legacy repository.
- No firmware compile, flash, OTA, USB/serial or device operation is authorized by this snapshot.

## Where the contract is consumed

`app/lib/domain/p1_contract.dart` holds the rails, ranges, LED mode IDs and command strings derived from this sketch, with `app/test/domain/p1_contract_test.dart` guarding them. The decision behind this snapshot is recorded in `docs/decisions/DEC-JE-001-FIRMWARE_REFERENCE_SNAPSHOT.md`.
