# Legacy reference set

Status: READ-ONLY REFERENCE. The documents below were copied byte-identically from the legacy repository so design, protocol and safety work has the same authority the legacy app had. The legacy repository remains their home; edits happen there, never here.

Source: `TenzoNkz/JEXFYZ-App` commit `40a9fa2a333da0bea21509ea9eb109fa0d81f0d3`.

| Local path | Legacy SHA-1 blob | Content SHA-256 | Bytes |
|---|---|---|---|
| `docs/design/DESIGN_NOTES.md` | `9db09791b185156487e2d096ef35ec10eeaeb22b` | `cffb17f28330fc3ce3026fcb5b6c73c65b452be29b66964adbcf2655e41e39d9` | 109907 |
| `docs/design/PRODUCT_DESIGN_CONSTITUTION.md` | `5e038fbadf91ccb5e124b5d15d4407bcc99ebe79` | `079cf1d4d9a3fb33f2127eebcdac1826cec1729c7c7340e6e737427187150917` | 13114 |
| `docs/validation/VISUAL_QUALITY_GATE.md` | `8f08cb90eb633a9bfed18cd48cfe7a627e86167c` | `dcfac93acad53d3f394ea39c378fdbc65254f1c621ebe8434b35d07379787ca1` | 11266 |
| `docs/architecture/FIRMWARE_NOTES.md` | `218f8e2ee2822c51fbebea9a7d36ba3d9bff054b` | `ee6826b7fe65ccdb66b5e0397c4137adff9f846aa727635ed14ab0b06343bf64` | 41461 |
| `docs/architecture/FIRMWARE_TECHNICAL_REFERENCE.md` | `d0261a3fa94430048d94fac6c03dfdfe73c12c28` | `bb55022f2a56680407d30605ad8159167cbf604f2bd42cc281065dc927361d57` | 8597 |
| `docs/interfaces/BLE_APP_AUTH.md` | `36f167a7309068118db134d7563e07a72c824a1f` | `3a5abc76400f1033463e68b5edd313ebf5254843f96a17d6989c2c65f13f4ecd` | 7298 |
| `docs/safety/OTA_PROTECTION.md` | `65d1123317f0923b3cf440177191276464748b1b` | `5c3be98e818ecb32c443199c5df9d4ad2246c3dfc38114b7ec6a2b479874d0fd` | 6980 |
| `evidence/firmware/regressions/OTA_REGRESSION_MEMORY.md` | `0a844a91e9900b69c7b9a7fc3cf4eea9c663b2b6` | `9a5d1825cfe5bc5adc19674bf45403b6be9fc9b3a74950547171787cc86e9adc` | 6360 |
| `evidence/firmware/regressions/VOLTAGE_TRANSITION_MEMORY.md` | `7561794ab3802e6717fb3d77e5325bfb1c4ee572` | `135bed9d17280a1c68dcea00eb159b67d54a785430c1fc1fc7424151ad278483` | 10833 |

## Precedence

1. The owner's current request.
2. This repository's own approved contracts: `docs/product/APP_SPECIFICATION.md`, `docs/architecture/APP_ARCHITECTURE.md`, `docs/validation/APP_VALIDATION_PLAN.md`, `app/lib/domain/p1_contract.dart`.
3. The reference documents listed above.

Where a reference document describes the legacy Kotlin implementation and this repository implements the same behaviour in Flutter, the Flutter implementation and this repository's own documents govern. Where a reference document states a device, protocol, design or safety fact, that fact is authoritative and must not be reinterpreted.

## Deliberately not copied

- `docs/product/APP_NOTES.md` describes the legacy Kotlin application; this repository keeps its own `docs/product/APP_SPECIFICATION.md`.
- `evidence/app/APP_BUILD_REPORT.md` records legacy builds. Copying it would misrepresent this repository's build evidence, which lives in `evidence/app/README.md` and the workflow runs it cites.

## Refresh

A refresh copies the exact legacy blob and updates this table in the same commit, exactly as `DEC-JE-001` requires for the firmware sketch.
