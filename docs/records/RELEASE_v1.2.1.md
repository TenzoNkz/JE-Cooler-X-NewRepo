# Release v1.2.1 — 2026-12-22

First public build of the restyled dashboard. Every value below was read back
from GitHub or from the downloaded asset, not predicted.

## Identity of the signed artefacts

| Item | Value |
| --- | --- |
| Tag | `v1.2.1` (annotated) on commit `0c7efab256efd0b8b44b7f20c8b07a828dfefc8897f9398fb1f97b5a11b2060e` |
| Application ID | `com.horizontalzzz.jexfyz` |
| Android versionName | `Telegram @horizontalzzz` (creator identity, unchanged) |
| Android versionCode | `5` (previous release `4`) |
| Semantic version | `1.2.1` in `app/pubspec.yaml` and in About |
| min / target SDK | 26 / 35 |
| Signing certificate SHA-256 | `30:E8:65:19:…:7F:4A:0A` — the 2026 identity, verified with `apksigner` in the workflow and re-read from the downloaded APK |

## Release run

| Gate | Evidence | State |
| --- | --- | --- |
| Release workflow | run `51049113160` on `0c7efab` | SUCCESS |
| Source validation | run on `0c7efab` | SUCCESS |
| Documentation validation | run on `0c7efab` | SUCCESS |
| Non-publishing Debug APK | run `51048911686` on `0c7efab` | SUCCESS, artifact round-trip green |
| Release notes | published body names the UI changes and the two things not claimed | PASS |

## Assets published

| Asset | Bytes |
| --- | --- |
| `je-cooler-x-v1.2.1-universal.apk` | 53,313,303 |
| `je-cooler-x-v1.2.1-arm64-v8a.apk` | 22,847,881 |
| `je-cooler-x-v1.2.1-armeabi-v7a.apk` | 20,222,169 |
| `je-cooler-x-v1.2.1-x86_64.apk` | 24,083,633 |
| `je-cooler-x-v1.2.1.aab` | 53,573,339 |
| `SHA256SUMS` | 494 |

## Independent check of the published binary

The universal APK was downloaded from the public release and inspected outside
CI:

- `sha256sum -c SHA256SUMS` matched for the downloaded file
  (`8fc5e19a6f3a7182d87ce9736865116b5b88320e1632029b94b8acf61a0dbd46`).
- `androguard` read package `com.horizontalzzz.jexfyz`, versionCode `5`,
  versionName `Telegram @horizontalzzz`, minSdk 26, targetSdk 35 and certificate
  SHA-256 `30e86519e229d780d535e68dae83723bd1aca8d25207f94a9f5d9c289e7f4a0a`.
- `FontManifest.json` inside the APK lists `ChakraPetch` with weights 600 and 700,
  and the bundled `chakrapetch-*.ttf` files are present. No Rajdhani asset is
  present.
- The APK contains 397 files, including the Phosphor icon fonts the dashboard
  uses.

## What this release still does not claim

- No install and no BLE session on real hardware were run for this build.
- No Play Console upload. That needs the owner's Play account and is outside
  this repository.
- The four earlier drafts (`v1.0.0`, `v1.1.0`, `v1.1.1`) remain unpublished by
  design; `v1.2.0` and `v1.2.1` are the public ones.
