# Repository Load Manifest

Before execution, read:

- AGENTS.md
- brain/policy/MASTER_POLICY.md
- brain/policy/OPERATING_MODEL.md
- brain/policy/CHAT_RULES.md
- brain/operations/CHAT_TRANSFER_PROMPTS.md
- brain/memory/MEMORY_INDEX.md
- brain/memory/PROJECT_STATE.md
- brain/memory/HANDOVER.md
- docs/product/APP_SPECIFICATION.md
- docs/architecture/APP_ARCHITECTURE.md
- docs/validation/APP_VALIDATION_PLAN.md

For implementation, read all exact files in the active Parent package allowlist and their relevant callers/tests. Re-fetch main HEAD and complete recursive tree before writing. Re-fetch each target blob and inspect the complete diff. After each commit, read back every changed blob and re-run the relevant checks on that exact SHA.

Legacy JE source is a read-only reference. Use it only to derive app behavior; never modify it under this package.


## DEC-BRAIN-031 — local Agent loading

Load `brain/operations/AI_AGENT_MASTER_PROMPT.md` and `AI_AGENT_SESSION_STATE.md` together with local policies, status/checkpoint, task packets, complete source/caller/test/configuration/workflow/evidence scope. The Agent is bound only to JE-Cooler-X-NewRepo. Diskusi, Code Full and Build App are internal local modes, not separate Agent chats. Parent delegation is exact READY Parent package only. ChatGPT's three Child conversations remain separate.
