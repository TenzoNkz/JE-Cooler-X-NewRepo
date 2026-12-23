# JE Cooler X — one icon system

Authority for every status glyph in the Home column and its tile. It replaces the
per-glyph hand painting described in the audit `docs/records/UI_ICON_AUDIT_2026-12-23.md`,
which measured ten glyphs that disagree with each other by up to 4x in ink, 2x in
stroke weight and 57 percentage points in glow bleed.

A glyph is correct when a person recognises it at 30 dp, in both themes, without
reading the row label — and when a test can prove it.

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
- Stroke weight: **2.0 units** (2.5 dp at 30 dp). Secondary detail may be 1.5 units
  at alpha <= .60. Nothing thinner.
- Minimum gap between two strokes of the same glyph: **2.5 units**, so a 2 unit
  counter survives at 30 dp.
- Keyline shapes that every glyph must respect: circle diameter 20, square 18 x 18,
  portrait 14 x 20, landscape 20 x 14. A glyph's ink box must fall between
  **18 x 18 and 22 x 22 units**, never outside.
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

| Kind | Drawing | Ink band | Symmetry |
|---|---|---|---|
| `battery` | Rounded body 17 x 10 at r=2.5 from (2, 7) to (19, 17); terminal 3 x 4 at r=1 from (19, 10); charge column inside as a rounded fill from x=4.5 to x=4.5+12*level, y=9..15, r=1.2 | 14-22% | 1-fold |
| `hotside` | Tube outline 5 wide, r=2.5, from y=4 to y=15; bulb circle r=4 centred (12, 18.5); mercury column as a fill from the bulb up to y=8+6*(1-temp) | 13-19% | 1-fold |
| `voltage` | Closed bolt through (13.5, 2.5) (6, 13) (11, 13) (10.5, 21.5) (18, 11) (13, 11); stroke 2.0 with round join; level feather on the lower third only | 11-17% | 1-fold |
| `adaptive` | Outer arc r=8.5 sweeping 270 degrees from -60 to 210 with a two-line arrowhead 2.5 long at the end; inner arc r=4.5 sweeping 180 degrees at 1.5 units, alpha .60 | 12-18% | 2-fold |
| `peltier` | Three axes at 0, 60, 120 degrees from r=0 to r=9.5; one branch pair per arm, 3.5 long at 45 degrees leaving r=6; centre hexagon r=2 at 1.5 units. Nothing else | 14-21% | 6-fold |
| `fan` | Ring r=9 at 1.5 units with a 40 degree gap at the 3 o'clock start; three blades as arcs from hub to ring 120 degrees apart at 2.0 units; hub circle r=2.6 at 1.5 units plus a centre dot r=1.4 fill | 15-23% | 3-fold |
| `speed` | Gauge arc r=9 sweeping 240 degrees from 150 to 30; needle from centre to r=6.5 at the level angle, ending 2 units inside the arc; hub dot r=1.8 fill | 11-16% | 1-fold |
| `led` | Waveform of three half cycles across x=2..22 around y=12 with amplitude 4.5 at 2.0 units; end ticks 1.5 units tall at alpha .55 | 9-14% | 1-fold |
| `bluetooth` | Stem (12, 3) to (12, 21); upper rune (12, 3) (17.5, 7.5) (6.5, 16.5); lower rune (12, 21) (17.5, 16.5) (6.5, 7.5); stroke 2.0 | 13-18% | 1-fold |
| `generic` | Neutral ring r=7 at 2.0 units with a centre dot r=1.6 fill. Never empty | 10-15% | 4-fold |

`generic` currently renders nothing: its painter branch is an empty `break`, and the
audit measured 0.0 percent ink in both themes. No production call site selects it
today; it survives only for tests.

## 5. Two themes, one shape

The path is identical in both themes. Only the paint differs.

| Token | Dark | Light |
|---|---|---|
| Glyph colour | accent at its own lightness, alpha 1.0 | accent darkened to L 45 +/- 4, C 0.14, so the glyph holds >= 3:1 against the tile surface |
| Tile frame | accent at alpha .38, 1 unit | outline token at alpha .55, 1 unit |
| Glow | frame only, blur 3, alpha <= .18 | none |

Measured rule: for every glyph the dark and light core coverage differ by **at most
15 percent relative**. Today `battery` measures 34.2 percent dark and 28.9 percent
light with 56.9 percent of the dark box already soft, so the two themes are not the
same icon.

## 6. Motion vocabulary

Six effects, no others. Every effect is driven by the existing `progress` value, so
goldens stay deterministic.

| Effect | Used by | Shape |
|---|---|---|
| `breath` | battery, hotside idle | opacity .85 to 1.0, sine, 2400 ms |
| `flow` | peltier, voltage rim, led | dash travel along the stroke, one pass per 2000 ms |
| `spin` | fan | 1200 ms per turn; coasting decays instead of stopping dead |
| `sweep` | speed | needle eases to the level angle in 300 ms, then holds |
| `pulse` | voltage 5V emphasis | existing rim pulse, unchanged |
| `static` | bluetooth, generic, any reduced-motion state | nothing |

Rules: at most two effects per glyph at once; nothing animates when the animation
gate says no; `disableAnimations` stops everything.

## 7. Acceptance gates

A rework is done only when every gate below has a recorded result on one commit.

| Gate | Pass condition |
|---|---|
| G1 analysis | `flutter analyze --no-fatal-infos`: 0 errors, 0 warnings |
| G2 suite | `flutter test`: every test passes, including the rewritten guard |
| G3 goldens | 10 kinds x 2 themes at 1x **and** 3x, 40 files, regenerated from the widget |
| G4 geometry guard | per glyph per theme: ink box inside 18..22 units and inside the 30 dp viewport; geometric centre within 0.75 dp of the viewport centre; core coverage inside its band in section 4; soft pixels inside the box <= 6 percent; minimum stroke >= 2.0 dp |
| G5 theme parity | dark and light core coverage differ by <= 15 percent relative |
| G6 symmetry | `peltier` 6-fold, `fan` 3-fold, `adaptive` 2-fold, `generic` 4-fold: rotated-raster difference <= 2 dp |
| G7 state distinction | every pair of distinct semantic states (battery level, hotside band, four voltage states including 5V and unknown, adaptive, peltier, fan, speed) differs by >= 8 percent of ink pixels, so "5V equals not connected" cannot return |
| G8 contrast | glyph against its tile surface >= 3:1 in both themes |
| G9 owner review | the owner approves the regenerated goldens or a device build |

## 8. Migration in four phases, each ending green

| Phase | Content | Exit |
|---|---|---|
| P1 | New `app/lib/jex_icon_geometry.dart` (paths on the 24 grid) and `app/lib/jex_icon_spec.dart` (per-kind spec, band, symmetry, motion). New painter core for the seven Home glyphs: battery, hotside, voltage, adaptive, peltier, fan, speed | G1, G2, G4, G5, G8 for those seven |
| P2 | Port `led`, `bluetooth`, `generic`; delete their legacy branches | same gates for all ten |
| P3 | Motion vocabulary wired to `progress`; reduced-motion verified; dead painters and helpers deleted | G1, G2, G6 |
| P4 | 3x goldens, state-distinction test, `DESIGN_NOTES.md` section, record | G3, G7, G9 |

Target size after P3: geometry plus painter at most 600 lines, replacing roughly
1300 lines of per-kind painting in `app/lib/jex_animated_icon.dart`.

## 9. Open owner choices

Three decisions change the result and are cheaper to settle now than after P1.

1. **Style**: stroke-only family (recommended, this document) versus keeping the
   current two-tone filled battery and fan blades. Filled survives only if the fill
   is one element, not four layers.
2. **Adaptive metaphor**: circular arrow with an arrowhead (recommended) versus a
   slider or a core symbol. The current plain arc reads as a loading spinner.
3. **`generic`**: give it the neutral ring (recommended) or remove the kind. The
   segment renders nothing today and no code path can select it visibly.

Until the owner answers, the recommended defaults in this document stand.
