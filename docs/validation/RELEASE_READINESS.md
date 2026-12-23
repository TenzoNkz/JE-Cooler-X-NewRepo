# Public release readiness — JE Cooler X

Status of every gate a public release needs. A gate is only PASS when it has been
run on the exact commit named here; nothing in this file is a prediction.

## Identity

| Item | Value | State |
|---|---|---|
| Application ID | `com.horizontalzzz.jexfyz` | PASS — asserted by the release workflow |
| Debug application ID | `com.horizontalzzz.jexfyz.debug` | PASS — never shipped |
| Android version name | `Telegram @horizontalzzz` | PASS — owner contract, fixed in `app/android/app/build.gradle.kts` |
| Semantic version | `1.4.2` | PASS — `app/pubspec.yaml`, shown in About |
| Version code | `8` | PASS — monotonic, required by Play for every upload |
| min / target SDK | 24 / 36 | PASS — target 36 meets the Play requirement for new uploads |

The version name is deliberately the creator identity, not the semantic version.
This follows the predecessor contract (`docs/product/APP_NOTES.md`: "Android Gradle
versionName \"Telegram @horizontalzzz\" is intentional creator/contact identity;
preserve it exactly"). The semantic version stays visible in About as `VERSION`,
and the owner identity is shown next to it as `VERSION NAME`.

## Build and signing

| Gate | Evidence | State |
|---|---|---|
| Release App Bundle builds | `.github/workflows/release.yml` builds `appbundle --release` with R8 and resource shrinking | PASS (workflow contract tested) |
| Release APKs build | split-per-ABI plus universal, arm64-v8a / armeabi-v7a / x86_64 verified inside the universal APK | PASS (workflow contract tested) |
| Signing material | `ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_ALIAS`, `ANDROID_KEY_PASSWORD` are configured repository secrets | PASS (present) |
| Signed output verified | `apksigner verify --print-certs` compared against the keystore SHA-256 fingerprint, per APK | PASS (workflow contract tested) |
| Debug-signed output blocked | The release build fails when the keystore fingerprint does not match; a missing keystore only affects local `flutter run --release` | PASS |
| Release-only build path proven before tag time | `.github/workflows/android-release-dry-run.yml` compiles the release AAB and APK without a keystore, asserts the debug certificate and refuses to upload or publish | PASS (dispatch-only, contract tested) |
| De-obfuscation symbols retained | `je-deobfuscation-symbols-<tag>` artifact, 7 day retention | PASS |

## Source provenance

| Item | Value |
|---|---|
| Shipped application | The predecessor JE X FYZ Flutter application's own sources, imported from `TenzoNkz/JEXFYZ-App` under DEC-BRAIN-037 |
| Predecessor commit | `39a646ce0dd34846b581f2f40450169001b6838c` |
| Imported layers | `app/lib/**`, `app/test/**` (excluding its own CI contract test), `app/assets/**`, `pubspec.yaml`, `analysis_options.yaml`, `app/android/app/src/main/**` and the proguard rules |
| Retained from this repository | `.github/workflows/**`, `scripts/**`, `tests/repository/**`, `docs/**`, the Kotlin-DSL Gradle configuration with its signing and shrinking rules |
| Only intentional source change | Version identity `1.4.2+9` in `app/pubspec.yaml` and the `appVersion` constant in `app/lib/main.dart` |
| Firebase client configuration | Injected from the `GOOGLE_SERVICES_JSON_BASE64` secret at build time; a committed copy is rejected by the inventory check |

## Source and documentation gates

| Gate | State |
|---|---|
| `flutter analyze --no-fatal-infos` | PASS — 0 errors, 0 warnings; informational lints tolerated by the predecessor's own analysis policy |
| Flutter test suite | PASS — 369 tests |
| Repository contract tests | PASS — 53 tests, covering layout, inventory, links, workflows, release identity and the dashboard geometry contract |
| Documentation Validation workflow | PASS |
| Android Source Validation workflow | PASS |
| Non-publishing Debug APK with artifact round-trip | NOT RUN on `81ccf300` — last hosted run predates the port; the gate runs on the next `app/**` change |

## Release publication

| Gate | State |
|---|---|
| Tag-driven release workflow | PASS — `v*` tag or `workflow_dispatch` with an existing tag |
| Release is published by the workflow, never a draft | PASS — `draft: false` plus a post-publish `gh release view` assertion that `isDraft` is false and at least six assets exist |
| Release assets | App Bundle, per-ABI APKs, universal APK and `SHA256SUMS` |
| Earlier drafts | `v1.0.0`, `v1.1.0`, `v1.1.1` exist as drafts in the predecessor repository and are not public. In this repository the `v1.4.1` draft was deleted on owner order at 2026-12-23 together with its tag, because a build that is not published is not a release |
| Publishing a release | PASS — `v1.2.0`, `v1.2.1` and `v1.3.0` were published from the predecessor repository; `v1.4.0` was the first release published from this repository at 2026-12-22T17:31:41Z, run `51121725378`, evidence in `docs/records/RELEASE_v1.4.0.md`; `v1.4.1` was built by run `51249728283` as a draft and was then deleted unpublished on owner order at 2026-12-23, so it never shipped; evidence in `docs/records/RELEASE_v1.4.1.md` |

## Google Play publication

Everything below needs the owner's Play Console account. None of it can be done
from this repository, and none of it is claimed as done.

| Requirement | State |
|---|---|
| Play Console developer account and app record for `com.horizontalzzz.jexfyz` | NOT DONE — owner side |
| Upload the signed `.aab` from the release assets | NOT DONE — owner side |
| Store listing: title, short and full description | NOT DONE — draft copy can be prepared on request |
| Graphics: 512×512 icon, 1024×500 feature graphic, phone screenshots | NOT DONE — the app icon exists at `app/assets/jexfyzicon.png`; store-size exports do not |
| Privacy policy URL | NOT DONE — the App has no backend, account, analytics or telemetry, so the policy is short, but it must be hosted at a public URL the owner controls |
| Data safety declaration | NOT DONE — owner side form; the App collects nothing and stores history locally |
| Content rating questionnaire | NOT DONE — owner side |
| Target audience and ads declaration | NOT DONE — owner side |
| App signing by Google Play (optional) | NOT DECIDED — enabling it changes the future signing identity |

## Product safety statement that must survive publication

- Official App identity remains fail-closed: `app/lib/app_security.dart` fails closed on any exception or non-true native answer, and trusted enrollment plus Firmware-side signature verification are not deployed. Publishing does not change that.
- Network use is exactly the predecessor's: Firebase App Check and `usage_statistics.dart`. There is no account, no backend the owner operates and no analytics SDK beyond that. The Firebase client configuration is injected from the `GOOGLE_SERVICES_JSON_BASE64` secret and is never committed.
- Firmware, flashing, bench and physical-safety claims are out of scope for an App release. This release ships an App, not firmware.

## Release candidate v1.2.0 — verified artifact evidence

Built by the tag-triggered release workflow from commit `e88fa8f`. Run
`51031106693`, conclusion success, steps 9-14 all success (tagged source
validation, keystore identity, signed bundle and APK build, signing and identity
verification, symbol upload, draft release creation).

| Artifact | Size (bytes) |
|---|---|
| `je-cooler-x-v1.2.0.aab` | 53,346,949 |
| `je-cooler-x-v1.2.0-arm64-v8a.apk` | 22,641,751 |
| `je-cooler-x-v1.2.0-armeabi-v7a.apk` | 20,097,955 |
| `je-cooler-x-v1.2.0-x86_64.apk` | 23,943,035 |
| `je-cooler-x-v1.2.0-universal.apk` | 52,992,481 |
| `SHA256SUMS` | 494 |

Independent read-back of the downloaded artifacts, not a copy of the workflow log:

- `je-cooler-x-v1.2.0-universal.apk`: package `com.horizontalzzz.jexfyz`, version name `Telegram @horizontalzzz`, version code `4`, min SDK 26, target SDK 35.
- `je-cooler-x-v1.2.0-arm64-v8a.apk`: same identity, version code `2004` because Flutter multiplies the base code by the ABI index for split APKs. Upload the bundle to Play, not a split APK.
- `je-cooler-x-v1.2.0.aab`: `jarsigner -verify` reports `jar verified.` with a signer certificate valid to 2056-12-14. The workflow additionally matched every APK certificate to the keystore SHA-256 fingerprint.
- APK signature schemes present: v2. v1 and v3 are absent, which is expected and accepted for `minSdk 26`; v3 only matters for key rotation.

The release is now published by the workflow itself. Since the owner's 2026-12-23
order "setiap bikin app jadikan app release", a draft is no longer an acceptable
outcome: the workflow sets `draft: false` and then proves publication with
`gh release view --json isDraft`. (This paragraph described the earlier
`v1.2.0` behaviour, where publication was still a separate owner gate.)

## Publication record — v1.2.0

Published on owner instruction. Public state read back without credentials:

| Check | Result |
|---|---|
| `releases/latest` | `v1.2.0`, `draft: false` |
| Release page | HTTP 200 |
| Assets | 6 |
| `SHA256SUMS` anonymous download | byte-identical to the pre-publication copy |
| `je-cooler-x-v1.2.0-arm64-v8a.apk` anonymous download | 22,641,751 bytes, SHA-256 `8119efa6a020f243fc28d25bdfd866dd3d78a8a6c926e62487b1a1af694f485b`, matches `SHA256SUMS` |
| All five artifacts against `SHA256SUMS` | `OK` |
| Release notes | written for the public page, including the honest identity and offline limits |

Earlier drafts `v1.0.0`, `v1.1.0` and `v1.1.1` remain unpublished. They were never
made public and they carry the older version name.

Google Play is still NOT DONE. Publishing a GitHub release does not upload anything
to Play, and every Play requirement in the table above remains owner work.
