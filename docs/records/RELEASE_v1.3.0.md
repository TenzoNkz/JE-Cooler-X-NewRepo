# Release v1.3.0 — 2026-12-22

Second public build. Every value below was read back from GitHub or from the
downloaded asset, not predicted.

## Identity of the signed artefacts

| Item | Value |
| --- | --- |
| Tag | `v1.3.0` (annotated) on commit `6ef4bece440f99a2cf936c30d103539abcb27a542d8e391d8a1da9dba2526e74` |
| Application ID | `com.horizontalzzz.jexfyz` |
| Android versionName | `Telegram @horizontalzzz` (creator identity, unchanged) |
| Android versionCode | `6` universal, `2006` per-ABI (previous release `5` / `2005`) |
| Semantic version | `1.3.0` in `app/pubspec.yaml` and in About |
| min / target SDK | 26 / 35 |
| Signing certificate SHA-256 | `30:E8:65:19:E2:29:D7:80:D5:35:E6:8D:AE:83:72:3B:D1:AC:A8:D2:52:07:F9:4A:9F:5D:9C:28:9E:7F:4A:0A` — identical to `v1.2.1`, so the new build upgrades in place |

## Release run

| Gate | Evidence | State |
| --- | --- | --- |
| Source validation | run `51063881899` on `6ef4bec` | SUCCESS |
| Documentation validation | run on `6ef4bec` | SUCCESS |
| Release workflow | run `51064528449` on `6ef4bec` | SUCCESS |
| Release notes | published body names the UI changes and the three things not claimed | PASS |
| Draft then published | draft created 2026-12-22T13:03:56Z, published 2026-12-22T13:18:31Z | PASS |

## Assets published

| Asset | Bytes |
| --- | --- |
| `je-cooler-x-v1.3.0-universal.apk` | 53,427,991 |
| `je-cooler-x-v1.3.0-arm64-v8a.apk` | 22,847,881 |
| `je-cooler-x-v1.3.0-armeabi-v7a.apk` | 20,271,321 |
| `je-cooler-x-v1.3.0-x86_64.apk` | 24,149,169 |
| `je-cooler-x-v1.3.0.aab` | 53,649,044 |
| `SHA256SUMS` | 494 |

## Independent check of the published binary

All assets were downloaded again from the published release, then verified
locally:

- `sha256sum -c SHA256SUMS` — 5 of 5 OK.
- `applicationId` `com.horizontalzzz.jexfyz`, label `JE X FYZ`, versionCode 6.
- Signature certificate SHA-256 matches `v1.2.1` byte for byte.
- `releases/latest` reports `v1.3.0`.

## Not claimed

- No device capture or on-device run for this build.
- No firmware, BLE, protocol or enrollment behaviour was changed.
- No Play Console upload; Google Play publication remains owner-gated.
