# Repository Upgrade Plan

Authority: `docs/architecture/REPOSITORY_ARCHITECTURE_STANDARD.md` and live Parent `main`.

## Closed — 2026-12-22

| Gap | Resolution |
|---|---|
| `.agents/skills/` and `.github/skills/` absent | 18 skills copied from the legacy repository, mirror byte-identical, enforced by a test |
| Ten `docs/` categories absent | Created with category indexes; `docs/decisions/` carries `DEC-JE-001` |
| `evidence/` absent | Created with local, run-cited app evidence; no legacy build record copied |
| `hardware/` absent | Created with the seven category indexes and an explicit no-invented-values rule |
| `brain/integration/`, `brain/registries/` absent | Created as Parent pointers, not global copies |
| Six governance records absent | `SYNC_PROTOCOL`, `CHANGELOG`, `REPOSITORY_GUIDE`, `REPOSITORY_LAYOUT_PROFILE`, `REPOSITORY_UPGRADE_PLAN`, `PARENT_BRAIN` written |
| Device contract absent from the repository | `firmware/sketches/JEXFYZ-V7.3/` plus `DEC-JE-001` |
| Debug workflow retries too weakly for Maven rate limiting | Gradle repository retries plus a bounded three-attempt step retry, both contract-tested |
| Home voltage accent was a single blue | Rail accents restored to 5 V red, 9 V green, 12 V blue |
| `__pycache__` was tracked | Untracked, gitignored and rejected by the inventory check |

## Open

| Gap | Why it matters | Next action |
|---|---|---|
| No hardware record exists | Pinout, power and thermal facts cannot be inferred | Transfer only verified records with an evidence class, or leave the tree empty |
| Skills cite documents this repository does not carry | `APP_NOTES.md` and `BUILD_NOTES.md` are legacy-only | Treat the skill text as advisory; this repository's own contracts govern |
| Release, signing and store publication | Separate owner gates | No action without explicit owner authorization |
| Firmware compile, flash and bench acceptance | Separate owner and hardware gates | No action; the sketch is read-only reference |

## Rules for the next upgrade

- Re-fetch live Parent `main` before adopting a standard revision.
- Keep Parent and Child payloads distinct; this repository never copies Parent indexes into product paths.
- Every structural change updates `brain/maps/REPOSITORY_LOAD_MANIFEST.md` and the tracked-file inventory in the same commit.
