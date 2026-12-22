# Canonical skills

`.agents/skills/<slug>/SKILL.md` is canonical. `.github/skills/` mirrors these bytes exactly and `tests/repository/test_skill_mirror.py` fails if the two trees diverge.

The skill set was copied from `TenzoNkz/JEXFYZ-App` commit `40a9fa2a` because the two repositories serve the same product and the same working methods apply. Provenance for the copied reference documents those skills cite is in `docs/records/LEGACY_REFERENCE_SET.md`.

Precedence: this repository's own `AGENTS.md`, policy and approved contracts govern. Where a skill describes a legacy Kotlin path or a legacy document that was deliberately not copied, the successor implementation wins and the skill stays advisory.

One inherited file was corrected: `repository-hygiene/SKILL.md` shipped without YAML frontmatter, so skill loaders could not discover it. The header was added here and the mirror updated; every other file is byte-identical to the legacy copy.

A reference in a skill never expands a file allowlist or grants authority.
