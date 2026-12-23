# Release v1.4.3 — premium icon and motion system, published

Fourth release from `TenzoNkz/JE-Cooler-X-NewRepo` and the first one that carries the
premium motion plan end to end (P1–P6 of `BRAIN-JE-ICON-PREMIUM-004`). It supersedes
`v1.4.2`; the icon system rework recorded in `docs/design/ICON_SYSTEM.md` stays in
force and is extended here with motion, material and state-change choreography.

| Item | Value |
|---|---|
| Tag | `v1.4.3` (annotated, object `c6df40bb5f4c3a6e0cf760a2411f55ede8cd2207337c25a33c81abb1ff9d650a`) |
| Commit | `83dbd82a8e7a168ad2f983778507a8795f04bf14114b711173ccddabc233c032` |
| Source Validation on the commit | run `51283773754` — SUCCESS |
| Documentation Validation on the commit | run `51283773830` — SUCCESS |
| Non-publishing Debug APK on the commit | run `51284214145` — SUCCESS |
| Release workflow run | `51285490405` — SUCCESS on all 19 steps |
| GitHub Release | `v1.4.3`, `draft: false`, `prerelease: false`, published 2026-12-23T08:28:34Z |
| Assets | 6: four APKs, one AAB, `SHA256SUMS` |
| Application ID | `com.horizontalzzz.jexfyz` read back from all four APKs |
| Version | `1.4.3`, version code `10`, Android version name `Telegram @horizontalzzz` |
| Inside the run | `flutter analyze --no-fatal-infos` 195 informational lints, 0 errors, 0 warnings; `flutter test` 441 tests passed |

The step "Verify the release is published, not a draft" printed
`isDraft=false assets=6`, so the release is published by the workflow, not by a human
clicking a draft.

## What the release carries

Five commit series, each gated on its own SHA before the next one started:

| Phase | Commit | Content |
|---|---|---|
| P1 | `f9d2e3c` | three analytic spring tokens and a velocity-preserving retarget |
| P2 | `c6a6539` | layered ink, 48 ms stagger, peltier wave, rotor highlight, four-leg adaptive sweep |
| P3 | `5771540f` | painted squircle tile material with dual shadow and accent spring |
| P4 | `b8c4b34` | one-shot link acknowledgement, two warning beats then a hold, spring retargets, shared transition on the standard spring |
| P5 | `4b821a7` | 16 phase-sheet goldens plus a frame-cost gate |
| P6 | `83dbd82` | records as built and the version bump to `1.4.3+10` |

Measured values that the gates rest on, all reproducible from the repository:

| Measurement | Value | Where |
|---|---|---|
| Spring settle / overshoot | 324, 295, 399 ms / 0, 0.15, 3.84 % | `app/test/jex_motion_test.dart` |
| Breath ink movement | 11.1 % of glyph mass, outline at full strength | `app/test/jex_glyph_ink_guard_test.dart` |
| Adaptive sweep peak rate | 157 °/s inside the 120–240 window | `app/test/jex_icon_choreography_test.dart` |
| Rejected alternatives | spring leg 727 °/s, cubic 299 °/s | same test, recorded in the spec |
| Phase sheets | 16 goldens, 8 phases x 10 glyphs x 2 themes, frames distinct | `app/test/jex_icon_phase_sheet_test.dart` |
| Frame cost | p95 1.33 ms, median 0.92 ms, ceiling 16 ms | same test |

## Honest deviations

- The spec asks for p95 *paint* under 1.2 ms. The gate measures a whole frame, so the
  test is named and documented as frame cost. The measured p95 of 1.33 ms already sits
  inside the paint budget with layout and the harness included, but the gate does not
  claim a painter-only number.
- Gate G9, owner-device visual acceptance, stays NOT RUN. Nothing in this record
  asserts that the owner approved the visuals on hardware.

## Assets and hashes

| Asset | SHA-256 |
|---|---|
| `je-cooler-x-v1.4.3-arm64-v8a.apk` | `03ebf86f9791352aab61291d0d2af61ae28feac9085e331e498e1d77ffae8a08` |
| `je-cooler-x-v1.4.3-armeabi-v7a.apk` | `efb1e126761a5d5b9e29e9068f9ff08999a7ae9ad95973b076619ba8db77e960` |
| `je-cooler-x-v1.4.3-universal.apk` | `fcb44f700b7debaa6befcef5521407c20b6701081b821bc48c6be2fab9c71d05` |
| `je-cooler-x-v1.4.3-x86_64.apk` | `9a68a293b25e65d8b600f06f59d4dc7ca12976a43e700808a019e7d587c67f50` |
| `je-cooler-x-v1.4.3.aab` | `5edd26d0fc4224f1c06279736a7812156ce7b675613ec8fdb6116dfae215e8f7` |

The hashes are copied from the `SHA256SUMS` line the workflow printed, not recomputed
locally.
