# Release v1.4.1 — the Home surface batch (never published, deleted 2026-12-23)

> **Status: DELETED, NEVER SHIPPED.** On 2026-12-23 the owner ordered "Hapus draft!
> tidak ada draft!" with the standing rule "setiap bikin app jadikan app release".
> The draft release `494028586` and its tag `v1.4.1` were therefore removed, and the
> release workflow now publishes instead of drafting. The build evidence below is
> kept because it is true history: the artifacts existed, were verified, and were
> never downloaded by anyone outside this repository. The Home surface batch it
> carried ships inside the next published release.

Second release built from `TenzoNkz/JE-Cooler-X-NewRepo`, carrying the single Home
UI batch (A–F) recorded in `docs/records/UI_HOME_BATCH_2026-12-22.md`.

| Item | Value |
|---|---|
| Tag | `v1.4.1` (annotated) |
| Commit | `38913c52c867ac8a9cf9ad884a86ab67942ddba76f36632a9ea3e1d90d09b81f` |
| Tree | `f0c0ed0bcdd9f9e0aa6a2508670fe7bafb196be0bc725eaea6e4cdcc54b7a069` |
| Source Validation on the commit | run `51249103941` — SUCCESS |
| Release workflow run | `51249728283` — SUCCESS, all 15 steps |
| GitHub Release | id `494028586`, name `JE Cooler X v1.4.1`, **draft** — deleted unpublished on 2026-12-23 together with tag `v1.4.1` |
| Application ID | `com.horizontalzzz.jexfyz` on all four APKs |
| Version | `1.4.1`, version code `8`, Android version name `Telegram @horizontalzzz` |
| SDK | minSdk 24, targetSdk 36, compileSdk 37 |
| Signing | keystore fingerprint `30:E8:65:19:E2:29:D7:80:D5:35:E6:8D:AE:83:72:3B:D1:AC:A8:D2:52:07:F9:4A:9F:5D:9C:28:9E:7F:4A:0A` |

## What changed since v1.4.0

| Area | Change |
|---|---|
| Thermal ramp | Battery and Hotside now interpolate in Oklch (lightness, chroma, shortest hue arc) instead of RGB; 35 °C is amber `#E4D869`, not khaki `#E0D379` |
| Glyph contrast | Shared `jexContrastRatioBetween` / `jexContrastSafeColor` hold the tile accent and frame at ≥3:1 non-text contrast in both themes |
| Home typography | Telemetry values no longer ellipsise at 320 dp; the Fan Speed `MATI`/`OFF` case was the reproduction |
| Touch targets | Compact settings radio rows moved from 46 dp to the 48 dp token |
| Permanent guard | `app/test/jex_home_glyph_guard_test.dart` renders seven glyphs in both themes at 30 dp and asserts bounds, centring and contrast |
| Goldens | `home_status_icons_dark/light.png` and `jex_signal_icon_atlas_dark/light.png` regenerated |

## Assets

| Asset | Size (bytes) | SHA-256 |
|---|---|---|
| `je-cooler-x-v1.4.1.aab` | 54,974,137 | `23d18d2dfa30a1f8a9fc1b2e5d763d3e90b866664094edb7d89450847ef0b446` |
| `je-cooler-x-v1.4.1-universal.apk` | 55,523,437 | `2af909d7b3c731e6ea0c90f5f423110050f5bade8ae465fdb4dea1e4113e094f` |
| `je-cooler-x-v1.4.1-arm64-v8a.apk` | 22,108,243 | `34cbea4e296fbe46afa3e268c02481b2b69137cb54356364c1abf6dd2843badb` |
| `je-cooler-x-v1.4.1-armeabi-v7a.apk` | 19,679,129 | `65481f8b356c4586aec8191302c6cdeb4dfa2f422a1ed74bd2432032cc7d98fa` |
| `je-cooler-x-v1.4.1-x86_64.apk` | 23,475,044 | `4350d837c9198d640ca0442992a90ce798a9a90ac39914429c36f918a62dfa7b` |
| `SHA256SUMS` | 494 | `c8e812ef6bd4d3c341e62904b7ffa6515e9684b26ddfd820a70b7663ca764e4b` |

Android version codes differ per split because Flutter offsets them by ABI so a
device picks the right one: universal `8`, armeabi-v7a `1008`, arm64-v8a `2008`,
x86_64 `4008`. The base build is 8 in every case.

## Verification performed

- Release run, step "Validate the tagged source": `flutter pub get --enforce-lockfile`,
  `flutter analyze --no-fatal-infos` (193 informational lints, no errors or warnings)
  and `flutter test` with **375 tests passed** on the tagged commit.
- Release run, step "Verify the signing identity": `keytool` printed
  `SHA256: 30:E8:65:19:…:4A:0A`, `SHA256withRSA`, matching
  `brain/registries/release-keys/je-cooler-x/RELEASE_SIGNING_RECORD.md`.
- Release run, step "Verify release signing, identity and hashes": `apksigner verify`
  matched that fingerprint on every APK and printed `applicationId=com.horizontalzzz.jexfyz`
  for the universal, arm64-v8a, armeabi-v7a and x86_64 APKs.
- Independent read after the run: each asset was re-downloaded from the draft release,
  the five published digests in `SHA256SUMS` verify with `sha256sum -c`, and the DER
  certificate of every APK hashes to `30e86519e229d780d535e68dae83723bd1aca8d25207f94a9f5d9c289e7f4a0a`,
  byte-identical to the certificate inside the published `v1.4.0` APK. The same key
  signed both releases, so `v1.4.1` installs as an update over `v1.4.0`.
- The universal APK carries `lib/arm64-v8a/libapp.so`, `lib/armeabi-v7a/libapp.so` and
  `lib/x86_64/libapp.so`; each split carries exactly its own ABI.

## Not claimed

- The draft release was never published and has since been deleted, so nothing from
  this build is public. Any store upload remains a separate owner action.
- Google Play publication, Play signing enrolment, firmware flashing, hardware
  acceptance and physical safety verification are untouched by this record.
- A successful signed build is not evidence of any device, firmware or safety behaviour.
