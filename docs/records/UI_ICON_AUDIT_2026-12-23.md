# Icon audit — why the animated status glyphs do not read as one family

Measured 2026-12-23 on `main` `a28fa66137bff56eb48ac869f86f96351a9cc0e02cbe57982c232735516dfe7f`
against the four committed goldens. Owner verdict that triggered this audit: the
animated icons are not finished.

The rework authority is `docs/design/ICON_SYSTEM.md`. This file only records what is
wrong and how it was measured, so the next change can be judged against numbers
instead of taste.

## Method

For each of the ten kinds in `app/test/goldens/jex_signal_icon_atlas_{dark,light}.png`
the 48 dp tile was located from the atlas layout (8 dp padding, 60 x 76 cells, 6 dp
spacing) and the inner 30 x 30 glyph viewport was cropped. Against the dominant tile
colour:

- **core ink** — pixels with summed RGB distance above 120, i.e. the glyph itself;
- **soft pixels** — distance 24 to 120, i.e. glow, anti-aliased fringe and washed
  fills. Inside the glyph box these are bleed, not ink;
- **ink box** — bounding rectangle of core plus soft, in the 30 x 30 box;
- **centre** — box centre against (15, 15);
- **mirror IoU** — overlap of the raster with its horizontal mirror, 1.00 being
  symmetric;
- **max core width** — twice the deepest erosion step, a lower bound on the widest
  solid stroke.

Reproduce with Python and Pillow on the committed PNGs; no Flutter run is needed.

## Measurements

| Kind | Dark core | Dark soft | Light core | Light soft | Ink box dark | Max stroke dark | Mirror IoU |
|---|---|---|---|---|---|---|---|
| battery | 34.2% | 56.9% | 28.9% | 3.9% | 30 x 30 | 8 px | .98 |
| hotside | 16.9% | 9.8% | 16.4% | 2.4% | 12 x 29 | 6 px | 1.00 |
| voltage | 10.1% | 2.0% | 10.8% | 2.2% | 15 x 27 | 6 px | .25 |
| adaptive | 12.4% | 4.1% | 19.1% | 5.8% | 20 x 22 | 4 px | .59 |
| peltier | 27.6% | 11.1% | 32.8% | 8.1% | 23 x 30 | 6 px | .66 |
| fan | 21.1% | 23.3% | 35.4% | 12.7% | 26 x 26 | 8 px | .78 |
| speed | 11.7% | 10.9% | 13.8% | 7.0% | 24 x 15 | 4 px | .65 |
| led | 8.3% | 2.6% | 7.4% | 3.3% | 26 x 12 | 4 px | 1.00 |
| bluetooth | 17.6% | 3.1% | 16.4% | 3.9% | 17 x 26 | 6 px | .27 |
| generic | 0.0% | 0.0% | 0.0% | 0.0% | none | — | — |

Centre offsets from (15, 15): `bluetooth` -1.5 px horizontally in both themes,
`peltier` +1.5 px dark, everything else within +/-0.5 px.

## Defects

| # | Defect | Measured | Cause in code |
|---|---|---|---|
| D1 | Ink weight is not a family | core 8.3% to 35.4%, a 4.3x spread | each kind picks its own alphas and fills; `led` is a bare 2 px stroke while `fan` paints a 98% filled rotor |
| D2 | Stroke weight disagrees by 2x | 4 px on `led`, `adaptive`, `speed`; 8 px on `battery`, `fan` | stroke widths are `s * .008` to `s * .12`, chosen per glyph |
| D3 | Glow bleeds inside the glyph | soft pixels 56.9% (`battery`), 23.3% (`fan`), 12.7% (`fan` light) | `_drawGlow` is applied to the glyph path with blur `s * .025` to `s * .035` |
| D4 | Layered fills mud the shape | `battery` stacks a 16% accent fill, a 16% white stroke, a thermal glow and a cavity rect in one 30 dp box | `jex_animated_icon.dart` battery branch, four paints per glyph |
| D5 | The same glyph changes identity across themes | `battery` 34.2% dark vs 28.9% light with 56.9% bleed in dark; `adaptive` 12.4% vs 19.1% | dark adds glow and translucent fills; light drops them, so the two themes are not the same drawing |
| D6 | Optical boxes are unrelated | `hotside` 12 x 29, `led` 26 x 12, `fan` 26 x 26 in the same 30 dp viewport | no shared grid, each glyph drawn to its own extents |
| D7 | Rotational symmetry is broken where it should be exact | `fan` mirror IoU .78 (3 blades), `peltier` .66 (6 arms), `adaptive` .59 | blades and arms are hand-placed rather than generated on a rotation |
| D8 | `generic` renders nothing | 0.0% ink, `case generic: break;` | the branch is empty |
| D9 | `bluetooth` sits off centre | -1.5 px in both themes | asymmetric rune drawn without optical compensation |

## Why the previous guard allowed this

`app/test/jex_home_glyph_guard_test.dart` asserts only: ink coverage above 5%,
centre within 1.5 dp, no clipping (0.75 dp tolerance), and a contrast floor. Every
glyph above passes those, including the 8.3% stroke-only `led` and the 0.0%
`generic` is skipped because the guard covers seven kinds only.

The guard measured existence, not quality. It had no band per glyph, no stroke
weight check, no theme-parity check, no symmetry check and no state-distinction
check across the whole state space.

## What "fixed" means

`docs/design/ICON_SYSTEM.md` sections 4 to 7: one 24 unit grid, one 2.0 unit stroke,
one stroke-only style, glow confined to the tile frame, per-glyph ink bands, theme
parity within 15% relative, rotational symmetry where the motif demands it, and a
guard that asserts all of it, including pairwise state distinction so `5V` can never
again render like "not connected".
