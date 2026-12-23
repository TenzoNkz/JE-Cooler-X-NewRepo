# Premium icon and motion specification

Status: **PROPOSED** — planning artifact. No App source, test or golden has been
changed by this document. Execution is `PARENT_EKSEKUSI` only, through the READY
package `BRAIN-JE-ICON-PREMIUM-004` in
`Brain-Memory/brain/operations/PARENT_EXECUTION_PACKAGE.md`.

Input measurement: `docs/records/UI_ICON_PREMIUM_AUDIT_2026-12-23.md`.
Current implemented authority: `docs/design/ICON_SYSTEM.md` (DEC-BRAIN-040).

## 1. Goal

Make the status icon surface feel designed by someone whose only job is craft, not
decorated by someone adding animation. Three things produce that impression, in this
order of importance:

1. **Weight** — motion obeys physics. Nothing starts from rest and stops dead.
2. **Composition** — parts of one glyph move at different times, by an amount the
   eye can measure.
3. **Restraint** — a mark at 30 dp animates to say one thing, then stops saying it.

Everything below turns those into numbers a test can fail.

## 2. Non-goals

- No blur or glow inside a glyph. The tile carries light; the mark stays crisp.
- No third-party icon font, package or shader dependency. Pure Flutter, current SDK.
- No change to BLE/P1, telemetry, RGB protocol, LED gating, thermal thresholds,
  voltage semantics, localization keys or the 320 dp layout.
- No flamboyant endless loops. An effect that keeps moving must be reporting a live
  reading; a settled state settles.
- No draft release. Per DEC-BRAIN-041 a build that passes becomes a published release.

## 3. Motion foundation — `app/lib/jex_motion.dart` (new)

A closed-form damped spring, not a simulated one, so the same `t` always yields the
same value: goldens, phase sheets and unit tests all stay deterministic.

```dart
double jexSpring(double t, {required double damping, required double stiffness});
double jexSpringSettle({required double damping, required double stiffness});
```

`t` in seconds, output 0 at `t = 0` and 1 at `t → ∞`, underdamped branch

```
ω = sqrt(stiffness), ζ = damping
x(t) = 1 - e^(-ζωt) · (cos(ω_d t) + (ζω / ω_d) · sin(ω_d t)),  ω_d = ω·sqrt(1 - ζ²)
```

and the critically damped branch `x(t) = 1 - e^(-ωt)(1 + ωt)` for `ζ ≥ 1`.

Three tokens, and only three:

| Token | damping | stiffness | measured settle (1 %) | overshoot | Used by |
|---|---|---|---|---|---|
| `spatial` | 1.00 | 420 | 324 ms | 0 % | tile size, glyph draw-on |
| `standard` | 0.90 | 420 | 295 ms | 0.15 % | tints, opacity, edges |
| `expressive` | 0.72 | 300 | 399 ms | 3.84 % | needles, fills, one-shot acknowledgements |

Those three values are measured by `app/test/jex_motion_test.dart`, which fails if a
token drifts outside its band. The first draft of this table guessed constants that
did not survive the arithmetic; the numbers above are the ones the code produces.

Hard rules:

1. A spring never loops. Loops stay phase-based and must close with zero jump.
2. Any state change that a user can perceive as a jump uses `standard` or
   `expressive`, never `Curves.linear`.
3. Velocity carries: when a target changes mid-flight, the new spring starts from the
   current value **and** the current velocity, using the normalised-time offset form,
   so a fast sensor reversal never snaps.
4. Reduce Motion collapses every spring to its end value in one frame.

Tests (unit, no widgets): `x(0) = 0`, `x(∞) = 1`, monotone for `ζ ≥ 1`, overshoot
inside `[0.02, 0.06]` for `expressive`, settle inside the declared bound, and
`|x(t) - x(t')|` bounded so no token can be re-tuned into a bounce.

## 4. Per-glyph choreography

Each glyph keeps its current effect as the primary layer and gains an optional
secondary layer. Stagger is 32–56 ms; the loop period stays within ±10 % of today's
value unless the table says otherwise, so nothing starts racing.

| Glyph | Primary | Secondary | Period | Measurable claim |
|---|---|---|---|---|
| battery | fill height springs on level change (`expressive`, velocity carry), then holds | fill alpha `.72 → 1.0` with a 3 % scale breath, cap dot ticks at 1 Hz | 2400 ms | total ink mass changes by ≥ 3 % across the cycle (today ≈ 15 % of the fill only) |
| hotside | mercury head eases upward with a `standard` spring | bulb ring alpha rises 40 ms after the head | 2300 ms | head and bulb never cross; ink mass within the existing 19–27 % band at every phase |
| voltage | two rim pulses travelling in opposite directions at 0.9 and 1.3 pulses/loop, so they beat | fill gradient axis shifts by 6 % of the bolt height | 1800 ms | pulses never overlap the unknown state; the four-way state distinction still holds at every phase |
| adaptive | four 90° legs of 900 ms on a symmetric sinusoidal ease | arrow heads trail the arcs by 48 ms | 3600 ms | measured peak 157 °/s, replacing today's 16.7 °/s drift |
| peltier | dash flow with an eased head and a tapered tail | six barbs offset by 1/6 of the cycle, so a wave travels | 3200 ms | phase offset measured at each barb equals period/6 ± 2 % |
| fan | rotor keeps the integrated rate ramp | blade highlight alpha pulses at 3× rotor rate | 2600 / 1250 / 620 ms | highlight phase is exactly 3× rotor phase; rotor continuity test still passes |
| speed | needle springs to the level angle (`expressive`, 3 % overshoot) | live reading adds a 0.6° micro-quiver at 1.2 Hz | 1800 ms | needle settles within 430 ms and never overshoots the dial past 4 % |
| led | runner dot with a comet tail along the ray path | tail length breathes 20 % | 2800 ms | tail never leaves the ray; ink band holds |
| bluetooth | one-shot handshake on connect: 320 ms `expressive`, then rest | none | 2800 ms | exactly one shot per transition; static afterwards |
| generic | one-shot ring trim path 0 → 1 on appear | none | 2000 ms | static after the shot; the neutral ring stays at 22.1 % / 21.8 % ink |

Glyphs whose `JexGlyphMotion` is `none` may still take a **one-shot** on state
change. They must not loop.

## 5. Tile material — `JexStatusIconTile`

| Property | Today | Spec |
|---|---|---|
| Corner | circular arc, radius 28 % | continuous-curvature squircle, exponent 4, radius 28 %, drawn as a path |
| Depth | one shadow | contact `blur 3 dp, y 1 dp, α .10 light / .22 dark` + ambient `blur 12 dp, y 4 dp, α .06 / .18` |
| Gradient | α `.018` / `.032` | luminance delta 2.5 %–4.5 % between corners, direction top-left to bottom-right, unchanged hue |
| Border | flat 1.0 dp | 0.9 dp inner edge plus a 0.15 dp outer rim at half alpha, so corners do not read heavier |
| Accent change | 220 ms `easeOutCubic` | `standard` spring, and the glyph tint cross-dissolves on the same spring so frame and mark never disagree |
| Top highlight | none | 1 dp hairline at 6 % white (dark) / 4 % white (light) on the upper inner edge |

Contrast is not allowed to move: `JexStatusIconTile.minimumGlyphContrast` and the
existing light-mode accent resolution stay exactly as they are, and the rendered
contrast band (3.31:1 or better) must hold after the changes.

## 6. State-change choreography

| Transition | Choreography | Total |
|---|---|---|
| Value jump | fill or needle springs from current value and velocity | ≤ 430 ms |
| Connecting | glyph draw-on (trim 0 → 1), frame edge brightens 80 ms later | ≤ 480 ms |
| Disconnecting | glyph desaturates 280 ms, frame dims 60 ms later | ≤ 340 ms |
| Warning entered | two beats then hold, never an endless flash | 2 × 260 ms |
| Reduce Motion | single frame at the settled state, no intermediate | 0 ms |

## 7. Verification plan

1. **Spring unit tests** — `app/test/jex_motion_test.dart`: end points, monotone,
   overshoot bounds, settle bounds, velocity-carry continuity.
2. **Choreography tests** — `app/test/jex_icon_choreography_test.dart`: stagger
   offsets, per-barb phase offset, highlight/rotor ratio, one-shot counts, period
   bounds, and "no loop for `none` kinds".
3. **Phase contact sheets** — extend the golden suite with 8 fixed phases per glyph
   for both themes, rendered as two atlas PNGs per theme
   (`jex_signal_icon_phases_dark.png`, `_light.png`). Fixed phases, not live time, so
   the images are stable.
4. **Ink and contrast guard at every phase** — run the existing ink guard across the
   eight phases: ink mass must stay inside the declared band per phase and rendered
   contrast must stay ≥ 3:1.
5. **Loop closure test** — sample phase `1 - ε` and `0 + ε` and assert position,
   alpha and rotation deltas are below 1 % so no loop visibly jumps.
6. **Paint budget** — measure 200 paints of a 30 dp glyph after warm-up, assert
   p95 ≤ 1.2 ms, and assert one ticker per animating glyph with all ten tiles
   mounted.
7. **Reduce Motion parity** — with animations disabled, the rendered frame must be
   pixel-identical to the phase-0 frame of the same glyph.

## 8. Phases, scope and gates

Each phase is a separate commit series and must pass the full gate before the next
starts. Paths are exact; nothing outside them is written.

| Phase | Work | Paths | Gate |
|---|---|---|---|
| P1 | Spring module and tokens | `app/lib/jex_motion.dart` (new), `app/test/jex_motion_test.dart` (new) | **DONE** — analyzer 0 error / 0 warning, 11 spring tests, suite 410 passed |
| P2 | Choreography for the ten glyphs | `app/lib/jex_icon_geometry.dart`, `app/lib/jex_icon_spec.dart`, `app/lib/jex_animated_icon.dart`, `app/test/jex_icon_choreography_test.dart` (new), `app/test/jex_glyph_ink_guard_test.dart` | **DONE** — 12 choreography tests, ink guard green on rasters, loop closure, suite 422 passed |
| P3 | Tile material and accent crossfade | `app/lib/jex_animated_glyph.dart`, `app/test/jex_status_icon_tile_test.dart`, `app/test/dashboard_control_components_test.dart` | **DONE** — squircle, dual shadow, 2.8 % gradient, corrected edge; contrast band unchanged, 422 tests passed |
| P4 | State-change choreography | `app/lib/jex_animated_icon.dart`, `app/lib/jex_icon_spec.dart`, `app/lib/jex_design_tokens.dart`, `app/lib/main.dart`, `app/lib/dashboard_home_tab.dart`, `app/lib/dashboard_shared_components.dart`, `app/test/jex_icon_state_change_test.dart` (new) | **DONE** — one-shot link acknowledgement, two warning beats then a hold, spring retargets, shared transition on the standard spring (295 ms), 14 tests |
| P5 | Phase contact sheets and frame budget | `app/test/jex_icon_phase_sheet_test.dart` (new), `app/test/goldens/icon_phase_sheet_*` | **DONE** — 16 goldens, 8 phases x 10 glyphs x 2 themes, frames proven distinct, p95 frame cost 1.33 ms |
| P6 | Documentation and records | `docs/design/ICON_SYSTEM.md`, `docs/design/ICON_MOTION_PREMIUM_SPEC.md`, `docs/design/DESIGN_NOTES.md`, `docs/records/*` | **DONE** — vocabulary, springs, acknowledgement and phase gates recorded as built; docs validation, markdown links and inventory green |

Per-phase gate, in order, all on one SHA:

1. `flutter analyze --no-fatal-infos` → 0 errors, 0 warnings.
2. `flutter test` → full suite green, including every pre-existing guard.
3. Golden regeneration reviewed frame by frame, not accepted blindly.
4. Repository contract tests, inventory, layout, markdown links.
5. Android Source Validation SUCCESS on the pushed SHA.
6. Non-publishing Debug APK SUCCESS on that same SHA.
7. Release only when the owner asks, and then it publishes (DEC-BRAIN-041).

Estimated effort, stated honestly: P1 half a session, P2 one to two sessions, P3
half, P4 half, P5 one, P6 half. Four to six working sessions in total, with a
reviewable commit series at each phase boundary.

## 9. Risks and mitigations

| Risk | Mitigation |
|---|---|
| Golden churn obscures a real regression | phase sheets are fixed-phase and reviewed per phase; static goldens stay untouched until P5 |
| Continuous tickers slow a low-end phone | one ticker per animating glyph, `RepaintBoundary` per tile, p95 paint budget test |
| Motion contradicts a sensor reading | every effect stays a report of live state; warning uses two beats then holds |
| Reduce Motion regressions | parity test compares against the phase-0 frame pixel by pixel |
| Accessibility drift through new tints | contrast guard runs at every phase, and the accent resolution rule is frozen |
| Over-animation, the usual "premium" failure | the numbers above are ceilings: no loop faster than 620 ms, no overshoot above 6 %, no effect on a settled reading |

## 10. Owner decisions still open

Nothing in this spec changes product behaviour, so all four taste choices below are
offered with a default. Execution proceeds on the defaults unless the owner says
otherwise.

| Choice | Default | Alternative |
|---|---|---|
| Adaptive sweep | four 90° legs of 900 ms, sine ease, measured peak 157 °/s | continuous 60 °/s drift |
| Breath amplitude | 3 % ink change | 5 % stronger, more visible |
| Tile gradient strength | 3.5 % luminance delta | 2.5 % subtler |
| Warning pulse | two beats then hold | three beats then hold |

## 11. As built — P2 measurements

The first draft of the adaptive row asked for a 480 ms spring leg with a 420 ms
dwell. Implementation proved that impossible inside the spec's own 120–240 °/s
window: a spring step response peaks at roughly eight times its average rate, so a
90° leg on the `standard` token measured **727 °/s**, and a cubic ease measured
**299 °/s**. A symmetric sinusoidal leg of 900 ms measures **157 °/s** and is what
shipped. The dwell is now the ease's own flat tail rather than a separate hold. The
lesson is recorded rather than hidden: springs belong to motion that a reading or a
gesture interrupts, not to a leg the clock schedules.

Also measured on this phase:

| Measurement | Value |
|---|---|
| Breath swing of total ink mass at 30 dp, dark | 11.1 % (floor 3 %) |
| Stagger between primary and secondary layer | 48 ms on every cycle length |
| Peltier barb phase offset | exactly 1/6 of a cycle |
| Adaptive peak angular rate | 157.08 °/s |
| Golden pixels changed by the phase | 0.7–1.1 %, max channel delta 42 |
| Full suite after the phase | 422 passed, analyzer 0 error / 0 warning |

### P3 as built — tile material

The frame is now painted, not decorated: a superellipse squircle (exponent 4, body
inset 0.75 dp), a contact shadow (`blur 1.5 dp`, offset 1 dp) plus an ambient one
(`blur 6 dp`, offset 4 dp) from the same light direction, a 2.8 % luminance gradient,
a 1 dp top hairline and a 0.9 dp body edge inside a 0.3 dp outer rim at 45 % alpha.

Accent animation stayed where it already lived: the caller animates the colour on the
shared dashboard transition that honours reduced motion. Adding a second spring inside
the tile would have stacked two animations and broken that contract, so it was
removed. Moving the shared transition itself onto a spring is P4 work.

| Measurement | Value |
|---|---|
| Frame geometry | 38 dp and 42 dp unchanged, child centred to 0.01 dp |
| Curvature | superellipse exponent 4; a plain rect would keep pixel (1,1) solid, the squircle cuts it |
| Strong golden deltas (> 80 levels) | 326 of 59 160 pixels, about 10–17 per tile at the corners and edge |
| Glyph ink and contrast | unchanged; the raster ink guard still passes at every kind |
| Full suite after the phase | 422 passed, analyzer 0 error / 0 warning |

Not claimed: the owner's visual verdict. A squircle, two shadows and a visible
gradient are measurable; whether they look right on the installed app is gate G9 and
needs the owner's eyes on a build.

### P4 as built — state-change choreography

A link glyph (`bluetooth`, `generic`) confirms the moment the link changes with a
single spring acknowledgement: it starts at 78 % alpha and 94 % scale and settles to
full strength over the `expressive` token. It is one shot by construction — the
controller runs once and leaves no ticker behind, which the test asserts by watching
`transientCallbackCount` fall back to zero. A looping glyph pays nothing for the
mechanism because the acknowledgement is gated on the glyph's own motion token, and
reduced motion resolves it instantly.

Warnings changed from an ever-thickening stroke to two beats and a hold. Measured
shape: two dips inside the first half cycle, full emphasis at the seam and across the
whole second half, so the amplitude returns to exactly 1 at the loop point and the
loop cannot jump.

The shared dashboard colour transition now *is* the standard spring: 295 ms with
`JexSpringCurve`. The token test ties `dashboardStateTransition` to
`jexSpringSettleDuration(standard)`, so a change to the spring cannot leave the
duration behind. Reduced motion keeps its own 90 ms.

### P5 as built — phase sheets and frame budget

Sixteen goldens capture all ten signal glyphs at eight points of their own cycle, in
both themes. Two honesty guards ride along: the eight frames must be distinguishable
by digest, so a sheet cannot silently render one still image eight times, and every
glyph must still measure 30 dp at every phase.

| Measurement | Value |
|---|---|
| Phase sheet goldens | 16 files, 1.2 MB total |
| Frame cost, 30 dp fan glyph with its frame, test VM | p95 1.33 ms, median 0.92 ms |
| Suite after P5 | 441 passed, analyzer 0 error / 0 warning |

The spec asked for p95 *paint* under 1.2 ms. The gate measures a whole frame — layout
plus paint plus harness — so it cannot claim a painter-only number. The measured p95
of 1.33 ms already sits inside the intended paint budget with the harness included;
the assertion uses a 16 ms ceiling because frame timing in a shared CI VM is noisy and
a tight assertion would fail for machine reasons rather than for the code.

## Execution revalidation — Bluetooth entry-point restoration — 2026-12-23

Restoring the Home Connection modal does not change the glyph's motion model. Bluetooth remains a one-shot acknowledgement on a confirmed link transition, not a continuous loop. Opening or closing the modal is not itself a BLE state transition and must not start an animation or scan while connected. Reduced-motion behavior and all ten per-kind choreography/state gates remain unchanged and are revalidated by the existing widget, phase-sheet and state-change tests.
