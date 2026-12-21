# JE Cooler X — Operating Model

Parent Brain separates three roles. Their counters and task slots are independent.

1. Diskusi! — requirements, legacy audit, design decisions, durable memory and complete task preparation. It does not modify App/Firmware implementation source, App-owned tests or source CI workflows.
2. Eksekusi Code Full! — consumes one live READY CODE_WORK_PACKAGE; implements only exact authorized source/test paths and repairs its source-validation workflow.
3. Eksekusi Build App! — consumes the linked READY BUILD_APP_TASK; runs only the authorized non-publishing Debug validation/build path and verifies the exact artifact.

Ordinary owner messages are internally compiled using the canonical Parent Master Prompt Standard; compilation does not change role or expand write authorization.

For this Parent package, the executor continues the existing BRAIN-JE-LOGOS-UNBLOCK-002 work order. It does not start a fresh package or repeat consumed commits/runs. Only exact allowlisted files are changed. Current task readiness is established from same-SHA live workflow evidence and a committed task record; a workflow skip/cancel is not accepted.

## Application boundary

Native Kotlin source is a successor implementation. Legacy Flutter remains read-only reference. Production signer, official package cutover, firmware, physical safety, BLE-device operation and OTA remain separate authority domains.
