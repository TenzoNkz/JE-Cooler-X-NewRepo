---
name: documentation-memory-governance
description: Use for repository Markdown audits, Master Prompt maintenance, checkpoint/handover updates, source-of-truth mapping, changelog/build-ledger hygiene, link checks, and durable project-memory work.
---

# Documentation and Memory Governance

## Objective
Keep project memory concise, traceable and internally consistent without destroying forensic history.

## Authority model
- MASTER_PROMPT.md is the single full operating ruleset.
- CHAT_RULES.md is only a compatibility pointer.
- CHAT_TRANSFER_PROMPTS.md contains exactly three copy-ready LOAD + CONTINUE prompts, one for each dedicated workspace: Diskusi, Eksekusi Code and Eksekusi Build App. Eksekusi Code Full and Eksekusi Full are legacy aliases only.
- CHAT_TRANSFER.md is one bounded active checkpoint, not a transcript. Routine loading reads only the explicit active markers; older content is preserved in archive and is opened only for targeted forensic research.
- PROJECT_STATE.md is current-only truth; HANDOVER.md is the immediate next action.
- Subject notes own durable App/Firmware/design/security contracts.
- BUILD_NOTES.md is the current release procedure; APP_BUILD_REPORT.md is append-only build evidence.
- CHANGELOG.md is dated history. archive/*.md is immutable forensic evidence.

## Shared project memory
- Treat the canonical repository on `main` as the single durable project brain for Diskusi, Eksekusi Code and Eksekusi Build App; chat transcripts are not shared.
- At each workspace start, load `00_WORK_STATUS.md`, `MASTER_PROMPT.md`, the bounded active `CHAT_TRANSFER.md` checkpoint, `MEMORY_INDEX.md`, `PROJECT_STATE.md` and `HANDOVER.md` before relying on prior context.
- Save durable decisions, scopes, findings, validation/build evidence, failures, risks, blockers and next actions in the canonical file for their role. Re-read and verify the repository write before handoff.
- Never treat private transcript or assistant model memory as project truth. Do not store raw transcript dumps, credentials, signing keys or unrelated sensitive data.
- Serialize writes to shared `main`; re-fetch HEAD and target blob SHAs before every mutation.

## Procedure
1. Load live tree and classify each Markdown file by role and authority.
2. Find contradictory current-status claims, duplicated rules, stale release numbers and obsolete next actions.
3. Check relative links and path references in Markdown, source, tests and workflows before moving/deleting anything.
4. Replace duplicated prose with links to one canonical source. Do not create a second document for an existing topic without a clear ownership reason.
5. Keep current-state notes concise. Put attempt-by-attempt details in the correct ledger.
6. Preserve user decisions, failure evidence, uncertainty and historical chronology. Label USER-REPORTED, VERIFIED CI, NOT RUN, HYPOTHESIS and NOT RELEASED accurately.
7. Update MEMORY_INDEX.md whenever files or roles change.
8. After each substantive milestone, update the bounded active checkpoint in CHAT_TRANSFER.md and the relevant canonical note. Keep historical checkpoint material in archive; do not append it to the routine load path. Verify written content, commit, final HEAD and recursive tree before saying saved.

## Guardrails
Do not edit archive/*.md. Do not delete APP_BUILD_REPORT.md or CHANGELOG.md for size reasons. Diskusi allows documentation/memory changes only, not source/config/workflow mutation. Avoid empty commits.
