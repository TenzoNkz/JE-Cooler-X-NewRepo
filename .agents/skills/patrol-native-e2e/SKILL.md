---
name: patrol-native-e2e
description: Use when a separately approved task needs Flutter Patrol end-to-end tests for Android-native permissions, notifications, intents or application lifecycle.
---

# Patrol Native E2E — Conditional Workflow

## Status and prerequisites

Patrol is an evaluated option, not a current project dependency. This skill does not authorize adding Patrol, changing pubspec.yaml / pubspec.lock, editing Gradle or Android configuration, creating emulator infrastructure, building an APK or operating a device. Such work requires a separate Diskusi-approved WP with exact paths and a compatibility/test plan.

Before a future implementation:
1. Confirm the active WP explicitly includes the package, platform configuration and test files.
2. Inspect official Patrol release notes/docs for a pinned version; verify compatibility with the repository's actual Flutter/Dart, Android Gradle Plugin, Gradle, Kotlin, JDK, compile/target SDK and minimum SDK.
3. Evaluate maintenance/security, license, transitive dependencies and CI runtime. Preserve the lockfile and use the project's locked dependency-resolution command. Do not choose a floating version.
4. Verify an isolated Android emulator. Never run against a physical device or connected cooler.
5. Define user-visible native behavior and independent acceptance criteria before writing tests.

If a prerequisite is missing, report BLOCKED / NOT RUN; do not install packages or weaken test configuration.

## Appropriate coverage

Use Patrol only where Flutter widget tests cannot observe a meaningful Android-native boundary:
- Runtime permission prompts and allow/deny/limited paths.
- Notification permission and notification shade/user interaction where supported by the API level.
- App background/foreground, process recreation or supported deep-link/intent journeys.
- Native activity/result handling and visible system UI interactions.

Keep ordinary widget state, domain rules and parser behavior in existing unit/widget tests. Avoid duplicating the full App in slow E2E tests.

## Test design

- Map each scenario to precondition → native interaction → expected app/system result → cleanup.
- Cover acceptance and denial/cancellation paths; verify recovery without corrupting persisted settings or duplicating side effects.
- Prefer stable semantic labels and explicit synchronization over fixed sleeps or screen coordinates.
- Isolate permissions and app state per test where feasible. Restore permissions, notification state, pending intents and lifecycle state; cleanup must not depend on assertions succeeding.
- Use deterministic fakes for BLE, telemetry, clock and backend boundaries. Patrol must never contact a real cooler, send P1 commands, claim telemetry confirmation or exercise protected OTA/Firmware behavior.
- Assert observable outcomes rather than internal details. Make system-dialog checks Android API-level aware and avoid brittle assertions against localized OS chrome.
- Use descriptive test names and preserve failure artifacts, including relevant ADB/Logcat output with secrets and personal content redacted.

## CI and evidence

Record the exact command, Patrol version, Flutter/Dart and Android toolchain, emulator API/AVD, source SHA and workflow/job. Separate unit/widget results from Patrol E2E results. A skipped test, unavailable emulator or missing permission is not a pass.

Do not add retries that hide race conditions, blanket timeouts that suppress failures, grant all permissions without testing denial, or delete a failing native test to make CI green. Physical-device/OEM claims require separate authorized evidence.

## Stop conditions

Return to Diskusi if the scenario touches BLE/P1 ownership, real hardware, OTA, authentication, signing, release permissions, backend production or a persisted-schema migration. No Patrol package installation or baseline work is part of the Codex Agent Tooling WP that introduced this skill.
