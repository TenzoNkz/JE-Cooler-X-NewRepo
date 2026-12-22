import re
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[2]
WORKFLOWS = (
    ".github/workflows/documentation-validation.yml",
    ".github/workflows/android-validation.yml",
    ".github/workflows/android-debug-apk.yml",
    ".github/workflows/android-release-dry-run.yml",
    ".github/workflows/release.yml",
)


class FlutterWorkflowTests(unittest.TestCase):
    def read(self, path):
        return (ROOT / path).read_text(encoding="utf-8")

    def test_all_three_jobs_initialize_sha256_before_checkout(self):
        for path in WORKFLOWS:
            with self.subTest(path=path):
                workflow = self.read(path)
                self.assertIn('GIT_CONFIG_COUNT: "1"', workflow)
                self.assertIn("GIT_CONFIG_KEY_0: init.defaultObjectFormat", workflow)
                self.assertIn("GIT_CONFIG_VALUE_0: sha256", workflow)
                self.assertLess(
                    workflow.index("GIT_CONFIG_VALUE_0: sha256"),
                    workflow.index("uses: actions/checkout@"),
                )

    def test_direct_actions_are_pinned_to_full_commit_shas(self):
        for path in WORKFLOWS:
            workflow = self.read(path)
            actions = re.findall(r"(?m)^\s*uses:\s*([^\s]+)", workflow)
            self.assertTrue(actions)
            for action in actions:
                self.assertRegex(action, r"^[^@]+@[0-9a-f]{40}$")

    def test_flutter_sdk_is_pinned_by_version_and_checksum(self):
        for path in (".github/workflows/android-validation.yml", ".github/workflows/android-debug-apk.yml"):
            with self.subTest(path=path):
                workflow = self.read(path)
                self.assertIn("FLUTTER_VERSION: 3.50.3", workflow)
                self.assertIn(
                    "FLUTTER_SHA256: 2e33e549e2dc61593bad95296ca55da2bae072c2d84e9c010d80a982037364ce",
                    workflow,
                )
                self.assertIn("sha256sum -c -", workflow)

    def test_source_validation_runs_analysis_and_the_dart_test_suite(self):
        workflow = self.read(".github/workflows/android-validation.yml")
        self.assertIn("flutter pub get --enforce-lockfile", workflow)
        self.assertIn("flutter analyze", workflow)
        self.assertIn("flutter test --reporter expanded", workflow)
        self.assertIn("rev-parse --show-object-format", workflow)

    def test_compose_and_kotlin_sources_are_fully_removed(self):
        self.assertFalse((ROOT / "app/src/main/kotlin").exists())
        self.assertFalse((ROOT / "app/build.gradle.kts").exists())
        self.assertFalse((ROOT / "settings.gradle.kts").exists())
        self.assertTrue((ROOT / "app/pubspec.yaml").is_file())
        self.assertTrue((ROOT / "app/lib/main.dart").is_file())

    def test_release_dry_run_is_dispatch_only_and_never_publishes(self):
        text = self.read(".github/workflows/android-release-dry-run.yml")
        self.assertIn("workflow_dispatch", text)
        self.assertNotIn("push:", text)
        self.assertNotIn("workflow_run", text)
        self.assertNotIn("upload-artifact", text)
        self.assertNotIn("action-gh-release", text)
        self.assertIn("a keystore leaked into the dry run", text)
        self.assertIn("androiddebugkey", text)

    def test_debug_workflow_is_flutter_only_and_non_publishing(self):
        workflow = self.read(".github/workflows/android-debug-apk.yml")
        for required in (
            "workflow_run:",
            "Android Source Validation",
            "flutter build apk --debug",
            "com.horizontalzzz.jexfyz.debug",
            "Round-trip artifact download and compare bytes",
            "cmp /tmp/roundtrip/app-debug.apk",
        ):
            self.assertIn(required, workflow)
        self.assertNotIn("bundleRelease", workflow)
        self.assertNotIn("signingConfigs", workflow)
        self.assertNotIn("./gradlew", workflow)

    def test_debug_workflow_verifies_exact_source_sha_and_tree(self):
        workflow = self.read(".github/workflows/android-debug-apk.yml")
        self.assertIn('test "$HEAD_SHA" = "$SOURCE_SHA"', workflow)
        self.assertIn('echo "tree=$(git rev-parse "$HEAD_SHA^{tree}")"', workflow)

    def test_android_manifest_declares_the_established_services_and_permissions(self):
        manifest = self.read("app/android/app/src/main/AndroidManifest.xml")
        self.assertIn('android:foregroundServiceType="connectedDevice"', manifest)
        self.assertIn('android:foregroundServiceType="specialUse"', manifest)
        self.assertIn("android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE", manifest)
        self.assertIn('android:label="JE X FYZ"', manifest)
        for permission in (
            "android.permission.BLUETOOTH_SCAN",
            "android.permission.BLUETOOTH_CONNECT",
            "android.permission.FOREGROUND_SERVICE_CONNECTED_DEVICE",
            "android.permission.FOREGROUND_SERVICE_SPECIAL_USE",
            "android.permission.POST_NOTIFICATIONS",
            "android.permission.SYSTEM_ALERT_WINDOW",
        ):
            with self.subTest(permission=permission):
                self.assertIn(permission, manifest)

    def test_phone_battery_temperature_uses_the_sticky_broadcast(self):
        source = self.read("app/android/app/src/main/java/com/horizontalzzz/jexfyz/MainActivity.java")
        self.assertIn("Intent.ACTION_BATTERY_CHANGED", source)
        self.assertIn("BatteryManager.EXTRA_TEMPERATURE", source)
        self.assertNotIn("BATTERY_PROPERTY_TEMPERATURE", source)
        self.assertIn('"phoneBatteryTemperatureC"', source)
        controller = self.read("app/lib/ui/state/app_controller.dart")
        self.assertIn("PHONE:BT=", controller)
        contract = self.read("app/lib/domain/protocol/p1_command_contract.dart")
        self.assertIn("PHONE:BT=", contract)

    def test_floating_monitor_overlay_is_read_only_and_user_started(self):
        source = self.read("app/android/app/src/main/java/com/horizontalzzz/jexfyz/platform/FloatingMonitorService.java")
        self.assertIn("TYPE_APPLICATION_OVERLAY", source)
        self.assertIn("FLAG_NOT_TOUCHABLE", source)
        self.assertIn("FLAG_NOT_FOCUSABLE", source)
        bridge = self.read("app/lib/data/platform/platform_bridge.dart")
        self.assertIn("startOverlay", bridge)
        self.assertIn("stopOverlay", bridge)

    def test_app_identity_and_sdk_levels_are_unchanged(self):
        build = self.read("app/android/app/build.gradle.kts")
        self.assertIn('namespace = "com.horizontalzzz.jexfyz"', build)
        self.assertIn('applicationId = "com.horizontalzzz.jexfyz"', build)
        self.assertIn('applicationIdSuffix = ".debug"', build)
        self.assertIn("compileSdk = 37", build)
        self.assertIn("minSdk = 26", build)
        self.assertIn("targetSdk = 35", build)
        self.assertIn("isCoreLibraryDesugaringEnabled = true", build)

    def test_identity_gap_is_still_reported_honestly(self):
        models = self.read("app/lib/domain/models.dart")
        self.assertIn("NOT IMPLEMENTED", models)
        self.assertIn("officialAppAuthorized = false", models)
        self.assertIn("Trusted owner enrollment", models)

    def test_ble_connect_permission_is_checked_before_every_operation(self):
        repository = self.read("app/lib/data/ble/je_ble_repository.dart")
        self.assertIn("hasConnectPermission", repository)
        self.assertIn("Bluetooth connect permission is unavailable.", repository)
        transport = self.read("app/lib/data/ble/flutter_blue_plus_transport.dart")
        self.assertIn("Permission.bluetoothConnect", transport)
        self.assertIn("Permission.bluetoothScan", transport)

    def test_gradle_retries_repository_requests_with_backoff(self):
        properties = self.read("app/android/gradle.properties")
        self.assertIn("org.gradle.internal.repository.max.tentatives=", properties)
        self.assertIn("org.gradle.internal.repository.initial.backoff=", properties)
        tentatives = int(properties.split("max.tentatives=")[1].splitlines()[0])
        backoff = int(properties.split("initial.backoff=")[1].splitlines()[0])
        self.assertGreaterEqual(tentatives, 2)
        self.assertLessEqual(tentatives, 10)
        self.assertGreaterEqual(backoff, 250)

    def test_debug_build_step_retries_with_a_bounded_attempt_count(self):
        workflow = self.read(".github/workflows/android-debug-apk.yml")
        step = workflow.split("Build non-publishing Debug APK", 1)[1].split("- name:", 1)[0]
        self.assertIn("retry 3 20 flutter pub get --enforce-lockfile", step)
        self.assertIn("retry 3 60 flutter build apk --debug", step)
        self.assertNotIn("continue-on-error", step)
        self.assertNotIn("|| true", step)
        attempts = re.findall(r"retry (\d+) ", step)
        self.assertTrue(attempts)
        for value in attempts:
            self.assertLessEqual(int(value), 5)


if __name__ == "__main__":
    unittest.main()
