---
name: android-emulator-qa
description: Use to verify Flutter and Android emulator availability, inspect app UI and accessibility, capture source-bound screenshots, and collect focused Logcat evidence without confusing emulator results with device proof.
---

# Android Emulator QA — JE Cooler

## Purpose and authorization

Use this workflow for an explicitly scoped Android emulator QA task. This skill does not authorize App Build, APK installation, device operations, BLE/cooler connection or Android configuration changes. Read the active checkpoint and MASTER_PROMPT.md first.

Use an Android emulator only. Never select a USB/physical device, real cooler or unknown ADB transport. If installation, building, signing or release work is required, stop and route it to the separately authorized Build App workflow.

## Toolchain admission

Record working directory, repository commit/source SHA and environment. Check actual availability rather than inferring it:

    command -v flutter || true
    command -v dart || true
    command -v adb || true
    command -v emulator || true
    flutter --version
    dart --version
    adb version
    emulator -list-avds
    printf 'ANDROID_HOME=%s ANDROID_SDK_ROOT=%s\n' "$ANDROID_HOME" "$ANDROID_SDK_ROOT"
    adb devices -l

Run only commands whose executable exists. Report missing tools as BLOCKED / NOT RUN; do not install an SDK or mutate project configuration as a workaround.

Select an emulator serial explicitly (normally emulator-5554) and verify it before interaction:

    adb -s "$SERIAL" emu avd name

The emulator console must identify the intended AVD. Reject physical serials, unauthorized targets and ambiguous multi-device selection. Never use an implicit default device. Do not attach real BLE hardware or allow a cooler connection.

## App and source identity

- Confirm the expected application ID from authorized source/build metadata; do not guess it from a display name.
- Establish which exact source SHA the installed app represents using verified artifact/run provenance or explicit owner evidence. Otherwise label build identity UNVERIFIED.
- Do not build, sign, install or update an APK under a Code-only task. Use an already installed, correctly identified emulator app only when the active scope allows it.
- Prefer deterministic fake device state. Do not send real P1 commands or imply mocked telemetry represents a physical cooler.

## Inspection and capture

Record logical viewport, AVD, Android API, density, orientation, locale, theme and text-scale setting. Capture the initial screen and each meaningful state after authorized navigation.

Read-only evidence commands:

    adb -s "$SERIAL" exec-out screencap -p > /tmp/jexfyz-screen.png
    adb -s "$SERIAL" shell uiautomator dump /sdcard/window.xml
    adb -s "$SERIAL" pull /sdcard/window.xml /tmp/jexfyz-window.xml
    adb -s "$SERIAL" logcat -d -t 2000

Use accessibility labels/semantics where available. If coordinate interaction is unavoidable, record viewport and coordinates; do not generalize across densities. Collect only relevant logs; redact credentials, notifications, identifiers and unrelated personal data. Never upload raw full-device logs.

Do not alter app data, permissions, notifications, settings or files unless the task explicitly authorizes the test action and cleanup. Do not clear app data as a generic troubleshooting step. Store screenshots/logs only in an approved evidence location; do not commit them unless their paths and retention are in scope.

## JE Cooler visual matrix

For affected surfaces, apply the Constitution and Visual Quality Gate:
- 350-dp / 420-dp behavior where the 360-dp DPI/canvas contract applies.
- Narrowest supported width and constrained portrait height where applicable.
- EN/ID with longest relevant content; Light/Dark.
- Relevant connected/disconnected/unknown/locked/error states using fixtures when hardware is out of scope.
- Normal and supported enlarged text, contrast, screen-reader semantics, focus order, touch targets and system insets.

Do not treat 350/420 dp as universal breakpoints or change the master canvas to make an emulator result look right.

## Evidence and stop rules

For each screenshot record source SHA, app artifact identity, AVD/API, density, logical/physical dimensions, locale, theme, state and capture time. Inspect pixels and accessibility tree; creating a file is not screenshot review.

Report exact commands/outcomes, toolchain status, app provenance, emulator identity, issues and residual limits. Distinguish TESTED, SCREENSHOT REVIEWED, DEVICE VERIFIED, UNVERIFIED and BLOCKED / NOT RUN. Emulator evidence is not physical Android/OEM evidence and does not prove BLE, thermal/electrical safety or cooling performance.

Stop if an unexpected physical device is connected, a cooler appears, a real hardware action is requested, app provenance is unclear, or the test crosses BLE/Firmware/OTA/release boundaries. Preserve evidence and return to Diskusi; do not improvise.
