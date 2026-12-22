# Repository Layout Profile

Profile ID: TENZO-THREE-BODY-01
Authority: docs/architecture/REPOSITORY_ARCHITECTURE_STANDARD.md

| Order | Canonical root path | Purpose |
|---:|---|---|
| 1 | .agents/ | Canonical skills |
| 2 | .github/ | Workflows and skill mirrors |
| 3 | archive/ | Immutable history |
| 4 | app/ | Child Flutter package; Parent index |
| 5 | brain/ | Governance and durable memory |
| 6 | docs/ | Specifications and procedures |
| 7 | evidence/ | Execution and validation provenance |
| 8 | firmware/ | Child sketch; Parent index |
| 9 | hardware/ | Child records; Parent index |
| 10 | scripts/ | Maintainer tools |
| 11 | tests/ | Repository, firmware-host and integration tests |

Parent and Child product payloads remain distinct. Child Build App is repository read-only.
