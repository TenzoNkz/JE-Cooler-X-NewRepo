# Release v1.4.2 — one icon system, published

Third release from `TenzoNkz/JE-Cooler-X-NewRepo` and the first one that is
published by the workflow itself instead of waiting for a human to publish a draft.
It carries the icon system rework in `docs/design/ICON_SYSTEM.md` plus the Home
surface batch recorded in `docs/records/UI_HOME_BATCH_2026-12-22.md`, which the
deleted `v1.4.1` draft would have carried.

| Item | Value |
|---|---|
| Tag | `v1.4.2` (annotated) |
| Commit | `0ae713dcaf08799c28cdf48c6f817cbe3ffc8146f5ed3bd38b9bff8ac49c27a4` |
| Tree | `659ab662fdc43b465ef8dc4dbe3ed0eaa4af6f5416af7468eccfc6a7b098ff13` |
| Source Validation on the commit | run `51267397762` — SUCCESS |
| Documentation Validation on the commit | run `51267397712` — SUCCESS |
| Non-publishing Debug APK on the commit | run `51267815309` — SUCCESS |
| Release workflow run | `51267833150` — SUCCESS on all 16 steps |
| GitHub Release | `v1.4.2`, `draft: false`, `Latest`, published 2026-12-23T06:45:45Z |
| Application ID | `com.horizontalzzz.jexfyz` on all four APKs |
| Version | `1.4.2`, version code `9`, Android version name `Telegram @horizontalzzz` |
| SDK | minSdk 24, targetSdk 36, compileSdk 37 |
| Signing | keystore SHA-256 `30:E8:65:19:E2:29:D7:80:D5:35:E6:8D:AE:83:72:3B:D1:AC:A8:D2:52:07:F9:4A:9F:5D:9C:28:9E:7F:4A:0A` |
| Inside the run | `flutter analyze --no-fatal-infos` 192 informational lints, no errors or warnings; `flutter test` 399 tests passed |

## No drafts

On 2026-12-23 the owner ordered "Hapus draft! tidak ada draft!" and "setiap bikin
app jadikan app release". Two changes followed and both are permanent:

- the unpublished `v1.4.1` draft release and its tag were deleted;
- `release.yml` now sets `draft: false` and adds a step "Verify the release is
  published, not a draft" that reads the release back with
  `gh release view --json isDraft` and fails unless `isDraft` is false and at least
  six assets exist. `tests/repository/test_release_contract.py` fails if any
  workflow ever declares `draft: true` again.

The run log for this release prints `isDraft=false assets=6` from that step.

## Assets, read back rather than trusted

Every asset was re-downloaded after publication and checked with `sha256sum -c`.

| Asset | Size (bytes) | SHA-256 |
|---|---|---|
| `je-cooler-x-v1.4.2.aab` | 54,893,161 | `8bdc92aee434a231629b70024cd713124e506b090ee174497bfc2900191533b1` |
| `je-cooler-x-v1.4.2-universal.apk` | 55,392,377 | `70b916504e2017fa4c98713bd300a7ca18b51162edd7de5fa9ecc907ba248efd` |
| `je-cooler-x-v1.4.2-arm64-v8a.apk` | 22,108,245 | `85193b287111b05ece2ebf7d84ee826af15a51b867c9ab5bd6143b76b3735c90` |
| `je-cooler-x-v1.4.2-armeabi-v7a.apk` | 19,613,597 | `b889f693756852a1d4c4bb91971993c23b5858f7a61da12c82d8f1a9f0304a54` |
| `je-cooler-x-v1.4.2-x86_64.apk` | 23,409,522 | `607d90b47d9f0f11009a6f9d5d2a551f9148c903f08c950dea5a56d5420dc3d2` |
| `SHA256SUMS` | 494 | verifies all five payloads |

Independent identity reads on the downloaded files: the universal APK reports
application id `com.horizontalzzz.jexfyz` and carries `lib/arm64-v8a/libapp.so`,
`lib/armeabi-v7a/libapp.so` and `lib/x86_64/libapp.so`; the arm64 split carries only
its own ABI; `META-INF/CERT.RSA` of the universal APK parses to a certificate whose
SHA-256 fingerprint is exactly the keystore fingerprint above, so `v1.4.2` installs
as an update over `v1.4.0`.

Served for owner review at the sandbox work host with the same digests, and a public
download of the arm64 link returns 22,108,245 bytes. The GitHub release page is the
durable source.

## What the owner should see in this build

1. Ten status glyphs share one stroke weight and one shape language.
2. No glow inside a glyph; the tile frame carries the light.
3. Dark and light themes show the same shape, not two different icons.
4. Battery and thermometer level fills stay inside their outlines.
5. `5V`, `9V`, `12V` and "not connected" are visibly different states.

## Not claimed

- Google Play publication and Play signing enrolment are untouched; publishing a
  GitHub release uploads nothing to Play.
- Firmware flashing, hardware acceptance and physical safety verification are not
  part of an App release and none of them was performed.
- A signed build proves the packaging and the signing identity. It does not prove
  behaviour on a device, which remains the owner's check.
