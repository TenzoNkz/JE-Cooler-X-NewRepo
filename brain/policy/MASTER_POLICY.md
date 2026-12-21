# JE Cooler X — Master Policy

## Authority

This successor adopts Parent Brain decisions DEC-BRAIN-026 and DEC-BRAIN-027 and the canonical Master Prompt Standard:
https://github.com/TenzoNkz/Brain-Memory/blob/b5aa9cf2408fe07f9c8557e818c8761a66bf2b2b/brain/operations/MASTER_PROMPT_STANDARD.md

Parent Brain owns cross-repository coordination and scope. This repository owns its Kotlin/Compose successor source, tests, documentation and non-publishing Debug workflow. The legacy TenzoNkz/JEXFYZ-App repository is immutable behavior reference during this task.

## Required invariants

- Preserve package identity com.horizontalzzz.jexfyz; Debug adds .debug.
- DeviceAuthorization.isOfficialAppAuthorized() remains false and identity state remains NOT IMPLEMENTED.
- BLE/P1 data is not trusted as official-App identity. SYNC, SYNC_READY and encrypted BLE do not prove product trust.
- Firmware-origin telemetry is authoritative; missing values remain unavailable.
- Preserve existing P1 command, ACK, voltage, Adaptive, fan and Peltier interlocks.
- Do not modify Firmware, hardware, wiring, GPIO, secrets, signing, production Release or legacy source.
- No OTA, firmware flashing, connected device, energized load or physical operation.

## Validation and delivery

Source validation includes lint, JVM tests, Debug compilation and API 35 Compose instrumentation. Documentation validation includes layout, inventory, Markdown references and repository contract tests. Both must succeed on the same source SHA. Instrumentation cannot be skipped and treated as success.

The Debug workflow is non-publishing, .debug-identified and event-gated from successful main Source Validation. It requires exact matching documentation evidence and a live READY task packet. No signed Release, AAB, store publishing or production identity change is authorized.
