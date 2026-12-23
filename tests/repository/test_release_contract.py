"""Release contract for the public JE Cooler X build.

These tests pin the identity and packaging rules a public release depends on, so
a refactor cannot silently change the version name, the signing path or the
publication behaviour.
"""

from __future__ import annotations

import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GRADLE = ROOT / "app" / "android" / "app" / "build.gradle.kts"
PUBSPEC = ROOT / "app" / "pubspec.yaml"
RELEASE_WORKFLOW = ROOT / ".github" / "workflows" / "release.yml"
VERSION_CONSTANT = ROOT / "app" / "lib" / "main.dart"

VERSION_NAME = "Telegram @horizontalzzz"
APPLICATION_ID = "com.horizontalzzz.jexfyz"


class ReleaseIdentityTests(unittest.TestCase):
    def setUp(self) -> None:
        self.gradle = GRADLE.read_text(encoding="utf-8")

    def test_version_name_is_the_owner_identity(self) -> None:
        self.assertIn(f'versionName = "{VERSION_NAME}"', self.gradle)
        self.assertNotIn(
            "versionName = flutter.versionName",
            self.gradle,
            "the pubspec version must not become the Android version name",
        )

    def test_version_code_still_comes_from_the_pubspec(self) -> None:
        self.assertIn("versionCode = flutter.versionCode", self.gradle)
        match = re.search(r"^version:\s*(\d+\.\d+\.\d+)\+(\d+)$", PUBSPEC.read_text(), re.M)
        self.assertIsNotNone(match, "pubspec version must be name+build")
        self.assertGreater(int(match.group(2)), 0)

    def test_application_id_and_debug_suffix_are_separate(self) -> None:
        self.assertIn(f'applicationId = "{APPLICATION_ID}"', self.gradle)
        self.assertIn('applicationIdSuffix = ".debug"', self.gradle)

    def test_app_version_constant_tracks_the_pubspec_build(self) -> None:
        constant = VERSION_CONSTANT.read_text(encoding="utf-8")
        match = re.search(r"^version:\s*(\d+\.\d+\.\d+\+\d+)$", PUBSPEC.read_text(), re.M)
        self.assertIsNotNone(match, "pubspec version must be name+build")
        self.assertIn(f"const String appVersion = '{match.group(1)}';", constant,
                      "the About dialog version must equal the pubspec build")


class ReleasePackagingTests(unittest.TestCase):
    def setUp(self) -> None:
        self.gradle = GRADLE.read_text(encoding="utf-8")

    def test_release_build_shrinks_and_keeps_a_proguard_file(self) -> None:
        self.assertIn("isMinifyEnabled = true", self.gradle)
        self.assertIn("isShrinkResources = true", self.gradle)
        self.assertTrue((ROOT / "app" / "android" / "app" / "proguard-rules.pro").is_file())

    def test_release_signing_reads_only_environment_secrets(self) -> None:
        self.assertIn('System.getenv("JE_STORE_FILE")', self.gradle)
        self.assertIn('System.getenv("JE_STORE_PASSWORD")', self.gradle)
        self.assertIn('System.getenv("JE_KEY_ALIAS")', self.gradle)
        self.assertIn('System.getenv("JE_KEY_PASSWORD")', self.gradle)
        self.assertNotRegex(
            self.gradle,
            r'storePassword\s*=\s*"',
            "no keystore password may be committed",
        )

    def test_debug_signing_fallback_is_documented_as_local_only(self) -> None:
        self.assertIn("stays debug-signed", self.gradle)


class ReleaseWorkflowTests(unittest.TestCase):
    def setUp(self) -> None:
        self.workflow = RELEASE_WORKFLOW.read_text(encoding="utf-8")

    def test_release_is_owner_triggered_and_published(self) -> None:
        self.assertIn("workflow_dispatch", self.workflow)
        self.assertIn('tags: ["v*"]', self.workflow)
        self.assertIn("draft: false", self.workflow)
        self.assertIn("gh release view", self.workflow)

    def test_no_workflow_creates_a_draft_release(self) -> None:
        for workflow in sorted((ROOT / ".github" / "workflows").glob("*.yml")):
            text = workflow.read_text(encoding="utf-8")
            self.assertNotIn(
                "draft: true",
                text,
                f"{workflow.name} would create a draft release; the owner requires "
                "every App build to publish a release",
            )

    def test_actions_are_pinned_to_commit_shas(self) -> None:
        uses = re.findall(r"uses:\s*(\S+)", self.workflow)
        self.assertTrue(uses)
        for reference in uses:
            _, _, version = reference.partition("@")
            self.assertRegex(
                version,
                r"^[0-9a-f]{40}$",
                f"{reference} is not pinned to a full commit SHA",
            )

    def test_signing_secrets_are_named_and_never_echoed(self) -> None:
        for secret in (
            "ANDROID_KEYSTORE_BASE64",
            "ANDROID_STORE_PASSWORD",
            "ANDROID_KEY_ALIAS",
            "ANDROID_KEY_PASSWORD",
        ):
            self.assertIn(f"secrets.{secret}", self.workflow)
        self.assertNotIn("echo $STORE_PASSWORD", self.workflow)
        self.assertNotIn("echo $KEY_PASSWORD", self.workflow)

    def test_published_artifacts_are_verified_against_the_keystore(self) -> None:
        self.assertIn("apksigner", self.workflow)
        self.assertIn("--print-certs", self.workflow)
        self.assertIn("JE_EXPECTED_FP", self.workflow)
        self.assertIn(f'test "$ID" = "{APPLICATION_ID}"', self.workflow)

    def test_bundle_and_apks_are_built_from_the_tagged_source(self) -> None:
        self.assertIn("flutter build appbundle --release", self.workflow)
        self.assertIn("flutter build apk --release", self.workflow)
        self.assertIn("flutter test", self.workflow)
        self.assertIn("flutter analyze", self.workflow)
        self.assertIn("SHA256SUMS", self.workflow)


if __name__ == "__main__":
    unittest.main()
