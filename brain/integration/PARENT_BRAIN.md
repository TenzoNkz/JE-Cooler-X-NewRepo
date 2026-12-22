# Brain-Memory integration — JE Cooler X

Parent repository: [TenzoNkz/Brain-Memory](https://github.com/TenzoNkz/Brain-Memory). This repository is an independent Child body with its own history, task slots and product authority. Reading Parent does not transfer ownership.

## Standing Parent decisions adopted here

| Decision | Effect in this repository |
|---|---|
| DEC-BRAIN-026 / 027 | Three local conversations: Diskusi plans; Code Full implements; Build App runs the guarded Debug build. Ordinary owner requests are compiled into role-aware Master Prompts without granting new authority |
| DEC-BRAIN-029 | A family-wide owner request is one Parent work order with a per-repository scope matrix, not one Child prompt per repository |
| DEC-BRAIN-031 | One repository-scoped Agent conversation with a monotonic, uncapped local counter in `brain/operations/AI_AGENT_SESSION_STATE.md` |
| DEC-BRAIN-032 | ChatGPT prompt budgets stay role-specific; the local Agent counter is not imported from or exported to ChatGPT |

## Local authority that Parent does not override

- Application identity `com.horizontalzzz.jexfyz` with Debug suffix `.debug`.
- P1 trust: `DeviceAuthorization` stays fail-closed; official-App identity authorization stays NOT IMPLEMENTED until an approved Firmware/backend enrollment and signature design exists.
- Firmware telemetry is authoritative. The app never fabricates a device reading.
- No Release, signing, store publication, firmware compile or flash, OTA, BLE device session, USB/serial/GPIO, energized load or physical test is authorized by this repository package.

## Reference relationship with the legacy repository

`TenzoNkz/JEXFYZ-App` is read-only behaviour authority. The firmware sketch and the design, protocol and safety reference documents are copied byte-identically with provenance in `firmware/README.md` and `docs/records/LEGACY_REFERENCE_SET.md`. Edits happen in the legacy repository, never in the copies.

## Sync direction

Reusable findings travel upward per `brain/operations/SYNC_PROTOCOL.md` with an exact source SHA. Global registries stay in Parent; this repository keeps pointers in `brain/registries/`.
