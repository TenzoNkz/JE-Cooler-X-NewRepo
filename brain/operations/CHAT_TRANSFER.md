# Active Checkpoint — JE Cooler X

Only content between the markers below authorizes current Child Build App work. Superseded records remain history.

Canonical Parent Master Prompt Standard: `brain/operations/MASTER_PROMPT_STANDARD.md`.

DEC-BRAIN-031 local Agent preface: repository-bound prompt/state are `brain/operations/AI_AGENT_MASTER_PROMPT.md` and `AI_AGENT_SESSION_STATE.md`; CHAT_CREATED=false; SESSION_STATUS=NOT STARTED; PROMPT_COUNTER=0; ACTIVE_MODE=NONE. Internal modes share one local Agent chat; existing ChatGPT role starters and all active task history remain unchanged. No Agent chat is created by this package. DEC-BRAIN-032 role budgets: `Diskusi!` 10 owner messages; `Eksekusi Code Full!` and `Eksekusi Build App!` 5 with 4/5 WARNING and 5/5 LIMIT REACHED; counters are never reset, truncated or borrowed.

<!-- ACTIVE_CHECKPOINT_START -->
## Current Parent execution — BRAIN-JE-COOLER-X-INDICATOR-POPUP-001

- State: CHAT STUCK HANDOFF SAVED — Parent Eksekusi PROMPT 2/5 (NORMAL). This is an execution checkpoint, not task completion.
- Authority: consume exactly the live READY package BRAIN-JE-COOLER-X-INDICATOR-POPUP-001; Code task JE-COOLER-X-INDICATOR-REWORK-001; Build task JE-COOLER-X-INDICATOR-DEBUG-001.
- Repository: TenzoNkz/JE-Cooler-X-NewRepo / main.
- Latest Child HEAD: 8637fcb42f0f30b2a109f092474902b926d8b482d1119855eaca2f6d3ccd4ab9. Recursive tree SHA equals HEAD, 388 entries, truncated=false.
- Latest commit: ci(android): verify Dart formatting for popup task; parent d9192e9555342309c70da41cbacf8d096c2b10d7f631aeb10c9ae842b9f46b5c. Commit message includes BUILD_APP_TASK=JE-COOLER-X-INDICATOR-DEBUG-001.
- DEC-BRAIN-028 amendment RECOVERY-JE-COOLER-X-FORMAT-GATE-001 was committed before writing the adjacent workflow path. It authorizes only `.github/workflows/android-validation.yml` format verification plus the matching repository contract and documentation amendment.
- Current Documentation Validation: run 51371771478 / job 158718243733 — SUCCESS on exact SHA 8637fcb42f0f30b2a109f092474902b926d8b482d1119855eaca2f6d3ccd4ab9; all steps SUCCESS.
- Current Android Source Validation: run 51371771552 / job 158718244609 — FAILED on exact SHA 8637fcb42f0f30b2a109f092474902b926d8b482d1119855eaca2f6d3ccd4ab9. Checkout, object format, JDK, Android SDK/build tools, Flutter SDK and locked dependency resolution all SUCCESS. `Dart format verification` FAILED. Static analysis, Flutter tests and final whitespace/layout checks were SKIPPED.
- Exact formatter output: `Formatted 5 files (3 changed)`. The three files requiring formatting are `app/lib/connection_sheet.dart`, `app/lib/dashboard_home_tab.dart`, and `app/test/widget_test.dart`. `app/lib/main.dart` and `app/test/connection_sheet_test.dart` were already formatted.
- Environment limitation in this chat: `dart` and `flutter` executables were not locally installed; outbound DNS for GitHub was unavailable. The pinned Flutter SDK was successfully installed inside the hosted Source Validation runner. Next execution should obtain formatter output using that pinned SDK in a permitted working environment, apply `dart format` to the three named files only, commit the exact resulting bytes, and preserve the package marker in the commit message.
- Current Debug workflow: run 51372143603 — SKIPPED on SHA 8637fcb4 because Source Validation failed. No build step, artifact verification, upload or round-trip ran; no artifact exists for this task SHA.
- Historical Debug run 51371222079 / job 158716320962 FAILED at exact-SHA preflight on source SHA 23f77ad because main had moved to d9192e9. All build/verify/upload/round-trip steps were SKIPPED; no artifact. This trigger is consumed and must not be repeated.
- Interim exact-SHA Source + Docs runs on 23f77ad (51370727326 / 158714583466 and 51370727387 / 158714582953) both SUCCESS, but predate the formatter-gate amendment and are not final evidence.
- Earlier scaffold SHA dee1354c run 51368249014 failed on missing constructor fields/unsupported test API; SHA 6a876663 run 51369665142 failed on stale widget assertion. Both were repaired and remain immutable history; no retries.
- Code behavior delivered in committed source: Home Bluetooth always opens the guarded Connection modal. Connected mode shows device display name/status, does not start discovery, and exposes explicit Disconnect. Disconnected permission-aware scan/handoff continues under the existing single BLE/GATT owner. Ten-kind icon geometry/motion baselines and existing golden/raster guards are preserved; this interaction increment did not modify golden PNG files.
- Next permitted sequence: format the three listed Dart files; commit with exact `BUILD_APP_TASK=JE-COOLER-X-INDICATOR-DEBUG-001` marker; verify complete recursive tree and read back every changed blob; allow fresh Docs and Android Source gates on the final SHA. If both succeed and the guarded same-SHA/main-head check passes, inspect the one eligible Debug run, its build steps and artifact metadata. Do not reuse prior triggers.
- Hard boundaries: no Release/signing/AAB/publication, no Firebase production deployment, no dependency or lockfile edits, no secrets/tokens, no app identity/permission/P1/BLE protocol change, no firmware/OTA/hardware/device/physical operation. Release v1.4.3 remains immutable. Parent Diskusi state/counter remains untouched.

### DEC-BRAIN-028 recovery-scope amendment — RECOVERY-JE-ICON-V2-GOLDEN-EXPORT-002

- State: RECORDED / AUTHORIZED before adjacent workflow edits. Base Child main: `0e7c7b5834f8e8be6ee43ad139be642a9334aa2b52fc751f275f4cbd53277fd3`; active Parent package remains `BRAIN-JE-COOLER-X-INDICATOR-POPUP-001`; Code task `JE-COOLER-X-INDICATOR-REWORK-001`; Build task `JE-COOLER-X-INDICATOR-DEBUG-001`.
- Owner direction adopted for this active run: full V2 redesign of all ten status glyphs. The previous geometry, motion vocabulary, Home/atlas goldens and eight-phase sheets are historical V1 evidence, not acceptance evidence for V2.
- Root cause: Source Validation `51371771552` failed the fixed five-file Dart format gate; V2 changes additional Dart source/test paths. This chat runtime has no Flutter/Dart executable and cannot safely synthesize Flutter golden PNG bytes. The pinned CI runner has Flutter 3.50.3 / Dart 3.14.3.
- Exact adjacent-scope authorization:
  1. `.github/workflows/android-validation.yml`: (a) change formatter verification to enumerate every changed `app/**/*.dart` file from the pushed commit's parent SHA through `GITHUB_SHA`, fail closed on non-zero formatter exit, and fetch enough Git history for that comparison; (b) add a one-shot golden-refresh route gated only by commit marker `ICON_V2_GOLDEN_EXPORT=YES`, using the pinned Flutter runner to run the full Flutter suite with `--update-goldens`, then emit only tracked/untracked `app/test/goldens/**/*.png` bytes in clearly delimited base64 log blocks for independent review and commit. Normal commits keep the ordinary non-refresh test command. No build, deploy, signing, release or publication behavior may change.
  2. `tests/repository/test_android_workflows.py`: add regression assertions for the changed-Dart formatter, exact golden-refresh marker, full-suite golden refresh, delimited image export, and unchanged Debug/release safety guards.
  3. `docs/validation/APP_VALIDATION_PLAN.md`: document the all-changed-Dart formatter and the one-shot CI golden refresh/export/review sequence; keep widget goldens distinct from Android/device screenshots.
  4. `brain/operations/CHAT_TRANSFER.md` and `brain/operations/00_WORK_STATUS.md`: record this amendment and subsequent evidence only.
- Explicit exclusions: no new workflow file; no dependency/lockfile, package, app identity, permissions, BLE/GATT/P1, telemetry, safety, Firmware, OTA, hardware, emulator/device or physical-operation changes; no Release/signing/AAB/store/Firebase production work; no files outside the five exact paths above.
- Gate: commit and read back this amendment first. Only then may the workflow/test/documentation edits be made. The temporary golden export commit must omit `BUILD_APP_TASK=JE-COOLER-X-INDICATOR-DEBUG-001`; the exact Build marker is reserved for the final code+golden commit after V2 render files have been independently inspected and committed. No consumed run `51371771552`, `51372143603`, or `51371222079` may be retriggered.


### DEC-BRAIN-028 recovery-scope amendment — RECOVERY-JE-ICON-V2-GOLDEN-ASSETS-003

- State: RECORDED / AUTHORIZED before any golden PNG write. Base Child main: `16216d9fe6ec78698e8fed0f3c7f748aa841637dcec1396fd2e94d929b816806`; exact root tree object: `fdb83892e749e2da7a8fb86972cb450c81a90da97d31e85f42b20a80dda8e109`; complete recursive listing: 388 entries, `truncated=false`.
- Root cause: the active Parent package acceptance explicitly requires refreshed Home and atlas goldens plus eight-or-more deterministic phases in both themes, but its exact path list does not include the existing binary golden assets. The current 20 PNGs are therefore adjacent paths and require this explicit amendment before modification.
- Exact binary paths authorized for MODIFY only (20 existing files; no create/delete/rename):
  - `app/test/goldens/home_status_icons_dark.png`
  - `app/test/goldens/home_status_icons_light.png`
  - `app/test/goldens/icon_phase_sheet_dark_0.png`
  - `app/test/goldens/icon_phase_sheet_dark_1.png`
  - `app/test/goldens/icon_phase_sheet_dark_2.png`
  - `app/test/goldens/icon_phase_sheet_dark_3.png`
  - `app/test/goldens/icon_phase_sheet_dark_4.png`
  - `app/test/goldens/icon_phase_sheet_dark_5.png`
  - `app/test/goldens/icon_phase_sheet_dark_6.png`
  - `app/test/goldens/icon_phase_sheet_dark_7.png`
  - `app/test/goldens/icon_phase_sheet_light_0.png`
  - `app/test/goldens/icon_phase_sheet_light_1.png`
  - `app/test/goldens/icon_phase_sheet_light_2.png`
  - `app/test/goldens/icon_phase_sheet_light_3.png`
  - `app/test/goldens/icon_phase_sheet_light_4.png`
  - `app/test/goldens/icon_phase_sheet_light_5.png`
  - `app/test/goldens/icon_phase_sheet_light_6.png`
  - `app/test/goldens/icon_phase_sheet_light_7.png`
  - `app/test/goldens/jex_signal_icon_atlas_dark.png`
  - `app/test/goldens/jex_signal_icon_atlas_light.png`
- Required procedure: render from the pinned Flutter 3.50.3 / Dart 3.14.3 CI runner using the authorized full-suite `--update-goldens` marker; export the actual PNG bytes from that runner; inspect the rendered Home dark/light, atlas dark/light, and all sixteen phase sheets; validate non-empty image dimensions, eight distinct phase fingerprints in each theme and no unexpected path changes; only then write those exact 20 blobs to the Child repository.
- Risks/mitigations: never synthesize or hand-edit raster bytes; never accept a baseline solely because `--update-goldens` passes; retain geometry/raster/contrast/frame/phase regression guards; keep golden evidence separate from Android screenshot/device evidence.
- Scope exclusions remain unchanged: no extra assets or paths, no source protocol/telemetry changes, no dependencies/lockfile, no app identity/permission, no device/emulator/BLE hardware, no Firmware/OTA, no Release/signing/AAB/store/Firebase production operation.
- Tree metadata correction: the preceding amendment's status append copied the wrapper's top-level `sha` field as a tree identifier. The canonical Git tree object for base HEAD `16216d9fe6ec78698e8fed0f3c7f748aa841637dcec1396fd2e94d929b816806` is `fdb83892e749e2da7a8fb86972cb450c81a90da97d31e85f42b20a80dda8e109` (from `branches/main.commit.commit.tree.sha`); the recursive tree response itself reports 388 entries and `truncated=false`.

<!-- ACTIVE_CHECKPOINT_END -->

## Flutter reversion — current stage record — 2026-12-21

This section records Parent Eksekusi progress for `BRAIN-JE-LOGOS-FLUTTER-REVERSION-001`. It does not replace or reopen the consumed native package above; that package and its tasks remain immutable history.

### CODE_WORK_PACKAGE — JE-COOLER-X-FLUTTER-MIGRATION-001

- Status: IN_PROGRESS — legacy visual restoration stage committed and validated.
- Exact source SHA: `7926c8c58375db066bb6406a372903a50802c76d95a687977ac71b05079a23f2`
- Exact source tree SHA: `d5b7d631c3e77ffc3dd13efeef96baab40ae2a9f792fde245068c15c18b6c814`
- Framework: Flutter 3.50.3 / Dart 3.14.3 (pinned); locked dependency resolution.
- Stage delivered: legacy tab interiors (Voltage, Control, Adaptive, LED, Temperature) plus the `JeAnimatedIcon` status-glyph system, built on new presentation primitives `JeToggle`, `JeToggleRow`, `JeSelectRow`, `JeSliderPanel`, `JeChoiceCard`, `JeInfoBanner` and `JeTabTransition`.
- Preserved contracts: P1 command/ACK mapping, command enable conditions, telemetry-only measurement semantics, settings and 30-day history, package identity `com.horizontalzzz.jexfyz` with Debug `.debug`, official-App identity NOT IMPLEMENTED / fail-closed.
- Layout/accessibility: header, tab strip and metric rows grow with font scaling; rows expose one toggled semantics node; state is also stated in text; 320 dp / 200 % text regression test covers all five tabs.
- Local validation: `flutter analyze` no issues; `flutter test` 52 passed; layout PASS (37 paths); inventory PASS (97 files); whitespace clean.
- Flutter Source Validation: run `50898432832`, job `157112376099`, terminal SUCCESS on the exact source SHA (static analysis, widget/unit/accessibility tests, tracked-whitespace, layout and inventory steps all SUCCESS).

### BUILD_APP_TASK — JE-COOLER-X-FLUTTER-DEBUG-001

- Status: COMPLETED — DEBUG_APK_ARTIFACT_VERIFIED
- Trigger: guarded `workflow_run` from the successful Source Validation run above; no manual dispatch.
- Debug build run/job: `50898937106 / 157114099947 / SUCCESS`.
- APK applicationId: `com.horizontalzzz.jexfyz.debug` (verified by `apkanalyzer` in CI and independently re-read from the downloaded APK manifest).
- APK count: exactly one; file `app-debug.apk`; 178,421,947 bytes; SHA-256 `a719e79e03172922b7b710b4dd8d0b0d7b7ac55c0c88de59b63386d82f3a23ac`.
- Artifact ID/name: `17478674462 / je-cooler-x-debug-apk`; archive 98,931,813 bytes; archive SHA-256 `bec799b3bd1fe2dc251cebaa42ce4720629946ad104865cd3bd7622cd17307db`.
- Round trip: CI verified the artifact byte-for-byte; the Agent independently downloaded artifact `17478674462` and re-hashed the extracted APK to the identical SHA-256.
- APK contents: Flutter engine present; ABIs arm64-v8a, armeabi-v7a, x86_64; 567 entries.
- Non-publishing Debug only. No Release, signing, AAB, store publication, device install, BLE session, Firmware, hardware or physical operation.

### Remaining stages in this package

- JE: extend the restored visual language to settings, connection/device selection, notifications, floating monitor, usage/history and error/permission surfaces; add golden coverage.
- LOGOS FrostLink X: `LOGOS-FROSTLINK-FLUTTER-MIGRATION-001` / `LOGOS-FROSTLINK-FLUTTER-DEBUG-001` have not started; the Liquid Glass rebuild is the open workstream.
