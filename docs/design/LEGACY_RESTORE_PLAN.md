# Restoring the legacy JE X FYZ app — options and cost

Status: DECISION PENDING (owner). Written 2026-12-22 in the Diskusi lane. No code
was changed for this document.

The owner asked to make the app "exactly like the old JE X FYZ, or the last JE X FYZ
App build". This records what the old app actually is, what each way of restoring it
costs, and the one decision that has to be made before any code changes.

## 1. What the old app is

| Fact | Legacy `TenzoNkz/JEXFYZ-App` | Current `TenzoNkz/JE-Cooler-X-NewRepo` |
|---|---|---|
| Language and stack | Flutter, 31 flat files in `app/lib` | Flutter, 44 files under `app/lib/{design,domain,data,ui}` |
| Source size | 20,931 lines | 9,730 lines |
| Head | `40a9fa2a333da0bea21509ea9eb109fa0d81f0d3` (2026-12-21) | `6d471c7` on `main` (v1.3.0) |
| Last published APK | `jexfyz-latest`, `JEXFYZ-release.apk`, 56,295,515 B, 2026-10-04 | `v1.3.0`, universal 53,427,991 B, 2026-12-22 |
| `applicationId` | `com.horizontalzzz.jexfyz` | `com.horizontalzzz.jexfyz` |
| `versionCode` | **3** | **6** |
| Signing certificate SHA-256 | **`DD6CA6BE…C2E2E0E0`** | **`30E86519…7F4A0A`** |
| Firebase | `firebase_core`, `firebase_app_check`, RTDB for `firmware_update.json` | none |
| Localization | English and Indonesia (`JexText`, `ON/OFF` → `HIDUP/MATI`) | none |
| Usage statistics | `usage_statistics.dart`, 3,683 lines | local usage screen only |
| min / target SDK | 24 / 36 | 26 / 35 |

Two hard facts drive everything below:

1. **The two apps are signed with different keys.** The legacy pipeline pins
   `EXPECTED_SIGNING_CERT_SHA256: dd6ca6be…`; the successor release workflow pins
   `30e86519…`. Installing either over the other is impossible without uninstalling
   first, which wipes app data.
2. **The legacy APK is versionCode 3, the current app is versionCode 6.** Even with
   the same key, the old APK is a downgrade and Android would refuse it.

So "restore the old app" cannot be done by handing back the old file. It has to be a
rebuild, and the rebuild has to choose a signing key.

## 2. What the current app already contains of the old look

The successor had a legacy-parity stage before it was restyled:

- `7926c8c` restore legacy JE tab interiors and animated status icons
- `8774296` complete the legacy parity surface
- `9778d0f` port the legacy home and tab surfaces, add uniform dp scaling

The golden frame from `9778d0f` shows the legacy composition: coloured icon tiles,
full labels (`HOT SIDE TEMP`, `FAN SPEED`), `12.4 V`, rail switch rows with toggles.
It shipped as v1.1.0 (`073fcd5`).

Then the restyle series moved away from it:

- `d11e474` segmented tab control, one icon family, tab motion
- `9e6bbc0` predecessor typography and depth
- `b1a94d4` LED preview, motion vocabulary, Chakra Petch
- `0c7efab` release 1.2.1 "restyled UI"
- `7039166` instrument home (v1.3.0)

Measured drift, `scripts/ui_diff.py`, 1080 × 2400:

| Comparison | Differing pixels |
|---|---|
| `9778d0f` home frame versus current home frame | 9.20 % |
| v1.2.1 home frame versus current home frame | 6.62 % |

The parity frame is the closest thing this repository has to the old app, but it was
a **reproduction, not a copy**. It does not have the legacy localization, the
animated glyph set (`jex_animated_icon.dart`, 2,593 lines) or the floating monitor
surfaces. It is the old *look*, not the old *app*.

## 3. Options

### A. Rebuild the legacy app itself and ship it

Take `JEXFYZ-App` at `40a9fa2`, rebuild it, publish it as the product app.

- Visual result: **identical by construction**. Every pixel is the old code.
- Cost: small. The legacy repository already has a validated release workflow.
- Blockers the owner must accept:
  - Signing. Signing with the legacy key (`dd6ca6be…`) means every phone that
    installed v1.2.x or v1.3.0 must uninstall first. Signing with the current key
    (`30e86519…`) avoids the uninstall but makes the artefact a rebuild, not the old
    binary, and the legacy CI's certificate pin has to change.
  - Firebase returns: `firebase_core`, `firebase_app_check` and the RTDB firmware
    check are part of the old app. The current app has none of them.
  - `usage_statistics.dart` (3,683 lines) returns with it.
  - The successor's protocol, security and release work (117 commits, 129 tests) is
    parked while the old app ships.

### B. Port the legacy UI into the successor

Move the legacy presentation layer into the current app: `main.dart` shell, the
`dashboard_*` surfaces, `jex_animated_icon.dart`, `jex_design_tokens.dart`,
`jex_animated_glyph.dart`, `home_notify.dart`, `led_controls.dart`,
`settings_pages.dart`, `connection_sheet.dart`, `floating_monitor*`, plus the
`JexText` localization table.

- Visual result: identical or near-identical, with the current architecture kept.
- Cost: large. Roughly 13,000 lines of UI to port and rewire onto the current
  controller and P1 layer, in phases per screen, with golden comparison per phase.
- Keeps: offline behaviour, no Firebase, current release pipeline and key, all 129
  tests and the versionCode continuity.

### C. Revert the successor UI to the parity-era commit

Restore the presentation files from `9778d0f` and keep every later non-UI change.

- Visual result: the v1.1.0 look — the closest the successor ever got to the old app.
- Cost: small. About 20 files and 2,614 insertions / 324 deletions of UI drift to
  undo, then goldens and tests realigned, then a release.
- Honest limit: **not identical to the legacy app.** It is the successor's
  reproduction of it. No localization, no legacy animated glyph set.

## 4. Recommendation

C first, then B if the owner wants true parity.

C is reversible, needs no signing change, and removes the restyle the owner does not
want today. B is the only path that gives "exactly the old app" without Firebase and
without an uninstall, and it should be run as its own multi-phase work package with
legacy-rendered goldens as the acceptance target. A is only right if the owner
explicitly wants the old binary's behaviour — including Firebase — more than the
successor's guarantees.

## 5. How "exactly the same" would be proven, in any path

The legacy repository can render its own frames. `test/jex_animated_icon_test.dart`
already writes one golden per metric kind through `matchesGoldenFile('je-home-metric://<kind>')`.

1. In a scratch clone of `JEXFYZ-App` at `40a9fa2`, render the home and each tab at
   360 × 800 dp, 3× DPR, both themes.
2. Render the same frames from the app under work, same sizes, same states.
3. Compare with `scripts/ui_diff.py`; report the differing percentage per screen.
4. Acceptance: no screen above the agreed threshold, and the owner looks at the three
   states that matter — disconnected, P1 session ready, controls active.

A claim of "same as the old app" without those frames would be an opinion.

## 6. The one decision needed

Pick one:

- **C** — revert to the v1.1.0 look and release as 1.4.0. Fastest, reversible, no
  signing change, not byte-identical to legacy.
- **B** — authorise the phased legacy-UI port. True parity, no Firebase, largest cost.
- **A** — ship the legacy app rebuilt, and say explicitly whether uninstall-first and
  the return of Firebase/analytics are acceptable.

Nothing is implemented until that choice is made.

## Appendix — measured legacy values, for whoever implements this

Read directly from `JEXFYZ-App` at `40a9fa2`, `app/lib/jex_design_tokens.dart` and
`app/lib/app_settings.dart`. These are the predecessor's own numbers; an
implementation that guesses will not match.

### Geometry (`JexLayoutTokens`)

| Token | Value |
| --- | --- |
| `masterCanvasWidth` | 360.0 dp |
| `homeCanvasHeight` | 420.0 dp |
| `homeMetricRowHeight` | 45.0 dp |
| `homeMetricIconColumnWidth` | 45.0 dp |
| `homeMetricIconFrameSize` | 42.0 dp |
| `homeMetricIconGlyphSize` | 30.0 dp |
| `dashboardSwitchRowIconSize` | 42.0 dp |
| `homeTabPillHeight` | 38.0 dp |
| `homeTabTouchHeight` / `minimumTouchTarget` | 48.0 dp |
| `submenuRowMinHeight` | 62.0 dp |
| `submenuToggleWidth` × `submenuToggleHeight` | 54.0 × 32.0 dp |

### Spacing (`JexSpacingTokens`)

| Token | Value |
| --- | --- |
| `dashboardCardVerticalMargin` | 4.0 |
| `dashboardCardDefaultPadding` | 14.0 |
| `dashboardSectionTitleHorizontalInset` | 4.0 |
| `dashboardSectionTitleTopInset` / `BottomInset` | 6.0 / 5.0 |
| `dashboardSectionSubtitleGap` | 3.0 |
| `dashboardSwitchRowHorizontalInset` / `VerticalInset` | 12.0 / 7.0 |
| `dashboardSwitchRowIconLabelGap` | 12.0 |
| `dashboardSwitchRowSubtitleTopGap` / `StateGap` | 2.0 / 8.0 |

### Type (`JexTypographyTokens`)

`appBarTitle` 20, `dashboardSectionTitle` 16, `dashboardSectionSubtitle` 11,
`dashboardSwitchRowTitle` 13, `dashboardSwitchRowSubtitle` 10.5,
`dashboardSwitchRowState` 10. Compact variants: app-bar title 18, app-bar icon 22,
title large 18 / medium 13 / small 12, body large 13 / medium 12 / small 11,
label large 12 / medium 11 / small 10, list-tile title 13 / subtitle 11.

### Motion (`JexMotionTokens`)

State transition 210 ms; reduced-motion fallback 90 ms.

### Colour

The legacy app defines no palette of its own. Every colour is a semantic role read
from the Material `ColorScheme` (`jexSurface`, `jexElevatedSurface`,
`jexRaisedSurface`, `jexForeground`, `jexMutedForeground`, `jexOutline`, `jexAccent`,
`jexError`), with light and dark built in `buildJexTheme` and
`buildJexCompactUiTheme`. Per-metric accent colours live at the call site, for
example fan speed `0xFFFFCD38`. Any restore must therefore bring the legacy theme
builders, not just widget geometry.

### Localization gap

The legacy app carries 356 localized strings in `JexText`, two languages
(`AppLanguage.english`, `AppLanguage.indonesia`), including state words — `ON/OFF`
becomes `HIDUP/MATI` in Indonesia while BLE protocol tokens stay English.

The current app has a `JeLanguage` setting in
`app/lib/data/storage/settings_repository.dart` but no translation table, so the
language switch changes nothing visible. A visual restore that ignores this will look
right in English and wrong in Indonesia.

### Reference frames

`JEXFYZ-App` can render its own frames: `test/jex_animated_icon_test.dart` writes one
golden per metric kind via `matchesGoldenFile('je-home-metric://<kind>')`. Rendering
those in a scratch clone at `40a9fa2` gives real predecessor frames to diff against,
instead of a hand-drawn approximation.

### Relationship to the Parent package

`brain/operations/PARENT_EXECUTION_PACKAGE.md` in Brain-Memory already carries
`BRAIN-JE-LEGACY-UI-RESTORE-001` for this request, whose definition of "persis" is
design-grammar parity at identical viewport, state and theme — not literal pixel
identity on every handset. This document is research input to that package, not a
second plan, and it does not authorise any implementation.
