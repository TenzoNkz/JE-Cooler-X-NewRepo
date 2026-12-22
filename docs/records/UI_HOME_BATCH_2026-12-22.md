# Home UI batch (A–F) — 2026-12-22

Owner request: one presentation-only batch on top of the Voltage indicator review —
thermal ramp, 30 dp glyph audit, Home row typography, touch targets, light-mode tile
contrast and a permanent guard test. Base commit `cac623b7` (tree `56bb7f38`).

Everything below was measured, not assumed. Temporary measurement harnesses were
deleted before the commit series; the permanent guard test is
`app/test/jex_home_glyph_guard_test.dart`.

## A. Thermal ramp — khaki at 35 °C

**Cause.** The amber stop sat at 55 % of the 30–40 °C band, so 35 °C (the band
midpoint) was still travelling cyan → amber and landed on yellow-green.

| Sample | Colour | Oklch L | Oklch C | Oklch h |
|---|---|---|---|---|
| 35 °C before (reported khaki) | `#E0D379` | .858 | .112 | 101.2 |
| 35 °C after the Oklch interpolation only | `#E4D869` | .870 | .133 | 103.2 |
| 35 °C now (stops `0/.14/.40/.72/1`) | `#FFBE53` | .842 | .142 | 76.9 |
| Amber reference | `#FFD166` | .880 | .135 | 86.1 |

Interpolating lightness, chroma and the shortest hue arc in Oklch was not enough on
its own: the middle of the band still sat in the cyan → amber transit. Moving the
stops to `0/.14/.40/.72/1` puts amber on the midpoint for both ramps.

**Ramp check 31–39 °C (Oklch hue).**

| °C | 31 | 32 | 33 | 34 | 35 | 36 | 37 | 38 | 39 |
|---|---|---|---|---|---|---|---|---|---|
| Battery | 198.3 | 166.3 | 126.1 | 86.1 | 76.9 | 66.9 | 55.9 | 45.6 | 34.1 |
| Hotside (limit 45) | 203.8 | 191.8 | 166.3 | 139.7 | 113.1 | 86.1 | 79.8 | 73.4 | 66.9 |

Hue decreases monotonically, chroma never dips (battery .123 → .197, hotside
.120 → .150) and lightness stays inside .695–.880. 32–33 °C remains the brief
cyan → amber transit, which is the only hue path between those two anchors.

## B. 30 dp audit — Speed, Fan, Adaptive, Peltier (and the rest of the family)

Rendered at 4 px per dp inside the real 42 dp `JexStatusIconTile`, compared against
the same tile without the glyph, so tile gradients and frames never count as ink.

| Glyph | Dark bounds (dp) | Dark centre | Dark ink contrast | Light bounds (dp) | Light centre | Light ink contrast |
|---|---|---|---|---|---|---|
| Battery | 26.00×17.50 | 15.25, 15.00 | 9.38:1 | 25.00×16.00 | 15.25, 15.00 | 3.24:1 |
| Hotside | 11.50×28.25 | 15.00, 14.63 | 11.54:1 | 10.00×26.75 | 15.00, 14.63 | 3.21:1 |
| Voltage | 14.50×26.75 | 15.00, 14.63 | 6.30:1 | 15.00×27.00 | 15.00, 14.75 | 3.33:1 |
| Adaptive | 22.75×23.00 | 14.88, 15.00 | 7.89:1 | 21.50×21.50 | 15.00, 15.00 | 4.73:1 |
| Peltier | 20.50×23.50 | 15.00, 15.00 | 13.79:1 | 20.50×23.50 | 15.00, 15.00 | 5.32:1 |
| Fan | 25.50×25.50 | 15.00, 15.00 | 13.06:1 | 26.00×25.75 | 15.00, 14.88 | 5.09:1 |
| Speed | 24.75×16.00 | 14.38, 15.00 | 10.95:1 | 24.75×16.00 | 14.38, 15.00 | 3.92:1 |

Every glyph stays inside the 30 dp viewport, every centre is within 0.75 dp of
(15, 15) and every rendered ink clears the 3:1 non-text floor in both themes. The
speed gauge is the widest offset (centre 14.38) because its half-dial hub is offset;
its raster is centred, which is what the eye reads.

## C. Home row typography at 360 dp and 320 dp

Composition is unchanged: `DESIGN_NOTES` 203/289 lock the row. Measured with real
Roboto metrics loaded into the test, not the blocky fallback font.

| Width | Language | Longest label | Effective label scale | Effective label size |
|---|---|---|---|---|
| 360 dp | EN | Hotside Temperature | 0.690 | 7.6 px |
| 360 dp | ID | Indikator Tegangan | 0.751 | 8.3 px |
| 320 dp | EN | Hotside Temperature | 0.543 | 6.0 px |
| 320 dp | ID | Indikator Tegangan | 0.591 | 6.5 px |

The 13 dp label line is the binding constraint, not the column width: 19 characters
at 11 px need ~130 dp of run width and only 59 dp of column is available. At 320 dp
the label therefore renders at ~6 px. That is recorded as a **known limitation of the
locked composition**, not silently changed.

Values are the part that carries telemetry, so they now shrink instead of
ellipsising: under the test fallback font (≈1.04 em per character, far wider than
Roboto) the Indonesian `MATI` was truncated at 320 dp; with Roboto it fits at scale
1.000 at both widths. The scale-down box removes the failure mode without changing
the design.

## D. Touch targets

Measured from the semantics tree with accumulated transforms plus direct widget
sizes, across Home, Control tabs 1–4, Settings and its ten subpages.

| Surface | Finding | Status |
|---|---|---|
| Appearance / Language selection rows | `RadioListTile` at 360×46 dp | **fixed** — `minTileHeight: 48` on the compact list theme |
| Settings subpage back buttons | 40 dp visual, 48 dp hit area (`MaterialTapTargetSize.padded`) | compliant |
| Bluetooth / Notifications trailing icons | 60×40 dp inside a 48 dp full-row target | compliant |
| LED mode arrows, colour card | ≥48 dp | compliant |
| Home metric rows, tabs, presets, Settings cards | ≥48 dp | compliant |

Measurement note: semantics node rects inside the scaled dashboard canvas arrive in
physical pixels, so a naive read of `node.rect` reports 46 dp rows as 21 dp. The
numbers above come from the accumulated transform plus widget sizes, cross-checked
against `tester.getSize`.

## E. Light-mode tile outline contrast

`JexStatusIconTile.resolvedAccent` / `borderFor` resolve light-mode accents to
3.25:1 (glyph, contract 3:1 plus a .25 margin for antialiasing and the white
overlays) and 3:1 (frame edge) against the tile surface. Asserted in
`app/test/jex_status_icon_tile_test.dart` and re-asserted per glyph in the new guard.

## F. Permanent guard

`app/test/jex_home_glyph_guard_test.dart` — 7 tests:

1. dark: all seven glyphs unclipped, centred within 1.5 dp, coverage ≥ 5 %, ink ≥ 3:1
2. dark: a live 5V glyph repaints ≥ 6 % of the viewport and does not share the
   not-connected ink colour (ΔRGB ≥ 40)
3. light: same geometry and contrast assertions
4. light: same 5V vs not-connected distinction
5. thermal ramp monotonic, chromatic, amber at both band midpoints
6. Home rows at 360 dp: label line 13 dp, no truncation, no overflow
7. Home rows at 320 dp: same, plus no truncated value

## Gates at commit `fad2a74`

| Gate | Result | Evidence |
|---|---|---|
| `flutter analyze --no-fatal-infos` | PASS | 0 errors, 0 warnings, 193 info (pre-existing deprecations) |
| `flutter test` | PASS | 375/375 |
| Goldens | PASS (regenerated) | `home_status_icons_{dark,light}.png`, `jex_signal_icon_atlas_{dark,light}.png` |
| Repository inventory / layout / Markdown | PASS | 238 tracked files, 42 required files, 125 files linked |
| Repository contract tests | PASS | 53 tests |
| Android Source Validation | PASS after push | run `51162040134` SUCCESS on `bf86d42` |
| Non-publishing Debug APK | PASS after push | run `51162617257` SUCCESS on `bf86d42` |
| Documentation Validation | PASS after push | run `51162040206` SUCCESS on `bf86d42` |

These two Android gates could not run inside the sandbox that produced the commits: it
has no Android SDK, and `flutter build apk --debug` stopped at "No Android SDK found".
They were proven by pushing `bf86d42` and letting the repository workflows run.

## Debug artifact at `bf86d42`

| Field | Value |
|---|---|
| Workflow run | `51162617257` — Non-publishing Debug APK, all 12 steps SUCCESS |
| Artifact | `je-cooler-x-debug-apk` id `17589384971`, archive 87,658,063 bytes |
| APK | `app-debug.apk`, 166,807,149 bytes |
| APK SHA-256 | `524005c3ed0c8c09fc752173165f019abdd1f859bf232fd7685f68a09e9d78a7` |
| Package | `com.horizontalzzz.jexfyz.debug`, versionCode 7, compileSdk 37, targetSdk 36 |
| Label | `JE Cooler` |

Release v1.4.1 was not requested and was not produced.
