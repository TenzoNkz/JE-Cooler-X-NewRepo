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

Preserve Kotlin/Compose source authority, app ID and P1 trust. Official-App identity authorization remains NOT IMPLEMENTED and fail-closed; no BLE/device control, signing, Release, history import or physical activity is implied. Initial state is CHAT_CREATED=false / SESSION_STATUS=NOT STARTED / PROMPT_COUNTER=0 / ACTIVE_MODE=NONE; this adoption does not create the chat. The Agent counter is monotonic, uncapped at 10 and subject to platform limits. ChatGPT's three separate Child chats/starters and maximum-10 counters remain unchanged. DEC-BRAIN-030's global Agent topology is superseded; its counter and cross-surface continuity remain.
