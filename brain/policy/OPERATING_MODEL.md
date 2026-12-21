# JE Cooler X — Operating Model

Parent Brain separates three roles. Their counters and task slots are independent.

1. Diskusi! — requirements, legacy audit, design decisions, durable memory and complete task preparation. It does not modify App/Firmware implementation source, App-owned tests or source CI workflows.
2. Eksekusi Code Full! — consumes one live READY CODE_WORK_PACKAGE; implements only exact authorized source/test paths and repairs its source-validation workflow.
3. Eksekusi Build App! — consumes the linked READY BUILD_APP_TASK; runs only the authorized non-publishing Debug validation/build path and verifies the exact artifact.

Ordinary owner messages are internally compiled using the canonical Parent Master Prompt Standard; compilation does not change role or expand write authorization.

For this Parent package, the executor continues the existing BRAIN-JE-LOGOS-UNBLOCK-002 work order. It does not start a fresh package or repeat consumed commits/runs. Only exact allowlisted files are changed. Current task readiness is established from same-SHA live workflow evidence and a committed task record; a workflow skip/cancel is not accepted.

## Application boundary

Native Kotlin source is a successor implementation. Legacy Flutter remains read-only reference. Production signer, official package cutover, firmware, physical safety, BLE-device operation and OTA remain separate authority domains.

 
## DEC-BRAIN-031 — repository-scoped JE Cooler X Agent

JE-Cooler-X-NewRepo has one independent local Agent conversation with its own `AI_AGENT_MASTER_PROMPT.md`, `AI_AGENT_SESSION_STATE.md` and monotonic owner-message counter. Diskusi, Code Full and Build App are internal modes in this one repository-bound chat; do not create role-specific Agent subchats or emulate legacy JEXFYZ or any other repository. The Agent may operate only on this successor's local tasks and authority. Parent delegation requires one exact live READY Parent package naming this repository and the precise task/phase/path/operation/gates.

Preserve Kotlin/Compose source authority, app ID and P1 trust. Official-App identity authorization remains NOT IMPLEMENTED and fail-closed; no BLE/device control, signing, Release, history import or physical activity is implied. Initial state is CHAT_CREATED=false / SESSION_STATUS=NOT STARTED / PROMPT_COUNTER=0 / ACTIVE_MODE=NONE; this adoption does not create the chat. The Agent counter is monotonic, uncapped at 10 and subject to platform limits. ChatGPT's three separate Child chats and starters remain unchanged, with the role-specific counters of DEC-BRAIN-032: `Diskusi!` 10 owner messages, `Eksekusi Code Full!` 5 and `Eksekusi Build App!` 5. DEC-BRAIN-030's global Agent topology is superseded; its counter and cross-surface continuity remain.

## DEC-BRAIN-032 — role-specific ChatGPT prompt budgets

| ChatGPT conversation role | Maximum | Lifecycle |
|---|---:|---|
| `Diskusi!` | 10 | 1–7 NORMAL; 8 WARNING; 9 TRANSFER REQUIRED; 10 LIMIT REACHED / close |
| `Eksekusi Code Full!` | 5 | 1–3 NORMAL; 4 WARNING / complete handoff; 5 LIMIT REACHED / close |
| `Eksekusi Build App!` | 5 | 1–3 NORMAL; 4 WARNING / complete handoff; 5 LIMIT REACHED / close |

Each conversation keeps its own counter; adoption never resets, truncates or borrows one. Execution starters are 1/5 with 4/5 WARNING and 5/5 LIMIT REACHED. The local Agent counter remains monotonic and uncapped.
