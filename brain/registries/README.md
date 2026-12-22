# Local registry pointers

Brain-Memory owns the global registries: decisions, project profiles, adoption matrix and shared findings. This repository keeps local indexes and pointers only, never duplicate global copies.

| Local path | Purpose |
|---|---|
| `decisions/` | Pointer to Parent decision log plus this repository's own `docs/decisions/` records |
| `projects/` | Pointer to the Parent project profile for this repository |
| `bugs/`, `problems/`, `discoveries/` | Local findings that are not yet reusable upward |
| `standards/` | Pointer to Parent standards adopted here |
| `templates/` | Local task and report templates |
| `tools/` | Local tool notes |

Reusable findings travel upward per `brain/operations/SYNC_PROTOCOL.md` with an exact source SHA.
