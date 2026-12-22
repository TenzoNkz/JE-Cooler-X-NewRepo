# UI tooling — evaluated options and the decision

The question was whether a plugin would make the dashboard look better. This
records what was checked and what was decided, so the answer does not depend on
anyone's memory of pub.dev.

## Baseline facts

| Fact | Value | Source |
|---|---|---|
| App SDK constraint | `dart ^3.14.3` | `app/pubspec.yaml` |
| Flutter | 3.50.3 stable | local toolchain and CI pin |
| Bundled fonts | Roboto 400 / 500 / 700 / 900 as assets | `app/pubspec.yaml` |
| Icon set | `phosphor_icons 3.0.1` | `app/pubspec.yaml` |
| Product constraint | fully offline, no account, no analytics, no telemetry upload | release notes and About page |
| Dependency resolution gate | CI runs `flutter pub get --enforce-lockfile` | `.github/workflows/*.yml` |

The predecessor dashboard — the one this design copies — has **no UI plugin at
all**. Its dependencies are `flutter_blue_plus`, `firebase_core`,
`firebase_app_check`, `flutter_secure_storage`, `path`, `sqflite`,
`permission_handler` and `phosphor_icons`. Every card, toggle, glow and animated
glyph in it is `CustomPainter`, `CustomPaint`, `AnimatedContainer` and
`TweenAnimationBuilder` over shared tokens. That is where the look comes from,
not from a package.

## Candidates, checked against pub.dev

Versions and constraints read from the pub.dev API on 2026-12-22.

| Package | Latest | SDK / Flutter | Likes | Downloads / 30 d | Decision |
|---|---|---|---|---|---|
| `flutter_animate` | 4.5.2 | `>=2.17.0 <4.0.0` | 4.2k | 1.51M | **Adopt** — pure Dart, no platform code, smallest useful addition |
| `google_fonts` | 9.0.0 | `^3.13.0` / `>=3.47.0` | 6.5k | 3.91M | **Reject** — fetches font files over HTTP at runtime unless every font is bundled; that contradicts the offline product claim. Bundling a `.ttf` as an asset achieves the same result with no dependency |
| `flutter_svg` | 2.6.0 | `^3.12.0` / `>=3.44.0` | 5.9k | 7.39M | Later — only if an asset has to be vector. Current art is PNG |
| `lottie` | 3.8.2 | `^3.13.0` / `>=3.47.0` | 4.6k | 2.41M | Later — good for a spinning fan animation, but it adds `.json` assets and a second animation runtime for something the existing painter can do |
| `rive` | 0.14.11 | `>=3.6.0 <4.0.0` / `>=3.28` | 2.0k | 521k | Reject — needs `.riv` assets and an external authoring tool; heaviest option for this App's size |
| `shadcn_ui` | 0.61.2 | `>=3.11.0 <4.0.0` / `>=3.47` | 985 | 109k | Reject — a whole component language that would replace the predecessor's, which is the thing being preserved |
| `skeletonizer` | 3.0.0 | `>=3.7.0 <4.0.0` / `>=3.32` | 2.4k | 675k | Later — our unknown states are `--`, not spinners. Would only help if scanning gets a real loading phase |
| `flutter_shaders` | 0.1.5 | `^3.11.0` / `>=3.41.0` | 134 | 1.71M | Reject — fragment shaders for effects already achieved with `BoxShadow` and `MaskFilter.blur`; adds Impeller-specific risk |
| `simple_animations` | 5.3.0 | `^3.12.0` / `>=3.44.0` | 2.0k | 71k | Reject — same role as `flutter_animate` with more API surface |
| `glass_kit` | 5.0.0 | `>=3.0.0 <4.0.0` | 535 | 9k | Reject — blurred glass is a different visual language from this dark industrial one |

## Decision

1. **Add only `flutter_animate 4.5.2`.** It is pure Dart, has no platform
   channels, no assets and no network use, and covers staggered entrances, glow
   pulses and the connect transition with one API. It is also the smallest
   dependency that buys visible quality.
2. **Never add `google_fonts`.** If a technical display face is wanted, drop the
   `.ttf` into `app/assets/fonts/` and declare it next to Roboto. Offline stays
   true and the lockfile does not change.
3. **No component framework.** The look is the predecessor's; a framework would
   overwrite it. New surfaces are built from the existing tokens and painters.
4. Any adopted package must be committed together with `app/pubspec.lock`,
   because CI resolves with `--enforce-lockfile`.

## Cost of the one adoption

- `flutter_animate` is ~pure Dart; APK growth is negligible against a 22 MB
  split APK.
- It is stable rather than actively developed (last release 2024-11-25). That is
  acceptable for a declarative animation builder with no platform surface, and
  the escape hatch is that every animation can be rewritten with the built-in
  `AnimatedContainer` and `TweenAnimationBuilder` already used across the App.
- Reversible in one commit: remove the dependency, keep the widgets.

## Motion the dependency would buy, in priority order

1. Session READY transition: lock banner fade-out, control rows settling in with a short stagger, accent halo breathing once.
2. Tab switch: content fade plus 8 dp rise, replacing the current fade and slide.
3. Metric value change: count-up and a single accent flash on new firmware readings.
4. Destination highlight: brief accent sweep on the row that just changed state.

Items 1 and 3 are the ones a user notices on a phone. Item 2 is already close
with built-ins.

## Adopted in the first increment

- **`flutter_animate 4.5.2`** with one shared motion vocabulary in
  `app/lib/design/je_motion.dart` (`jeEnter`, `jeFlash`, `jeSwapIn`). Every helper
  returns the untouched child when `MediaQuery.disableAnimations` is set, so
  reduce-motion is enforced once rather than at each call site.
  - Session changes: the home verdict card is keyed by severity, so
    NOT CONNECTED to P1 SESSION READY fades and rises instead of silently
    swapping words. The locked-tab banner collapses through `AnimatedSize`.
  - Tab content: sections settle in with a 40 ms stagger.
  - Readings: a new firmware value plays one accent tint. Nothing counts up,
    because an invented intermediate number would misstate telemetry.
- **Display face: Chakra Petch SemiBold** (`app/assets/fonts/`, OFL bundled),
  used only for the brand header, the section titles and the LED effect name.
  Rows, labels and every measuring value stay on Roboto.
  - Compared against Rajdhani on the same golden: Rajdhani is a condensed
    HUD face; Chakra Petch is the squared technical face that matches the
    `JE-01` lettering moulded into the unit.
  - Both were rendered at 360 dp before choosing; the loser was removed rather
    than left as dead weight in `pubspec.yaml`.

## LED strip preview

The predecessor drew the two four-dot columns that sit on the unit's edges
(`app/lib/led_controls.dart`, radius 5.3 dp, 11.3 dp row pitch, 46 dp housing).
The successor reproduces that geometry in `app/lib/design/widgets/je_led_strip_preview.dart`
and drives the six firmware effects from the effect id rather than from a
generic icon.

- Phase and cycle come from the firmware's `LED_SYNC:<effect>,<phase>,<cycle>`
  frame, now parsed into `Telemetry.ledPhaseMs` and `ledCycleMs`, so the picture
  matches the strip on the unit instead of restarting on every rebuild.
- With no session the strip stays dark and the card says so; a lit preview only
  appears when the firmware reports `RGB:ON`.
- Static and rainbow hold one frame; breath, comet, dual chase and left-right
  animate. Reduced motion stops the clock but keeps the current phase.
- The preview is presentation only: it reads state and sends nothing.

## Verification loop — adopted 2026-12-22

The tooling question was answered twice: once for packages (above) and once for
the loop that proves a change is an improvement. The loop is what was missing,
not a widget library.

| Tool | Role | Status |
|---|---|---|
| `docs/design/mocks/render.py` + headless Chromium | Renders an approved HTML mock at an exact dp size, so a mock frame and an app frame share one pixel grid | **Adopted** |
| `scripts/ui_diff.py` (`pixelmatch`) | Reports differing pixels and percentage between two frames, and writes a diff image | **Adopted** |
| `app/test/ui/golden/` | 11 frames at 320/360/412/430 dp, both themes, every tab | **Existing, regenerated** |
| `alchemist 0.15.0` | Multi-size golden scenarios in one test | Re-checked, **not adopted** — the existing harness already renders arbitrary sizes and CI already runs them, so the package would duplicate working infrastructure |
| `forui 0.28.1` | Minimalist component library | Re-checked, **not adopted** — it requires wrapping the app in `FTheme`, which replaces the token layer; same objection as `shadcn_ui` |
| `flutter_svg 2.6.0` | Vector glyphs from SVG | Re-checked, **not adopted for the instruments** — the glyphs must carry a magnitude (mercury height, battery fill, gauge needle), which a static SVG path cannot do without a second layer. `CustomPainter` is the correct tool; `flutter_svg` stays reserved for a future brand vector |

Measured results of the first instrument pass:

- App home frame, v1.2.1 golden versus instrument golden: **6.62 %** of pixels
  changed at 1080 × 2400 (`scripts/ui_diff.py`).
- Approved mock versus app home, top 1120 px band: **10.55 %** — the remaining
  distance is the product render position, the notification card and the tab
  strip, which the mock does not model at that height.

A change is reported with its delta, not with an adjective.
