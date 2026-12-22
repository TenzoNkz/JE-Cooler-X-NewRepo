# Repository execution guidance

Read this file and the complete recursive tree before any change. The authoritative cross-repository work order is Parent Brain BRAIN-JE-LOGOS-UNBLOCK-002; its current scope is exact-path only. Load brain/maps/REPOSITORY_LOAD_MANIFEST.md, brain/policy/MASTER_POLICY.md, brain/policy/OPERATING_MODEL.md, brain/policy/CHAT_RULES.md, brain/operations/CHAT_TRANSFER_PROMPTS.md and the app specifications before editing.

The legacy Flutter repository TenzoNkz/JEXFYZ-App is read-only behavior authority for this successor task. Do not write to legacy JE App/Firmware, signing material, secrets, production build/release paths, hardware or physical records.

Preserve application ID com.horizontalzzz.jexfyz and Debug suffix .debug. Preserve P1 protocol trust: DeviceAuthorization stays fail-closed and official-App identity authorization stays NOT IMPLEMENTED until a separately approved Firmware/backend enrollment and signature design exists. Firmware telemetry remains authoritative; do not fabricate device readings.

Android workflows must initialize Git SHA-256 before checkout using the three exact GIT_CONFIG_* variables, validate the exact SHA/object format, pin Actions by full commit SHA and keep least-privilege permissions. A skipped/cancelled instrumentation run is not a pass. Repair ordinary in-scope CI failures autonomously and rerun validation on the corrected commit.

No production signing/Release, AAB/store publication, firmware compile/flash, OTA, BLE device session, USB/serial/GPIO, energized load or physical test is authorized by this repository package. The non-publishing Debug workflow remains gated on successful exact-SHA source/docs evidence and a live READY task packet.

Canonical Parent Master Prompt Standard: https://github.com/TenzoNkz/Brain-Memory/blob/b5aa9cf2408fe07f9c8557e818c8761a66bf2b2b/brain/operations/MASTER_PROMPT_STANDARD.md
Parent policy authority: TenzoNkz/Brain-Memory/main, decisions DEC-BRAIN-026 / DEC-BRAIN-027.

 
## DEC-BRAIN-031 — repository-scoped JE Cooler X Agent

JE-Cooler-X-NewRepo has one independent local Agent conversation with its own `AI_AGENT_MASTER_PROMPT.md`, `AI_AGENT_SESSION_STATE.md` and monotonic owner-message counter. Diskusi, Code Full and Build App are internal modes in this one repository-bound chat; do not create role-specific Agent subchats or emulate legacy JEXFYZ or any other repository. The Agent may operate only on this successor's local tasks and authority. Parent delegation requires one exact live READY Parent package naming this repository and the precise task/phase/path/operation/gates.

Preserve the ported predecessor Flutter source authority (DEC-BRAIN-037), app ID and P1 trust. Official-App identity authorization remains NOT IMPLEMENTED and fail-closed; no BLE/device control, signing, Release, history import or physical activity is implied. Initial state is CHAT_CREATED=false / SESSION_STATUS=NOT STARTED / PROMPT_COUNTER=0 / ACTIVE_MODE=NONE; this adoption does not create the chat. The Agent counter is monotonic, uncapped at 10 and subject to platform limits. ChatGPT's three separate Child chats and starters remain unchanged, with the role-specific counters of DEC-BRAIN-032: `Diskusi!` 10 owner messages, `Eksekusi Code Full!` 5 and `Eksekusi Build App!` 5. DEC-BRAIN-030's global Agent topology is superseded; its counter and cross-surface continuity remain.

## DEC-BRAIN-032 — role-specific ChatGPT prompt budgets

| ChatGPT conversation role | Maximum | Lifecycle |
|---|---:|---|
| `Diskusi!` | 10 | 1–7 NORMAL; 8 WARNING; 9 TRANSFER REQUIRED; 10 LIMIT REACHED / close |
| `Eksekusi Code Full!` | 5 | 1–3 NORMAL; 4 WARNING / complete handoff; 5 LIMIT REACHED / close |
| `Eksekusi Build App!` | 5 | 1–3 NORMAL; 4 WARNING / complete handoff; 5 LIMIT REACHED / close |

Counters are independent per conversation and never reset, truncated or borrowed on adoption. An execution conversation verified below 5 keeps that count under the `n/5` denominator; one at or above 5 closes at the next safe response with a complete handoff. The local Agent counter stays monotonic and uncapped. Only the ChatGPT prompt budget changes; JE Cooler X product authority, app identity, P1 trust, security, Release, Firmware and physical-safety controls are unchanged.
