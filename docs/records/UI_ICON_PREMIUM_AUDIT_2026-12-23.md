# Premium icon and motion audit — 2026-12-23

Read-only measurement of the icon and animation surface as shipped in `v1.4.2`,
before any upgrade. Authority for the current state is
`docs/design/ICON_SYSTEM.md`; the upgrade proposal is
`docs/design/ICON_MOTION_PREMIUM_SPEC.md`.

Base: `TenzoNkz/JE-Cooler-X-NewRepo` `main`
`dd619449efbe77dfb5635544242eedaa7ac5aba1a418045d3e6e74ecb80cc2e9`
(tree `6e12c7601c6f8dcf7b160e56b4139f8ad811712db1f1364173a6d2ce26c27587`),
released as `v1.4.2` from `0ae713dc`.

## What was measured, and how

| Surface | Method |
|---|---|
| Motion vocabulary and timing | read `app/lib/jex_icon_spec.dart`, `app/lib/jex_animated_icon.dart` |
| Curve usage | counted `Curves.*`, spring helpers and hardcoded durations in the icon module |
| Tile material | read `app/lib/jex_animated_glyph.dart` (`JexStatusIconTile`) |
| Visual verification coverage | listed `app/test/goldens/` and measured each PNG header |
| Accessibility path | read the Reduce Motion gate in the painter |

## Measured facts

### Motion

| Fact | Value |
|---|---|
| Effects in the vocabulary | 6: `none`, `breath`, `flow`, `spin`, `sweep`, `pulse` (`JexGlyphMotion`) |
| Loop periods | battery 2400 ms, hotside 2300, voltage 1800, adaptive 3600, peltier 3200, fan 2600 (5V) / 1250 (9V) / 620 (12V), speed 1800, led 2800, bluetooth 2800, generic 2000 |
| Curve inventory | 1 linear cycle driver, 5 `easeInOutCubic` / `easeOutCubic` tweens, 1 smoothstep helper, **0 springs** |
| Hardcoded durations | 25 `Duration(milliseconds: …)` in the icon module |
| Breath model | filled interiors only, alpha `.85 → 1.0`, cosine, outline untouched |
| Spin model | whole glyph, `phase * 2π`, adaptive at **16.7 °/s** |
| Fan model | integrated smoothstep angular-rate ramp, so position and velocity join continuously |
| Reduce Motion | honoured twice: `MediaQuery.disableAnimations` and the platform channel, both gating the ticker |

### Tile material (`JexStatusIconTile`, 38 dp)

| Property | Value |
|---|---|
| Corner | `BorderRadius.circular(size * .28)` = 10.64 dp, circular arc |
| Gradient | top-left to bottom-right, accent alpha `.018` light / `.032` dark over the base surface |
| Border | flat 1.0 dp, no corner compensation |
| Shadow | one soft shadow, blur `size * .13`, offset `(0, size * .045)`, alpha `.055` / `.24` |
| Accent transition | `AnimatedContainer`, 220 ms, `easeOutCubic` |

### Verification coverage

| Fact | Value |
|---|---|
| Golden images | 4: `home_status_icons_dark/light` (104 × 381), `jex_signal_icon_atlas_dark/light` (340 × 174) |
| Golden phases captured per glyph | **1**, a single static frame |
| Motion timing tests | none that assert curve shape, overshoot, settle time or stagger |
| Paint cost tests | none |

## Gap analysis against a premium bar

Severity: **S1** blocks a premium claim, **S2** visible craft debt, **S3** polish.

| # | Gap | Evidence | Severity |
|---|---|---|---|
| 1 | Motion has no physics. Every state change starts from rest on a cubic curve, so nothing carries velocity and nothing settles with weight. | 0 springs, 5 cubic tweens | S1 |
| 2 | Layers inside a glyph move as one. Real sets stagger their parts by 30–60 ms, which is what reads as "designed" rather than "animated". | all effects act on the whole path list at one phase | S1 |
| 3 | Breath is nearly invisible. It never touches the outline, and it only scales fill alpha by 15 %, so the mark the eye actually reads stays static. | `opacityAt` + painted-alphas rule | S1 |
| 4 | The adaptive spin cannot be read as intent. A full turn in 3600 ms is 16.7 °/s, which looks like a slow drift or a rendering artefact rather than a scanning cue. | `rotationAt`, adaptive period | S1 |
| 5 | Motion is visually untested. Four single-frame goldens cannot catch a broken stagger, a jump in a loop, or an ease that became linear. | golden inventory | S1 |
| 6 | The tile is a rounded rectangle, not a continuous-curvature squircle. At 38 dp the difference is small but a designer notices the corner's curvature discontinuity. | `BorderRadius.circular(10.64)` | S2 |
| 7 | The tile gradient is effectively invisible: alpha `.018` over a `#F3F6FA` base is a luminance delta well under 1 %, so the "material" cue does not exist. | gradient alphas | S2 |
| 8 | One flat shadow instead of a contact plus ambient pair, so the tile sits on the surface with a single soft blob rather than resting on it. | `boxShadow` list | S2 |
| 9 | A flat 1.0 dp border reads slightly heavier along the corners than along the straight edges; icon and UI sets compensate optically. | border width, corner arc | S3 |
| 10 | Value changes are plain 340–440 ms cubic tweens with no velocity carry, so a fast sensor change looks stepped rather than damped. | transition durations | S2 |
| 11 | `generic` and `bluetooth` never move, including on connect or disconnect, so a state change has no acknowledgement at all. | `motion: none`, no one-shot path | S2 |
| 12 | No paint-cost budget is asserted, so a future effect can regress frame time on a low-end device without any gate noticing. | no perf test | S2 |

## What is already good and must not regress

1. One ink geometry for all ten glyphs, measured core ink 16.8 %–31.3 %, theme drift at most 2.9 % relative.
2. Rendered contrast 3.31:1 or better in both themes, with the light-mode accent resolved upward until it passes.
3. Symmetry recall 1.000, and the guard asserts it.
4. Fan angular continuity: the smoothstep-ramped rate is integrated, so a voltage or PWM change does not snap the rotor.
5. Reduce Motion is a real path, not a comment, and it stops the ticker.
6. The four-way voltage state distinction (`5V`, `9V`, `12V`, unknown) is guarded, so "5V looks like not connected" cannot return.
7. Round caps and joins, and no blur or glow inside a glyph, which is why the mark stays crisp at 30 dp.

## Premium bar, stated as numbers

A claim of "premium" is only useful if it can fail. These are the thresholds the
upgrade must meet, and each one has a test in
`docs/design/ICON_MOTION_PREMIUM_SPEC.md`:

| Dimension | Threshold |
|---|---|
| Spring settle | 95 % of travel within 420 ms, overshoot between 2 % and 6 % for expressive elements, exactly 0 % for spatial |
| Stagger | 32–56 ms between primary and secondary layers of one glyph |
| Visible motion | breath must change total ink mass by at least 3 % at 30 dp, or it is replaced |
| Loop hygiene | every loop closes with zero jump in position, alpha and rotation at the phase wrap |
| Idle rate | an effect that implies scanning must peak at 120–240 °/s, never drift below 25 °/s |
| Tile curvature | continuous curvature (G2) squircle, exponent 4, radius 28 % of size |
| Tile depth | two shadows, contact and ambient, both derived from one light direction |
| Material cue | tile gradient luminance delta 2.5 %–4.5 %, visible but never a rainbow |
| Paint cost | 95th percentile paint ≤ 1.2 ms per 30 dp glyph on the CI runner |
| Verification | 8 phases × 10 glyphs × 2 themes in golden contact sheets, plus numeric timing tests |
| Accessibility | Reduce Motion renders the phase-0 frame exactly, contrast unchanged |

## Honest scope of this audit

- It measured code and committed artifacts. It did not render video, did not run on
  a physical device and did not time frames on real hardware; those belong to the
  execution phases and to the owner's own review.
- Hotside temperatures, voltage behaviour and every telemetry claim are untouched:
  this audit is presentation only.
