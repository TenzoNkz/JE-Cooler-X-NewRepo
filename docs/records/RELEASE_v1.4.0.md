# Release v1.4.0 — the legacy application shipped from this repository

First public release built and distributed from `TenzoNkz/JE-Cooler-X-NewRepo`
after DEC-BRAIN-037 moved the product app here.

| Item | Value |
|---|---|
| Tag | `v1.4.0` |
| Commit | `81ccf30029d9baa819db740b2b37131840d6cde9013f04d978d3f9f59c50da33` |
| Tree | `8070a8a17c2e057be03ed5430581b55412fa51ee7d5bec2eb994f7f0b709aac9` |
| Release workflow run | `51121725378` — SUCCESS, every step |
| Published | 2026-12-22T17:31:41Z |
| Application ID | `com.horizontalzzz.jexfyz` (verified on all four APKs) |
| Version | `1.4.0`, version code `7`, Android version name `Telegram @horizontalzzz` |
| SDK | minSdk 24, targetSdk 36, compileSdk 37 |
| Signing | `apksigner verify --print-certs` matched the keystore SHA-256 fingerprint on every APK |

## Assets

| Asset | Size (bytes) | SHA-256 |
|---|---|---|
| `je-cooler-x-v1.4.0.aab` | 54,957,464 | `b602c6f6484dbfffc704fab640afe92d25112fc7727227570124beb60124d3ee` |
| `je-cooler-x-v1.4.0-universal.apk` | 55,507,058 | `0a09621ee653904e383e7417d0c347c52f4ae12805fc3db609de67b06cf278ec` |
| `je-cooler-x-v1.4.0-arm64-v8a.apk` | 22,108,241 | `93528e76b067f2e82c0396ff74052f4f36b974671bd695740310d8e367a7691e` |
| `je-cooler-x-v1.4.0-armeabi-v7a.apk` | 19,662,745 | `b18bdf5b7e540cab80d60689dfb2a7dc72bb91c03d81a6e3ffe31203c39d5f2d` |
| `je-cooler-x-v1.4.0-x86_64.apk` | 23,475,055 | `94028a81972a14292b48fdbf7486dee19949b158df5ce67f7f183d7ce503b9a4` |
| `SHA256SUMS` | 494 | `298c992c9d0db87c9b17163de26afdd300817f5ef3d18cfa8f597dc1768ae595` |

## Verification performed

- Hosted source gate inside the release run: `flutter pub get --enforce-lockfile`,
  `flutter analyze --no-fatal-infos` (0 errors, 0 warnings) and `flutter test`
  (369 tests) on the tagged commit.
- Signing identity resolved from the keystore, then each APK checked against it.
- Universal APK carries `arm64-v8a`, `armeabi-v7a` and `x86_64`.
- Downloaded `je-cooler-x-v1.4.0-universal.apk` again from the published release:
  55,507,058 bytes, SHA-256 matches the published digest and `SHA256SUMS` verifies.
- APK inspection: `libapp.so` for all three ABIs, `assets/flutter_assets/assets/jexfyzicon.png`
  and `jexfyzcooler.png`, two Dex files, `META-INF/CERT.RSA` signature block, and
  Firebase resources `google_app_id`, `google_api_key`, `project_id` and
  `firebase_database_url` embedded.

## Repairs made to reach this release

| Failure | Root cause | Repair |
|---|---|---|
| `processDebugGoogleServices` failed | the injected Firebase configuration covers the production package only, while Debug adds `.debug` | Google Services processing is skipped for the Debug variant; the app treats Firebase init as best effort |
| `Unresolved reference 'BuildConfig'` | AGP 9 does not generate `BuildConfig` by default | `buildFeatures { buildConfig = true }` |
| `OFFICIAL_SIGNING_CERT_B64` missing | the native gate needs the pinned certificate | release variant reads the certificate from the CI keystore into `BuildConfig` |
| Debug artifact check failed | workflow asserted the retired successor SDK levels | assertions now expect minSdk 24 / targetSdk 36 |
| Gradle `429 Too Many Requests` | Maven Central rate limit | re-ran the job |
| `lintVitalAnalyzeRelease` crashed | AGP 9 lint needs JDK 21 APIs | release and dry-run jobs run on Temurin 21 |

## Not claimed

- The non-publishing Debug APK gate has not been re-run on `81ccf300`; its SDK
  assertions changed and will be exercised by the next `app/**` change.
- Google Play upload, store listing and the AAB publication are owner-side and untouched.
- Official-App identity, trusted enrollment and firmware-side authorization remain
  fail-closed and undeployed.
