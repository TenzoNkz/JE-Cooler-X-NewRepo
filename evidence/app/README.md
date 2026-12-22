# App evidence

Each row cites a workflow run on this repository. Artifact identity, size, hash and round-trip checks live in the run itself; nothing here is inferred.

| Date | Workflow | Source SHA | Result | Run |
|---|---|---|---|---|
| 2026-12-22 | Dashboard type and depth pass | `9e6bbc0` | goldens regenerated, analyzer clean, 115 Flutter + 59 repository tests | local | 
| 2026-12-22 | Release `v1.2.0` published (public) | `e88fa8f` / `v1.2.0` | success — 6 assets, anonymous download verified, all SHA-256 OK | 51031106693 |
| 2026-12-22 | Release (owner-triggered, draft) | `e88fa8f` / `v1.2.0` | success — signed AAB, 3 split APKs, universal APK, SHA256SUMS; draft | 51031106693 |
| 2026-12-22 | Non-publishing Debug APK | `e88fa8f` | success | 51030970065 |
| 2026-12-22 | Non-publishing Debug APK | `676dcba` | success (build, artifact identity, upload, round-trip) | 51027588358 |
| 2026-12-22 | Android Source Validation | `676dcba` | success | 51027109048 |
| 2026-12-22 | Documentation Validation | `676dcba` | success | 51027109266 |
| 2026-12-22 | Non-publishing Debug APK | `b78ec91` | success | 51022139506 |
| 2026-12-22 | Android Source Validation | `b78ec91` | success | 51021689724 |
| 2026-12-22 | Documentation Validation | `0de55e1` | success | — |
| 2026-12-22 | Documentation Validation | `5fb7820` | success | — |
| 2026-12-22 | Documentation Validation | `5d2373d` | success | — |

Debug only. No Release, signing, store publication or artifact was produced by this record.
