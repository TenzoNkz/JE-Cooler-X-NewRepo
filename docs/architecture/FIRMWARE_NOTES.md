# JE X FYZ / JE Cooler — Firmware & Hardware Contract

Durable hardware/user requirements live here. The source-level architecture and implementation reference is firmware/FIRMWARE_TECHNICAL_REFERENCE.md. Protected OTA details are in OTA_PROTECTION.md and OTA_REGRESSION_MEMORY.md; voltage incidents/transition sequencing live in VOLTAGE_TRANSITION_MEMORY.md.

## Production baseline and evidence

### Active source — Firmware V7.3 Peltier soft-start duty slew — 2026-12-08

- Active sketch: `firmware/sketches/JEXFYZ-V7.3/JEXFYZ-V7.3.ino`; embedded `FW_VERSION="V7.3"`; source blob `b891086129888ad79d7c510271dcca1c2c675187`.
- The owner reports phone ghost touch during Peltier soft-start and substantial VBUS ripple (OWNER-REPORTED). No scope waveform, measured VBUS/current data or controlled touch reproduction is present. Electrical coupling remains a hypothesis, not a verified root cause.
- Peltier PWM remains 20 kHz / 8-bit. A fresh OFF→ON request starts at duty 0 and increases by no more than one 8-bit duty count per 47 ms. Integer interval: 12,000 / 255 = 47 ms; uninterrupted progression takes 11,985 ms (nominally 12 s). A delayed loop may apply one count only and schedules the next interval from its actual execution time; stalls therefore extend the ramp instead of causing catch-up jumps.
- Existing OFF, NTC/Hotside, OTA, Fan and selector behavior is retained. An interrupted active ramp pauses at 0%, then restarts from 0% after the existing 200 ms selector deadtime and 1,000 ms settle guard. A completed ramp stays at 100% throughout selector handoff.
- This is average commanded-duty slew mitigation only. It is not closed-loop/current limiting, does not reduce 20 kHz switching-edge amplitude or ON-pulse peak current, and cannot establish or guarantee elimination of ghost touch, ripple or EMI.
- Source Validation, host-side C++ helper tests and Flutter source contracts do not compile or execute the full Arduino sketch. Arduino-ESP32 Core 3.3.7 compilation, BIN/source identity, OTA, flashing and physical electrical/thermal/touch tests remain NOT RUN pending owner validation.


### Latest owner field report — 2026-11-13 (USER-REPORTED)

- The owner reports that Firmware V7.2 has now been updated on the cooler and the latest App (Build #159) has been installed; the system has been safe in the owner's use so far.
- This supersedes the earlier V7.1 field report as the latest owner-reported state. It does **not** independently prove Arduino-ESP32 Core 3.3.7 compilation, exact source-to-BIN identity, the update path, NVS power-cycle behavior, BLE security, selector/rail/NTC behavior, or thermal/electrical performance.
- At the date of this owner report, active source was `firmware/sketches/JEXFYZ-V7.2/JEXFYZ-V7.2.ino` with `FW_VERSION="V7.2"`. Later V7.3 source and its evidence boundaries are recorded above; this historical report does not establish V7.3 BIN or installed-device identity.
- BLE App-only identity authorization remains BLOCKED / NOT IMPLEMENTED. Successful owner use does not establish cryptographic official-App-only command authorization.


- Historical field report (earlier shipment baseline): owner reported App Build #124 + Firmware V7.1, compiled and updated through Online OTA. This is historical USER-REPORTED evidence and is superseded in recency by the 2026-11-13 V7.2 + Build #159 owner report above; neither report alone establishes independent source-to-BIN provenance or physical validation.
- The App package is independently evidenced by Actions run 39386733061, packaged source 7d4e7262c6a3474eefa8ccb58b08f070df3ac15a. This does not independently verify Firmware compilation, source-to-BIN identity, installed version, physical OTA/reboot, BLE recovery or electrical/thermal behavior.
- Active editable Firmware source on main: firmware/JEXFYZ-V7.2.ino; FW_VERSION="V7.2"; source blob 842e2a3952739001b232a3d9e327c592ff9a6b5a. Source evidence confirms the tracked sketch/version only. The owner subsequently reports a V7.2 update (USER-REPORTED); independent compilation, BIN provenance and installed binary identity remain UNVERIFIED.
- The unit is not available for routine physical repair. Avoid discretionary release/update risk.

## Static Firmware safety/security audit — 2026-11-29 (Diskusi; no implementation)

**Disposition: SOURCE-LEVEL FINDINGS RECORDED / NO FIRMWARE CHANGE AUTHORIZED OR PERFORMED.** Reviewed active `firmware/JEXFYZ-V7.2.ino`, current App-side Firmware contract tests and the OTA/BLE/voltage memory. Active sketch blob at review: `842e2a3952739001b232a3d9e327c592ff9a6b5a`; embedded `FW_VERSION="V7.2"`. No Arduino compile, BIN generation/inspection, eFuse readout, Firebase/OTA, flash or physical-device test was performed. Findings below are static risks/gaps, not claims of a reproduced field exploit or hardware failure.

### Priority 1 — update-chain authenticity and access control

1. **Local OTA uses a fixed SoftAP passphrase in Firmware source.** The HTTP server registers `/` and `/update` handlers without a separate per-request authentication check; access therefore relies on the shared static AP credential. The password is stored in the tracked sketch, and the existing Flutter source-contract test explicitly asserts that constant. This is not per-device enrollment or a rotating credential.
2. **Neither OTA path performs an application-level signed-manifest/hash check in the sketch.** Local OTA checks the `.bin` suffix, requested size/free space, first ESP image byte `0xE9`, exact received length and `Update.end(true)`. Online OTA enforces the approved raw-GitHub URL prefix, no redirects, HTTP 200, Content-Length/size/free-space, streaming byte counts, first image byte and `Update.end()`; however it calls `cloudClient.setInsecure()`, so TLS does not authenticate the server certificate. These checks are useful transport/image-structure checks, but they are not a cryptographic publisher identity check in this sketch.
3. **Secure Boot state is unknown.** ESP32-C3 Secure Boot V2 can cause OTA image finalization/boot validation to reject an unsigned or incorrectly signed image when the feature and eFuse trust configuration are enabled. No device eFuse/bootloader security report, signed BIN evidence or provisioning record was found in the reviewed project evidence. Do not assume Secure Boot is enabled from the use of `Update.end()`, nor assume it is disabled; record it as UNVERIFIED until the actual unit is checked.
4. **No explicit anti-rollback policy is visible in these OTA handlers.** `validFirmwareVersion()` validates the version string's syntax. Online OTA skips only an exact case-insensitive match with current `FW_VERSION`; it does not compare semantic version ordering. Local OTA has no Firmware-version ordering check in the upload handler. A different but older version string can therefore pass the visible version gate; hardware Secure Boot anti-rollback/eFuse state is not evidenced. The reported version string is metadata, not proof of the binary's embedded version.
5. **BLE command authorization remains a separate P1.** Bonded encrypted writes use Just Works/no MITM, and `SYNC_READY` opens `bleCommandGateOpen`. This does not establish official-App identity. A third-party bonded client may be able to issue normal commands, including the Voltage Lock OFF and OTA setup/control sequence. See `BLE_APP_AUTH.md`; its trusted enrollment backend and cryptographic challenge-response are not implemented.

**Security conclusion:** Local and Online OTA are protected/frozen by policy. Do not change their transport or recovery path as a quick patch. Before the next production Firmware release, the owner should explicitly scope an OTA trust design that records the actual Secure Boot/eFuse state, authenticated image signing/verification, anti-rollback, and a per-device local-update authorization model. The existing rollback/recovery path and exact Arduino-ESP32 Core 3.3.7 behavior must be requalified as one controlled workstream.

### Priority 1 — thermal protection and physical cooling feedback

6. **Rapid Hotside-rise/rate-of-rise protection is explicitly absent in V7.2.** The source comment and current technical reference say the configured absolute Hotside threshold is the only thermal safety authority. The source samples one calibrated NTC value per second; a plausible but rapidly rising temperature is not stopped by a separate dT/dt rule before it reaches the configured limit. This was a durable owner requirement and remains NOT IMPLEMENTED. Any rate threshold, persistence/dwell and re-arm criteria must be designed from the real sensor placement, thermal inertia and recorded temperature/current traces; do not guess constants.
7. **Peltier interlock verifies logical Fan state, not actual airflow.** `safetyAllowsPeltier()` checks `fanOn`; the reviewed sketch has no fan tach/RPM/airflow input or measured fan feedback. A stalled, unplugged or mechanically blocked fan could still leave the logical state as ON. Confirm whether the physical fan exposes a tach signal; if not, assess an independent hardware thermal cutout or another safe fault-detection method before claiming fan-failure protection.
8. **The Hotside sensor is a single-point safety input with assumed parameters.** The source assumes a 10 kΩ NTC, Beta 3950, 10 kΩ fixed divider and 3.3 V divider reference, with a single `analogReadMilliVolts(PIN_NTC)` sample every second. Open/short/out-of-range handling fails safe, but a detached, poorly coupled, mislocated or plausibly biased sensor may still report a valid temperature. No schematic, exact thermistor part/datasheet, placement drawing, calibration record or second independent thermal cutoff was found in the reviewed repository evidence. Validate the complete divider orientation/tolerance, sensor-to-hotside thermal contact and readings against a calibrated reference across the operating range.
9. **Voltage, Fan and Peltier telemetry are controller-reported states, not measured output feedback.** `currentVoltage` is committed after the selector state machine drives the GPIOs; the reviewed sketch has no output-rail voltage/current sensor. `fanOn` and `peltierOn` likewise represent control state/PWM intent, not measured RPM or Peltier current. App copy and diagnostics must not describe these values as independently measured electrical/airflow confirmation.
10. **OTA intentionally disables both cooling outputs and pre-empts the normal NTC loop.** `applyOtaSafeOutputs()` turns Fan and Peltier outputs OFF; the OTA priority supervisor returns before the ordinary NTC/safety scheduler while OTA owns the device. This may be the selected safe-state contract, but residual Hotside temperature/cooldown during a long upload is not evidenced. Reassess with thermal traces and hardware safety design before changing the protected sequence.

### Priority 2 — reliability and verification gaps

11. **Two reported reset incidents remain undiagnosed.** The Manual 5 V→12 V active-soft-start reset and the separate Adaptive-start reset have no captured `RESET_REASON`, supply voltage/current waveform or physical rail trace. Keep them separate; brownout is a hypothesis until real diagnostics confirm it. The V7.2 source prints reset reason, but no current reproduction evidence exists.
12. **Local OTA hard-limit timer origin differs from the prose contract.** The sketch sets `bootApStartedAt` when SoftAP starts and checks the 60-second hard limit against that timestamp; no reset of that timestamp on first client connection is present. The requirement memory describes a hard limit after interaction. A client that connects near the end of the initial window may therefore have less than 60 seconds to start upload. Clarify the intended timer semantics and add a deterministic timeout test in a separately authorized OTA scope.
13. **Firmware validation remains static/App-side only.** `test/firmware_qc_contract_test.dart` reads the sketch as text and checks source fragments/constants; it does not compile or execute the C++ state machine. Build #174's Flutter 362/362 and Android Gradle gate do not compile Firmware; `:app:testDebugUnitTest` was `NO-SOURCE`. No Arduino-ESP32 Core 3.3.7 compiler output, source-to-BIN checksum, signed-BIN/eFuse report, rail/NTC/fan/thermal trace or OTA/reboot evidence is present for this current sketch SHA.

### Existing controls confirmed by source review

- Invalid NTC state forces Peltier OFF, Fan 100%, Adaptive OFF and requests the safe 5 V rail.
- Absolute Hotside limit is configurable 40–50 °C (default 45 °C); manual re-arm requires the source-defined stable-below-limit interval.
- Voltage Lock becomes active in runtime before ON persistence; NVS write/readback failure does not silently remove the runtime lock. Unlock is fail-closed until OFF is saved.
- Selector transition retains 200 ms break-before-make, 1,000 ms voltage guard and active-only nominal 12-second Peltier duty-step ramp pause/resume (maximum +1 count per 47 ms). Explicit OFF/safety/OTA cancel deferred resume.
- Normal scheduler is cooperative and uses `millis()`; no executable `delay()` or timing `while()` loop was found in the reviewed sketch.
- Online OTA checks URL scope, redirects, HTTP status, size, stream progress, image magic and Update finalization; radio ownership is explicitly handed from BLE to Wi-Fi and back.

### Recommended next engineering sequence (not authorization)

1. Verify the actual device's Secure Boot V2/eFuse and flash-encryption state; obtain the source-to-BIN build identity and determine whether its binary is signed.
2. Scope BLE App-only authorization and OTA image/publisher authentication as separate, coordinated security workstreams. Include device enrollment, recovery, key rotation/revocation, anti-replay and anti-rollback.
3. Design the rapid Hotside-rise rule using measured thermal response; verify sensor location/calibration and whether a fan tach or independent thermal cutout exists.
4. Add deterministic state-machine tests or a suitable host-side C++ harness for NTC faults, voltage/soft-start interleavings, Lock, Fan failure policy, NVS power loss, and OTA timeouts. Then separately compile with the pinned Arduino-ESP32 Core and prove exact BIN identity.
5. Perform real hardware thermal/electrical/rail/OTA tests only when the cooler is available and the relevant Firmware/OTA scope is explicitly authorized.

## BLE authorization — BLOCKED / NOT IMPLEMENTED

- Desired daily UX: power on cooler → open JE Cooler → Connect BLE → use it. No QR, no extra Touch gesture; preserve existing gestures.
- RX writes are encrypted/bonded, but pairing uses Just Works and SYNC_READY opens the command gate. This does not prove official App identity or block nRF Connect/manual command writing.
- Do not accept a key from any first-connected client. A trusted backend, device-bound enrollment grant, per-install App signing key, firmware-pinned trust anchor and fresh nonce/signature session verification are required. See BLE_APP_AUTH.md.
- OTA and hardware safety remain independent of App authorization.

## Hardware and pinout

- MCU: ESP32-C3 Super Mini / ESP32-C3 Dev Module; assume a 3.3 V logic/ADC reference.
- GPIO 0: Hotside NTC ADC. GPIO 1: TTP223 Touch. GPIO 3: 12 V selector. GPIO 4: 9 V selector. GPIO 5: Peltier MOSFET PWM. GPIO 6: Fan MOSFET PWM. GPIO 7: WS2812 LED.
- NTC model: nominal 10 kΩ at 25°C, 10 kΩ fixed divider and Beta 3950. Use calibrated analogReadMilliVolts(PIN_NTC), one reading per second.
- The owner explicitly rejected median, trimmed-mean and multi-sample NTC filtering. Do not add them without explicit approval.
- Invalid NTC/sensor state follows the existing fail-safe: Peltier OFF, Fan 100%, Adaptive OFF and safe 5 V.
- Wiring note: GPIO → R100 → MOSFET gate; 100 kΩ gate-source pull-down. Fan positive is supply-side (called "Decoy" in the wiring note); Fan negative goes to MOSFET drain. Verify physical wiring before diagnosing unexpected voltage/current.

## Output and timing invariants

- Peltier PWM: 20 kHz, 8-bit; normal OFF→ON duty ramp is nominally 12 seconds (maximum +1 duty count per 47 ms, without loop-stall catch-up).
- Fan PWM: 25 kHz, 8-bit; Manual Fan target 50–100%; cooling/safety may force 100%.
- Selector break-before-make: 200 ms. Shared voltage settle/guard: 1 second.
- Adaptive upward voltage steps use a 5-second non-blocking dwell after each completed increase. Downward steps are immediate unless the active safety transition says otherwise.
- Use cooperative millis() timing. No executable delay() or timing while() loops.
- Every functional Firmware change increments FW_VERSION and renames the active sketch to match. Exactly one active versioned .ino may exist.
- Settings use a shared 10-second quiet-period debounce; write only changed persisted values. Adaptive Profile is runtime-only.

## Hotside / Adaptive safety

- Configurable Hotside limit is 40–50°C, default 45°C. At or above the limit, the current safety supervisor immediately forces Fan 100% and shuts Peltier OFF.
- Manual Peltier safety latch re-arms only after Hotside remains at or below hotLimit − 1°C for five continuous seconds. One low sample must not bypass this condition.
- Adaptive thermal handling allows a 30-second recovery stage at each rail (12 V, 9 V, 5 V), Peltier OFF and Fan 100%. Five continuous seconds at/below hotLimit − 1°C before timeout cancels the stage where allowed; otherwise 12 V/9 V step down a rail, and unrecovered 5 V enters terminal lock requiring manual restart.
- After an Adaptive thermal downshift, recovery raises one rail at a time only after 60 seconds continuously at/below hotLimit − 1°C and never above the saved pre-downshift ceiling.
- HOTSIDE is the Adaptive startup default. HOTSIDE_BATTERY is runtime selectable, not persisted. If phone Battery data is stale/missing, control falls back to HOTSIDE without rewriting the selected profile.
- Adaptive Fan targets at 12 V use floored whole-degree temperature categories relative to the configured limit: delta ≤2°C→100%; 3–4°C→90%; 5–6°C→80%; 7–8°C→70%; 9–10°C→60%; ≥11°C→50%. At 40°C: 40/39/38→100%, 37/36→90%, 35/34→80%, 33/32→70%, 31/30→60%, ≤29→50%. Bands move with the configured limit.
- PWM moves in 10-point increments: up every 1 second and down every 10 seconds. Direction changes start a fresh clock. Adaptive 5 V/9 V remain at Fan 100%. Raw-decimal safety is independent of these target bands.
- RAPID HOTSIDE RISE / RATE-OF-RISE SHUTDOWN + MANUAL RE-ARM is a USER REQUIREMENT, still NOT IMPLEMENTED in V7.3. Do not imply Adaptive Fan target bands or the ordinary absolute-temperature limit satisfy it. Any future implementation must be separately scoped, version-bumped and safety-tested.

## Touch, LEDs and durable indicator decisions

- TTP223 timings recorded by QC: about 1,000 ms startup grace, 30 ms qualification, valid raw HIGH tap 60–500 ms, double-tap window 800 ms and long press 5,000 ms. Verify live source before changing.
- Adaptive ON indication: three orange blinks; OFF indication: three white blinks, deferred until safe 5 V handoff completes when needed. The white OFF blink reportedly appeared missing immediately after restart; this remains USER-REPORTED / PHYSICALLY UNVERIFIED.
- Voltage LED defaults: 5 V red, 9 V green, 12 V blue; colors configurable.
- Decorative RGB IDs: Static 1, Breath 2, Comet 4, Dual Chase 5, Left/Right 6, Rainbow 7. ID 3 / Mirror Pulse is retired; invalid stored values migrate to Static and new MODE:3 commands are rejected.
- Firmware emits LED_SYNC:<mode>,<phase_ms>,<cycle_ms> atomically at BLE notification time. Safety/OTA indications outrank decorative animation.

### Owner-requested Touch Voltage cycle — implemented in V7.2 source (2026-11-09; validation pending)

**Owner requirement:** change the physical TTP223 **single-tap** Voltage selection from the current ping-pong sequence to a repeating one-way cycle:

`5V → 9V → 12V → 5V → 9V → 12V → ...`

- V7.1 used the ping-pong sequence `5V → 9V → 12V → 9V → 5V`. V7.2 removes `touchVoltageAscending`; each next target is derived from actual `currentVoltage`: `V5 → V9`, `V9 → V12`, `V12 → V5`.
- Recommended implementation: calculate the next rail from authoritative `currentVoltage` only: `V5 → V9`, `V9 → V12`, `V12 → V5`. Remove the separate direction-memory variable when implementing so the next tap cannot retain a stale ascending/descending direction after another voltage-selection path.
- Derive every next step from actual current rail. If App/manual or another permitted path changes the actual rail, the next physical single tap continues from that rail rather than from an independent sequence index.
- A rejected/blocked voltage request must not advance an independent cycle state. Keep `requestVoltage()` as the sole request gate and preserve its OTA/transition/manual-source/1-second voltage guard/NTC/Hotside/adaptive-ceiling validations. Preserve the existing `TOUCH_VOLTAGE` ACK semantics.
- Scope is limited to a valid physical single tap while Adaptive is OFF. Touch single tap remains rejected while Adaptive is active. Double tap continues to toggle RGB; long press and its existing Adaptive-OFF/cooling behavior remain unchanged. Preserve startup grace, raw qualification, tap/double-tap/long-press timing and startup-held-touch suppression.
- Preserve the existing selector sequence and safety: 200 ms break-before-make, 1,000 ms settle/guard, Peltier active-soft-start pause/resume contract, completed-ramp continuity, Fan 100% handoff, NTC/Hotside/explicit-OFF/OTA override priority, and cooperative `millis()` timing. No executable `delay()` or timing `while()` loops.
- **Regression matrix:** from 5V expect 9V, then 12V, then 5V, then repeat; from 9V expect 12V; from 12V expect 5V; repeat after an App/manual Voltage change; rejected request leaves the actual-state-derived next target consistent; verify 12V→5V selector handoff; verify double tap and long press are unchanged; verify Adaptive/OTA/safety gates remain authoritative.
- **Combined V7.2 plan:** implement this Touch cycle together with the separately recorded persistent Lock Voltage 5V feature below, subject to a fresh live-version/source recheck at execution. Functional Firmware changes increment FW_VERSION and rename the single active sketch to firmware/JEXFYZ-V7.2.ino; set FW_VERSION="V7.2". Keep exactly one active versioned .ino.
- **Implementation status:** SOURCE IMPLEMENTED in `firmware/JEXFYZ-V7.2.ino`; source-contract tests added. The tests were not run. Arduino-ESP32 Core 3.3.7 compile, BIN generation, Firebase, OTA, flash and physical Touch/rail validation were not performed and remain separately gated.


### Owner-requested Lock Voltage 5V — persistent Firmware/App control (2026-11-11)

**Owner requirement:** add a Settings control named **Lock Voltage** that locks the cooler to the 5 V rail. While enabled, the App Voltage controls and Adaptive controls must visibly appear locked, and the physical Touch single-tap voltage selector must not raise the rail. The lock must survive cable/power removal and remain active until explicitly switched OFF from the App.

**Ownership and persistence**
- Firmware is the source of truth. Persist the boolean in the ESP32-C3 Preferences NVS namespace already opened as "jexfyz", using a short key such as "vLock5V" (within Preferences' 15-character key limit). Do not rely on Android SharedPreferences as the hardware lock.
- This setting must use immediate write-through, not the existing shared 10-second settings debounce. On an App toggle, call prefs.putBool("vLock5V", value) and verify success before acknowledging the persisted change. Preferences writes commit to NVS; NVS retains values over restarts and power loss. Reference: https://docs.espressif.com/projects/arduino-esp32/en/latest/api/preferences.html
- On boot, load the key before normal Touch/BLE command handling. Missing key on an upgraded V7.1 device defaults to false (unlocked), so the new feature does not unexpectedly lock existing units. If stored true, boot must remain at safe 5 V and never briefly expose a 9/12 V path before the lock is enforced.
- If an NVS write fails, do not report a persisted success. On failed ON, keep the runtime lock ON for the current session and still perform the safe 5 V handoff, but report that persistence failed; expose a separate saved/persisted state (for example VOLTAGE_LOCK_SAVED=OFF) so the App can show a clear warning and allow retry. On failed OFF, keep the runtime lock ON (fail closed) and do not unlock the rail ceiling. A successful OFF write must commit before runtime unlock/ACK.

**Lock behavior**
- ON means a hard 5 V rail ceiling, not merely a disabled App button. Enforce it centrally in Firmware's voltage request gate so every source—App/manual, physical Touch, Adaptive/Battery/other automatic rail request—cannot request 9 V or 12 V while locked. Safety and OTA paths retain priority and may still force/hold safe outputs; no existing safety override is weakened.
- Enabling while currently at 9 V or 12 V must disable Adaptive and request a safe handoff to 5 V through the existing selector transition pipeline. Do not switch GPIO selector pins directly. Preserve 200 ms break-before-make, 1 s settle/guard semantics, Fan 100% handoff, active Peltier soft-start pause/resume, completed-ramp continuity and all NTC/Hotside/OTA overrides.
- If Lock is enabled during an in-flight voltage transition, do not allow its pending 9/12 V target to complete. Revalidate/retarget the pending transition to 5 V at the existing safe transition boundary; do not abort the 200 ms deadtime or create overlapping transitions.
- Adaptive must be OFF while the lock is active. Reject every new ADAPTIVE:ON request with a lock-specific reason. When enabling the lock while Adaptive is already ON, exit Adaptive through its existing safe-5V handoff; wait for authoritative telemetry before the App presents completion.
- With Lock ON, a valid physical single tap is rejected and leaves the rail at 5 V. The earlier one-way cycle 5V → 9V → 12V → 5V applies only while Lock Voltage is OFF. Double tap RGB and long-press cooling behavior remain unchanged.
- When the App switches Lock OFF, persist false immediately and remove the rail ceiling. Do not automatically restore the previous 9/12 V rail or turn Adaptive ON. Stay at 5 V; the user must explicitly choose another rail or enable Adaptive afterward.
- Lock remains active after BLE disconnect, App close, charger/cooler unplug and reboot. Only an explicit App OFF command clears the stored flag; Touch gestures, BLE disconnect, restart and ordinary voltage commands cannot clear it.

**Proposed P1 contract (additive; preserve UUIDs/framing/session rules)**
- App command: VOLTAGE_LOCK:ON / VOLTAGE_LOCK:OFF.
- Firmware full sync and state updates: VOLTAGE_LOCK:ON|OFF plus a persistence status such as VOLTAGE_LOCK_SAVED:ON|OFF so the App learns both the runtime lock and whether it is durable after reconnect/reboot. Include both in initial full P1 sync; publish again after changes.
- A lock ON acknowledgement confirms the NVS setting was committed; rail completion remains a separate authoritative VOLTAGE:5V telemetry milestone. If the transition is pending, the UI shows "locking to 5 V" rather than falsely claiming the actual rail already changed.
- App UI adds a localized Settings toggle named Lock Voltage / Kunci Tegangan with clear "5 V only" persistence copy. It is interactive only after BLE/P1 session readiness and a known synchronized lock state. No local Android preference is authoritative.
- While confirmed ON, Voltage 9 V/12 V controls and all Adaptive controls (switch and profile selector) are disabled with a visible lock marker. The Home Voltage/Adaptive metrics continue to reflect real Firmware telemetry; add a lock indication without faking values. Peltier/Fan controls are not part of this lock and retain their existing safety rules.
- Before the first full sync or while disconnected, do not infer lock OFF from an App default/stale value. Keep relevant controls unavailable or mark state unknown until Firmware reports VOLTAGE_LOCK.
- Existing older App versions may still display 9/12 V buttons, but Firmware must reject the commands while locked. The updated App is needed for the correct lock presentation.

**LED rejection feedback**
- Every valid physical single Touch tap that Firmware refuses (Lock ON, Adaptive gate, active voltage transition or 1-second guard/busy rejection) should produce exactly two red flashes. A manual App voltage request specifically rejected by Lock ON should trigger the same feedback.
- Use a cooperative millis()-driven one-shot indicator; no delay() or timing while() loops. It must be independent of decorative RGB ON/OFF and respect master hardware brightness.
- LED arbitration must not overwrite OTA or Hotside/NTC safety indications. The red double-flash takes priority over ordinary decorative RGB and normal voltage-color indication. Repeated rejected taps must not corrupt the pattern state.
- The lock-specific command/Touch ACK reason must be explicit (for example VOLTAGE_LOCKED); do not represent a rejected command as a successful voltage change.

**Security and acceptance**
- Current BLE App-only identity is still BLOCKED / NOT IMPLEMENTED: bonded Just Works plus SYNC_READY does not prove that a command came from the official JE Cooler App. The normal App UI can own the intended unlock action, but strict cryptographic "only the official App can unlock" is not guaranteed until the separate BLE_APP_AUTH.md design is implemented. Do not claim otherwise.
- Regression matrix: NVS default OFF on V7.1→V7.2 upgrade; ON and OFF writes survive immediate unplug/reboot; NVS write failure behavior; reboot with lock ON starts/holds 5 V; enable from 9 V and 12 V with Peltier OFF, active soft-start and completed ramp; enable while Adaptive is ON; lock during a pending 9/12 V selector transition; reject App 9/12 V and Adaptive ON; reject Touch single tap with exactly two red flashes; allow Touch one-way cycle when unlocked; unlock from App only and remain at 5 V; preserve double tap, long press, Peltier/Fan, NTC/Hotside/OTA and BLE full-sync/reconnect behavior.
- **Version/scope (historical planning snapshot):** This requirement originally combined persistent 5V Lock Voltage with the one-way Touch Voltage sequence in Firmware V7.2, plus the App Settings toggle, locked Voltage/Adaptive presentation and P1 synchronization. The original statement that source/tests were not implemented and V7.1 remained current is HISTORICAL / SUPERSEDED by the V7.2 implementation checkpoint below. Arduino compile, BIN publication, Firebase, OTA, flashing and physical tests remain separate authorizations/evidence gates.


### Standalone Firmware timer — deferred by owner (2026-11-09)

- Owner initially asked about a Firmware timer, then explicitly said a separate timer is not needed for now and proposed an App **Usage Statistics / Statistik Penggunaan** page instead.
- Do not implement a standalone Firmware timer or add a Firmware timer telemetry protocol for this request. The current direction is App-only collection from existing phone Battery readings and Firmware Hotside / Voltage / Adaptive / Fan Speed telemetry.
- See `APP_NOTES.md` and `DESIGN_NOTES.md` for the Usage Statistics data model, chart hierarchy, local SQLite proposal, retention, gaps and acceptance criteria.
- The App can collect only when it receives valid telemetry in a synchronized BLE/P1 session. Disconnected/App-stopped periods must be shown as data gaps rather than inferred runtime.
- Historical deferral wording superseded: the independent Touch one-way Voltage cycle is implemented in the V7.2 sketch (`V5 → V9 → V12 → V5`) and has App-side source-contract coverage. Exact Arduino compile/BIN provenance and physical Touch/rail validation remain unverified; do not describe the source implementation as still pending.

## Telemetry and phone Battery

- Hotside telemetry is sent every second; other state should send only when changed.
- App physical state must follow authoritative Firmware telemetry, including hardware Touch actions. Do not treat command ACK alone as a confirmed physical state.
- App sends PHONE:BT=<Celsius> once per second while the BLE session is ready and coalesces pending heartbeats. Firmware considers phone Battery input stale after 5 seconds.
- Battery zone defaults: 5 V threshold 25°C, 12 V threshold 35°C, 0.5°C hysteresis. When data expires, HOTSIDE_BATTERY falls back to HOTSIDE behavior without silently changing the selected runtime profile.

## OTA boundary

- OTA is protected/frozen except for a demonstrated defect and explicit prior authorization. Read OTA_PROTECTION.md and OTA_REGRESSION_MEMORY.md before related source changes.
- ESP32-C3 has one radio path. Wi-Fi must be fully shut down and allowed to settle before BLE becomes active.
- Local OTA uses a 10-second no-client SoftAP window. The 60-second hard-limit timer is currently measured from `bootApStartedAt` at SoftAP start; the sketch does not reset it on first client connection. This differs from earlier 'after interaction' wording and may shorten the upload-start window for a client that connects late. Preserve the protected flow until intended semantics are explicitly reviewed.
- Online OTA currently uses cloudClient.setInsecure(); TLS encrypts transport but does not authenticate server certificate identity. Preserve the raw GitHub BIN allowlist, redirect blocking, HTTP status/length/size/image checks, streaming Update lifecycle, safe outputs, recovery and restart contract.
- Firebase OTA metadata is version + link. Do not add custom Firmware hash/signature fields without explicit user approval.

## Evidence and incident routing

- The owner-reported compile/OTA result must remain distinct from independent BIN/device evidence.
- Two restart incidents were reported: (1) Manual 5 V→12 V while Peltier/Fan were ON and the 5-second ramp was active; (2) enabling Adaptive after 12 V + Peltier/Fan ON. Keep them separate; reset cause is not established, and brownout remains a hypothesis. See VOLTAGE_TRANSITION_MEMORY.md.
- Static test presence does not prove execution. Build #151 later ran the hosted Flutter suite, including the V7.2 Lock Voltage and Touch source-contract tests; this is App/Dart test evidence only. No Arduino Firmware compile, BIN generation/publication, Firebase update, physical OTA, flash or device operation is inferred.
### V7.2 implementation checkpoint — persistent Lock Voltage + Touch cycle (2026-11-12)

- Source: firmware/JEXFYZ-V7.2.ino, FW_VERSION="V7.2", current blob `842e2a3952739001b232a3d9e327c592ff9a6b5a` (includes the 2026-11-24 header-comment-only correction). The V7.1 sketch is removed from the active tree; exactly one active versioned .ino remains.
- Lock state is Firmware-owned. Preferences namespace "jexfyz", key "vLock5V". Missing key defaults OFF for V7.1 upgrades. Runtime interlock activates before ON persistence/handoff. Persisted state is confirmed only after putBool returns sizeof(bool) and readback matches.
- NVS ON failure leaves runtime locked and saved=OFF, with retry supported. NVS OFF failure keeps runtime lock active. Repeating an already-saved state avoids unnecessary flash writes; repeated ON after a failed save retries NVS.
- Lock ON centrally rejects every request above 5V, rechecks at the final selector boundary, redirects an in-flight transition without resetting its 200ms timestamp, and forces Adaptive OFF. Adaptive stays unavailable while Lock remains ON. Unlock leaves the rail at 5V and Adaptive OFF; re-enabling Adaptive requires a separate explicit user command after unlock (no automatic restore).
- P1 addition: VOLTAGE_LOCK:ON|OFF command; VOLTAGE_LOCK and VOLTAGE_LOCK_SAVED state. Existing UUID/framing retained. A Lock ACK does not prove the physical rail reached 5V; actual VOLTAGE telemetry does.
- Touch single tap now follows the actual rail: 5V→9V→12V→5V. Two nonblocking red pulses are emitted for relevant denied Touch/manual voltage requests. OTA, NTC and Hotside safety indications preempt/cancel the feedback.
- App Settings row, bilingual state/error/retry text, P1 synchronization, unknown/disconnected handling, and locked Voltage/Adaptive controls are source-implemented.
- Residual security limitation: Just Works bonding + SYNC_READY still does not authenticate the official App; another bonded/manual client can potentially send VOLTAGE_LOCK:OFF. See BLE_APP_AUTH.md.
- **VERIFIED CI — App scope only:** Build #151 / Actions run `43080954412`, job `130733048413`, ran against source SHA `e383924067b7ab2da27f2e41f21232cfb7144ec0`. The V7.2 Firmware blob (`140e758e7101cadc3ccc58cc5c52e49534b0032c`), App `lib/main.dart` blob (`ddbb94fa325e134a2248674032128b38c863070d`) and `test/firmware_qc_contract_test.dart` blob (`0150cbf22bb2550e0d9a690eafb3a6b7d480499b`) are identical on current `main`. Hosted analyzer reported 23 info-level findings and zero warnings/errors; Flutter tests passed **171/171**, including the V7.2 Touch-cycle test and four Lock Voltage/App contract tests. Android `:app:testDebugUnitTest` completed as `NO-SOURCE` (no native Android JUnit tests ran). This verifies App/Dart and static source-contract coverage only; it is not an Arduino compile or Firmware runtime test.
- **NOT RUN / UNVERIFIED:** Arduino-ESP32 Core 3.3.7 compilation, Firmware BIN provenance, Firebase, OTA, flashing, NVS power-cycle, selector/rail/soft-start timing, physical Touch/LED feedback, BLE pairing/security, thermal/electrical cooling, and Android OEM visual acceptance. No new App Build was triggered by this audit.
- **Resolved source-comment defect — 2026-11-24:** the opening block comment in `firmware/JEXFYZ-V7.2.ino` was corrected from `Firmware V7.1` to `Firmware V7.2`, matching the filename and `FW_VERSION="V7.2"`. The commit changes only that comment line; no executable token, control flow or version constant changed. This documentation-only Firmware source edit was not compiled and does not establish BIN/device state.

#### Independent Gemini review cross-check — 2026-11-12

- **P0 Adaptive handoff deadlock — REJECTED by current source evidence.** `forceAdaptiveFiveVolt()` first redirects any active transition to `pendingVoltage = V5` and returns true; if no transition exists and the current rail is above 5V, it calls `requestVoltage(V5, ADAPTIVE, true)`. The central Lock gate rejects only when `voltageLockActive && target != V5`, so the safe 5V request is allowed even though Lock was activated first. `setVoltageLock()` then reasserts the 5V pending target / SAFETY source. The shown code does not support the claim that Lock blocks its own safe handoff. This remains STATIC SOURCE CHECK, not runtime proof.
- The existing Adaptive-stop completion path restores a previously requested Peltier ON state only after the selector reaches 5V; it does not restore Adaptive ON. That preserves the separate Peltier request and is consistent with Lock restricting voltage/Adaptive rather than automatically turning cooling outputs OFF.
- **P2 LED stuttering — REJECTED as described.** `triggerVoltageLockRejectionFlash()` immediately returns while `voltageLockRejectionFlashActive` is true, so repeat taps do not reset `voltageLockRejectionFlashStartedAt` or restart the 720ms cycle. Repeated triggers are coalesced/ignored while one pattern is active; they are not queued as one pattern per tap.
- **P1 BLE identity limitation — CONFIRMED, already documented.** A bonded Just Works client that reaches `SYNC_READY` may send `VOLTAGE_LOCK:OFF`; Lock is an operational interlock, not an official-App authentication boundary. Do not implement a static/shared APK secret or accept a first peer's key as a shortcut. Follow the existing `BLE_APP_AUTH.md` ECDSA Keystore + trusted backend enrollment grant + fresh nonce/signature + replay/device-binding design, with explicit backend/deployment authorization.
- **Test matrix review:** Gemini H1 (Lock during active selector deadtime) and H2 (Lock while Adaptive is active) are valuable missing runtime/state-machine acceptance cases; current Dart source-contract tests do not simulate them. H3 should assert a second trigger does not reset an active 720ms pulse. H4 must be corrected: Lock persistence is immediate write-through via `prefs.putBool()` plus read-back, not the shared 10-second settings debounce. A power cut during an interrupted OFF write must be assessed against the persisted NVS value actually recovered; it must not be assumed OFF. H5 should assert the rejection pattern is cancelled/preempted and safe outputs win; a specific generic red thermal blink is not guaranteed for every NTC-invalid path by the cited source.
- **Disposition:** no functional P0/P2 defect substantiated from the cited excerpts; P1 is a known security blocker, not a newly introduced V7.2 regression. No functional source/test change, compile, build or device test was performed in that Diskusi review. The later 2026-11-24 Code Full workspace corrected the one-line V7.1/V7.2 header comment only; no executable Firmware logic or version constant changed, and no compile/BIN/device validation was performed.
