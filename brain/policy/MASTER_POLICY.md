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

 
## DEC-BRAIN-031 — repository-scoped JE Cooler X Agent

JE-Cooler-X-NewRepo has one independent local Agent conversation with its own `AI_AGENT_MASTER_PROMPT.md`, `AI_AGENT_SESSION_STATE.md` and monotonic owner-message counter. Diskusi, Code Full and Build App are internal modes in this one repository-bound chat; do not create role-specific Agent subchats or emulate legacy JEXFYZ or any other repository. The Agent may operate only on this successor's local tasks and authority. Parent delegation requires one exact live READY Parent package naming this repository and the precise task/phase/path/operation/gates.

Preserve Kotlin/Compose source authority, app ID and P1 trust. Official-App identity authorization remains NOT IMPLEMENTED and fail-closed; no BLE/device control, signing, Release, history import or physical activity is implied. Initial state is CHAT_CREATED=false / SESSION_STATUS=NOT STARTED / PROMPT_COUNTER=0 / ACTIVE_MODE=NONE; this adoption does not create the chat. The Agent counter is monotonic, uncapped at 10 and subject to platform limits. ChatGPT's three separate Child chats and starters remain unchanged, with the role-specific counters of DEC-BRAIN-032: `Diskusi!` 10 owner messages, `Eksekusi Code Full!` 5 and `Eksekusi Build App!` 5. DEC-BRAIN-030's global Agent topology is superseded; its counter and cross-surface continuity remain.

## DEC-BRAIN-032 — role-specific ChatGPT prompt budgets

| ChatGPT conversation role | Maximum | Lifecycle |
|---|---:|---|
| `Diskusi!` | 10 | 1–7 NORMAL; 8 WARNING; 9 TRANSFER REQUIRED; 10 LIMIT REACHED / close |
| `Eksekusi Code Full!` | 5 | 1–3 NORMAL; 4 WARNING / complete handoff; 5 LIMIT REACHED / close |
| `Eksekusi Build App!` | 5 | 1–3 NORMAL; 4 WARNING / complete handoff; 5 LIMIT REACHED / close |

Adoption changes only the ChatGPT prompt budget. It does not weaken the JE Cooler X official-App identity boundary (NOT IMPLEMENTED / fail-closed), P1 trust, BLE/device, signing/Release, Firmware or physical-safety controls, and it does not change any task slot, repair envelope or consumed trigger. Counters are never reset, truncated or borrowed; the local Agent counter stays uncapped.
