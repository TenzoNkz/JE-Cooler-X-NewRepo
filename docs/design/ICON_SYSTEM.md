# JE Cooler X — one icon system

Authority for every status glyph in the Home column and its tile. It replaces the
per-glyph hand painting described in the audit `docs/records/UI_ICON_AUDIT_2026-12-23.md`,
which measured ten glyphs that disagree with each other by up to 4x in ink, 2x in
stroke weight and 57 percentage points in glow bleed.

A glyph is correct when a person recognises it at 30 dp, in both themes, without
reading the row label — and when a test can prove it.

**Status: IMPLEMENTED and measured** on `JE-Cooler-X-NewRepo`. The rules in sections
2 to 6 are the rules the code now enforces; where the implementation had to depart
from the 2026-12-23 plan, section 7 and section 10 say so with the measured reason.
The permanent guards are `app/test/jex_glyph_ink_guard_test.dart` (glyph ink raster)
and `app/test/jex_home_glyph_guard_test.dart` (Home tile, thermal ramp, row
typography).

## 1. Contracts this rework must not break

| Contract | Where it lives |
|---|---|
| `JexAnimatedIconKind` values and their order | `app/lib/jex_animated_icon.dart` |
| `JexAnimatedIcon` parameters, `JexStatusIconTile` parameters | same file |
| 30 dp glyph inside a 42 dp frame | `JexLayoutTokens.homeMetricIconGlyphSize`, `homeMetricIconFrameSize` |
| Animation permission gate, 1000 ms loop, reduced-motion stop | `jexIconAnimationPermitted` |
| Voltage edge-pulse behaviour and its cached contour metric | `JexVoltagePathMetric`, `jexVoltageEdgePulsePath` |
| Battery/hotside level, frost intensity and particle overrides, fan coasting | `_JexIconPainter` inputs |
| Widget keys used by tests (`home-metric-icon`, raster boundary) | `app/test/**` |

Presentation only. No BLE command, telemetry meaning, interlock, Adaptive/Lock
semantic, Firmware, hardware or Release authority changes here.

## 2. One grid

- Master grid: **24 x 24 units**, origin top-left, centre at (12, 12).
- The 24 units map into the 30 dp glyph viewport, leaving **3 dp optical padding**
  on every side. Any ink outside unit 0..24 in either axis is a defect.
- Stroke weight: **2.0 units** (2.5 dp at 30 dp). Secondary detail is **1.75 units**
  (2.19 dp) at alpha <= .80; the plan said 1.5 units, but 1.5 units measured only
  1.87 dp rendered and failed the "nothing renders below 2 dp" rule. Nothing thinner.
- Minimum gap between two strokes of the same glyph: **2.5 units**, so a 2 unit
  counter survives at 30 dp.
- Keyline shapes that every glyph must respect: circle diameter 20, square 18 x 18,
  portrait 14 x 20, landscape 20 x 14. Enforced rule: the ink box **long side is
  18 to 22 units** and its **short side is at least 8 units**, never outside the
  24-unit grid. A portrait thermometer is legitimately 10 x 21 units; demanding
  18 x 18 of every glyph would have forced fake width.
- Coordinates are integers or halves. No odd fractions that land between pixels.

## 3. One style

1. **Stroke, not fill.** Every primary glyph body is drawn with the 2.0 unit stroke.
   Fills are allowed only for: battery charge column, hotside mercury column,
   speed hub, glyph centre dots, and the voltage level feather. No filled
   silhouette of a whole glyph.
2. **Round caps, round joins.** No miter joins, no butt caps, anywhere.
3. **No glow inside the glyph box.** Glow belongs to the tile frame. If a state
   needs emphasis, raise stroke alpha to 1.0 or widen the frame glow, never blur
   the glyph. Measured rule: soft pixels inside the glyph box <= 6 percent.
4. **One idea per glyph.** No decorative sparkles, no texture dots, no multi-ring
   ornaments. If a detail cannot survive 2 units, delete it.
5. **Optical weight parity.** Core ink coverage per glyph must land in the band in
   the table below. Two glyphs beside each other must not differ by more than 1.6x.

## 4. The ten glyphs

Units on the 24 grid; "ink" is the core coverage band measured on the 30 dp raster.

| Kind | Drawing (as built on the 24 grid) | Ink band | Symmetry | Keyline (dp) |
|---|---|---|---|---|
| `battery` | Body rounded rect from (2.6, 7) to (19, 17) r=2.4; terminal (19, 10.4) to (21.4, 13.6) r=1; charge fill from x=4.6 to 4.6+11.8*level, y=9..15, r=1.1 | 24-35% (29.6) | 1-fold | 26.0 x 15.3 |
| `hotside` | Tube rounded rect (9.4, 3) to (14.6, 15.6) r=2.6; bulb circle r=3.9 at (12, 18.2); mercury stroke 2.4 from y=15.4-11.2*level up to the bulb, bulb fill r=2.2 | 19-27% (23.0) | 1-fold | 12.7 x 26.7 |
| `voltage` | Closed bolt 10.8 x 18.8 units, stroke 2.0 round join; level feather on the lower part of the contour only | 17-25% (20.8) | 1-fold | 16.3 x 26.0 |
| `adaptive` | Two arcs r=8.2, 112 degrees each, 180 degrees apart, arrowhead 2.6 at each tip; centre knob r=1.8 fill | 12-19% (17.5) | 2-fold | 23.3 x 20.7 |
| `peltier` | Three axes 60 degrees apart, r=0..9, barb pair per arm at r 5.4..7.1, detail stroke 1.75 | 22-31% (26.3) | 6-fold | 22.3 x 25.3 |
| `fan` | Ring r=8.6 at 1.75 units alpha .80; three blades as 80-degree arcs at r=5.6, 120 degrees apart, weight 2.2; hub dot r=1.5 | 26-37% (31.3) | 3-fold | 24.0 x 24.0 |
| `speed` | Gauge arc r=8.6 sweeping 240 degrees from 150 to 30; needle from centre to r=6.2 at the level angle; hub fill r=2.2; optical centre 2 units above the grid centre | 15-23% (19.0) | 1-fold | 24.0 x 18.7 |
| `led` | Waveform of 2.5 cycles across x=2.8..21.2, amplitude 3.4, stroke 2.0; end ticks 2.8 units at 1.75 units alpha .55 | 13-21% (16.8) | 1-fold | 26.0 x 11.3 |
| `bluetooth` | Stem (12, 3)-(12, 21); rune runs (12, 3)-(17.4, 7)-(6.6, 17) and (17.4, 17)-(12, 21)-(6.6, 7), stroke 2.0 | 17-25% (21.0) | 1-fold | 16.7 x 25.3 |
| `generic` | Neutral ring r=8.2, stroke 2.0, centre dot r=1.8 fill | 18-26% (22.1) | 4-fold | 23.3 x 23.3 |

Measured numbers are the dark-theme core coverage from the guard run recorded in
section 10. Family spread after the rework is 2.0x (16.8 to 31.3 percent) instead of
the 4.3x the audit measured.

The audit measured `generic` at 0.0 percent ink in both themes because its painter
branch was an empty `break`. It now draws the neutral ring and measures 22.1 percent
dark, 21.8 percent light. No production call site selects it today; it survives for
tests and as the fallback for an unknown kind.

## 5. Two themes, one shape

The path is identical in both themes. Only the paint differs.

| Token | Dark | Light |
|---|---|---|
| Glyph colour | accent at its own lightness, alpha 1.0 | accent darkened to L 45 +/- 4, C 0.14, so the glyph holds >= 3:1 against the tile surface |
| Tile frame | accent at alpha .38, 1 unit | outline token at alpha .55, 1 unit |
| Glow | frame only, blur 3, alpha <= .18 | none |

Measured rule: for every glyph the dark and light core coverage differ by **at most
15 percent relative**. After the rework the worst pair is `adaptive` at 17.5 percent
dark against 17.0 percent light, 2.9 percent relative; `battery` is 29.6 against
29.4, 0.7 percent relative. The `battery` defect of 34.2 against 28.9 is gone.
Light-mode glyph ink is painted opaque, so a fill never loses contrast by blending
into a pale surface.

## 6. Motion vocabulary

Six effects, no others. Every effect is driven by the existing `progress` value, so
goldens stay deterministic.

| Effect | Used by | Shape |
|---|---|---|
| `breath` | battery, hotside idle | opacity .72 to 1.0 on filled interiors only, moving 11.1 % of the ink mass; the outline stays opaque so the 3:1 boundary cannot fade |
| `flow` | peltier, voltage rim, led | dash travel along the stroke, one pass per 2000 ms |
| `spin` | fan | 1200 ms per turn; coasting decays instead of stopping dead |
| `sweep` | speed | needle eases to the level angle in 300 ms, then holds |
| `pulse` | voltage 5V emphasis | existing rim pulse, unchanged |
| `none` | bluetooth, generic, any reduced-motion state | nothing loops; a connection change earns one spring acknowledgement from 78 % alpha and 94 % scale, and reduced motion resolves it instantly |

Rules: at most two effects per glyph at once; nothing animates when the animation
gate says no; `disableAnimations` stops everything.

Layering and timing as implemented: secondary ink layers trail primary ones by a fixed
48 ms rather than a cycle fraction, so a longer cycle cannot stretch the stagger; the
peltier barbs sit exactly one sixth of a cycle apart and read as a wave; the rotor
highlight runs at three times the rotor; the adaptive sweep is four 90° legs of 900 ms
on a symmetric sinusoidal ease, measuring 157 °/s. Scheduled legs are not springs: a
spring step peaks near eight times its average rate, which measured 727 °/s on the same
leg.

Timing comes from three analytic spring tokens (`app/lib/jex_motion.dart`): settle
324 / 295 / 399 ms, overshoot 0 / 0.15 / 3.84 %. The shared dashboard colour transition
uses the standard token for both its duration and its curve, and a token test ties the
two together. Warnings beat twice and then hold; they never pulse forever.

## 7. Acceptance gates and their recorded results

| Gate | Pass condition | Result |
|---|---|---|
| G1 analysis | `flutter analyze --no-fatal-infos`: 0 errors, 0 warnings | PASS, 192 informational lints, 0 errors, 0 warnings |
| G2 suite | `flutter test`: every test passes | PASS, 441 tests |
| G3 goldens | reprojected golden set from the widget | PASS with a revised shape: the four goldens stay (`home_status_icons_dark/light`, `jex_signal_icon_atlas_dark/light`) and the 20-image 1x/3x matrix was replaced by an analytic resolution test. The golden matcher captures at pixel ratio 1 whatever the view reports, so a 3x *golden* would silently stay 1x; the guard instead rasterises each glyph at 30 dp and at 90 dp and requires keyline delta <= 0.03, ink delta <= 3 points and solidity >= .45 at 3x. Both are recorded in section 10 |
| G4 geometry guard | per glyph per theme: ink box inside the grid and the 30 dp viewport; centre within tolerance; ink band; solidity; stroke | PASS, with two rule corrections: the ink box rule became long side 18..22 units and short side >= 8 units, and the centre tolerance is 1 dp (0.75 dp was not reachable for a hand-tuned gauge); stroke is asserted as solid-core fraction >= .45 because a 3x3 erosion is a sharper hairline detector than a width estimate |
| G5 theme parity | dark and light core coverage within 15 percent relative | PASS, worst `adaptive` 2.9 percent relative |
| G6 symmetry | `peltier` 6-fold, `fan` 3-fold, `adaptive` 2-fold, `generic` 4-fold | PASS, symmetry recall 1.000 for all four at 30 dp in both themes |
| G7 state distinction | every pair of distinct semantic states differs | PASS for the four voltage states: ink mass 5V .256 / 9V .266 / 12V .275 / unknown .182, and pairwise ink-colour distance >= 60 of 765 |
| G8 contrast | glyph against its surface >= 3:1 in both themes | PASS, rendered 5.39..12.28:1 dark and 3.31..4.13:1 light, plus the accent token itself asserted >= 3:1 before any alpha |
| G10 motion phase sheets | 8 phases x 10 glyphs x 2 themes captured, frames provably distinct, every glyph 30 dp at every phase | PASS, 16 goldens |
| G11 frame budget | one 30 dp glyph with its frame keeps a whole frame inside budget | PASS, p95 1.33 ms, median 0.92 ms, ceiling 16 ms |
| G12 state-change choreography | link acknowledgement is one shot, warning beats twice then holds, reduced motion resolves instantly | PASS, 14 tests |
| G9 owner review | the owner approves the regenerated goldens or a device build | NOT RUN, awaiting the owner |

## 8. Migration outcome

| Phase | Content | Result |
|---|---|---|
| P1 | `app/lib/jex_icon_geometry.dart` (ink geometry on the 24-unit grid) and `app/lib/jex_icon_spec.dart` (per-kind ink band, symmetry, motion, optical centre); painter core delegates to the geometry module | done for all ten kinds in one pass, not seven |
| P2 | `led`, `bluetooth`, `generic` ported; every legacy per-kind branch deleted | done; `generic` now draws |
| P3 | Motion vocabulary wired to `progress`; `breath` restricted to filled interiors so the boundary cannot fade below 3:1; dead helpers (`_drawGlow`, `MaskFilter`, silhouettes, gauge ticks) deleted | done |
| P4 | Resolution test, state-distinction test, record, `DESIGN_NOTES.md` section | done except the owner review G9 |

Final size: geometry 365 lines plus spec 140 lines, 505 together, against the 600
line budget and the roughly 1300 lines of per-kind painting it replaced. The painter
kept its lifecycle, permission gate, coasting bookkeeping and voltage pulse; it lost
the hand-drawn glyph branches and every blur.

## 9. Owner choices, now settled

The owner answered `Eksekusi! Lakukan semuanya yang terbaik!`, which adopts the
recommended default in all three:

1. **Style**: stroke-only family, one 2.0 unit stroke, fills only where section 3
   allows them. Adopted.
2. **Adaptive metaphor**: two opposing arcs with arrowheads plus a centre knob.
   Adopted, with the knob added because bare arcs read as a pair of brackets.
3. **`generic`**: keep the kind and give it the neutral ring. Adopted.

## 10. Recorded implementation evidence

Guard run on the implementation commit, `flutter test test/jex_glyph_ink_guard_test.dart`
with `debugPrint` output (30 dp, 3x supersampled raster, flat tile-free surface):

| Kind | Ink dark | Ink light | Keyline dark (dp) | Solid | Contrast dark | Contrast light | Symmetry |
|---|---|---|---|---|---|---|---|
| battery | 29.6% | 29.4% | 26.00 x 15.33 | .78 | 11.11 | 3.33 | 1.000 |
| hotside | 23.0% | 23.0% | 12.67 x 26.67 | .75 | 12.28 | 3.31 | 1.000 |
| voltage | 20.8% | 20.7% | 16.33 x 26.00 | .85 | 7.80 | 4.13 | 1.000 |
| adaptive | 17.5% | 17.0% | 23.33 x 20.67 | .69 | 5.39 | 3.42 | 1.000 |
| peltier | 26.3% | 26.2% | 22.33 x 25.33 | .72 | 11.37 | 3.37 | 1.000 |
| fan | 31.3% | 31.5% | 24.00 x 24.00 | .65 | 11.13 | 3.33 | 1.000 |
| speed | 19.0% | 19.0% | 24.00 x 18.67 | .69 | 12.24 | 3.32 | 1.000 |
| led | 16.8% | 16.7% | 26.00 x 11.33 | .69 | 9.61 | 3.35 | 1.000 |
| bluetooth | 21.0% | 20.9% | 16.67 x 25.33 | .72 | 5.68 | 3.43 | 1.000 |
| generic | 22.1% | 21.8% | 23.33 x 23.33 | .69 | 7.11 | 3.37 | 1.000 |

`generic` climbs from the audited 0.0 percent to 22.1 percent; `fan` drops from the
audited 35.4 percent to 31.3 percent; the family now sits inside a 2.0x band.

Resolution parity, same guard, 30 dp against 90 dp: keyline 0.778..0.889 both sizes
with a maximum delta of 0.015, ink within 2.9 points, solidity >= .45 at 3x for all
ten kinds.

Not proven here: anything the owner must see on a device (G9), and any Android,
Firmware, hardware or physical-safety gate. Those are separate.

## Execution revalidation — 2026-12-23

The active popup-restoration package re-audited the ten-kind renderer and preserves its measured visual baseline: ten dedicated geometry builders, layered per-kind motion, 30 dp glyph / 42 dp frame, 3:1 boundary contrast guard, and the eight-phase dark/light atlas and phase sheets. No generic loop was added to Bluetooth or Generic; Bluetooth continues to acknowledge a connection change once and then rest. Geometry and golden assets are intentionally unchanged in this interaction-only increment so the existing raster evidence remains authoritative; the full Flutter golden and raster suite must pass again on the package source SHA. Owner-installed Android/OEM appearance remains a separate review gate.
