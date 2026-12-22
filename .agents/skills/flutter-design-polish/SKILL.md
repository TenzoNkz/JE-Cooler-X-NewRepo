---
name: flutter-design-polish
description: Use to audit and refine JE Cooler Flutter screens for visual craft, hierarchy, responsive behavior and accessibility without violating approved product or device-state contracts.
---

# Flutter Design Polish — JE Cooler

## Purpose and authority

Use this workflow for a scoped Flutter UI critique, visual refinement, polish pass or anti-AI-slop review. It adapts the audit-first approach of Unslop (Damir Sokolovsky, CC BY 4.0) and selected Flutter design-review practices from ChunkyTofu Flutter Skills (MIT). This is a JE Cooler-specific workflow, not a generic redesign prompt.

Follow this authority order:
1. The owner's current request and supplied visual evidence.
2. The applicable approved screen contract in DESIGN_NOTES.md.
3. Live Flutter source, shared widgets, ThemeData, assets and current behavior.
4. PRODUCT_DESIGN_CONSTITUTION.md and VISUAL_QUALITY_GATE.md.
5. The existing product-design-and-visual-quality, flutter-app-engineering and flutter-quality-and-regression skills.
6. External design conventions or personal aesthetic preference.

When a generic recommendation conflicts with a JE Cooler contract, the JE Cooler contract wins. Stop and return a real conflict to Diskusi; do not silently reinterpret it.

## Design character and invariants

Use the owner's established direction **Quiet Luxury / Precision Instrument** as a quality lens, not permission to invent a new brand. The product should read as precise, legible, calm, coherent, trustworthy and purposeful. The current Home screen is the primary visual reference for shared visual language; each screen's own approved composition and density remain authoritative.

Preserve, where applicable:
- Existing brand, approved imagery, icon family, typography and semantic theme roles.
- The designated 360-dp master canvas and approved DPI compensation formula. Do not add a second transform or replace this contract with generic breakpoints.
- 350-dp and 420-dp behavior for affected surfaces; these are test viewports, not universal device classes.
- English/Indonesian localization, Light/Dark themes, insets and real long translations.
- Existing 40–42-dp compact Connection controls; never reduce them. New/materially changed controls aim for at least 48 × 48 dp.
- Screen-reader semantics, focus behavior, contrast, non-color state cues and supported text scaling.
- BLE/P1 gating, authoritative telemetry, disconnected/unknown states, safe-output restrictions, persistence schemas and native Floating Monitor renderer boundaries.

## Audit before proposing edits

1. Confirm the exact screen, user-visible problem and authorized paths. Do not expand a one-value alignment or copy correction into a redesign.
2. Read the relevant DESIGN_NOTES.md section, Constitution and Visual Quality Gate. Inspect the screen, callers, shared components, theme roles, assets and state/data owner.
3. Inspect actual rendered output when an authorized emulator/device and matching build are already available. Record source SHA, logical viewport, pixel dimensions/density, locale, theme, text scale and device state. A mockup or code inspection is not a screenshot.
4. Write concrete findings. Each names the widget/region, observed defect, user impact and evidence. Distinguish verified defects from hypotheses and taste.
5. Define the smallest useful treatment. For a material visual decision compare viable alternatives and record effects on hierarchy, density, accessibility, localization and maintainability. Keep trivial fixes proportionate.
6. If the screen already meets its contract, say so. Offer only a few specific refinements; do not change a good screen merely to create activity.

## Anti-AI-slop review

Reject or justify rather than blindly add:
- Repeated cards, nested surfaces, dividers, pills, badges or redundant headings without a grouping/action purpose.
- Decorative gradients, glow, glass, blur, shadows, arbitrary radii or oversized rounded containers without product function.
- Mixed icon families, emoji-as-icons, random typography, ungrounded palette values or per-page copies of shared tokens.
- All-caps micro-labels, inflated copy, vague "AI-powered"/"magic" language or duplicated status labels.
- Fake charts, dummy telemetry presented as real, simulated activity, fabricated connection state or invented metrics.
- Perpetual animation, motion without state meaning or feedback that outlives its state.
- Generic dashboard templates that ignore the JE Cooler visual language, or a wholesale redesign for a narrow request.
- Text/touch-target shrinking used to force content into a fixed space.
- Generated images, HTML mockups, widget goldens or source assertions presented as proof of real Android rendering.

A visual effect is not automatically forbidden. Retain it only when its semantic purpose, consistency, accessibility and effect are demonstrated.

## Targeted refinement sequence

Apply only passes justified by the audit:
1. Task and information hierarchy.
2. Layout, alignment, spacing and existing width/canvas contract.
3. Copy, localization and real-content wrapping.
4. Typography roles and contrast.
5. Semantic color and truthful state presentation.
6. Existing icon/control family, touch geometry and accessibility semantics.
7. Surface treatment and borders.
8. Purposeful, interruptible motion and feedback.
9. Final regression and evidence review.

Reuse existing tokens and shared widgets. Do not create a parallel design system, add design/animation/icon dependencies or change persistence, BLE, Firmware or native service behavior under a visual-only task.

## Acceptance and reporting

Apply the relevant Visual Quality Gate subset: 350/420-dp cases for designated canvas surfaces; narrowest supported width and constrained height where relevant; EN/ID longest strings; Light/Dark; connected/disconnected/unknown/loading/locked/error states; supported enlarged text; semantics, focus, contrast and touch bounds.

Keep evidence classes separate:
- STATIC SOURCE CHECK: source/layout inspection only.
- TESTED: named widget/golden/test command actually ran.
- SCREENSHOT REVIEWED: actual rendered screenshot inspected with source/config identity.
- DEVICE VERIFIED: actual Android device/OEM evidence exists.
- VISUAL NOT VERIFIED: relevant real-render evidence is unavailable.

Return exactly one visual outcome: VISUAL PASS, VISUAL PASS WITH ACCEPTED LIMITS, VISUAL REJECT or VISUAL NOT VERIFIED. A passing test, analyzer, build or generated mockup is never a visual pass. Independent review is claimed only when a distinct reviewer/subagent actually inspected the same evidence; label self-review accurately.

## Stop conditions

Seek Diskusi scope/authorization when a change touches BLE/P1 protocol/ownership, authoritative telemetry, Firmware safety, OTA, authentication, persisted schema/migration, app identity, native Floating Monitor geometry/lifecycle, dependencies or release/build behavior outside the active WP. Do not perform emulator/device actions merely because this skill describes them; the active command and checkpoint control permissions.

## Execution ownership

This skill defines review method, not authorization. Approved Flutter App implementation source and App-owned implementation tests, Firmware `.ino` source/Firmware tests and explicitly assigned repository Code/tooling are owned by `Eksekusi Code Full!` through `CODE_WORK_PACKAGE`. After successful exact-SHA Code Full closeout, Code Full issues the dependent `BUILD_APP_TASK`; `Eksekusi Build App!` owns actual formatter/analyzer/tests/Android build/QC/artifacts and only minimum App-only repairs explicitly marked repair-allowed in that task. Diskusi may review and plan but does not edit App/Firmware implementation source or App-owned implementation/verification tests. Preserve all JE-specific visual, localization, telemetry, BLE/P1, lifecycle and safety contracts.
