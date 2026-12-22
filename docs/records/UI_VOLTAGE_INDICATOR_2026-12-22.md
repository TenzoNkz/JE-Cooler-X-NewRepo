# UI review and Voltage indicator correction — 2026-12-22

The owner asked for a UI review of the shipped application with the Voltage indicator
as the priority, then instructed "perbaiki semuanya". This record holds the measured
findings and the evidence for the correction.

## How the review was performed

The shipped widget was rendered, not guessed at: a temporary Flutter test pumped
`JexAnimatedIcon` inside the real `JexStatusIconTile` at the production 30 dp glyph /
42 dp frame geometry, captured 5V, 9V, 12V and unknown in both themes at 8x and 14x
pixel ratio, and compared them against the other six Home indicators. The temporary
harness was deleted after the review; the permanent goldens were regenerated from the
real widget.

## Findings

| # | Finding | Evidence |
|---|---|---|
| 1 | A live 5V rail and an unknown reading rendered identically | `jexVoltageIndicatorColor` mapped `--` to the 5V red and the painter filled the bolt at 70 % for both |
| 2 | 5V used the same red family as the fire/over-temperature warnings | 5V accent `#FF4D5A` sits next to the thermal red ramp in the same row |
| 3 | The three rails were not separable without hue | fill alpha moved only 70 % → 88 %, invisible at 30 dp and empty for colour-blind users |
| 4 | The silhouette read as a paper plane, not a bolt | bounds were 0.76 wide by 0.74 tall with shallow diagonals |
| 5 | A white relief speck sat near the notch | the 14 % white inner core was clipped to a thin bolt |
| 6 | Two energy systems existed, one never rendered | `jexVoltageEnergyPath`/`jexVoltageEnergyPulsePath`/`JexVoltageEnergyMetric` and a duplicated relief path were computed and tested but never drawn |
| 7 | Submenu rail labels were low-contrast in light mode | 16 dp `5V`/`9V`/`12V` used the raw accent on `jexElevatedSurface` |
| 8 | The two contour pulses painted the outline white | the pulse stroke tracked the silhouette instead of the inner rim |

## Corrections applied

| Area | Change |
|---|---|
| Palette | `5V` `#FFB020` amber, `9V` `#52E6A2`, `12V` `#4D8CFF`; unknown `jexVoltageUnknownColor` `#8A93A5` |
| Level | Feathered bottom-up fill at 0.25 / 0.50 / 1.0 of the glyph height, matching the battery tube and thermometer |
| Unknown state | Hollow outline only, neutral accent, no glow and no pulse |
| Silhouette | Width 0.46, height 0.86, centred at (0.50, 0.49) |
| Energy | Filament API and duplicate relief path deleted; the contour pulse is clipped to the bolt and tapered |
| Submenu | Rail label colour passes through `lightThemeAccentText` against `jexElevatedSurface` |
| Tests | Contract assertions updated to the new palette, geometry and painter structure |

## Verification

- `flutter analyze --no-fatal-infos`: 0 errors, 0 warnings, 192 informational.
- `flutter test`: 368 tests pass, including the raster bounds/centering contract
  (voltage now rasterises 16 x 27 dp inside the 30 dp viewport, centred at (15, 14.5)).
- Goldens regenerated from the real widget: `home_status_icons_dark`, `home_status_icons_light`,
  `jex_signal_icon_atlas_dark`, `jex_signal_icon_atlas_light`.
- Unchanged: 30 dp glyph, 42 dp frame, 45 dp rows, connected-and-known motion gate,
  1000 ms loop, reduced-motion stop, disconnect reset, cached geometry, all six other
  indicators, every telemetry semantic.

## Not claimed

- Owner-device and OEM optical acceptance stays pending a capture from a signed build.
- No change to any voltage command, interlock, P1 frame, firmware behaviour, lock
  semantics or telemetry interpretation. The colour ramp is presentation only.
