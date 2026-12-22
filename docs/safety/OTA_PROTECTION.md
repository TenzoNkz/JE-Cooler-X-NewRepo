# JE X FYZ / JE Cooler — OTA Protection Contract

> OTA IS PROTECTED / FROZEN. Do not alter it as part of unrelated App, UI or Firmware maintenance.

## Protected scope

- Local OTA state machine and boot SoftAP lifecycle.
- Boot SoftAP timing and the Wi-Fi→BLE single-radio handoff.
- Online OTA connection, URL validation, download, image checks and streaming Update lifecycle.
- OTA priority and output-safe behavior.
- Timeout/retry, progress/result, cancellation, finalization, failure recovery and restart.
- App OTA command order, expected BLE disconnect, reconnect/P1 synchronization and result delivery.
- URL allowlist, redirect blocking and HTTP/length/size/image validation.
- Firebase metadata shape: firmware version + URL only; no custom checksum/signature field without explicit approval.

## Required authorization and audit

Change protected OTA only for a demonstrated defect after discussion and explicit user authorization. Before editing:
1. Read this file, OTA_REGRESSION_MEMORY.md and the exact current Firmware/App OTA source and related tests in full.
2. Identify the symptom, diagnostic stage, available logs and reproduction. LED colors alone do not prove an HTTP/TLS error code.
3. State the scope, safety conditions and rollback/recovery strategy. Test one variable at a time where practical.
4. Audit Local OTA, Online OTA, single-radio handoff, safe outputs, timeouts/retries, image/download checks, Update finalization, restart/recovery, BLE reconnect/P1 and result presentation.
5. Update relevant source-contract tests and canonical memory. Static assertions do not prove a successful physical OTA.

## Current Firmware baseline pointer

- Active editable source: firmware/sketches/JEXFYZ-V7.3/JEXFYZ-V7.3.ino, FW_VERSION="V7.3", source blob b891086129888ad79d7c510271dcca1c2c675187 (source provenance only; not BIN identity).
- V7.2 introduced Lock Voltage and Touch progression; V7.3 retains both and changes only the Peltier average-duty soft-start envelope. OTA state machines, radio handoff, URL validation, TLS choice, download checks, Update lifecycle, result/recovery and App disconnect/reconnect flow remain unchanged. The previous V7.1 owner-reported compile/Online OTA is historical and does not establish V7.3 compilation or field OTA behavior.
- Build #124 is App-only CI evidence; it does not validate Firmware compilation or field OTA behavior.
- Current Firmware's Online OTA path uses cloudClient.setInsecure(). TLS transport is encrypted, but server certificate identity is not authenticated. The CA certificate and OTA-only NTP/TIME_SYNCING gate are absent. Do not silently restore that path or conceal the security trade-off.
- Allowlisted raw URL prefix remains https://raw.githubusercontent.com/TenzoNkz/JEXFYZ-Firmware/. Preserve redirect blocking, HTTP status/length, download-size and ESP image-magic (0xE9) checks.
- Preserve OTA-safe output sequence, streaming Update lifecycle, failure recovery and restart semantics. Check current source before making any statement about exact LED signaling or stage timing.

## 2026-11-29 static OTA security review — no behavior change

The active V7.2 source was reviewed at blob `842e2a3952739001b232a3d9e327c592ff9a6b5a`. This is a documentation finding only; the OTA contract remains protected/frozen and no Firmware source, BIN, Firebase metadata, OTA run or device operation was changed.

- Local SoftAP uses a fixed passphrase stored in the Firmware sketch. The `/` and `/update` HTTP handlers do not show a separate per-request authentication check; access relies on the shared AP credential. The current Flutter source-contract test also pins that credential literal. Do not repeat the literal in additional documentation or logs.
- Local upload validates filename suffix, size/free space, ESP image magic, byte count and `Update.end(true)`; Online OTA validates the allowlisted raw URL, redirect policy, HTTP status, Content-Length/size, stream and image magic before `Update.end()`. Neither handler contains an application-level signed manifest or cryptographic digest/publisher check.
- Online OTA still uses `cloudClient.setInsecure()`: transport encryption does not authenticate the server certificate.
- ESP32-C3 Secure Boot V2 may enforce image signatures during OTA finalization when enabled and correctly provisioned, but no device eFuse/bootloader security report or signed Firmware artifact evidence is available in this repository checkpoint. Secure Boot and Flash Encryption state must be recorded as **UNVERIFIED**, not presumed enabled or disabled. The ESP-IDF OTA API documents signature validation as conditional on Secure Boot configuration. <https://docs.espressif.com/projects/esp-idf/en/stable/esp32c3/api-reference/system/ota.html>
- Online version validation is syntactic plus exact-version equality; a semantic version ordering/anti-rollback policy is not present in the visible handler. Local OTA has no sketch-level version ordering check. Actual hardware anti-rollback/eFuse configuration is unknown.
- Boot SoftAP's hard-limit timer is based on `bootApStartedAt` set when the AP starts, not a reset timestamp on first client interaction. This differs from the earlier “after interaction” wording in the technical reference; clarify before any authorized OTA change.

**Disposition:** retain this record as an open security/availability risk. No OTA changes are authorized by this note. A future fix requires a separate explicit owner scope, exact logs/reproduction where relevant, device Secure Boot/eFuse evidence, a signing/verification and anti-rollback design, per-device local-update authorization, plus full rollback, recovery, single-radio and thermal-safe validation. Do not treat URL allowlisting or ESP image magic as firmware authenticity.

## App-side contract

- Established command order: OTAENTER → SSID → PASS → URL → VERSION → CLOUDOTA.
- Arm expected OTA disconnect/recovery before CLOUDOTA.
- TIMEOUT/DISCONNECTED acknowledgment is ambiguous, not proof of command rejection. Preserve recovery state and await reconnect/update result; roll back only on a definite rejection while BLE remains connected.
- After reconnect, require normal P1 session synchronization before surfacing the one-shot OTA result.
- User-facing result/cause copy must be localized and must not expose raw protocol tokens.
- The physical OTA, restart, BLE recovery and installed-version result are separate gates from code review or App CI.

## Release/operation boundaries

- Firmware functional changes require a version bump and matching filename; exactly one active versioned .ino.
- The owner compiles Firmware separately. Do not compile, generate or publish BIN, change Firebase metadata, perform physical OTA, flash hardware, operate devices, or run App Build unless each is separately authorized.
- App Build does not authorize Firmware operations. Eksekusi Code! does not authorize App Build; both scopes remain separate.
