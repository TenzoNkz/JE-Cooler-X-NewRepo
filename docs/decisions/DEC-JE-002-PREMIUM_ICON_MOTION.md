# DEC-JE-002 — premium icon and motion upgrade, planned before it is built

- Date: 2026-12-23 (Asia/Jakarta).
- Status: OWNER-REQUESTED, PLANNED — the owner asked at PROMPT 50 whether the icon
  work can be pushed further toward the craft of a professional designer. This
  record plans it and authorises nothing yet.
- Scope: `app/lib/jex_motion.dart` (new), `app/lib/jex_icon_geometry.dart`,
  `app/lib/jex_icon_spec.dart`, `app/lib/jex_animated_icon.dart`,
  `app/lib/jex_animated_glyph.dart`, `app/test/*` and `docs/design/*` in
  `TenzoNkz/JE-Cooler-X-NewRepo`.

## Decision

1. The upgrade is specified, measured and gated before any source is written:
   `docs/records/UI_ICON_PREMIUM_AUDIT_2026-12-23.md` states the current numbers and
   twelve gaps, and `docs/design/ICON_MOTION_PREMIUM_SPEC.md` turns "premium" into
   thresholds that a test can fail.
2. The decisive gap is not decoration. Motion here has no physics (zero springs, one
   linear loop, five cubic tweens), layers inside a glyph never stagger, breath moves
   under 15 % of the fill only, and the adaptive spin drifts at 16.7 °/s where a
   scanning cue needs 120–240 °/s. Four single-frame goldens cannot catch any of it.
3. Execution runs as six phases P1–P6 through `PARENT_EKSEKUSI`, one commit series and
   one full gate per phase, per READY package `BRAIN-JE-ICON-PREMIUM-004`.
4. Presentation only. No BLE/P1, telemetry, RGB protocol, LED gating, thermal or
   voltage semantics, localization key, 320 dp layout or 48 dp touch target changes.
5. The existing protections are frozen: ink band per glyph, rendered contrast ≥ 3:1,
   symmetry recall, the four-way voltage state distinction, the no-blur rule inside a
   glyph, and Reduce Motion.
6. A phase that fails its gate does not advance, and no phase may trade a measured
   threshold away to look nicer.

## Why

The owner's words were "lumayan" and "benar-benar premium". Those are taste words
until they are measured. The audit found the surface is correct but static in the
places a designer looks first: weight, staging and proof. Fixing the physics and the
staging, then proving them with phase sheets and a paint budget, is what closes the
distance; adding more effects would not.

## Boundaries

- No App source, test or golden is modified by this decision record; it is planning.
- Release stays owner-triggered, and any release publishes rather than drafts
  (DEC-BRAIN-041).
- Firmware, hardware, flashing, energized loads and physical-safety verification are
  untouched by any phase of this work.
