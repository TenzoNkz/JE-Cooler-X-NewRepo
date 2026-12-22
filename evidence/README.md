# Evidence

Evidence in this repository is local truth: it records what actually ran against an exact source SHA. Nothing here is inherited from the legacy repository, and no legacy build record is copied in.

| Directory | Holds |
|---|---|
| `app/` | App build, validation and audit evidence for this repository |
| `firmware/` | Firmware-side regression memory and analysis; no compile or flash claim without a real run |
| `hardware/` | Hardware measurement evidence; empty until a verified record exists |
| `repository/` | Repository-level validation evidence |

A skipped, failed or unavailable gate is never recorded as a pass.
