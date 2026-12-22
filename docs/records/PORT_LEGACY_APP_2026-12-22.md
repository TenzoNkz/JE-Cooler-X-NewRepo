# Legacy application port into JE-Cooler-X-NewRepo — 2026-12-22

Owner correction at Parent Agent PROMPT 35: the legacy JE X FYZ application must live
and ship from this repository, not from `TenzoNkz/JEXFYZ-App`. Recorded as
DEC-BRAIN-037 and executed under the Parent package `BRAIN-JE-LEGACY-INTO-SUCCESSOR-003`.

## Imported from `TenzoNkz/JEXFYZ-App` at `39a646ce0dd34846b581f2f40450169001b6838c`

| Layer | Paths | Files |
|---|---|---|
| Dart sources | `app/lib/**` | 31 |
| Dart tests | `app/test/**` except `github_actions_workflow_contract_test.dart` | 33 |
| Assets and goldens | `app/assets/**`, `app/test/goldens/**` | as predecessor |
| Package manifest and analysis policy | `app/pubspec.yaml`, `app/analysis_options.yaml` | 2 |
| Android sources | `app/android/app/src/main/**` (Kotlin activity, services, notification utils, manifest, resources) | 6 |
| Proguard rules | `app/android/app/proguard-rules.pro` | 1 |

`app/test/github_actions_workflow_contract_test.dart` was not imported because it
asserts the predecessor repository's own workflows, which do not exist here.

## Retained from this repository

`.github/workflows/**`, `scripts/**`, `tests/repository/**`, `docs/**`, and the
Kotlin-DSL Gradle configuration with its environment-only signing, R8 shrinking,
`applicationIdSuffix ".debug"` and `Telegram @horizontalzzz` version name.

## Deliberate changes

1. Version identity `1.4.0+7` in `app/pubspec.yaml` and the `appVersion` constant in
   `app/lib/main.dart`. This is the only edit to imported application source.
2. `app/android/app/build.gradle.kts`: the Google Services plugin, `minSdk 24` and
   `targetSdk 36` to match the predecessor. Package ID, compile SDK, shrinking,
   signing path and version name are unchanged.
3. `app/android/settings.gradle.kts`: declares `com.google.gms.google-services`
   4.4.4.
4. Firebase client configuration is injected from the `GOOGLE_SERVICES_JSON_BASE64`
   secret by the debug, dry-run and release workflows; a committed copy stays
   rejected by `scripts/check_repository_inventory.py`.
5. Analysis gates use `flutter analyze --no-fatal-infos`, the predecessor's own
   policy: errors and warnings fatal, informational lints tolerated. The imported
   sources carry 193 deprecation notes and no errors or warnings.
6. Repository contracts that asserted the retired application structure were
   re-expressed against the imported tree: layout paths, the dashboard geometry
   contract, the manifest label `JE Cooler`, the native fail-closed identity gate,
   and the version-constant invariant.

## Local verification on this work

| Gate | Result |
|---|---|
| `flutter pub get` under Flutter 3.50.3 | PASS, `app/pubspec.lock` regenerated |
| `flutter analyze --no-fatal-infos` | PASS — 0 errors, 0 warnings, 193 informational |
| `flutter test` | PASS — 369 tests |
| `scripts/check_repository_layout.py` | PASS |
| `scripts/check_repository_inventory.py` | PASS |
| `scripts/check_markdown_links.py` | PASS |
| `tests/repository` | PASS — 53 tests |

Hosted same-source validation, the Debug artifact and the signed release are
recorded separately once their exact SHAs and run identifiers exist.
