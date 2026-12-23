## RECOVERY-JE-COOLER-X-FORMAT-GATE-001 — DEC-BRAIN-028 scope amendment

Live Android Source Validation workflow SHA a2361774619212736490b72431ba13c12ee6fa49996985475afb44935cac3daa did not execute Dart formatting. Package acceptance requires formatter evidence. Authorized one-path addition: `.github/workflows/android-validation.yml` — add a fail-closed `dart format --output=none --set-exit-if-changed` step for the five changed Dart source/test files using the pinned Flutter SDK; add a repository contract test. No other workflow or build behavior changes. Amendment is recorded in the active CHAT_TRANSFER checkpoint and must be committed/read back before that path is modified.

## Active Parent execution — BRAIN-JE-COOLER-X-INDICATOR-POPUP-001

| Field | State |
|---|---|
| Parent package | BRAIN-JE-COOLER-X-INDICATOR-POPUP-001 — READY consumed by Parent Eksekusi |
| Code task | JE-COOLER-X-INDICATOR-REWORK-001 — implementation prepared; exact-SHA source/docs gates pending |
| Build task | JE-COOLER-X-INDICATOR-DEBUG-001 — READY_AFTER_CODE_FULL_AND_EXACT_SHA_VALIDATION; one Debug APK only |
| Package base | 74ef6e041581591a391ea504473e3c0cdaaf34e81a32382e7acae5ffcc09a0f2; tree 0284345c4e1ef9cd25f7e341874e0229dbebfeb181222081604f966aba177410 (386 entries; truncated=false) |
| Task marker | BUILD_APP_TASK=JE-COOLER-X-INDICATOR-DEBUG-001 is stored in the active checkpoint on the source trigger SHA |
| Android Source Validation (interim) | Run 51370727326 / job 158714583466 SUCCESS on SHA 23f77ad; all steps including tests SUCCESS; formatter-gate amendment not yet present, so final gate pending |
| Documentation Validation (interim) | Run 51370727387 / job 158714582953 SUCCESS on SHA 23f77ad; all steps SUCCESS; final formatter-amended SHA pending |
| Debug gate | Run 51371222079 / job 158716320962 FAILED at pre-build exact-SHA check after main advanced to d9192e9; all Build/Verify/Upload/Round-trip steps SKIPPED; zero artifact. Do not repeat SHA 23f77ad trigger; one final-SHA trigger remains after both exact-SHA gates. |
| Intermediate scaffold validation | Run 51368249014 / job 158706034675 FAILED on incomplete SHA dee1354c; constructor/test API defects repaired; consumed immutable, no artifact |
| Exact-SHA source validation | Run 51369665142 / job 158710926010 FAILED on SHA 6a876663: SDK install/dependencies/analyzer SUCCESS; Flutter tests reported 440/441 pass, one stale widget assertion still expected direct disconnect. Record immutable; fresh SHA after assertion repair. |
| Exact-SHA docs validation | Run 51370727387 / job 158714582953 SUCCESS on SHA 23f77ad; all steps SUCCESS; final docs run after format amendment remains pending. |
| Debug workflow | Run 51371222079 failed before build because current main no longer equaled event SHA 23f77ad; all build-related steps SKIPPED, no artifact. Old trigger consumed and not repeated; final-SHA trigger remains. |

Home Bluetooth now routes to the guarded Connection modal in both link states. Connected mode shows the current user-facing device name and connected status, never starts discovery, and exposes one explicit Disconnect action. Disconnected discovery, permission handling, scanner arbitration and GATT/P1 handoff remain with the existing single owner. The ten-kind glyph geometry/motion baseline is preserved after code review because its 30 dp raster, 3:1 contrast and eight-phase dark/light goldens already exist; this increment revalidates those contracts rather than changing unrendered golden assets.


Run 51370727326 completed SUCCESS after the stale Home action assertion was updated; the full Flutter suite and analyzer both succeeded. It is interim because it predates formatter amendment RECOVERY-JE-COOLER-X-FORMAT-GATE-001. Run 51371222079 failed at the exact-SHA preflight only; APK build phase was never entered. One separate task trigger is reserved for the final amended SHA only.

No Release, signing, AAB, Firebase production deployment, Firmware, OTA, BLE hardware session, device test or physical operation. No dependency, lockfile, app identity, permission, secret/token or P1/BLE protocol change.

## Current baseline — Flutter successor (DEC-BRAIN-033) — 2026-12-21

The first-party App in this repository is Dart/Flutter under `app/`. Every Kotlin/Jetpack Compose section below is historical evidence for tasks 001–004 and no longer describes the current source tree.

| Field | Verified state |
|---|---|
| Framework | Flutter 3.50.3 / Dart 3.14.3, pinned in both workflows; locked dependency resolution |
| Code Work Package | `JE-COOLER-X-FLUTTER-MIGRATION-001` |
| Build App task | `JE-COOLER-X-FLUTTER-DEBUG-001` |
| Current source SHA | `7926c8c58375db066bb6406a372903a50802c76d95a687977ac71b05079a23f2` |
| Current source tree | `d5b7d631c3e77ffc3dd13efeef96baab40ae2a9f792fde245068c15c18b6c814` |
| Flutter Source Validation | `50898432832 / 157112376099 / SUCCESS` |
| Debug APK build | `50898937106 / 157114099947 / SUCCESS` |
| Debug APK | `com.horizontalzzz.jexfyz.debug`; one APK; 178,421,947 bytes; SHA-256 `a719e79e03172922b7b710b4dd8d0b0d7b7ac55c0c88de59b63386d82f3a23ac` |
| Artifact | `17478674462 / je-cooler-x-debug-apk`; archive 98,931,813 bytes; independently re-downloaded and re-hashed by the Agent — identical SHA-256 |
| Official-App identity authorization | NOT IMPLEMENTED; fail-closed |
| Release / signing / AAB / publication | NOT AUTHORIZED |

This record commit `3b28172fed631e5de5466746d0ce9cc3162984ae314ce2827001cc6335adb977` changes documentation only and is validated by Documentation Validation `50900643783 / SUCCESS`; it touches no App source, so the source SHA, Source Validation run and Debug artifact above remain authoritative.

### Legacy visual restoration stage — tab interiors and animated icons

- Rebuilt Voltage, Control, Adaptive, LED and Temperature on the established JE composition: card and row geometry (19 dp card, 18 dp row, 42 dp icon tile), uppercase w900 section headings, per-status accents, custom 54×32 toggle with check glyph and 48 dp hit target, single-select rail rows, slider panels and choice cards.
- Added the `JeAnimatedIcon` status-glyph system with a kind-aware motion policy: fan/speed/adaptive/peltier/led animate only while the session is connected and the state is known active, speed follows real PWM level, and reduced motion always renders a static glyph.
- No P1 command, ACK contract, enable condition, telemetry semantic, permission, package identity or persisted-data format changed. Every tab sends exactly the commands it sent before.
- Accessibility and layout: rows expose a single toggled semantics node, state is always stated in text, the header, tab strip and metric rows now grow with font scaling instead of clipping, and a 320 dp / 200 % text regression test covers all five tabs.
- Local verification: `flutter analyze` — no issues; `flutter test` — 52 passed; repository layout 37 paths PASS; inventory 97 files PASS; no whitespace errors.

## DEC-BRAIN-031 — JE Cooler X Agent projection

- Local Agent prompt/state: `brain/operations/AI_AGENT_MASTER_PROMPT.md` / `AI_AGENT_SESSION_STATE.md`.
- CHAT_CREATED=false; SESSION_STATUS=NOT STARTED; PROMPT_COUNTER=0; ACTIVE_MODE=NONE. No Agent chat was created.
- Current Debug-004 task and completed Code/Build history remain terminal and immutable; do not retry old task 002/003 or reuse triggers.
- Official-App identity remains NOT IMPLEMENTED/fail-closed. No Release, signing, BLE/device, OTA, Firmware or physical operations were part of this governance change.

## Current Debug recovery projection — JE-COOLER-X-ANDROID-DEBUG-004 — COMPLETED

- Task 004 is COMPLETED — DEBUG_APK_ARTIFACT_VERIFIED, linked to JE-COOLER-X-DEPENDENCY-REFRESH-001. Exact source SHA 63102b3078c582667acb9498912ac7cc69dec23c2d28ec1a644027d909e485d7; tree 0884055d2a2e4c4fc80e2c52311cd127734bd5958ddb25eebfe2692b8923e311; Docs 50755768443 / 156622889923 / SUCCESS; Android Source 50755768514 / 156622955748 / SUCCESS. API 35 Compose/local-storage instrumentation SUCCESS, not skipped.
- Task 003 remains immutable FAILED — DOC_JOB lookup pipeline exit 141 / no APK. Task 002 remains immutable FAILED — READY-gate timeout / no APK. Task 001 remains completed historical evidence only.
- Exact workflow repair: the Documentation job ID is selected by one jq expression, avoiding the head -n1 pipefail/SIGPIPE failure. Source Validation lookup is otherwise unchanged. Exact-SHA Docs/Source and guarded Debug artifact gates all passed.
- The repository's current AndroidX catalog pins and compatibility/toolchain baseline are unchanged. No App source, product identity, BLE/P1 behavior, permission, release, Firmware or physical operation changed.

## Parent dependency refresh — BRAIN-JE-LOGOS-ANDROIDX-REFRESH-001 — COMPLETED

| Field | Current state |
|---|---|
| Code Work Package | JE-COOLER-X-DEPENDENCY-REFRESH-001 — COMPLETED |
| Build App task | JE-COOLER-X-ANDROID-DEBUG-004 — COMPLETED — DEBUG_APK_ARTIFACT_VERIFIED; source 63102b3078c582667acb9498912ac7cc69dec23c2d28ec1a644027d909e485d7; tree 0884055d2a2e4c4fc80e2c52311cd127734bd5958ddb25eebfe2692b8923e311; Docs 50755768443 / 156622889923 / SUCCESS; Android Source 50755768514 / 156622955748 / SUCCESS; Debug 50756255947 / 156624480567 / SUCCESS; APK 20210660 bytes, SHA-256 8d8c11a7f9ff1411122d5061f67d79dc0b283659280624b451e2bae73fec5e94; artifact 17419226715; round trip/cmp SUCCESS. Tasks 002/003 immutable FAILED; task 001 completed history. |
| Source baseline | cc252b20d5839a81efa36feee8532e98ddbdf29577adf41be36b9fed8e271e64 |
| Planned AndroidX | Core KTX 1.20.0; Activity Compose 1.13.1; Lifecycle 2.11.1; Coroutines 1.11.0 |
| Preserved toolchain | AGP 9.4.1; KGP 2.5.0; Compose BOM 2026.12.00; Gradle 9.8.1; JDK 17; compile SDK 37.2; target 35; min 26 |
| Product / trust boundary | P1/BLE and app behavior unchanged; official-App identity remains NOT IMPLEMENTED / fail-closed; no Release or physical operation |

## Debug task recovery — terminal acceptance; tasks 002/003 immutable FAILED, task 004 COMPLETED

- Task 002 preflight 50720170947 / 156510324480 FAILED at the READY gate; no APK/artifact.
- Task 003 preflight 50748985219 / 156601283039 FAILED at Documentation provenance gate step 4, exit code 141. Log isolates `gh api ... | head -n1` under pipefail (SIGPIPE); this is not a Docs result failure.
- Exact-SHA Docs 50748529031 / 156599820251 and Android Source 50748529233 / 156599904940 both SUCCESS on source 49a3bf6854aadaefb38fb5e69c546bbfd6b5bfa14fe9d028ae2217dd181a9ed8, tree 4223a256c0d18a846a992b10216cffe810f9bb963e862bc98e4b0dd5ad9f37de; API 35 Compose/local-storage instrumentation SUCCESS and was not skipped.
- No Debug build or artifact was produced for either task 002 or 003. Both remain immutable consumed failures. Task 001 remains immutable completed history.
- Parent DEC-BRAIN-028 exact recovery amendment committed/read back in Brain-Memory at 723cf2bdd313ad8942d53677a27b23ad4bda6eb4; it authorizes only the single DOC_JOB jq lookup correction, its regression assertion, task 004 checkpoint and current status. Task 003 remains immutable FAILED; task 004 is pending fresh exact-SHA validations.


# Current Work Status — JE Cooler X

## Historical — native Android successor (superseded by DEC-BRAIN-033)

| Field | Verified state |
|---|---|
| Main source SHA | `6564110e6eb80c523015d0e6eeff9123851e158a4ecd0d342b5e29f9c29e74e9` |
| Source tree SHA | `b0016db335ac2a9576fb0cac534904dba593a0da8f6c935535cfe43cf5ec23c1` |
| Android Source Validation | `50713099980 / 156487875110 / SUCCESS` |
| Documentation Validation | `50713100050 / 156487875355 / SUCCESS` |
| API 35 emulator / Compose instrumentation | SUCCESS; instrumentation was run, not skipped |
| Build App task | JE-COOLER-X-ANDROID-DEBUG-001 — COMPLETED; artifact 17401681727; applicationId com.horizontalzzz.jexfyz.debug; APK 20,128,548 bytes; SHA-256 6e1541060ee3d91f68a787660a953a88e9a11aeab8989f88b3a0685404764a2b; Source/Docs/Debug all SUCCESS; round-trip cmp PASS |
| Official-App identity authorization | NOT IMPLEMENTED; fail-closed |
| Legacy source | `TenzoNkz/JEXFYZ-App` — read-only |
| Release / signing / AAB / publication | NOT AUTHORIZED |

## Build App task

- Exact source SHA: `6564110e6eb80c523015d0e6eeff9123851e158a4ecd0d342b5e29f9c29e74e9`
- Exact source tree SHA: `b0016db335ac2a9576fb0cac534904dba593a0da8f6c935535cfe43cf5ec23c1`
- Source Validation run/job/result: `50713099980 / 156487875110 / SUCCESS`
- Documentation Validation run/job/result: `50713100050 / 156487875355 / SUCCESS`
- Debug Build run/job/result: 50713476208 / 156489080743 / SUCCESS
- Artifact ID/name: 17401681727 / je-cooler-x-debug-6564110e6eb80c523015d0e6eeff9123851e158a4ecd0d342b5e29f9c29e74e9
- APK: com.horizontalzzz.jexfyz.debug, 20,128,548 bytes, SHA-256 6e1541060ee3d91f68a787660a953a88e9a11aeab8989f88b3a0685404764a2b
- Artifact archive: 19,569,370 bytes, SHA-256 631a07016a12b125b8f65356e9d38b1ac59b9280bb7c63f11988cda536a2235f; exact one-file download, size/hash verification and cmp all PASS.
- Operation completed: non-publishing Debug APK only; no Release, signing, AAB or store publication.
- No device install, official identity claim, Release, signing, store upload, history import or physical validation.


## JE Debug-004 terminal evidence

- Source SHA/tree: 63102b3078c582667acb9498912ac7cc69dec23c2d28ec1a644027d909e485d7 / 0884055d2a2e4c4fc80e2c52311cd127734bd5958ddb25eebfe2692b8923e311.
- Docs run/job: 50755768443 / 156622889923 SUCCESS.
- Android Source run/job: 50755768514 / 156622955748 SUCCESS; API35 Compose/local-storage instrumentation SUCCESS, not skipped.
- Debug run/job: 50756255947 / 156624480567 SUCCESS.
- APK ID: com.horizontalzzz.jexfyz.debug; one APK; 20210660 bytes; SHA-256 8d8c11a7f9ff1411122d5061f67d79dc0b283659280624b451e2bae73fec5e94.
- Artifact: 17419226715, je-cooler-x-debug-63102b3078c582667acb9498912ac7cc69dec23c2d28ec1a644027d909e485d7; archive 19649968 bytes; SHA-256 e61edb8f0382b0a6cb36fa87204bcd3624813d550a49c747ec24b641565bc0c2.
- Same-run download succeeded; exactly one APK; size/hash matched; cmp SUCCESS. Non-publishing Debug only. No Release/signing/AAB/store or Firmware/physical operation.



## JE Cooler X AndroidX refresh — terminal closeout

- Code Work Package JE-COOLER-X-DEPENDENCY-REFRESH-001: COMPLETED.
- Source SHA/tree: 63102b3078c582667acb9498912ac7cc69dec23c2d28ec1a644027d909e485d7 / 0884055d2a2e4c4fc80e2c52311cd127734bd5958ddb25eebfe2692b8923e311.
- Documentation Validation: 50755768443 / 156622889923 / SUCCESS.
- Android Source Validation: 50755768514 / 156622955748 / SUCCESS; lint, unit tests, Debug compile, API35 Compose/local-storage instrumentation and emulator cleanup SUCCESS.
- Guarded Debug: 50756255947 / 156624480567 / SUCCESS.
- Application ID: com.horizontalzzz.jexfyz.debug; exactly one APK; 20210660 bytes; SHA-256 8d8c11a7f9ff1411122d5061f67d79dc0b283659280624b451e2bae73fec5e94.
- Artifact 17419226715; name je-cooler-x-debug-63102b3078c582667acb9498912ac7cc69dec23c2d28ec1a644027d909e485d7; archive 19649968 bytes; SHA-256 e61edb8f0382b0a6cb36fa87204bcd3624813d550a49c747ec24b641565bc0c2.
- Same-run download succeeded; exactly one APK; size and SHA matched; cmp SUCCESS. Non-publishing Debug only.
- Tasks 002 and 003 remain immutable FAILED; task 001 remains completed immutable history. Official-App trust remains NOT IMPLEMENTED / fail-closed. Legacy JE remains read-only. No Release, Firmware or physical operation.


## DEC-BRAIN-032 — role-specific ChatGPT prompt budget projection — 2026-12-21

- `Diskusi!` keeps 10 owner messages (1–7 NORMAL, 8 WARNING, 9 TRANSFER REQUIRED, 10 LIMIT REACHED). `Eksekusi Code Full!` and `Eksekusi Build App!` are capped at 5 (1–3 NORMAL, 4 WARNING / complete handoff, 5 LIMIT REACHED).
- Counters are independent per conversation and never reset, truncated or borrowed on adoption; an execution conversation verified below 5 keeps that count under `n/5`, one at or above 5 closes with a complete handoff.
- Unchanged: Debug-004 COMPLETED evidence, immutable tasks 002/003, task slots, repair envelopes, official-App identity NOT IMPLEMENTED / fail-closed, P1 trust, Release/signing, Firmware, hardware and physical-safety gates. The local Agent counter stays monotonic and uncapped.
