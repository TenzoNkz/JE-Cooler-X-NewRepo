# Release checklist — JE Cooler X

A Release is a separate phase from source validation and from the non-publishing
Debug APK. Nothing here runs automatically: the owner triggers it by pushing a
`v*` tag, or by running the workflow manually against an existing tag.

## Owner-authorised gates

1. The tagged commit already has a terminal SUCCESS on
   `JE Cooler X — Android Source Validation`.
2. Release signing secrets exist in the repository:
   `ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_ALIAS`,
   `ANDROID_KEY_PASSWORD`. The workflow fails closed when any is missing; a
   release is never signed with debug keys.
3. The GitHub Release is **published, never a draft**. The owner's standing order
   is "every App build becomes a release", so the workflow sets `draft: false` and
   then verifies with `gh release view` that `isDraft` is false and that at least
   six assets are attached. A draft is a failed release run, not a pending one.
   Any store upload remains a separate owner action.

## What the workflow verifies

- the tag resolves to the exact checked-out commit;
- the application id of every release APK is `com.horizontalzzz.jexfyz`;
- `apksigner verify` accepts the signature of every APK;
- a `SHA256SUMS` file accompanies the AAB and the split-per-ABI APKs.

## Explicitly out of scope

Play Store publication, Play signing enrolment, firmware flashing, hardware
acceptance and physical safety verification are separate owner-operated gates.
A successful Release build is not evidence of any of them.
