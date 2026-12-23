## Current execution — connected Bluetooth popup and ten-kind glyph revalidation — 2026-12-23

**Status: implementation and exact-SHA CI pending.** Home Bluetooth now has one intent: open the existing Connection modal whether linked or not. A connected modal presents the active device name and connected state, has no discovery stream or scan-on-open path, and disconnects only through its explicit action. The disconnected modal keeps the existing permission-aware scan flow and the single BLE/GATT owner. The ten-kind JEX Signal geometry/motion implementation is already present and separately guarded; this increment preserves its tested 30 dp visual baseline rather than changing raster assets without the Flutter golden renderer. See docs/records/UI_INDICATOR_REWORK_2026-12-23.md for scope, tests and evidence boundaries.
## Premium icon and motion upgrade — 2026-12-23

**Status: IMPLEMENTED in source; source validation, Flutter suite and goldens pass. Owner-device visual acceptance is pending (gate G9).** The owner called the icons "lumayan" and asked for professional-designer motion, then authorised execution. Authority lives in `DEC-JE-002-PREMIUM_ICON_MOTION.md`, thresholds in `ICON_MOTION_PREMIUM_SPEC.md`, and the implemented vocabulary in `ICON_SYSTEM.md`. Every earlier geometry, contrast, voltage-state, localization and reduced-motion contract stays in force.

What changed, in measured terms:

1. **Motion has a physical model.** Three analytic spring tokens replace ad-hoc curves: settle 324 / 295 / 399 ms and overshoot 0 / 0.15 / 3.84 %, with a retarget that carries velocity so a reversing sensor never snaps. The shared dashboard colour transition uses the standard token for both duration and curve, tied together by a token test.
2. **The motion was too small to see.** The breath moved glyph mass by 0.0006; it now moves 11.1 % while the outline keeps full strength, so 3:1 boundary contrast survives the deepest phase. The adaptive sweep drifted at 16.7 °/s; it now walks four 90° legs and peaks at 157 °/s. Secondary layers trail by exactly 48 ms, the peltier barbs form a one-sixth wave, and the rotor highlight runs at three times the rotor.
3. **The frame became a material.** A painted superellipse squircle replaces the rounded rectangle: two shadows from one light direction, a 2.8 % luminance gradient, a top hairline, and an edge corrected so corners do not read heavier than straight runs.
4. **State changes acknowledge themselves once.** A link glyph confirms a connection change with one spring acknowledgement and then stays still; a warning beats twice and holds. Reduced motion resolves both instantly, and nothing leaves a ticker running.
5. **Motion is tested, not eyeballed.** Sixteen goldens capture eight phases of all ten glyphs in both themes, the phases are proven distinct so the sheet cannot pass as one still image, and a frame-cost gate keeps a 30 dp glyph at p95 1.33 ms.

Rejected on evidence: a spring-driven 90° sweep leg measured 727 °/s and a cubic ease 299 °/s, both outside the spec's own 120–240 °/s window, so scheduled legs use a sinusoidal ease.

## Owner-directed Home Voltage indicator legibility correction — 2026-12-22

**Status: IMPLEMENTED; source validation and Flutter goldens pass. Owner-device visual acceptance is pending a fresh capture from a signed build.** The owner asked for a UI review with the Voltage indicator as the priority, then said "perbaiki semuanya". This entry supersedes the Voltage-specific colour mapping, bolt silhouette, fill treatment and the inner-filament pulse language recorded on 2026-12-02 and 2026-12-09; the 30 dp glyph / 42 dp frame / 45 dp row geometry, connected-and-known-value motion gate, reduced-motion handling, controller lifecycle and every non-Voltage icon stay in force.

Measured defects on the shipped 1.4.0 build:

1. **A live 5V rail and an unknown reading were identical.** `jexVoltageIndicatorColor` returned the same red for `5V` and for `--`, and the painter filled the bolt at 70 % for both, so "not connected" looked exactly like "5V selected".
2. **Red meant two opposite things.** 5V used the same red family as the fire and over-temperature warnings, so a normal low rail looked like an alarm.
3. **Level was not readable.** 5V/9V/12V differed only by hue and by 70–88 % fill alpha, which is invisible at 30 dp and empty for colour-blind users.
4. **The silhouette read as a paper plane.** The bolt was wider (0.76 size) than tall (0.74 size) with shallow diagonals, and the white relief path left a visible speck near the notch.
5. **Two energy systems, one of them dead.** The painter drew white pulses on the outer contour while a second "internal filament" pulse, its metric and a duplicated relief path were computed, tested and never rendered.
6. **Submenu rail labels were low-contrast in light mode.** The 16 dp `5V`/`9V`/`12V` label used the raw accent on an elevated light surface.

Corrections:

- **Palette ramps warm to cold with cooling strength:** `5V` amber `#FFB020`, `9V` green `#52E6A2`, `12V` blue `#4D8CFF`. Red is reserved for warnings. An unknown reading uses the neutral `jexVoltageUnknownColor` `#8A93A5`.
- **The accent climbs the bolt with the selected rail** through a feathered bottom-up fill (`0.25`/`0.50`/`1.0`), mirroring the battery tube and thermometer in the same row. A zero level stays hollow, so "no reading" can never look like a live rail.
- **The bolt is a tall, centred silhouette** (width `0.46 size`, height `0.86 size`, centre `(0.50, 0.49)`), so the two long edges read as a lightning bolt at 26–30 dp.
- **One energy system.** The internal-filament API and the duplicated relief path were deleted; the surviving contour pulse is clipped to the bolt and tapered so it reads as a spark on the inner rim rather than a white outline.
- **Light-mode submenu labels** pass through `lightThemeAccentText` against `jexElevatedSurface`, so the rail text keeps the accent but meets contrast.
- Preserved: motion gate on connected-and-known, 1000 ms loop, reduced-motion stop, disconnect reset, cached geometry, light/dark theme separation, all non-Voltage icons and every telemetry semantic.

Acceptance evidence is recorded in `docs/records/UI_VOLTAGE_INDICATOR_2026-12-22.md`.

---

## Owner-approved Home status-icon size and alignment correction — 2026-12-09

**Status: IMPLEMENTED; SOURCE VALIDATION AND SIGNED RELEASE VERIFIED.** The owner reported that the seven Home status icons looked too small and untidy. This correction supersedes only the earlier Home metric dimensions; screenshot-2 icon silhouettes, colours, layout hierarchy and runtime behavior remain in force. Installed Android/OEM optical acceptance is pending a fresh owner-device capture.

- All seven Home metric glyphs use a shared **30 dp viewport** inside a **42 dp `JexStatusIconTile`**. Their icon column and row remain **45 dp** high/wide, leaving 1.5 dp clearance around the frame and preserving the existing **6 dp** frame-to-label gap.
- The dimensions are centralized in `JexLayoutTokens`: `homeMetricIconGlyphSize`, `homeMetricIconFrameSize` and `homeMetricIconColumnWidth`. Keep `homeMetricRowHeight` at 45 dp.
- Apply the same dimensions to Battery, Hotside, Voltage, Adaptive, Peltier, Fan and Fan Speed. Do not add per-icon scale exceptions or distort painter paths.
- Preserve screenshot-2 vector silhouettes, semantic accents, telemetry semantics, connected/known-value gates, reduced-motion, animation phase/state ownership and controller lifecycle. Header Bluetooth/Settings, control-row tiles, product image and Home composition remain unchanged.
- Acceptance requires 30 dp glyph rasters centered/unclipped within 42 dp frames in both themes, actual Home Dark/Light goldens, all seven 45 dp rows, no overflow, formatter, analyzer, full Flutter tests and unified repository/task-slot/Markdown validation.
- Flutter goldens verify source rendering only. Installed Android/OEM visual acceptance remains **VISUAL NOT VERIFIED** until a fresh capture from the new signed APK is reviewed.

---

## Owner-directed restoration to screenshot 2 / legacy Home icon visuals — 2026-12-09

**Status: RESTORATION IMPLEMENTED; source-level validation and Flutter golden review passed.** The owner explicitly rejected the handcrafted ten-kind icon-engine appearance in the installed application and supplied a two-image comparison. Screenshot 2 is the required visual target; the earlier JEX Signal painter construction has been restored without rolling back the application.

- Historical source reference: commit `f457549fcd4285b61c7317d1f6aae324d7aef8a3`; retain its legacy `_JexIconPainter` case geometry and helpers while preserving the current state/controller prefix and public `JexAnimatedIcon` API.
- Home Settings must use the earlier static Phosphor outline gear again. The handcrafted Settings painter is no longer the Home icon target. Phosphor remains an existing dependency and may continue to serve other static action icons.
- Restore the seven screenshot-2 status signatures: hollow battery outline, slim thermometer with bulb and marks, classic angular lightning bolt, circular adaptive arrows, six-branch Peltier frost crystal, filled three-blade fan rotor and analog speedometer with eleven graduations.
- This screenshot-2 restoration changed icon shape only. Its original 26 dp glyph / 38 dp frame dimensions were superseded by the owner-approved Home size correction at the top of this file; its 45 dp row and overall composition remain.
- Preserve current telemetry/state contracts, current animation-controller lifecycle, phase continuity, fan coast, PWM retarget, unknown/disconnected handling and reduced-motion behavior. Do not revert the app to a historical whole-tree snapshot.
- Rebuild four Flutter golden PNGs (Home/atlas, dark/light) and inspect them. CI goldens do not establish installed Android/OEM acceptance.
- This owner direction supersedes the visual intent of `JE-APP-HANDCRAFTED-ICON-ENGINE-009`; task 009 and its signed Release remain immutable completed history. The restoration is a distinct implementation/build task.
## Second-pass handcrafted JEX Signal icon reconstruction — 2026-12-09

**Status: SUPERSEDED BY THE OWNER-DIRECTED SCREENSHOT-2 RESTORATION ABOVE.** The owner rejected this handcrafted visual direction after installed-app comparison. Keep this section as historical design context only; its Home-specific shape and Settings-cog requirements are no longer approved.

- The seven Home metrics must be individually authored vector constructions on the existing 24-unit canvas: segmented thermal battery pack, industrial thermocouple/probe, layered tall Voltage bolt with internal energy, directional adaptive flow controller, split-plate thermoelectric module, three-blade rotor, and graduated tachometer.
- LED, Bluetooth, and generic signal glyphs remain part of the same ten-kind manual family. The Home Settings gear is also a bespoke Canvas glyph. The Home metric/settings surface must not use Phosphor/Material/Lucide/Font Awesome/other icon-font glyphs as fallback symbols.
- Build paths, facets, recessed channels, metal edges, highlights and contact geometry directly with Flutter Canvas, Path, and Paint. Do not simulate craftsmanship by stacking broad glows, random gradients, generic circles, glass cards or unrelated 3D effects.
- The icon size contract remains 26 dp for all seven Home metrics, 38 dp shared tiles, 45 dp rows, 42 dp control tiles and the existing 22 dp control glyph. Keep semantic accents and dark/light theme contrast.
- Preserve all ten JexAnimatedIconKind values and every existing animation/state policy: Battery/Hotside live telemetry, Voltage 5V/9V/12V mapping and clipped inner energy path, Adaptive/LED confirmed-state gating, visual-only voltage-derived Peltier frost, phase-continuous voltage/PWM Fan rotation and coast, actual smoothed PWM Speed needle, Bluetooth connection state, unknown/off/disconnected stable poses, reduced-motion, controller lifecycle and disposal.
- Phosphor remains available for unrelated static action affordances on other screens; it is explicitly not used to construct the Home metrics, their fallbacks or the Home Settings cog.
- Acceptance requires actual Flutter-rendered dark/light Home and ten-kind atlas goldens, geometry/raster inspection, formatter, analyzer, complete Flutter tests, repository/task-slot/Markdown validation and the existing signed-release integrity pipeline. Hosted CI goldens do not equal installed Android/OEM visual acceptance.

---

## Owner-approved JEX Signal icon and motion-system rework — 2026-12-09

**Status: HISTORICAL RELEASE 009 PRESERVED; HOME VISUAL DIRECTION SUPERSEDED.** The signed APK/source ZIP remain immutable on `jexfyz-latest`, but the owner later rejected this handcrafted icon appearance in the installed app and selected screenshot 2 as the approved Home visual target. The separate restoration now uses the historical painter geometry while retaining the current animation/state layer. Android/OEM screenshot acceptance of the restored build remains VISUAL NOT VERIFIED.

### Visual language

- One 24-unit vector grid for every status glyph, centered in its viewport. Shared round caps/joins and consistent optical stroke weight; no extruded 3D treatment, thick blur glow or arbitrary stacked highlights.
- Semantic accent stays on the glyph; a single reusable `JexStatusIconTile` provides the neutral dark/light surface, subtle accent edge, soft elevation and proportional radius. Home uses 38 dp frames and 26 dp glyphs; output control rows use 42 dp frames and 22 dp glyphs.
- The family contains distinct, immediately recognizable forms: segmented Battery, fluid Thermometer, inner-filament Voltage bolt, directional Adaptive loop, six-arm Peltier crystal, three-blade Fan, semi-circle Speed gauge, LED lens, Bluetooth rune and neutral Generic spark.
- Dark and light variants use the same geometry and deliberate optical weight; only semantic contrast/surface roles change.

### Motion and telemetry language

- Battery and Hotside move only while connected with valid temperature telemetry; thermal level and warning intensity remain the sole source for their fill/indicator.
- Voltage retains 5V red / 9V green / 12V blue; the bolt stays stationary while its inner energy pulse travels on the clipped internal filament.
- Adaptive and LED motion only when their firmware output is confirmed active. Peltier frost intensity and particle count remain visual-only, voltage-level derived and connected/active gated.
- Fan remains a single three-blade rotor whose angular velocity follows the existing voltage/PWM policy, with phase-continuous retarget and coast to rest. Speed gauge follows only the confirmed/smoothed PWM level and never runs a decorative loop.
- Bluetooth is static and connection-coloured; Generic remains a static neutral mark.
- Disconnected/unknown and OFF states settle to clean, legible static poses. MediaQuery/platform reduced motion disables autonomous loops; state updates remain visible. Existing controller disposal, ticker cancellation, disconnect reset and widget retarget semantics remain authoritative.

### Acceptance and evidence

- All ten status kinds are captured in actual Flutter dark/light atlas goldens, in addition to the actual Home dark/light family goldens.
- Home and output rows consume the same shared tile implementation. Regression tests cover frame geometry/theme, all-kind rendering, centered/clipped glyphs, value-state presentation, voltage pulse, fan phase continuity/coast, reduced-motion, disconnect and lifecycle.
- Unified Validation Only must pass formatter, analyzer, all Flutter tests, repository/task-slot and Markdown checks on one exact source SHA before a linked V2 signed Release is created.
- This source-level CI evidence is not a substitute for the installed Android/OEM screen: actual package installation and device screenshot review remain **VISUAL NOT VERIFIED**.

---

## Completed historical Home Voltage visual restoration — 2026-12-09

**Status: COMPLETED; SUPERSEDED VISUALLY BY THE TEN-KIND JEX SIGNAL REWORK.** The latest two-image comparison supersedes the 32 dp optical-size exception. The intended target is the prior APK shown in owner image 2, not the most recent APK shown in image 1.

- **Visual target:** restore the tall, slender lightning-bolt silhouette with its inset pink/red relief and layered depth. The current broad, flat solid bolt is not the approved appearance.
- **Home size contract:** render Voltage at 26 × 26 dp, matching the other six Home metric glyphs. Keep the 38 × 38 dp tile and 45 dp metric row unchanged.
- **Painter contract:** use the earlier normalized outline (x 0.18–0.82, y 0.07–0.925), restore the clipped inner-core highlight plus accent/depth layers, and retain the stationary outer silhouette. Keep the current internal energy pulse clipped inside the restored bolt; do not return to the former perimeter tracer or add a broad halo.
- **Preserved behavior:** 5V red / 9V green / 12V blue, unknown/disconnected state, connected/known-value motion gate, reduced-motion handling, disconnect stop/reset, geometry cache/lifecycle and all other Home icon behavior.
- **Acceptance:** actual dark/light Flutter goldens must visibly match the prior tall bolt/inner-relief treatment; all seven icons remain inside 38 dp tiles; the Voltage foreground is centered and unclipped at 26 dp. Full Flutter and repository validation must pass.
- **Visual evidence boundary:** CI goldens are source-level regression evidence. The actual installed Android/OEM screenshot remains VISUAL NOT VERIFIED until a device capture is reviewed.

---

## Superseded Home Voltage 32 dp optical-fit correction — 2026-12-09

**Status: SUPERSEDED BY OWNER IMAGE COMPARISON ON 2026-12-09.** This narrow Home glyph-fit decision supersedes the earlier Voltage 26 dp viewport lock; it does not authorize a Home layout redesign.

- **Owner-reported result:** the Voltage glyph remained visibly too small in the supplied Home screenshot after repeated corrections. The owner approved a dedicated 32 dp Voltage viewport as the decisive correction.
- **New size contract:** Home Voltage uses a 32 × 32 dp JexAnimatedIcon viewport centered inside the existing 38 × 38 dp indicator tile. The 45 dp metric row, surrounding layout and Home canvas remain unchanged. The other six Home metric glyphs remain at 26 × 26 dp.
- **Why this implementation point:** give Voltage an explicit per-metric optical viewport in the existing Home metric builder and override it only at the Voltage call site. This changes the actual CustomPaint viewport, not a decorative scale transform or only its enclosing widget. The tile keeps a 3 dp edge inset around the 32 dp viewport.
- **Alternatives considered:** scaling the cached painter geometry would couple bolt/energy path metrics to a second scale transform; enlarging the whole tile would change row alignment and neighboring spacing. The explicit viewport preserves the tile and painter geometry contract while making the actual glyph larger.
- **Preserved contracts:** classic filled angular bolt, stationary outer silhouette, clipped internal energy pulse, existing 1000 ms connected/known-value gate, 5V red / 9V green / 12V blue mapping, unknown/disconnected --, reduced-motion stop, disconnect reset, controller disposal, light/dark theme contrast and all non-Voltage icon behavior.
- **Regression evidence:** compare rendered foreground pixels for all seven Home metrics under identical DPR/theme conditions. Measure Voltage at its 32 dp viewport and each peer at 26 dp, all centered in the same 38 dp tile. Verify Voltage has the approved larger optical bounds, remains centered in the tile and is not clipped; verify Adaptive, Peltier and Fan separately in both themes.
- **Acceptance boundary:** update the actual dark/light Home icon-family Flutter goldens. Formatter, analyzer, complete Flutter suite and unified repository validation must pass on the exact source. The actual installed Android/OEM screenshot remains a separate visual gate; without a current capture from the resulting APK, report VISUAL NOT VERIFIED.

---

## Owner-approved Voltage bolt shape and internal energy motion — 2026-12-08

**Status: APPROVED DESIGN / READY FOR CODE FULL.** This is a new shape-and-motion objective, not another size adjustment.

- **Owner clarification:** the complaint is about the Voltage lightning-bolt shape and its animation, not its dimensions. The owner approved a classic, clearly recognizable angular lightning-bolt silhouette with electrical energy visibly flowing inside the bolt body.
- **New design contract:** use one crisp filled zig-zag bolt as the stable outer silhouette. Animate a restrained internal energy filament/pulse that travels through the bolt's interior and is clipped to the inner body. Keep the outer contour stationary during the pulse.
- **Do not preserve the current edge-pulse treatment:** the current painter moves two phase-offset highlights along the closed outer bolt contour while the face/core remain static. This is the behavior the new direction replaces. Avoid a perimeter tracer, doubled outline, broad blurred halo or stacked ripple.
- **This decision supersedes only the Voltage-specific visual direction approved on 2026-12-02** (two outer-contour pulses and no central/internal energy cue). It does not supersede the existing connected/known-value gate, 1000 ms duration, 5V/9V/12V colors, reduced-motion handling, disconnect stop/reset, controller disposal or cached-geometry lifecycle.
- **Size/layout:** this earlier 26 dp glyph/38 dp tile lock is superseded only by the owner-approved 2026-12-09 32 dp Home Voltage optical-fit decision above. The 38 dp tile, 45 dp row and other six 26 dp glyphs remain unchanged.
- **Disconnected screenshot qualification:** the current owner screenshot shows `Perangkat terputus.` and Voltage `--`. The existing gate intentionally stops phase motion in that state; the still image is not evidence of a connected-state animation failure.
- **Implementation route:** `JE-APP-HOME-VOLTAGE-INNER-ENERGY-005` in `brain/operations/CHAT_TRANSFER.md`; exact five-path allowlist includes Voltage painter, focused tests, source-contract tests and dark/light Home icon-family goldens. Build App remains NONE until Code Full's same-SHA closeout creates a linked task.
- **Visual evidence boundary:** Flutter goldens/tests can verify deterministic painter output and phase progression, but actual Android/OEM animation acceptance remains NOT VERIFIED until a connected Home capture/recording is reviewed.

---

## Current visual evidence status — 2026-11-29 — WP10 Final Closure

- The changed Home locked-card presentation is **SCREENSHOT REVIEWED** from the owner-provided 691 × 1536 px capture (English / Light / disconnected). The lock card is informational, with no Connect/Hubungkan CTA, and the Home top-left Bluetooth entry point remains visible. The owner identifies the capture as the latest App; no embedded source/APK identifier is present, so exact package provenance remains owner-attributed.
- The repository's latest Release remains Build App #174 on immutable source c1408fff0fae10bf6b98237c4485c2c5fb77c368. This package/source association does not independently authenticate the screenshot bytes.
- The owner accepts the present stage with the shown views and limitations. The supplied image does not establish the other Dashboard tabs, Settings subpages, Usage Statistics, additional dialogs/sheets, Floating Monitor configuration or the separate native Canvas/WindowManager overlay.
- **Whole-App visual disposition remains VISUAL NOT VERIFIED.** Widget tests and hosted Flutter CI do not substitute for actual Android/OEM captures or native overlay evidence. Preserve the complete screen/state/viewport/locale/theme/accessibility/reduced-motion acceptance matrix below.
- Physical cooler BLE discovery/session, commands, telemetry, Firmware interaction, thermal/electrical behavior and OTA remain DEFERRED / NOT TESTED. No visual claim may imply hardware acceptance.
- WP10 Final Closure is COMPLETED; this note records evidence boundaries only and does not authorize a new visual or source change.

## Home status-icon motion and hot-path optimization — IMPLEMENTED / EXACT-SHA CI SUCCESS / VISUAL NOT VERIFIED — 2026-12-02

- **Owner request:** restore the missing Home Voltage status-icon animation and improve the existing Home status-icon motion where a safe, evidence-backed optimization exists. The owner further directed that all implementation be performed only in `Eksekusi Code Full!`; `Eksekusi Build App!` is deferred to a later owner request. The supplied 691 × 1536 px still is a visual reference but is not evidence of motion.
- **Baseline source review:** initial diagnosis at JE `main` HEAD `3f7748642bb8b060baa61c60ce9fc5d0f22350fd`; initial target blobs: Home `21ec14b257b7c1e12fc41e7001458ccf90bea79b`, icon `8f8a397e51909d63aa7fef5483e815f6075f4330`, tests `78c182fd238923d92d308e8d0e22f66084a0f489`.
- **Implemented source and read-back:** exact Code Full source SHA `671360fc17e195c895353a8b9520afa2f0bc43f3`; Home blob `9e7af0bebd00e99d94850e3ef6deed244316ebff`, icon blob `5b47a6f33270089615547fb4282ab56f05705fb9`, widget-test blob `35f1715a71ef74d563aad55eaa345b28afcccbb3`. Only the three allowlisted App source/test paths were changed.
- **Confirmed Voltage regression:** Home passes `continuousLoop: false` to Battery, Hotside and Voltage. `_syncAnimation()` stops/resets the phase controller when a loop is disallowed, while the existing Voltage painter's two staggered pulses consume that phase. The bolt therefore becomes static even though its value/color transition remains functional.
- **Approved motion restoration:** permit the existing 1000 ms closed-contour Voltage pulse loop on Home only when connected and the displayed Voltage is known. Keep the bolt face and inner core static, preserve the two staggered outer-contour pulses and 5V/9V/12V semantic color mapping, and do not restore the retired central-spine strike or stacked ripples. Preserve MediaQuery/platform reduced-motion handling, disconnect stop/reset and controller disposal.
- **Approved Voltage hot-path optimization:** the current painter constructs the bolt path and recalculates `outline.computeMetrics().toList()` on each phase-driven paint, then calls `segment.computeMetrics()` for each extracted pulse. The bolt has one stable closed contour for a given icon size; the pulse segment construction itself bounds its extracted ranges. Code Full may cache the immutable bolt `Path` and its single `PathMetric` in the icon State for the current Voltage kind/size, pass the cached geometry into the painter, and reuse it for every frame. Rebuild the cache whenever the icon kind or size changes, including while disconnected. Remove the per-frame metrics list and the redundant per-segment metrics check only after boundary tests establish that the wrapped and non-wrapped pulse paths remain non-empty and continuous. This is a source-structural reduction; no FPS, jank, memory or battery-life improvement is claimed without a profile.
- **Thermal indicators:** Battery and Hotside remain `continuousLoop: false`. Preserve their real telemetry-level transition, exact Battery 40°C visual warning threshold, configured Hotside warning limit and 280 ms warning transition. Do not restore decorative sensor idle loops.
- **Other Home motion — preserve:** Adaptive moves only when connected, output state is known and Adaptive is confirmed ON; Peltier remains gated by confirmed ON and voltage-class frost visuals remain presentation-only; Fan rotation/coast remains phase-continuous and follows the existing Voltage/PWM policy; Fan Speed retargets only from actual PWM updates and returns to zero when Fan is OFF; Bluetooth and generic action/navigation glyphs stay static.
- **Deferred performance candidate (not in this package):** every `JexAnimatedIcon` State currently instantiates seven `AnimationController`s and adds all seven to its merged listener. Home has seven animated status icons, so source structure implies up to 49 controller/ticker objects for those seven widgets, although most channels are idle and this is not 49 active frame loops. Consider per-kind/lazy controller allocation only after an Android/Flutter profile shows meaningful allocation, memory or frame-time cost. Do not undertake this broader controller refactor now.
- **Implementation route:** the single `HOME-STATUS-ANIMATION-001` `CODE_WORK_PACKAGE` in `CHAT_TRANSFER.md`. All implementation is owned by the separate `Eksekusi Code Full!` conversation. `BUILD_APP_TASK` must remain `NONE`; do not issue or run Build App after Code Full closeout until the owner separately asks for that later phase.
- **Exact implementation paths:** `lib/dashboard_home_tab.dart` (Home Voltage loop permission); `lib/jex_animated_icon.dart` (Voltage geometry/PathMetric cache and per-frame hot-path cleanup only); `test/widget_test.dart` (caller, phase/boundary/lifecycle and cache-reuse regressions). No other App/Firmware source or test path is authorized.
- **Required regressions:** connected/known Voltage phase advances and pulses cover both wrap and non-wrap boundaries; geometry/PathMetric is reused across phase frames and refreshed when kind/size changes; disconnect, unknown state and both MediaQuery/platform reduced-motion preferences stop the ticker; Battery/Hotside remain non-looping while their value/warning transitions remain; Adaptive/Peltier/Fan/Fan Speed contracts remain unchanged. Keep widget/source-contract assertions behavior-oriented and do not weaken existing tests.
- **Validation boundary:** Code Full runs focused regressions and the exact-SHA read-only Validation Only workflow (locked dependencies, formatter, analyzer and full Flutter tests). No Android APK/build/QC, signing, release, BLE command, Firmware, hardware or physical-device operation is part of this task. Actual connected Home motion evidence is separate; without a real capture/recording, report `VISUAL NOT VERIFIED`.
- **Exact-SHA validation:** `Validation Only` run `46815164664`, job `143234890107`, exact SHA `671360fc17e195c895353a8b9520afa2f0bc43f3`, terminal SUCCESS. Flutter 3.47.2 / Dart 3.13.2; locked dependencies PASS; Dart formatter 63 files / 0 changed; analyzer PASS (158 informational issues, no warnings/errors); full Flutter tests 365/365 PASS. All run steps and final summary succeeded.
- **Implementation commits:** `cf8d2c241ed149e6888722d374c8494b2c0aecff` (Home Voltage loop); `d77a1cd39ddb53cfbab7550538338cb234b79143` (cached bolt path/metric); `3ecaead36b0284f12910d105672218d3975c96f3` (phase/cache/lifecycle tests); subsequent type, formatter and test-contract corrections culminate at `671360fc17e195c895353a8b9520afa2f0bc43f3`.
- **Current disposition:** implementation and exact-SHA source-level validation COMPLETE. Whole-App/Home visual status remains VISUAL NOT VERIFIED until a connected Home motion capture/recording is reviewed. No measured FPS, jank, allocation, memory or battery-life improvement is claimed. `BUILD_APP_TASK = NONE` by explicit owner deferral; no APK/build/QC was run.
---


## WP9 locked-card implementation and regression — VERIFIED CI #339 / HOME SCREENSHOT REVIEWED — 2026-11-28

- **Owner-approved visual behavior:** a disconnected Dashboard submenu presents one informational lock card (lock icon, heading, explanation) without Connect/Hubungkan. Keep the dedicated Home top-left Bluetooth control as the single Home entry point to the existing guarded manual Connection sheet. Preserve BLE/session/scan ownership and the locked submenu's pointer/semantics protection.
- **Source:** commit 62a89aa3602575062f268c4823a186f034faf9ec deletes the disconnected-state Connect button and injected callback from JexDashboardLockedMenu and removes the Dashboard argument. Existing lock priority and overlay remain. Home's top-left callback was not changed.
- **Regression:** test/dashboard_display_menu_test.dart covers EN/ID no-CTA, pointer blocking, semantics exclusion and 350/420 dp × EN/ID × Light/Dark matrix with viewport bounds. test/widget_test.dart confirms the Home action continues to call _showBluetoothMenu and verifies its guarded modal/manual-sheet/ConnectionSheetContent/scan/connect/cleanup contract.
- **Commits:** matrix 80fb686609ce60112e0e67d185a23488a71bb0df; Home flow source contract 49bc706986600b52f21666abd57ab71bdb1ca9f2; canonical formatter-only c6206989cb0e30c94578c95b4d9c13bde5d36d71.
- **Validation Only #339:** run 46127470525 / job 140925152695, exact SHA c6206989cb0e30c94578c95b4d9c13bde5d36d71, terminal SUCCESS: dependencies PASS; formatter 63 files / 0 changed; analyzer 157 info / 0 warnings/errors; Flutter 362/362 PASS.
- **Validation recovery:** #337 and #338 failed only formatter gates while dependencies/analyzer and 362/362 tests passed. Exact runner outputs were applied to the two tests without changing assertions; #339 confirms final formatting.
- **Visual boundary — HOME SCREENSHOT REVIEWED:** the owner supplied a new Home capture on 2026-11-28 (691 × 1536 px, English / Light / disconnected) and described it as the latest App. It shows the lock card without a Connect/Hubungkan CTA and retains the top-left Bluetooth entry point. The repository's latest Release is Build #174 on source `c1408fff0fae10bf6b98237c4485c2c5fb77c368`; the screenshot has no EXIF or embedded source identity, so attribution to the latest package is owner-confirmed rather than independently established from the image.
- **Current-stage acceptance / residual limits:** owner accepted the current App stage with this Home screenshot reviewed. Other Dashboard tabs, Settings subpages, Usage Statistics, additional dialogs/sheets and Floating Monitor/native overlay are not individually demonstrated in this latest capture; retain them as outside the current screenshot evidence and revisit only as needed. Real cooler BLE, commands, telemetry, Firmware and thermal/electrical behavior remain DEFERRED / NOT TESTED until the cooler is available.
**Roadmap status:** WP10 Final Closure was completed in CODE_FULL on 2026-11-29. The complete 139/139 live blob inventory, formatter-touch review, exact-SHA Validation Only history, residual platform limits and durable handover are recorded in the current repository checkpoint. This does not change any visual requirement or turn the incomplete whole-App screenshot matrix into a PASS.

---

## Current package baseline — Build #167 — 2026-11-24

- The Home cooler enlargement (right image column flex 14; uniform 1.08× scale anchored right; `BoxFit.contain`; seven left metrics unchanged at 45 dp) is now included in the published Build #167 package.
- Package source: `0dd96228d33b08c66e736ae91a8a6c3e5c3ddb81`; Release `403010611` / tag `jexfyz-latest`.
- UI acceptance remains **VISUAL NOT VERIFIED** until actual installed Android screenshots are reviewed at the viewport/locale/theme matrix in the Home cooler artwork section below. Hosted Flutter tests and Build App CI do not replace screenshot evidence.


## Full App visual redesign brief — owner request 2026-11-26

**Direction: “Quiet Luxury / Precision Instrument”.** This is the design brief for the full App rework recorded in `APP_PREBUILD_AUDIT.md`. It expands the earlier motion refinement into a screen-by-screen visual system; it is not a new brand/asset/font/palette approval and is not yet implemented.

### Visual character

JE Cooler should feel like a considered premium hardware product: quiet confidence, precise information, tactile controls, generous but disciplined spacing and responsive feedback. Elegance comes from typography, proportions, alignment, material restraint and predictable interaction—not a stack of rounded cards, gradients, glows or decorative movement.

- Define a semantic palette with clear background/surface/elevated/outline/foreground/accent/status roles and deliberate Light/Dark mappings. Derive exact values from the existing JE X FYZ theme and owner-approved reference screenshots; do not invent final HEX values from taste alone.
- Establish a type scale with a clear brand/title, screen title, metric/value, section, body, supporting and micro-label role. Avoid all-caps microcopy for ordinary content, over-bold labels and multiple unrelated fonts. Check small-device readability and long Indonesian copy.
- Set one spacing rhythm, corner scale, border weight, elevation policy and control geometry. Use a small number of semantic surface types; avoid nesting multiple cards to contain each other.
- Keep functional accent color meaningful: selected tab/action and real hardware/safety semantics only. Disconnected, unknown, pending, acknowledged, confirmed, warning, locked and error states must not share misleading color/icon treatment.
- Use the existing Phosphor family and approved cooler art. Retain the full transparent artwork and do not generate a replacement logo/asset as part of this code plan.

### Screen composition goals

- **Home:** cooler remains the hero; metrics form a calm, easy-to-scan information column; header and controls feel balanced; connection state and Notification are explicit; primary Connect/Settings affordances are discoverable. Preserve the seven metric rows and approved 360-dp geometry until any proposed composition change has its own owner-reviewed visual decision.
- **Five control tabs:** retain individual task identity but share a clear tab selector, consistent control sizes, alignment, state labels and interaction feedback. Give primary settings the strongest hierarchy and secondary explanation enough space without clutter. Avoid making every tab a clone.
- **Connection:** use a clear progression rather than a generic scanning spinner: permission and adapter prerequisites, scan action, discovered device, connecting, P1 syncing/ready and failure/retry. Animate actual transitions, not invented device activity.
- **Settings:** concise grouped sections, clear page titles and subtitles, aligned leading icons, readable supporting text and predictable navigation. Make the important device-level setting distinct without introducing excess containers.
- **Usage Statistics:** present session identity/time range, key metrics, temperature trends, activity state lanes and selected-time details as one analytical composition. Use a restrained chart grid and readable axes; retain real gaps and exact timestamp mapping.
- **Floating Monitor:** make its Settings/configuration visually coherent with the App, but establish a native Canvas typography/spacing/contrast specification for the actual overlay. Review real available width, localization, drag/resize handles and OEM/window insets separately.
- **Dialogs and sheets:** one hierarchy for title, concise explanation, consequence, primary action and secondary escape. Use consistent corner treatment and motion; do not use color alone to signal risk.
- **Firmware Update presentation:** show only actual state/stage, confirmed progress, actionable error and recovery message. This visual work cannot change transport/trust/security/retry/recovery implementation.

### Interaction and motion goals

Use the motion timings recorded in the 2026-11-25 proposal (100–140 ms press, 160–220 ms control/state, 180–240 ms tab, 220–300 ms route/dialog). Keep the same easing family and distance logic across the App. Keep transitions interruptible and lifecycle-safe. Hardware-coupled Fan/LED/Peltier motion remains tied to its existing confirmed state and LED phase contract; telemetry numbers never roll through fabricated intermediate values. Platform reduced-motion preference must replace nonessential loops with stable states.

### Visual decision rule

Before changing an approved Home composition, cooler scale, master canvas/DPI formula, typography contract, theme identity or asset, record the problem, screenshot evidence, alternative treatments and impact on accessibility/localization. This owner-requested full redesign permits that exploration, but the final specific layout/token change still requires a recorded decision; no silent contract replacement.

### Visual acceptance matrix

Capture actual App screenshots and review Home, each control tab, Connection, Settings/subpages, Usage Statistics, dialogs/sheets and Floating Monitor. Cover applicable 350-dp/420-dp fixed-canvas cases, narrow supported viewport, portrait/constrained height, EN/ID, Light/Dark, connected/disconnected/error/locked states, supported enlarged text and reduced motion. Record source SHA, device/Android version, logical dp/density and all relevant settings. Goldens and widget tests are regression aids; they do not substitute for Android rendering. Until the real-screen matrix is inspected, report **VISUAL NOT VERIFIED**.

### Owner screenshot review — Build #167 Home — 2026-11-24

- **Evidence:** SCREENSHOT REVIEWED — owner supplied one portrait Home screenshot labelled Build #167. It shows English / Light appearance / BLE disconnected. The cooler silhouette is fully visible in the captured viewport; all seven metric labels remain readable; the Notification card and locked submenu overlay are visible. Screenshot metadata does not identify exact source SHA, logical dp width/density or text-scale configuration.
- **Outcome:** overall acceptance remains **VISUAL NOT VERIFIED**. This is one screenshot/state, not the required 350-dp/420-dp, English/Indonesian, Light/Dark, connected/disconnected, portrait/constrained-height matrix; Settings, Connection, Usage Statistics, Floating Monitor and Firmware Update screens were not supplied.
- **Candidate P2 semantic review — HISTORICAL / SOURCE-RECHECKED 2026-11-28:** the screenshot captured on 2026-11-24 showed a green shield/check beside “Device disconnected” and correctly raised a success-like color/icon concern. That observation predates the WP1 source implementation recorded below: current `HomeNotifyCard` renders an informational glyph while disconnected, and `jexHomeNotifyForegroundColor(connected: false)` supplies neutral Light `#475467` / Dark `#B8C1CC`; the warning/error foreground path is gated by connectivity. Commit `80be633b0732758c9caa058319b1d2e2713af0f8` adds an actual widget assertion for the disconnected info icon, neutral foreground and absence of the shield/check icon; its canonical-format follow-up is `c655234c7c91070d924743864cc6b327d4c07e1d`, with Validation Only #265 pending. This source-level recheck supersedes the old candidate as a current source defect; the 2026-11-24 / Build #167 screenshot remains historical and does not prove current Android visuals or close the full screenshot matrix.
- **P3 Connect action — HISTORICAL / SUPERSEDED BY OWNER UI DECISION 2026-11-28:** the earlier version of `JexDashboardLockedMenu` displayed Connect only for `bluetoothDisconnected` and invoked the Dashboard-supplied `_showBluetoothMenu` callback. This behavior was source/widget tested at the time, but the owner subsequently directed removal of the card CTA. The current implementation and replacement regression coverage are recorded in the latest WP9 locked-card section below.
- **Accessibility review:** current Home and `JexFixedScalePage` override text scaling with `TextScaler.noScaling` to preserve the fixed 360-dp canvas. Evaluate an owner-approved accessible text/reflow mode that does not break the standard DPI/canvas contract; do not simply remove the scale override without a viewport and interaction regression plan.

### WP9 initial visual evidence review — HISTORICAL BEFORE BUILD #173 OWNER ACCEPTANCE — 2026-11-28

- **Reviewed App source/test baseline:** `048c22ba4722848b962dc58d5b3e9dc7fe994961`, with Validation Only #327 (run `46113283625`) terminal SUCCESS on Flutter dependency resolution, read-only formatting, analyzer and 359/359 Flutter tests. This does not establish Android visual acceptance.
- Existing widget coverage is partial: Home fixed-canvas 350/420-dp × EN/ID × theme presets; Temperature 360/420-dp accessibility × EN/ID × Light/Dark; LED controls 350-dp Light/EN plus 420-dp Dark/ID; Floating Monitor Settings 350/420-dp × EN/ID × Light/Dark. The tests establish Flutter widget/semantics behavior only.
- At the time of this initial review, no current-SHA Android/OEM screenshot set or checked-in golden baseline was available. Build #167's 2026-11-24 Home-only screenshot was historical (EN / Light / disconnected) and lacked exact source SHA, dp viewport and density metadata. Build App #173 subsequently published `jexfyz-latest` from source `478bdfdc5ee18379e07baad5e4dfd8ab598dc2db`; owner-provided captures received later are recorded below and are not yet linked to that exact APK by capture metadata.
- Flutter/Dart/Gradle/ADB/emulator are unavailable in this execution environment; Android SDK environment variables are unset. Validation Only is a Flutter-only workflow and is not an Android screenshot or native Canvas/WindowManager test.
- **Initial outcome before Build #173 owner acceptance: VISUAL NOT VERIFIED.** This preliminary full-matrix blocker was superseded for the previously shown current stage by the later owner-confirmed Build #173 screenshots and acceptance recorded below. Unshown surfaces and native/hardware behavior remain unverified; Flutter tests and hosted CI are not Android/OEM visual evidence. Resume only after actual captures of Home, all five Dashboard tabs, Connection, Settings/subpages, Usage Statistics, applicable dialogs/sheets and Floating Monitor are available with source SHA, device/Android version, dp and physical dimensions/density, locale, theme, state, text-scale and reduced-motion metadata. Review the native overlay separately. No design contract or composition was changed during this evidence review.

### WP9 Settings widget regression update — VERIFIED CI / VISUAL NOT VERIFIED — 2026-11-28

- Added `test/settings_pages_accessibility_test.dart` (final blob `607c82158b78b0c6978f0edaa09a66bd57b028c9`) to cover Settings root, About, Language, Appearance, Notifications and Bluetooth subpages across 350/420 dp × EN/ID × Light/Dark. The test checks localized labels, absence of layout exceptions and Settings root action hit height >=48 dp.
- Validation Only #328 initially failed only because this new file was not yet Dart-formatted; dependency resolution, analyzer and 360/360 full-suite tests passed. After applying the runner's exact formatter output, Validation Only #329 / run `46116428334` terminal SUCCESS on exact source/test SHA `1488577fcb97099bc32a069560cfb373760c2e41`: dependencies PASS; formatter 63 files / 0 changed; analyzer 159 info / 0 warnings/errors; Flutter suite 360/360 PASS.
- This is Flutter widget/semantics regression evidence only. It does not establish Android/OEM rendering or native Floating Monitor Canvas/WindowManager appearance. The subsequent owner acceptance of Build #173 is limited to the five captures recorded below; unshown surfaces remain unverified.


### Owner screenshot review and locked-menu CTA decision — 2026-11-28

**Evidence received and provenance owner-confirmed:** the owner confirms these five Android screenshots, each 691 × 1536 physical pixels, were captured from the latest APK (Build App #173 / source `478bdfdc5ee18379e07baad5e4dfd8ab598dc2db`):
- Home — English / Dark / disconnected.
- Settings root — English / Dark.
- Connection sheet — English / Dark; Bluetooth OFF, Location ON, no discovered devices, an unavailable-to-connect message and disabled Scan action.
- Home — Indonesian / Dark / disconnected.
- Home — English / Light / disconnected.

**Visual review:** the supplied Home composition, seven metric labels, device artwork, notification surface and locked-menu treatment are visible without an obvious major clipping defect in these captures. Settings grouping and row hierarchy are legible. The Connection sheet communicates the observed Bluetooth-off / no-device state. EN/ID and Dark/Light Home variants are represented. This is a limited visual review only; it does not establish touch behavior, responsive coverage, accessibility at enlarged text, native overlay rendering or physical-device/BLE correctness.

**Owner UI decision — supersedes the earlier P3 Connect-action presentation:** remove the **Connect** button from the locked submenu card. Keep the dedicated Bluetooth icon/button at the Home top-left as the single Home entry point to the existing Connection flow. The locked card remains informational (lock icon, lock heading and supporting explanation) and must not offer a second Bluetooth/Connect CTA. Preserve the existing Connection sheet, its prerequisite/status controls and scan/retry behavior; this decision does not remove the top-left entry point, Settings > Bluetooth, BLE ownership or connection implementation. Keep the lock overlay's protection of the underlying locked controls. The earlier source/widget result that proved the card's Connect callback worked records historical behavior, not the revised desired UI.

**Implementation and regression requirements:** no source or test changes were made in this Diskusi review. A future owner-authorized Code WP should remove only the locked-card CTA, confirm the top-left Bluetooth action still opens the existing manual Connection flow, retain pointer/semantics blocking of the locked submenu, and add/update assertions that the locked card contains no Connect action in EN and ID. Do not create a second BLE client or connection owner.

**Owner acceptance for the current stage — 2026-11-28:** the owner explicitly confirms that all five supplied screenshots were captured from the latest APK (Build App #173, source SHA `478bdfdc5ee18379e07baad5e4dfd8ab598dc2db`) and directs that the current build and the visuals shown be treated as accepted for now. Record this as **OWNER-ACCEPTED FOR CURRENT STAGE**, based on owner confirmation and the five reviewed captures; it is not a claim that every planned screen/state or physical hardware path has been independently tested. The owner cannot currently connect to the cooler because it is not in their possession and will provide a connection demonstration in a future update. Actual cooler connection, successful BLE discovery/session, commands, telemetry and hardware behavior are therefore explicitly **DEFERRED / NOT TESTED**, not passed. The owner accepts the current-stage review with this limitation.

**Coverage boundary:** the supplied images cover Home (EN/ID × Dark/Light), Settings root and the Connection sheet in a disconnected scenario. They do not show all five Dashboard tabs, Settings subpages, Usage Statistics, every applicable dialog/sheet, Floating Monitor configuration or the separate native Floating Monitor overlay; nor do they establish the full viewport, enlarged-text and reduced-motion matrix. These unshown surfaces and states remain unverified and may be revisited in a later update. The screenshots do not contain device model, Android version, logical dp viewport, display density, text scale or reduced-motion metadata; screenshot-to-Build #173 provenance is owner-confirmed, not embedded/cryptographically established.

**WP9 disposition:** the owner accepted the Build #173 screenshots for their earlier views and later supplied a fresh Home/Light/disconnected screenshot of the locked-card state after the CTA-removal patch. The new capture shows no Connect/Hubungkan CTA and retains the top-left Bluetooth entry point. The Home lock-card screenshot item is now reviewed for the current stage. Physical BLE/hardware validation remains deferred; other unshown screens are not independently evidenced by this capture.


### WP9 locked-card CTA removal — VERIFIED CI #336 / HOME SCREENSHOT REVIEWED — 2026-11-28

- **Owner-approved behavior:** the disconnected Dashboard submenu card is informational only (lock icon, heading and supporting explanation) and has no Connect/Hubungkan action. The dedicated Home top-left Bluetooth control remains the sole Home entry point to the existing manual Connection flow. The Connection sheet, Settings > Bluetooth and BLE/session implementation are unchanged.
- **Source change:** implementation commit `62a89aa3602575062f268c4823a186f034faf9ec` removes the `onConnect` constructor field and disconnected-state `TextButton.icon` from `JexDashboardLockedMenu`, and removes the Dashboard callback. It preserves disconnected > Adaptive > Lock Voltage lock precedence, blur/dim, the active overlay, pointer blocking and exclusion of the covered submenu from accessibility semantics. The Home button callback remains unchanged.
- **Regression coverage:** `test/dashboard_display_menu_test.dart` verifies no Connect/Hubungkan text or action button for disconnected state in EN and ID; the visible lock panel remains; the submenu is ignored by semantics and blocked from pointer input. `test/widget_test.dart` asserts that Dashboard no longer passes the Bluetooth callback to the lock card while `dashboard_home_tab.dart` retains `onPressed: connected ? _disconnect : _showBluetoothMenu`.
- **Changed files:** `lib/dashboard_display_menu.dart`, `lib/main.dart`, `test/dashboard_display_menu_test.dart`, `test/widget_test.dart`. Formatter-only commit: `3d21cf5eac31eee76f5e8ef784bce10886a7584d`; it removes one trailing blank line and collapses one wrapped test reason argument, without changing assertions.
- **Validation recovery and final result:** Validation Only #335 / run `46123335620` failed only formatter on the two tests; dependency resolution, analyzer and all 361/361 tests passed. Canonical formatter output was applied without test-logic changes. Validation Only #336 / run `46123591878` / job `140913176417`, exact SHA `3d21cf5eac31eee76f5e8ef784bce10886a7584d`, terminal SUCCESS: locked dependencies PASS; formatter 63 files / 0 changed; analyzer 157 info / 0 warnings / 0 errors; Flutter tests 361/361 PASS.
- **Package/visual boundary — HOME LOCKED-CARD SCREENSHOT REVIEWED:** on 2026-11-28 the owner supplied a new Home screenshot (691 × 1536 px; English / Light / disconnected) and labelled it the latest App. It visibly shows the informational lock card with the lock icon, heading and supporting text, with no Connect/Hubungkan CTA; the dedicated Home top-left Bluetooth control remains visible. The underlying submenu is blurred/dimmed, and no obvious clipping is visible in the captured viewport. This visually confirms the intended locked-card presentation. The repository's latest published package at this checkpoint is Build #174, source SHA `c1408fff0fae10bf6b98237c4485c2c5fb77c368`; the owner identifies the image as the latest App, but the screenshot contains no EXIF or embedded APK/source marker, so exact package provenance is owner-confirmed rather than independently verifiable from the image bytes.
- **Owner acceptance:** record the changed Home locked-card appearance as **SCREENSHOT REVIEWED / OWNER-PROVIDED LATEST APP**. The earlier five Build #173 screenshots remain valid owner-accepted evidence for their respective views, while this new capture covers the post-CTA-removal Home state. This closes the previously missing screenshot review for the locked-card change, not every visual/device test in the WP.
- **Remaining limits:** all five Dashboard tabs, Settings subpages, Usage Statistics, further dialogs/sheets and Floating Monitor configuration/native overlay are not independently shown in this update; the owner previously accepted the current stage with those broader coverage limits. Cooler BLE discovery/session, commands, telemetry and physical hardware remain **DEFERRED / NOT TESTED** until the cooler is available. Do not infer their success from this screenshot. WP10 has not started.

## Whole-App visual and motion audit — owner direction — 2026-11-25

**Status: DISCUSSION PROPOSAL / STATIC SOURCE REVIEW ONLY.** The owner requested a whole-App UI refinement that avoids generic AI-generated styling and feels smoother with purposeful animation. This review does not change App source, tests, dependencies, native UI, workflow or release. Implementation requires a fresh explicit command in the separate Eksekusi Code! workspace; package delivery still requires Eksekusi Build App.

### Design direction

- Treat JE Cooler as a precision instrument interface for a real thermoelectric device: confident hierarchy, measured spacing, crisp typography, matte surfaces, restrained semantic color and clear physical/device state.
- Preserve JE X FYZ/Horizon identity, existing cooler artwork/aspect ratio/transparency, Phosphor icon family, current Home composition, 360-dp master canvas and the approved DPI compensation rules. Do not replace the app with a generic card dashboard or add neon gradients/glass/glow/shadows/badges by default.
- Consolidate existing visual decisions into one source of truth: semantic light/dark surfaces, text roles, spacing, corners, borders, focus/disabled/pending states and motion durations. Reuse shared components instead of styling every tab independently.
- Keep product-specific density, but improve the smallest labels and long EN/ID copy after actual 350-dp/420-dp screenshot review. Do not solve fit by shrinking text or touch areas. New/materially changed controls target 48 x 48 dp; do not shrink the documented compact Connection controls.

### Proposed motion language

- **Press/selection feedback:** approximately 100–140 ms; subtle scale/ink/tonal response, never a large bounce.
- **Control and state transition:** approximately 160–220 ms with one shared easing family; only reflect a confirmed device state. Pending command, ACK and telemetry-confirmed output remain visually distinct.
- **Tab content — IMPLEMENTED WP5 BATCH 3:** 210 ms fade plus approximately 5.4 dp vertical movement on stable tab keys; reduced motion uses a short 90 ms fade only. Only the tab-content region animates; do not slide the entire Home canvas or animate every row independently.
- **Dialogs/sheets/routes:** approximately 220–300 ms; coherent fade/scale for dialogs and native sheet/page motion for navigation. Avoid a different flourish on every dialog.
- **Telemetry presentation:** preserve exact readings. Prefer a brief text cross-fade/highlight on a newly received value, not a fabricated rolling number or a value that appears to be real measurement between samples.
- **Hardware-correlated motion:** Fan rotor speed/coast must continue to follow confirmed Fan state and existing Voltage/PWM policy; LED preview must remain synchronized to Firmware LED phase; Peltier visuals must remain gated by confirmed state and keep their explicit presentation-only semantics. Stop/reset where required on disconnect/lifecycle loss.
- **Reduced motion:** explicitly respect platform animation-reduction preferences for custom looping motion. Replace non-essential movement with short fades or a static state; never make a repeating animation accelerate when animations are disabled.
- **Performance:** use implicit animation for simple property changes and explicit controllers only for phase/state-driven motion. Isolate the animated region, pass invariant subtrees through AnimatedBuilder.child, dispose controllers, pause unnecessary off-screen loops, and profile before optimizing.

### Source findings — initial static baseline (2026-11-25; superseded where noted below)

- `lib/main.dart` is about 11,434 lines and still combines Home/tab rendering, BLE/P1 session state, command lifecycle, telemetry and OTA coordination. `lib/floating_monitor.dart` is about 1,959 lines; `lib/app_settings.dart` about 1,904; `lib/usage_statistics.dart` about 3,650.
- **Resolved (2026-11-26):** the static `.glyph` constructor path was removed from `JexAnimatedIcon`; all 12 former call sites use `JexAnimatedGlyph`, so static glyphs no longer mount the seven-controller animated State. See the direct source verification below. No runtime performance gain has been measured.
- Battery, Hotside and Voltage animation permission remains true whenever BLE is connected, even when their displayed reading is unchanged. Consider changing these to event-driven value/warning transitions rather than perpetual sensor loops. Keep active Fan/Adaptive/Peltier and phase-synchronized LED motion only where it communicates actual hardware state.
- **Resolved structurally (2026-11-26):** the left/right arrows are now outside the phase-driven `AnimatedBuilder`, and its invariant mode label is supplied via `child`. Only the inner LED-column row is rebuilt for each phase frame. See the LED preview update below; no frame-time improvement is claimed without profiling.
- **Resolved on current main (WP5 Batch 3 / Validation Only #205):** Dashboard tab content now uses a keyed `AnimatedSwitcher` transition; standard motion is a 210-ms fade plus about 5.4 dp vertical movement, while reduced motion uses a 90-ms fade without movement. Outgoing tabs are excluded from pointer input and semantics; the current tab remains accessible at the first frame. MaterialPageRoute/default platform transitions still exist, and two custom modal transition builders continue to use fade/scale.
- `main.dart` contains nine AnimatedContainer sites, one AnimatedOpacity, one TweenAnimationBuilder and two AnimatedBuilder sites; `usage_statistics.dart` already has custom animated charts. The app is not motionless, but motion is distributed rather than governed by one motion spec.
- **Implemented in the current CODE_FULL WP1 increment (2026-11-26):** Battery/Hotside/Voltage Home indicators no longer run autonomous idle loops. Their existing level and warning transition controllers remain active for real telemetry changes; other active-state indicators retain their existing loop policy. The reduced-motion gate still stops nonessential animation.
- `TextScaler.noScaling` is applied to Home and `JexFixedScalePage`, preserving the fixed-canvas contract but preventing user text-size scaling on those surfaces. A dedicated accessible reflow/text mode needs design and regression work; do not remove the scale override casually.
- **Implemented in the current CODE_FULL WP1 increment (2026-11-26):** disconnected Home Notification now uses a neutral information icon/grey semantic color and suppresses stale command-error styling while offline. The disconnected submenu lock panel offers a 48-dp Connect action wired to the existing `_showBluetoothMenu()` path; no second BLE client or scan owner is introduced.
- The Usage Statistics charts already animate the latest plotted value and cursor/timeline. Any refinement must preserve the raw 1-Hz record, session boundaries, explicit gaps, HOT-only P1 freshness, decimation, timestamp mapping and no interpolation across invalid gaps. Long-session performance remains a separate profile-first concern.
- Native Floating Monitor is rendered by `FloatingMonitorService.kt` custom Canvas/WindowManager rather than Flutter widgets. Its drag/resize/attach experience must be evaluated as a native surface, not assumed to inherit Flutter route/theme animation.


#### Direct source verification and static-glyph repair — 2026-11-26

The original finding below was confirmed against live source and corrected in the authorized `CODE_FULL` session. The patch is a source/lifecycle simplification; it does not change animated telemetry indicators or the visual contract.

- **Resolved:** all 12 production `JexAnimatedIcon.glyph` call sites in `lib/main.dart` now use the existing `JexAnimatedGlyph` stateless widget from `lib/jex_animated_glyph.dart`. The obsolete `.glyph` constructor, optional `glyph` state field and static-icon build branch were removed from `JexAnimatedIcon`. Static navigation/action/status fallback glyphs no longer mount `_JexAnimatedIconState` and therefore do not allocate its seven AnimationControllers.
- **Appearance contract preserved:** `JexAnimatedGlyph` retains the prior `RepaintBoundary(child: Icon(icon, size: size, color: color))` rendering. The removed `active`/`warning` arguments on the old static constructor were inert because the old build branch always returned a plain Icon; no gesture, BLE state, telemetry or indicator behavior was moved into the stateless widget.
- **Regression coverage:** `test/widget_test.dart` now requires the shared stateless import/use and rejects the obsolete constructor/state branch. A widget test pumps a `JexAnimatedGlyph` and asserts the actual Phosphor `IconData`, color, size and widget type. The existing separate custom animated indicator state/policy checks remain.
- **Follow-up lint repair:** the `animationIsActive` local in `_homeMetric()` became unused once the inert static-glyph arguments were removed. It was deleted; the remaining `animationActive` input continues to drive the animated indicator branch in its existing call sites. The one formatter correction reported in Validation Only #57 was applied, then Validation Only #58 confirmed the final source formatting is clean.
- **Commits:** source/test migration `ac8e9113ad947ff370b4f09aa57351ca41fdd58d`; unused-local/format correction `edf9a62cac12339e445dbb1fe86dbb0fc46ef3a9`.
- **Hosted validation:** Validation Only #58 / run `45660178142` / job `139367583668`, exact tested source `edf9a62cac12339e445dbb1fe86dbb0fc46ef3a9`, terminal SUCCESS. Flutter/Dart setup and locked dependency resolution passed; formatter scanned 19 files with 0 changes; `flutter analyze --no-fatal-infos` succeeded with 107 info-only diagnostics and zero warnings/errors; full Flutter suite **213/213 PASS**. No formatter auto-commit was needed.
- **Intermediate run:** Validation Only #57 / run `45659724890` is retained as a terminal failure on the preceding source. Its log exposed the now-unused `animationIsActive` local after the constructor removal; all 213 tests passed, but analyzer failed and the workflow correctly withheld its formatter-only commit. The source/lint issue and formatting were repaired before #58. Do not count #57 as a successful gate.
- **Evidence limit:** this is a static architecture/lifecycle correction backed by source diff and hosted tests. Runtime FPS, memory, frame scheduling and physical-device rendering were not measured. Whole-App visual acceptance remains **VISUAL NOT VERIFIED**.

#### LED preview rebuild isolation — 2026-11-26

- **Source:** commit `94cddc93ebee26b3edc35f4ae5e567b886a3ffe5` hoists both mode arrows outside the phase-driven `AnimatedBuilder` and supplies the static mode label through `AnimatedBuilder.child`. Its builder still computes LED levels/colours from the elapsed `Stopwatch` phase and creates the two LED columns. Formatter-only commit `2fab1f1313d22152fdafbc78131b07c3deae7fb7` applies the CI formatter output.
- **Synchronization preservation (STATIC SOURCE CHECK):** `ledPhaseMs` and `ledCycleMs` initialize the phase anchor; the clock remains monotonic while reduced motion stops frame scheduling. A changed `ledSyncRevision` resets the anchor. The current parser increments that revision when a full `LED_SYNC` snapshot is applied and when the compatibility `LED_CYCLE_MS` field updates the cycle. The preview continues to derive the current phase from the anchor plus elapsed time.
- **Regression/CI:** the LED widget test retains the static mode-label/arrow identity checks and adds numeric phase wraparound, `ledSyncRevision` anchor reset and reduced-motion clock-preservation coverage. Validation Only #67 / run `45696341946` / job `139494616397` is terminal SUCCESS on input source `538c0eb760f89cdcf6efb13e0bb4a906d941668e`; formatter post-check and analyzer passed, and Flutter tests passed **219/219**. The formatter-only commit `9cbb8d60fb889fc22640f05d507f63b6e3249968` is the corresponding post-format source commit.
- **Regression update (2026-11-26):** a pure millisecond phase helper now covers modulo wraparound, non-negative elapsed time and invalid cycle fallback. A source-contract regression verifies `ledSyncRevision` resets the anchor and elapsed origin while reduced-motion changes stop only frame scheduling. These tests do not prove Firmware snapshot timing or physical LED output. No runtime FPS, raster time, jank, CPU or memory profile was collected; the performance change remains source-structural only. Whole-App visual acceptance remains **VISUAL NOT VERIFIED**.
- **WP1 disposition — SOURCE/TEST/CI COMPLETE (2026-11-26):** Battery/Hotside/Voltage idle-loop feedback, disconnected Notification/Connect semantics, and LED numeric phase/re-anchor regression are implemented and passed Validation Only #67 (219/219). Usage Statistics long-session performance remains a separate profile-first item. Android visual/device and physical Firmware/BLE evidence remain unverified.

### Screen-by-screen implementation proposal

1. **Home:** retain the cooler-led composition and seven 45-dp metrics; refine typography/spacing, connection/safety semantics, notification state colors and safe margins; add a clear Connect action to the disconnected lock panel; animate state changes, not fabricated telemetry.
2. **Voltage / Control / Adaptive:** the keyed content transition is implemented in WP5 Batch 3. Continue screen-specific hierarchy/control feedback and pending/confirmed/disabled styling only when backed by source or screenshot evidence; preserve every existing Voltage, Adaptive, Lock Voltage, Fan/Peltier interlock and firmware command gate.
3. **LED:** retain the firmware-phase-synchronized LED preview and color selection; optimize the animated subtree; animate selection/brightness feedback without extra decorative glow.
4. **Temperature:** make steppers, locked zones and value changes consistent with the shared control system; preserve all configured ranges and firmware-owned limits.
5. **Bluetooth Connection:** make permission, adapter, scan, discovery, connect, sync-ready and failure states easy to distinguish; animate only real scan/result/state changes; preserve passive Auto Connect, scan ownership and P1 readiness semantics.
6. **Settings and subpages:** use consistent section/list hierarchy, typography, icon alignment, focus/pressed feedback and route transitions; retain compact Settings theme, persisted keys, EN/ID behavior and current page order.
7. **Usage Statistics:** refine chart/summary hierarchy and cursor/selected-time transitions; retain exact data truth, event ordering, gap/session rules and SQLite schema/retention; profile long sessions before adding effects.
8. **Floating Monitor:** unify configuration UI with the App visual system while treating the native overlay separately; smooth drag/resize and attach/detach only if native profiling supports it; preserve one BLE owner and telemetry forwarding.
9. **Dialogs / sheets / Firmware Update:** adopt one transition language and clear progress/error hierarchy. Firmware progress must represent actual stages; this UI scope must not modify OTA transport, certificate policy, metadata, recovery or Firmware behavior.

### Acceptance and sequencing

- First create a stable visual/motion baseline and shared primitives; then fix high-value Home/lock/status semantics and tab/control transitions; then Settings/Connection; then Statistics/Floating Monitor/dialogs. Do not combine a visual rewrite, SDK upgrade and BLE/OTA refactor in one uncontrolled change.
- Add behavioral/widget tests for connected/disconnected/scanning/sync/pending/error/reduced-motion states, with stable keys and controller disposal. Add targeted golden/screenshot coverage with animations settled or disabled; use actual Android screenshots for final visual acceptance.
- Review at 350-dp and 420-dp, English and Indonesian, Light and Dark, connected/disconnected/error, normal and constrained portrait height, normal/enlarged text settings and reduced-motion settings. Retain real-device/OEM verification as a separate gate.
- Proposed visual outcome for the single supplied Home screenshot remains limited to that one state; whole-App outcome remains **VISUAL NOT VERIFIED** until the complete matrix is inspected.
- No new animation package is required by this proposal: Flutter already supplies implicit and explicit animation primitives. Prefer the framework over adding another dependency solely for motion.

## Usage Statistics alignment refinement — included in Build #163 — 2026-11-16

**Status: SOURCE INCLUDED IN BUILD #163 AND RETAINED IN BUILD #167 / VERIFIED CI / VISUAL NOT VERIFIED.** This refinement entered the package in Build #163 and remains part of the latest published Build #167. The design remains subject to screenshot-based visual acceptance.

- **Problem evidence:** supplied Android screenshots showed left-aligned Min/Avg/Max and selected-time readouts within equal columns, a Selected time heading/time pair that was not optically centered, Activity elapsed labels that did not share the chart plot gutters, and overly heavy discrete state bars.
- **Layout correction:** center the Usage Statistics AppBar title; center each Min/Avg/Max label/value pair; align Activity start/end labels with the same 34-dp left and 8-dp right plot insets used by temperature chart, timeline and shared cursor geometry.
- **Selected-time dock:** center the heading/time cluster independently from the trailing 48×48 dp close action, center all six values and labels in the existing two-row/three-column arrangement, and regularize vertical padding. Keep the dock in the bottom SafeArea and preserve its existing height limit.
- **Activity lanes:** render Voltage, Adaptive and Peltier state bars at 18 dp and vertically centered within the existing 34-dp gesture lane. The interaction/hit area remains 34 dp; Fan Speed remains its own 54-dp plot.
- **Protected invariants:** raw 1-Hz capture, SQLite schema/retention, recorder queue, event analytics, timestamp weighting, Hotside threshold semantics, session/P1 boundaries, authoritative telemetry, null gaps, decimation, interpolation rules, tap/drag timestamp mapping and six metric values remain unchanged.
- **Source/test lineage:** alignment implementation `b4b57e83261c0b1fcb7873efa8544c3410ad0208`; formatter-only follow-up `873a825020659dadcac2e5c7242e759209776414`. Validation Only #16 passed its 188-test baseline. Later Validation Only #19 passed the latest package source lineage with 197/197 tests; the subsequent compare to Build #163 shows only documentation/skill/status/checkpoint changes.
- **Original package evidence:** Build #163 / run `43679305537` / job `132706236782`, package source `9466e8eeb269da5bc8806f0df1d4212cf24e1746`, terminal SUCCESS. Analyzer 118 infos / zero warnings-errors; Flutter 197/197; Android Gradle gate SUCCESS. This remains historical evidence for the original inclusion; Build #167 is the current package baseline at the top of this design note.
- **Visual outcome:** **VISUAL NOT VERIFIED.** CI/widget tests do not prove Android rendering. Actual Build #167 screenshots still need review at 350-dp/420-dp, EN/ID, Light/Dark, portrait/constrained height and selected-cursor states.


---
## PREVIOUS PACKAGE CHECKPOINT — Usage Statistics presentation included in Build #162 — 2026-11-13

This describes the Build #162 package baseline. The current main alignment refinement is documented at the top of this file; Build #162 itself remains unchanged.

- Use one compact session header for status, start date/time and the single primary elapsed duration. If multiple sessions exist, expose the selector inside this same header; dropdown options show session status and start time, not a second duration.
- Battery and Hotside remain independent measured temperature charts. Label the Y axis at every integer degree with 1°C spacing. Derive each plot range from valid observed temperature data, padded by one degree; do not include a distant Hotside limit in the scale. Increase plot height when a wider actual range needs more label rows. Keep the configured limit label, and draw its dashed reference only when it lies inside the plotted data range.
- Keep Min / Average / Max. Remove Observed, the More details disclosure and the Last sample footer from the visible dashboard. Retain four activity lanes: Voltage, Adaptive Mode, Peltier and Fan Speed, with one shared elapsed-time axis and cursor.
- Preserve secondary summaries and state durations in analytics even though the More details text block is removed. Do not discard data or weaken storage/analytics contracts to simplify presentation.
- Selected time remains a bottom SafeArea dock with six synchronized values in two rows of three columns. Keep the selected timestamp prominent, labels secondary, values tabular/bold, a compact surface and a 48-dp icon-only close action.
- Localize chart headings, metric labels, ON/OFF states and numeric temperatures. Indonesian decimal separator is comma; English is dot. Retain the JE theme, Phosphor icon family, compact 360-dp canvas and Light/Dark semantic colors.
- Preserve actual telemetry values, raw 1-Hz collection, SQLite schema/retention, recorder queue, session boundaries, HOT-based P1 freshness, invalid/null gaps, chart decimation and shared tap/drag cursor. Never interpolate across a gap or session.
- **Hosted regression evidence:** Build #162 passed **188/188 Flutter tests**; analyzer had 23 info-level diagnostics and zero warnings/errors; Android Gradle gate succeeded. The workflow has no Dart formatter step, so no formatter pass is claimed.
- **Visual outcome:** **VISUAL NOT VERIFIED** until actual Build #162 screenshots are reviewed at 350-dp/420-dp, portrait/constrained height, English/Indonesian and Light/Dark.

# JE X FYZ / JE Cooler — Approved Design Contract

This document stores owner-approved, screen-specific visual constraints, not a build history. Live App source determines current implementation. PRODUCT_DESIGN_CONSTITUTION.md defines cross-screen design principles; VISUAL_QUALITY_GATE.md defines evidence-based acceptance. CHANGELOG.md / APP_BUILD_REPORT.md retain dated validation evidence.

## Current published UI baseline — Build #167 — 2026-11-24

The latest published App package is Build #167 / Actions run `44510421466` / job `135512909555`, immutable source `0dd96228d33b08c66e736ae91a8a6c3e5c3ddb81`. It includes the Home cooler artwork sizing correction below plus the previously approved UI refinements. Analyzer reported 107 info-level findings with zero warnings/errors; Flutter tests passed 205/205; Android Gradle completed `BUILD SUCCESSFUL` in 2m59s. Native Android App JUnit tasks were `NO-SOURCE`. Release ID `403010611` / tag `jexfyz-latest`, APK and corresponding source ZIP match the exact source; V1/V2/V3 and downloaded-asset checks passed. APK and source ZIP hashes and retained warnings are in `APP_NOTES.md` and `APP_BUILD_REPORT.md`. Actual Android screenshot/OEM acceptance remains **VISUAL NOT VERIFIED**.


## Product identity and supplied assets

- App name: JE Cooler. Brand/header: JE X FYZ.
- Preserve assets/jexfyzicon.png and assets/jexfyzcooler.png as transparent square 1:1 PNGs. Do not distort geometry, transparency or aspect ratio.
- The cooler image remains on the right within the established compact Horizon Cooler-inspired layout, with a dark header, white rounded content panel and compact mode navigation.
- Do not casually redesign the approved identity or replace assets with speculative alternatives.

### Home cooler artwork sizing — owner screenshot correction (2026-11-19)

- **Problem evidence:** the owner's Home screenshot shows the cooler product image visually undersized inside the available right-hand portion of the Home telemetry row.
- **Approved correction:** keep all seven telemetry indicators on the left and the cooler artwork on the right. Increase the image column from flex 13 to flex 14 and apply a **uniform 1.08× scale** anchored to `Alignment.centerRight`. This uses the existing inter-column/inner padding slack to grow the cooler without changing the row's seven 45-dp indicator heights.
- **Image integrity:** preserve `BoxFit.contain`, the centered-right alignment, the square 1:1 asset, transparency and full device silhouette. Do not use `BoxFit.cover`, non-uniform scaling, clipping or cropping to make it appear larger.
- **Protected layout:** retain the 360-dp master canvas and single DPI transform; preserve Home header, indicator icon tiles, metric typography semantics, notification slot, tab geometry, white rounded content panel, Light/Dark behavior and localization. Do not alter telemetry or Firmware/BLE state.
- **Regression contract:** `test/widget_test.dart` checks flex 14, uniform 1.08 scale, right alignment and `BoxFit.contain`; existing seven-row 45-dp invariant remains.
- **Acceptance:** compare actual App screenshots at 350-dp/420-dp, English/Indonesian, Light/Dark and portrait/constrained-height states. Verify the larger cooler remains fully visible, does not obscure the longest metric labels or NOTIFY, keeps safe margins and looks balanced against the telemetry column. Until actual Android screenshots are reviewed, status remains **VISUAL NOT VERIFIED**.


## Approved grille / manufacturable visual

- White, symmetrical geometric grille; central purple X monogram; four corner mounting holes.
- Outer silhouette is square 1:1 and symmetrical; preserve the approved interior pattern and frame.
- When continuing the approved edit, remove only the two small protrusions at the midpoint of the left/right outer sides. Do not invent holes, ribs, borders or extra pattern pieces.
- Flat 2D and print-ready: no shadows, bevels, faux depth, gradients or texture.
- HZ monogram was rejected; keep X.

## Settings and modal sizing

- Settings root, all subpages, Bluetooth Connection sheet and designated modal surfaces use the same 360-dp master-canvas scaling model as Home.
- **Master-canvas validated/released in Build #129:** implementation uses `scale = constraints.maxWidth / 360.0`, fixed logical child width 360 dp, `designHeight = constraints.maxHeight / scale`, and converts safe-area/inset values through the scale. An outer `OverflowBox` preserves the logical child before a single `Transform.scale`, with clipping at viewport boundaries.
- **Compact UI pass validated/released in Build #131:** Settings root/subpages and Connection sheet use compact-only typography, glyph and spacing values while preserving the same 360-dp master canvas, DPI formula, inherited Light/Dark theme colors, localization, status colors and BLE behavior. The root rows use compact title/summary typography and reduced icon/spacing; Connection uses the compact header/status/message styles. Existing interactive targets remain within the approved 40–42 dp legacy constraint for this sheet.
- **Automated regression evidence:** the hosted Build #131 Flutter suite passed 142/142. Coverage includes the 360-dp density canvas contract, compact-theme rendering at 350-dp/420-dp logical widths with inherited palette checks, scan-state mapping and source/layout regression contracts. This establishes test-suite behavior; it does not establish physical display/OEM visual quality.
- Compact Theme remains opt-in (`compactUi: true`) on Settings root, Language/Appearance/Notifications/Bluetooth/Floating Settings subpages and the Connection sheet. Other fixed-canvas dialogs remain unchanged. Do not add a second transform or compromise the master canvas.
- Do not change Home geometry, the 360-dp master canvas, `scale = width / 360`, safe-area/inset conversion, localization, status colors, BLE P1 behavior or Firmware behavior without a separately authorized scope.
- **Physical visual status:** screenshot review and Android/OEM validation at 350-dp/420-dp remain NOT VERIFIED. Build #167 is the latest verified package. Build #163 remains the historical package checkpoint for the original four App UI refinements from `a5d4586`; later About, Statistics, Floating Monitor and Home cooler sizing corrections are included in the newer package. Actual visual acceptance still requires owner-side installation and screenshots.

### Peltier safety dialog and LED Color Picker — compact refinement and 60-color palette (2026-11-11)

**Historical baseline:** this earlier compact Peltier AlertDialog and the 60-color LED picker were subsequently included in Build #151. The Peltier surface was later replaced by the custom prerequisite card documented below; do not treat this historical geometry as the current Peltier design. The LED picker remains part of the established App contract.

- **Protected layout contract:** both overlays remain inside the existing `JexFixedScalePage`. Preserve the 360-dp logical canvas, single `constraints.maxWidth / 360` transform, safe-area/inset handling and surrounding Home geometry. No global scale or second transform was introduced.
- **Peltier safety dialog:** outer max width remains 340 dp; the fixed-canvas page keeps its 16-dp side padding and AlertDialog horizontal inset is reduced to 8 dp, giving an effective target width of approximately 312 dp on the 360-dp canvas. Vertical inset is 8 dp. Title/body/actions are 18/14/14 dp; title/content/actions padding is 16/12/16/4, 16/0/16/4 and 8/2/8/6 dp respectively. The dialog uses natural localized content height rather than a fixed height, keeping it short without clipping longer strings. Cancel/Fan action minimum targets remain 72×48 / 128×48 dp. Copy is shortened in English and Indonesian. Fan-before-Peltier confirmation and ACK ordering remain unchanged.
- **LED Color Picker:** palette now contains exactly 60 unique RGB presets, ordered by hue families. The six-column internal-scroll grid remains unchanged; each cell remains 48×48 dp and swatch artwork remains 32×32 dp. Panel max width remains 312 dp and max height remains `min(308 dp, 82% of available safe-area height)`. Selected preview, localized color name, tooltip/semantics, white outline, Cancel and explicit Select/commit behavior are preserved.
- **Naming contract:** each preset has one unique localization key with both English and Indonesian values. The selected preview, swatch tooltip and semantics resolve the same localized name. Standard exact HEX matches use established names (for example Orange Red `#FF4500`, Tomato `#FF6347`, Gold `#FFD700`, Chartreuse `#7FFF00`, Deep Pink `#FF1493`, Turquoise `#40E0D0`, Hot Pink `#FF69B4`). Descriptive labels are used for curated shades without an exact CSS named-color match. Previously stored legacy RGB aliases remain available; no black/OFF swatch was added. Reference: [MDN CSS named colors](https://developer.mozilla.org/en-US/docs/Web/CSS/Reference/Values/named-color).
- **Regression coverage source:** `test/widget_test.dart` checks compact Peltier typography/insets/padding, retained 48-dp action heights, concise bilingual safety copy and fan-before-Peltier command ordering; for the picker it checks 60 unique HEX/name keys, unique English/Indonesian labels, representative exact name-to-HEX mappings, final white, six-column scrolling, 48-dp cells and 32-dp swatches. Follow-up review corrected older assertions that still expected 36 colors, the old first swatch and the prior `#A85D32` label; test cleanup is committed as `b24848222c0a90f213dd6017571e13857138d4f9`. Test source is updated but no Flutter test has been run.
- **Protected behavior:** no BLE/P1, RGB protocol, color storage format, LED mode gating, theme system, Home geometry, Settings, Firmware, sensor, or safety predicate was changed. Selected color remains staged until explicit Select; Cancel still discards the draft.
- - **Post-commit recovery audit (2026-11-11):** compared the new 60-entry preset array against the Build #149 baseline and confirmed all 36 original HEX values are retained; the 24 additions have no duplicate HEX. All 60 preset keys, English labels and Indonesian labels are unique and non-empty; every preset has both translations. The latest regression source no longer contains stale 36-entry expectations or the old first-color assertion. This is static GitHub source/read-back evidence, not Flutter test execution.

**Required visual acceptance:** capture actual app screenshots at 350-dp/420-dp, portrait and constrained height, English/Indonesian and Light/Dark. Verify Peltier copy wrapping, card width/height, button alignment and touch targets; for the picker verify all 60 swatches, scroll to the final rows, localized preview/tooltips, white selection, Cancel and Select. Until those screenshots are reviewed, outcome remains VISUAL NOT VERIFIED.
- **Authorization:** implemented only within the owner's `Eksekusi Full!` App source/test/documentation scope. A new APK still requires a separate `Eksekusi Build App!`. No Firmware, BIN, Firebase, OTA, flashing or physical device operation occurred.

## Usage Statistics — original Build #153 baseline; current presentation included in Build #163 (2026-11-16)

**Status: CURRENT PRESENTATION INCLUDED IN BUILD #163 / 197 OF 197 FLUTTER TESTS PASSED / VISUAL NOT VERIFIED.** Build #153 remains the original implementation baseline only; Build #163 packages the current presentation source and regression suite.

- **Six metric diagrams:** Phone Battery °C and Hotside °C remain separate measured temperature plots; Voltage (5V/9V/12V), Adaptive ON/OFF, Peltier ON/OFF and Fan Speed 0–100% remain four operating timelines, each with its own scale and semantics.
- **Shared inspection:** one elapsed-session cursor synchronizes Battery, Hotside, Voltage, Adaptive, Peltier and Fan Speed. Preserve the selected time and unknown/gap values as `--`.
- **Telemetry and continuity:** Peltier baseline is sourced from completed P1 full sync; later changes require authoritative PELTIER telemetry, not command ACK. Session coverage is bounded by fresh HOT heartbeat. Invalid sensor readings and session boundaries remain visible gaps; do not interpolate across gaps.
- **Historical Build #153 presentation baseline:** graph-first composition with compact session metadata/cursor, visible Observed coverage, last-sample metadata and collapsed details. The current Build #163 presentation supersedes those visible Observed / More details / Last sample elements while retaining secondary aggregates in analytics; see the current contract at the top of this file.
- **Capture/storage invariant:** one-second raw collection and explicit gap samples remain. SQLite schema/version 2 and retention remain. Current-main sample + session-freshness updates are transactional. The write queue uses 64 normal + 8 reserved control + 1 critical `endSession` slot (73 maximum), with fail-fast admission. Accepted operations remain FIFO; overflow submissions are rejected and surfaced through a persistent localized warning rather than being silently accepted or evicting accepted work.
- **Current-main analytics path:** grouped session/metric event index; event identity de-duplication and sorted merge; one summary per live flush; skip per-metric sort when already chronological; binary-search cursor lookup; cached decimated chart points. One selected-session summary/chart-decimation pass still occurs each second. Long-session CPU/memory and queue-backlog soak remain NOT RUN.
- **Current-main regression source:** selected dock height ≤200 dp plus clear behavior; narrow-range y-axis precision; 12k-per-sensor synthetic long-history with bounded chart rendering; queue capacity/FIFO/rejection; one-summary-per-batch, event identity and ordered merge. Build #163 ran the current 197-test suite successfully (197/197). Formatter is not part of the Build App workflow; Validation Only #19 has the separate formatter evidence. Physical Android rendering and screenshots remain NOT VERIFIED.
- **Visual acceptance:** **VISUAL NOT VERIFIED** until actual App screenshots are reviewed at 350-dp/420-dp, Light/Dark, English/Indonesian, portrait/constrained height, and representative active/completed/no-data/gap/long-session states.


### Selected-time detail dock — owner screenshot defect (fixed in current main source)

**Status: IMPLEMENTED AND INCLUDED IN BUILD #163 / HOSTED TEST GATES PASSED / VISUAL NOT VERIFIED.** The owner screenshot showed the selected-time surface expanding to nearly the entire viewport after chart interaction.

- **Correction:** outer readout Column now uses `mainAxisSize: MainAxisSize.min`; the dock remains in `Scaffold.bottomNavigationBar` and retains SafeArea, six metrics, selected elapsed time and 48×48 dp Clear action.
- **Regression:** current widget test asserts that the selected dock measures no more than 200 dp at normal text scale and disappears after Clear.
- **Evidence:** Build #163 packages this fix and its Flutter regression; the hosted suite passed 197/197. Actual Android visual acceptance remains **VISUAL NOT VERIFIED** pending owner screenshots.



### Usage Statistics density and performance follow-up — current main

- Temperature chart height is 160 dp (reduced from 170 dp); y-axis and elapsed-time painter labels use 10 dp. Y-axis tick precision follows tick spacing so narrow temperature ranges do not repeat the same rounded label. Battery/Hotside and Hotside/Activity section gaps are 18 dp. The visible summary is Min/Avg/Max only; the Observed row, More details disclosure and Last sample footer remain removed. The Hotside limit and four activity timelines remain, while observed-duration aggregates are retained for analytics.
- Current live analytics uses one session/metric event index, event identity set, ordered merge and a single summary per one-second live batch. Event groups are sorted only when not already chronological. Decimated chart points are cached in the summary; cursor lookup uses binary search.
- SQLite schema/version 2 and retention stay unchanged. Temperature sample insert + matching freshness update are one transaction. The writer uses 64 normal + 8 reserved + 1 critical endSession slot; producers do not wait for admission, overflow is rejected and shown as a persistent recording warning, and accepted work remains FIFO. Raw 1-Hz samples, explicit null gaps and HOT-only P1 coverage remain.
- **Performance boundary:** current implementation still performs one full selected-session summary and chart-decimation pass per one-second refresh. This is a linear indexed pass rather than the earlier repeated filtering/sorting and per-update summarization. A long-duration Android CPU/memory soak has not been performed.
- **Status:** Current presentation is retained in Build #167 (`0dd96228d33b08c66e736ae91a8a6c3e5c3ddb81`); the Build #167 Flutter suite passed 205/205 tests. Long-duration Android CPU/memory soak and screenshot-based visual acceptance remain **NOT VERIFIED**.


### Peltier safety popup — implemented in Build #153

- The Fan-OFF → user requests Peltier-ON path now uses a custom JE Cooler amber prerequisite card inside the existing `showGeneralDialog` / fixed-canvas route; it no longer uses the stock AlertDialog composition.
- The card explains the airflow prerequisite and shows the Fan ON → Peltier ON sequence. Its paired primary CTA names both outputs; Cancel remains a no-command action.
- Preserve the ordered transaction `FAN:ON` → wait for successful ACK → `PELTIER:ON`. If Fan confirmation fails or the widget is no longer mounted, do not send the Peltier command. Keep timeout/error handling and bilingual copy.
- Amber indicates the missing Fan prerequisite; do not conflate it with red thermal/NTC fault or latch states. The visual redesign does not alter Firmware safety policy or BLE command semantics.
- **Evidence:** source/test is included in Build #153 and hosted CI passed. Actual light/dark rendering, localized wrapping and touch-target screenshots remain **VISUAL NOT VERIFIED**.

### Build #153 baseline — Lock Voltage, About and Device Diagnostics (historical package behavior)

- Build #153 included the Firmware-owned Lock Voltage card, About/Tentang contributor page and Device Diagnostics snapshot. The released APK remains immutable at source SHA `1834a78e20273c9ea6cd51ad4d52b64370c5bd9e`.
- **Lock Voltage contract:** centered blur/lock treatment on Voltage and Adaptive only when Firmware lock state is known and ON. Bluetooth-disconnected remains highest priority; existing Adaptive restrictions are preserved. Pending handoff copy must not claim 5V until actual VOLTAGE telemetry confirms it. Lock state, busy, NVS save-failure and retry semantics remain Firmware-owned.
- **About / Tentang:** appears immediately after Firmware. Preserve bilingual credits and exact handles: Horizon (@horizontalzzz), FYZ (@FYZ737), Logos (@Logos3dMichael). Do not invent profile URLs or contributions beyond approved role labels.
- **Device Diagnostics:** this page existed in Build #153 as a source-backed opening-time snapshot with manual redacted copy. It was subsequently removed from current main by the owner's 2026-11-12 request; it must not be reintroduced without a new request.
- **Evidence:** the above describes Build #153 package behavior only. Current main has subsequent Settings changes documented below.

### Settings follow-up — compact Lock Voltage, remove Device Diagnostics, box About (source after Build #153)

- **Owner screenshot issue:** Lock Voltage card was taller than adjacent Settings rows; About appeared as a bare row outside a card. Owner also explicitly requested that Device Diagnostics be removed.
- **Lock Voltage card:** retain its first position below AppBar, existing ThemeData/card surface, Firmware-owned state model and tap behavior. Reduce the lock icon tile to 34×34 dp, tighten card padding to 11×7 dp, title/support copy to 12.5/10.5 dp and status strings to concise bilingual forms; use at most two lines. Do not reduce switch or retry targets, change Firmware authority, or alter Lock Voltage protocol behavior.
- **About:** wrap the existing About row in its own single-row Card (no duplicate section heading) immediately below the Firmware card. Keep the existing credits and About page unchanged.
- **Device Diagnostics:** remove the Settings menu row, `DeviceDiagnosticsPage`, the SettingsPage diagnostic-only constructor/state inputs, Home-to-Settings diagnostic snapshot plumbing, localization labels and the Diagnostics-specific widget test. Do not remove telemetry/state used by Home, Usage Statistics or other existing controls.
- **Other Settings:** preserve General, Device (Bluetooth and Floating Monitor), Statistics (Usage Statistics), Firmware Update, order, compact theme, 360-dp canvas/DPI formula, safe areas, localization and Light/Dark roles. Section-label vertical spacing is slightly tightened; row tap geometry is retained.
- **Acceptance:** Settings at 350-dp/420-dp; portrait and constrained height; EN/ID; Light/Dark; disconnected/unknown and connected Lock Voltage states including save-failure/retry. Verify About is visibly inside a card, and no Diagnostics item/page remains. Source-only evidence is not a visual pass.
- **Status after source update:** STATIC SOURCE CHECK / GitHub read-back; tests/analyzer/build and actual Android screenshots not yet run. VISUAL NOT VERIFIED.



### Professional Settings and About content — implemented on current main (2026-11-12)

**Status: SOURCE IMPLEMENTED / TEST SOURCE UPDATED / VALIDATION BLOCKED / VISUAL NOT VERIFIED.** Keep the interface concise and functional; do not add decorative containers or a new design system.

- **Settings rows:** maintain the existing General, Device, Statistics and Firmware grouped Cards, section order, theme, Phosphor family, compact ThemeData and 360-dp canvas. Each actionable setting uses a single horizontal row: icon, left-aligned title, optional right-aligned current value and chevron. Use the existing 13-dp title / 11-dp value typography, single-line ellipsis and a minimum 48-dp row height. Keep values only when they aid a decision: selected Language/Appearance, Bluetooth Auto/Manual, Floating Monitor ON/OFF and a known Firmware version. Do not show a notification count, duplicate Usage Statistics description, About subtitle or unknown `V?` Firmware placeholder.
- **Lock Voltage:** preserve its top-of-Settings position, static 34-dp neutral lock tile, Firmware-owned notifier and fixed card geometry. The row stays one line for saved ON/OFF; do not render a subtitle for synchronized, unknown or save-failure states. The Switch remains visible for known state while busy (disabled during the request), and its ON/OFF animation follows the authoritative P1 `VOLTAGE_LOCK` state only. Preserve the neutral icon, Bluetooth/info tooltip for unavailable/unknown state and icon-only retry + tooltip when NVS saving fails. Do not add any persistent status copy under the title or weaken synchronization/save/retry semantics.
- **About:** keep a standalone one-row Settings Card beneath Firmware, without a redundant JE Cooler subtitle. On the About page replace the internal `JE Cooler` heading with `Special Thanks` / `Ucapan Terima Kasih` according to App language. Stretch the existing credit-card Column so all three `_credit` blocks use the same full width and left edge; retain one simple Card. Use the role `App Developer & Builder` / `Pengembang Aplikasi & Perakit` for Horizon / `@horizontalzzz`; retain Design Inspiration / Inspirasi Desain for FYZ / `@FYZ737`; retain 3D Design & Printing / Desain & Pencetakan 3D for Logos / `@Logos3dMichael`.
- **Guardrails:** do not add extra nested cards, gradients, glow, badges, ornamental icons, decorative animation or a parallel palette/type scale. Do not change Home geometry, BLE/P1, Firmware, notifications persistence, usage statistics data, theme behavior or the 360-dp DPI transform. Keep row tap targets and the existing 48-dp Lock Voltage switch/retry interactions usable.
- **Acceptance:** verify row/value alignment and long localized titles at 350-dp/420-dp, English/Indonesian, Light/Dark, and accessible text settings supported by the existing canvas. Check Lock Voltage disconnected/unknown, Firmware unsupported, active-unsaved, active-saved and saved-OFF states. Check About role/name/handle wrapping. Flutter tests and actual Android screenshots are still required before acceptance.



### Owner screenshot corrections — Lock Voltage row and About credits (2026-11-13)

- Lock Voltage is a single-line control: no visible subtitle or state-driven card resizing. Keep its static neutral lock tile and card surface unchanged. Keep the Switch visible through busy state, disabled while busy, and let only its native thumb/track animate when authoritative P1 state changes. Unknown/not-ready explanation and unsaved retry remain tooltip/icon affordances, not permanent copy.
- About heading is `Special Thanks` (EN) / `Ucapan Terima Kasih` (ID), not `JE Cooler`. The credit parent Column must stretch children to full width so all three role/name/handle blocks align at the same left inset. Horizon's role is `App Developer & Builder` / `Pengembang Aplikasi & Perakit`; preserve FYZ and Logos roles and all three exact handles.
- Preserve the single credit Card, theme, localization, safe areas and existing Settings/360-dp canvas. Do not add decorative containers or change the app's JE Cooler identity.

## Whole-App visual refinement — owner-approved direction, Phase 1 in Build #153

**Status: PHASE 1 SOURCE INCLUDED IN BUILD #153 / VERIFIED CI / VISUAL NOT VERIFIED.** The owner approved the complete refinement direction. Implementation preserves the established JE X FYZ identity, Home composition, 360-dp canvas and semantic theme rather than introducing a second visual system.

- **Design system:** reuse existing ThemeData, semantic Light/Dark roles, Roboto and compact Settings textTheme. Phosphor is the primary icon family across App surfaces; use justified system exceptions rather than mechanical substitution.
- **Hierarchy and density:** prioritize primary state/readings, reduce redundant cards, duplicate labels and explanatory prose, and retain readable type/touch targets. Do not shrink text or controls merely to fit content.
- **Color and states:** preserve established metric/status mapping, Light/Dark behavior, warning/fault/disabled/unknown distinction and non-color cues. Physical state remains telemetry-authoritative.
- **Motion and feedback:** use motion only for real state/progress/affordance; keep it restrained, interruptible and lifecycle-safe. Avoid ambient animation and cosmetic states that imply device activity.
- **Home:** preserve approved Home composition and 360-dp geometry. Build #153 retains the 44-dp NOTIFY region and readable 10.5/9.5-dp text with two-line ellipsis; screenshot review must confirm real translated content.
- **Not a global redesign:** this phase did not introduce a new font, parallel palette, global scale transform or wholesale Home/theme rewrite. Additional shared spacing/motion refinements should be driven by actual screenshot findings and separately scoped.
- **Acceptance matrix:** real App screenshots at 350-dp/420-dp, portrait/constrained height, English/Indonesian, Light/Dark, connected/disconnected/unknown/safety states, plus Statistics short/long and one/multiple sessions. Keep BLE P1, telemetry truth, safety, persistence and Firmware contracts unchanged.
- **Visual result remains VISUAL NOT VERIFIED:** passing analyzer/Flutter tests/Build #153 does not prove actual Android/OEM visual quality.



### Peltier safety dialog — fixed compact follow-up (included in Build #163)

- **Owner placement correction (2026-11-13):** the panel must sit at the bottom rather than the center of the screen. Apply bottom-center alignment within `SafeArea`; preserve the current card geometry and the safe-area inset so it remains above Android's gesture/navigation area. This is a position-only update, not a redesign.

- **Problem/reference:** owner screenshot showed a draggable/scrollable oversized popup and dialog text with anomalous inherited-looking underlines/face. Scope is only the Fan-OFF → Peltier-ON prerequisite dialog.
- **Fixed geometry:** preserve `JexFixedScalePage`, one existing 360-dp transform and safe-area behavior. The owner later superseded the original centered placement: anchor the panel at `Alignment.bottomCenter` inside the existing `SafeArea`, with the existing 10-dp vertical breathing margin and 16-dp horizontal margin. Keep 296-dp max width, 20-dp radius and compact internal spacing. Remove `SingleChildScrollView` so the card cannot be dragged/scroll-shifted; remove the entrance SlideTransition while retaining restrained fade/scale. No second transform or global scaling change.
- **Typography:** explicitly use the existing ThemeData Roboto family and `TextDecoration.none` for raw dialog copy; title 15–15.5 dp, body 11.5–12.5 dp, step labels 10.5 dp. Keep adequate line-height and test the longest EN/ID strings. These are modal-only compact values, not new global text tokens.
- **Actions and safety:** preserve 48-dp primary and Cancel targets, amber fan-prerequisite meaning, barrier/Cancel no-command behavior, and exact FAN:ON → successful ACK → PELTIER:ON order. Do not modify BLE/P1, Firmware, telemetry authority, or thermal/NTC behavior.
- **Temperature tab:** remove the global Reset Temperature Settings control and its App handler/label. Keep Hotside limit and battery 5V/12V zone controls unchanged; leave generic command acknowledgement classification untouched.
- **Acceptance:** 350-dp/420-dp fixed-canvas behavior; portrait and constrained height; EN/ID longest strings; Light/Dark; Fan OFF and Cancel/approve/fan-ACK-failure. Build #163 hosted Flutter suite passed 197/197. Capture actual Android screenshots before marking visual acceptance; current result remains VISUAL NOT VERIFIED.
- **Current implementation:** source and regression contract are included in Build #163; `test/widget_test.dart` requires bottom-center `Align` and preserves Fan-ACK-before-Peltier ordering. Build #163 analyzer, Flutter 197/197 and Android Gradle gates passed. The Build App workflow has no formatter gate; Validation Only #19 separately verifies formatting. Visual acceptance remains NOT VERIFIED.

### Home display-menu tabs — shorter visual pills and clean separator (owner screenshot, 2026-11-13)

- **Observed issue:** the five Home display-menu tabs have the correct equal widths, but their visible pill shapes are too tall. A thin grey horizontal Divider directly below the row adds an unnecessary visual boundary before the submenu content.
- **Tab geometry:** preserve the existing five-way Expanded width distribution, horizontal canvas padding (8 dp), per-tab horizontal inset (2 dp), tab order/labels, 12-dp corner radius, colors, border treatment and 9-dp text/weight. Set the visible pill to **38 dp high**, vertically centered within the existing **48-dp tab row**.
- **Touch target:** keep the entire tab's InkWell hit area at least **48 dp high**. The visible pill alone is shortened; do not reduce the tap target or tab width. Use a full-size interactive child (for example, SizedBox.expand) and center the 38-dp pill inside it.
- **Divider cleanup:** remove the Padding + Divider(thickness: 1, height: 1) between the tab row and submenu. Replace its total 8-dp vertical footprint (1-dp Divider + following 7-dp gap) with one SizedBox(height: 8). This removes the line without moving the submenu content or changing the overall Home geometry.
- **Protected geometry:** retain the 11-dp top inset above the tab row, 48-dp row height, existing 360-dp master canvas/DPI scale, Home area height, rounded white content panel, notification layout, submenu padding, and all Home metrics/image.
- **Acceptance:** same tab widths and order at 350-dp/420-dp; visible pill 38 dp; interactive bounds 48 dp; no divider line; existing 8-dp gap retained; selection/tap behavior and disconnected/Adaptive/Lock Voltage overlays unchanged; EN/ID and Light/Dark; actual Android screenshot review required.
- **Status:** INCLUDED IN BUILD #162 / 188 OF 188 FLUTTER TESTS PASSED. `test/widget_test.dart` includes 38-dp pill / 48-dp row / no-divider / 8-dp spacer source contracts. Actual Android/OEM screenshots remain NOT VERIFIED.


## WP4 semantic-token contract — 2026-11-28

**Verified implementation:** Validation Only #267 / run 46070875101 / job 140747239194; exact source/test SHA f69bc4915f946c7e1dfca1c545ded6e102eea3e7; terminal SUCCESS (dependencies PASS, formatter 53 files/0 changed, analyzer 139 info-level diagnostics with zero warnings/errors, 340/340 Flutter tests PASS).

**Evidence and decision.** The Default, Light and Dark App theme presets define ThemeData.scaffoldBackgroundColor separately from ColorScheme.surface. The previous jexCanvas => surface alias collapsed two independent roles, duplicating jexSurface. Static consumer search found no production widget reading semantic.canvas. Retaining the alias was rejected because it concealed the actual page-canvas role; creating a new palette color was rejected because it would invent or change the approved palette; mapping canvas to the existing ThemeData scaffold background was selected.

**Contract now in source.** JexThemeSemanticRoles.jexCanvas maps to ThemeData.scaffoldBackgroundColor. ColorScheme keeps content, elevated and raised surfaces, foreground/muted foreground, outline, accent and error roles. JexSemanticColors.from(ThemeData) derives canvas from the theme and all other roles from its ColorScheme. The compact App theme and Settings callers pass ThemeData. Runtime tests verify a custom theme with distinct canvas/surface and all Default/Light/Dark presets.

**Protected design effects.** No palette HEX/preset, font family/brand asset, Home composition, fixed 360-dp canvas/DPI formula, control geometry/touch size, hardware metric/status color, locale, semantics/focus behavior, motion or native Floating Monitor Canvas/WindowManager rendering changed. Since no production widget consumes semantic.canvas, this corrects the design-system contract without claiming a pixel-level visual redesign or screenshot result. Native Floating Monitor remains a separate renderer.

**Accessibility/localization/evidence.** The token test exercises existing theme presets but introduces no new text or interaction. The broader EN/ID, 350/420-dp, narrow/constrained, enlarged-text, reduced-motion and screen-reader matrix remains open. There is no Android/OEM screenshot or device evidence; whole-App visual acceptance remains **VISUAL NOT VERIFIED**.

**Next design-system work.** Continue role-based typography, spacing, shape and control geometry inventory. Promote values only when callers share an actual semantic component role; repeated numeric sizes alone do not justify a common token.


## WP6 Floating Monitor configuration accessibility — 2026-11-28

**Semantics contract:** Size and Opacity are each one named Slider node. The localized field label is merged with the Slider's adjustable semantics; decorative value badges and repeated visible labels are excluded from the semantics tree to avoid duplicate announcements. Slider value semantics use the same locale-aware formatter as the visible value (0.60× / 0,60× and 90%).

**Geometry and protected scope:** Do not alter native Floating Monitor Canvas/WindowManager geometry, fixed renderer, size/opacity ranges, defaults, configuration schema v2, v1 migration, storage identity, bridge channel or native service lifecycle. Visible label/value treatment remains visually unchanged. The widget test covers 350/420-dp widths, EN/ID and Light/Dark, slider role, enabled state, increase/decrease actions, localized values and minimum 48-dp height.

**Evidence:** Validation Only #303 / run 46107526220 / source/test SHA 6bdb6cc6d712120bb7afa1bd3d4ba4f31e733a0; full suite 358/358 PASS, formatter 57 files/0 changed, analyzer 159 info-level diagnostics with zero warnings/errors. Test stores a disabled config and exposes controls through widget state after async load; native service start/stop is not invoked. Android/OEM screenshots and actual native overlay rendering remain NOT VERIFIED.


## WP8 Floating Monitor architecture boundary — 2026-11-28

**Ownership boundary.** The Flutter side is split into immutable configuration/telemetry/runtime values, process-local App state, secure configuration persistence, a typed MethodChannel adapter, and a stateless value/callback Settings renderer. The stateful Flutter controller remains responsible for overlay permission flow, App lifecycle, native start/stop confirmation, and bounded runtime reconciliation. Dashboard continues to create the authoritative telemetry value and now captures the current App language before it reaches the native bridge.

**Renderer and safety boundary.** Android FloatingMonitorService Canvas/WindowManager remains a distinct renderer. No Kotlin, Manifest, native geometry, service start mode or lifecycle/recovery behavior changed. No BLE/GATT/P1 ownership moved into the overlay; it receives values and cannot issue device commands. The existing native channel, method names, payload fields, secure/native storage keys, schema v2 and v1 metric migration remain unchanged.

**Visual contract.** The Settings renderer was moved without an approved composition, palette, typography, spacing, control-size or native overlay appearance change. The existing Size/Opacity Slider semantic labels and locale-formatted values are retained. The tested Flutter matrix covers 350/420-dp widths, EN/ID and Light/Dark; this is widget evidence only, not actual Android/OEM rendering. Whole-App visual acceptance remains **VISUAL NOT VERIFIED**.

**Validation evidence.** Validation Only #327 / run 46113283625 / job 140881362489, exact source/test SHA 048c22ba4722848b962dc58d5b3e9dc7fe994961, terminal SUCCESS: locked dependencies PASS; formatter 62 files / 0 changed; analyzer 159 info diagnostics, zero warnings/errors; 359/359 Flutter tests PASS. No native service start is performed by the Flutter widget tests.


## Home UI batch — thermal ramp, 30 dp audit, row typography, touch targets — 2026-12-22

**Thermal ramp.** The battery and hotside palettes interpolate lightness, chroma and the shortest hue arc in Oklch, with stops `0/.14/.40/.72/1`. Amber must land on the middle of the band: with the amber stop later than 40 %, 35 °C sat inside the cyan → amber transit and rendered as khaki (`#E0D379`, Oklch hue 101) instead of amber (hue ≤ 86). 32–33 °C is the only cyan → amber transit left, and hue, chroma and lightness are guarded across 31–39 °C. Visual colour never replaces firmware-owned thermal protection.

**Home row composition stays locked.** The 45 dp row, 42 dp tile, 30 dp glyph, 13 dp label line and 18 dp value line are the contract. The label line is the binding constraint: 19 characters at 11 px need ~130 dp and the column offers 59 dp, so the longest EN/ID label renders at scale 0.69 (360 dp) and 0.54 (320 dp). That is recorded as a limitation of the locked composition, not a licence to restructure the row. Telemetry values never ellipsise — they scale down inside their fixed line, so a value can never lose characters on a narrow canvas.

**Touch floor.** Every independent interactive target is ≥ 48 dp. The compact list theme must set `minTileHeight` to `JexLayoutTokens.minimumTouchTarget`; `dense: true` with a -0.5 vertical density otherwise renders `RadioListTile` rows at 46 dp. `IconButton` defaults keep a 40 dp visual box but pad the hit area to 48 dp, which is compliant.

**Non-text contrast.** A tile accent is resolved to 3.25:1 and its frame edge to 3:1 against the tile surface in light mode; dark mode keeps the raw accent. The unknown-voltage rail outline holds the same 3:1 floor so "no reading" stays distinguishable. The permanent guard `app/test/jex_home_glyph_guard_test.dart` re-measures all seven Home glyphs at 30 dp in both themes.


## Icon system rework — owner verdict "rework total semuanya" — 2026-12-23

**Status: SPECIFIED, not implemented.** The owner reviewed the animated status icons and judged them unfinished. An audit of the committed goldens (`docs/records/UI_ICON_AUDIT_2026-12-23.md`) measured why: core ink spans 8.3 % to 35.4 % across ten glyphs, solid stroke width spans 4 px to 8 px, glow bleeds up to 56.9 % of the glyph box in dark mode, `battery` renders at 34.2 % core in dark against 28.9 % in light with a different paint stack, `fan`, `peltier` and `adaptive` break their own rotational symmetry (mirror IoU .78, .66, .59), `bluetooth` sits 1.5 px off centre, and `generic` draws nothing at all.

`docs/design/ICON_SYSTEM.md` is the new authority: one 24-unit grid inside the 30 dp viewport, one 2.0-unit round-capped stroke, stroke-only bodies except declared level fills, glow confined to the tile frame, per-glyph ink bands, theme parity within 15 % relative, exact 3/6/4-fold symmetry where the motif demands it, and a six-effect motion vocabulary driven by the existing progress value.

The old guard was too weak to catch any of this: it asserted only ink above 5 %, centre within 1.5 dp, no clipping and a contrast floor. The replacement adds per-glyph ink bands, minimum stroke weight, theme parity, rotational symmetry and pairwise state distinction across the whole state space, so a live `5V` rail can never again rasterise like "not connected".

**Status update 2026-12-23: IMPLEMENTED.** The owner answered `Eksekusi! Lakukan semuanya yang terbaik!`, which also settles the three open choices in section 9 (stroke-only family, two opposing arcs with a centre knob for Adaptive, keep `generic` with the neutral ring).

What changed in the App:

- `app/lib/jex_icon_geometry.dart` (new, 365 lines) holds the ink geometry for all ten kinds on the 24-unit grid, with one 2.0-unit primary stroke and a 1.75-unit detail stroke.
- `app/lib/jex_icon_spec.dart` (new, 140 lines) holds the per-kind contract: motion effect, rotational symmetry, ink band and optical centre.
- `_JexIconPainter` now builds its ink list from the geometry module. Every per-kind hand-drawn branch, every `MaskFilter` blur, the eight `_drawGlow`-style helpers, the tick fan on the gauge and the empty `generic` branch are gone.
- Breathing now touches filled interiors only. A glyph outline keeps its accent at full strength, so the 3:1 boundary contrast cannot fade at the dimmest phase of the loop, and light-mode fills are painted opaque instead of 92 % alpha.
- The unknown-voltage state keeps a legible 70 % outline instead of 55 %.

Measured result on the implementation commit, dark / light core ink: battery 29.6/29.4, hotside 23.0/23.0, voltage 20.8/20.7, adaptive 17.5/17.0, peltier 26.3/26.2, fan 31.3/31.5, speed 19.0/19.0, led 16.8/16.7, bluetooth 21.0/20.9, generic 22.1/21.8. Family spread 2.0x instead of 4.3x, theme drift at most 2.9 % relative, symmetry recall 1.000 for all folded motifs, rendered contrast 5.39..12.28:1 dark and 3.31..4.13:1 light.

Two permanent guards now hold the line. `app/test/jex_glyph_ink_guard_test.dart` rasterises every glyph at 30 dp in both themes plus a 90 dp parity pass, and asserts keyline, ink band, optical centre, solidity, contrast, symmetry, resolution parity, the closed six-effect motion vocabulary and the four-way voltage state distinction. `app/test/jex_home_glyph_guard_test.dart` keeps the Home tile, thermal ramp and row-typography guards it already had.

Not claimed: the owner's visual verdict (gate G9) and every Android, Firmware, hardware and physical-safety gate. Full evidence table in section 10 of `docs/design/ICON_SYSTEM.md`.

## Premium icon and motion upgrade — 2026-12-23

**Status: PROPOSED, PLANNED ONLY.** The owner said the current icons are "lumayan" and asked for the craft of a professional designer. Nothing was implemented in the planning lane; this section points at the evidence and the plan.

- Measured audit: `docs/records/UI_ICON_PREMIUM_AUDIT_2026-12-23.md` — six motion effects, zero springs, one linear loop, five cubic tweens, four single-frame goldens, and twelve named gaps with severity.
- Threshold spec: `docs/design/ICON_MOTION_PREMIUM_SPEC.md` — spring tokens, per-glyph choreography with stagger, tile material, state-change choreography, paint budget and the gate for each of six phases P1–P6.
- Decision: `docs/decisions/DEC-JE-002-PREMIUM_ICON_MOTION.md`.
- The upgrade keeps every current protection: ink band, rendered contrast ≥ 3:1, symmetry recall, the four-way voltage distinction, the no-blur rule inside a glyph and Reduce Motion.
