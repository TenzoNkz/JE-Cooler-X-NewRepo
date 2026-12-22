---
name: flutter-golden-qa
description: Use to design deterministic Flutter widget golden tests, review visual diffs and manage approved baselines without treating goldens as Android screenshot evidence.
---

# Flutter Golden QA — Deterministic Widget Visual Tests

## Purpose and dependency policy

Use this workflow for an explicitly scoped Flutter widget-level visual-regression task. Start with Flutter's built-in golden support (for example, matchesGoldenFile) and existing project test helpers. Alchemist is an optional evaluated framework, not an installed dependency. Adding Alchemist, another screenshot package or changing the lockfile requires a separate compatibility/value decision and WP.

This skill adds no dependency, golden baseline or test file by itself. It does not authorize App Build, APK installation, Gradle/Android changes or device operations.

## Define the visual contract

Before writing a golden:
1. Identify the user-visible regression, owning widget/screen, source SHA and approved design reference.
2. Read PRODUCT_DESIGN_CONSTITUTION.md, VISUAL_QUALITY_GATE.md, the relevant DESIGN_NOTES.md section and the appropriate Flutter design/quality skills.
3. Choose representative viewport, locale, theme and state cases. For designated 360-dp canvas surfaces include 350-dp and 420-dp behavior; add narrow/constrained dimensions only where the contract needs them.
4. Define expected state through deterministic fixtures. Label fake telemetry as test data; never represent it as a real cooler measurement.
5. Prefer a small pairwise matrix over an unbounded cross-product. Include EN/ID, Light/Dark, disconnected/unknown/locked/error or long-text cases when relevant.

## Make rendering deterministic

- Use existing fonts, image assets, localization delegates, theme setup, device-pixel ratio and fixed-canvas wrappers. Do not create a parallel theme or alter production sizing to stabilize a golden.
- Fix clocks, random values, network/service inputs and async state through test seams. Do not call production services, Firebase or BLE.
- Disable or settle animations and wait for the intended frame; do not capture transient states unless the transition is the requirement.
- Keep dynamic telemetry, timestamps and nondeterministic content outside the assertion where possible. Mask only unstable regions, never the component/state under test.
- Use explicit logical dimensions and pixel ratio; record the render environment. Goldens are comparable only with equivalent environment and fonts.
- Focus on semantic layout regions. Whole-screen snapshots are justified only when the complete composition is the contract and the fixture is stable.

## Baseline governance

- Generate a baseline only when the active WP explicitly authorizes its path and expected appearance has been reviewed against the approved reference.
- Inspect every new/updated image diff. A test passing after baseline regeneration is not independent proof that the new appearance is correct.
- Never auto-update all goldens on failure, accept a baseline solely because it matches current output, or delete a failing expectation to make CI green.
- Keep baseline names descriptive and scoped to widget/state/locale/theme/dimension. Remove stale files only when references and ownership are verified and deletion is in scope.
- Prefer built-in Flutter golden tooling. Adopt Alchemist only if a concrete matrix/maintainability gap justifies the dependency and a separate owner-approved compatibility/license review passes.

## Review and evidence

A golden establishes deterministic widget output for its specified environment. It does not prove real Android rendering, native system UI, emulator density, Android/OEM behavior, BLE, telemetry, physical output or thermal safety.

Report exact test command, source SHA, Flutter/Dart version, font/locale/theme/viewport fixture, golden paths, image-diff review and CI job. Distinguish TESTED, GOLDEN REVIEWED, SCREENSHOT REVIEWED, VISUAL NOT VERIFIED and BLOCKED / NOT RUN. Do not call a golden DEVICE VERIFIED or a general visual pass. Pair it with real emulator/device evidence when the Visual Quality Gate requires it.
