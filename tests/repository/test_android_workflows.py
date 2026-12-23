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
        self.assertIn('echo "tree=$(git rev-parse "$SOURCE_SHA^{tree}")"', workflow)

    def test_android_manifest_declares_the_established_services_and_permissions(self):
        manifest = self.read("app/android/app/src/main/AndroidManifest.xml")
        self.assertIn('android:foregroundServiceType="connectedDevice"', manifest)
        self.assertIn('android:foregroundServiceType="specialUse"', manifest)
        self.assertIn("android.app.PROPERTY_SPECIAL_USE_FGS_SUBTYPE", manifest)
        self.assertIn('android:label="JE Cooler"', manifest)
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
        source = self.read(
            "app/android/app/src/main/kotlin/com/horizontalzzz/jexfyz/MainActivity.kt"
        )
        self.assertIn("Intent.ACTION_BATTERY_CHANGED", source)
        self.assertIn("BatteryManager.EXTRA_TEMPERATURE", source)
        self.assertNotIn("BATTERY_PROPERTY_TEMPERATURE", source)
        controller = self.read("app/lib/main.dart")
        self.assertIn("PHONE:BT=", controller)
        contract = self.read("app/lib/p1_command_contract.dart")
        self.assertIn("PHONE:BT=", contract)

    def test_floating_monitor_overlay_is_read_only_and_user_started(self):
        source = self.read(
            "app/android/app/src/main/kotlin/com/horizontalzzz/jexfyz/FloatingMonitorService.kt"
        )
        self.assertIn("TYPE_APPLICATION_OVERLAY", source)
        self.assertIn("FLAG_NOT_FOCUSABLE", source)
        bridge = self.read("app/lib/floating_monitor_bridge.dart")
        self.assertIn("MethodChannel('je_x_fyz/floating')", bridge)
        self.assertIn("hasOverlayPermission", bridge)
        self.assertIn("stopFloatingMonitor", bridge)

    def test_app_identity_and_sdk_levels_are_unchanged(self):
        build = self.read("app/android/app/build.gradle.kts")
        self.assertIn('namespace = "com.horizontalzzz.jexfyz"', build)
        self.assertIn('applicationId = "com.horizontalzzz.jexfyz"', build)
        self.assertIn('applicationIdSuffix = ".debug"', build)
        self.assertIn("compileSdk = 37", build)
        self.assertIn("minSdk = 24", build)
        self.assertIn("targetSdk = 36", build)
        self.assertIn("isCoreLibraryDesugaringEnabled = true", build)

    def test_official_install_gate_stays_fail_closed(self):
        bridge = self.read("app/lib/app_security.dart")
        self.assertIn("return result == true;", bridge)
        self.assertIn("return false;", bridge)
        activity = self.read(
            "app/android/app/src/main/kotlin/com/horizontalzzz/jexfyz/MainActivity.kt"
        )
        self.assertIn("isOfficialBuild", activity)

    def test_ble_permissions_are_checked_before_scanning_and_connecting(self):
        sheet = self.read("app/lib/connection_sheet.dart")
        self.assertIn("Permission.bluetoothScan.status", sheet)
        self.assertIn("Permission.bluetoothConnect.status", sheet)
        main = self.read("app/lib/main.dart")
        self.assertIn("Permission.bluetoothScan.status", main)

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


    def test_debug_workflow_requires_the_exact_task_marker_and_both_same_sha_gates(self):
        workflow = self.read(".github/workflows/android-debug-apk.yml")
        marker = "BUILD_APP_TASK=JE-COOLER-X-INDICATOR-DEBUG-001"
        self.assertIn(marker, workflow)
        self.assertIn("github.event.workflow_run.head_commit.message", workflow)
        self.assertIn('git show "$SOURCE_SHA:brain/operations/CHAT_TRANSFER.md"', workflow)
        self.assertIn("JE Cooler X — Documentation Validation", workflow)
        self.assertIn("and .head_sha == $sha", workflow)
        self.assertIn('all($matches[0].steps[]; .conclusion == "success")', workflow)
        self.assertIn('test "$LIVE_MAIN_SHA" = "$SOURCE_SHA"', workflow)
        self.assertIn('test "$(git rev-parse HEAD)" = "$SOURCE_SHA"', workflow)
        self.assertNotIn("| head -n1", workflow)
        self.assertIn('echo "docs_run=$DOC_RUN"', workflow)
    def test_source_workflow_checks_format_for_every_changed_dart_file(self):
        workflow = self.read(".github/workflows/android-validation.yml")
        self.assertIn("- name: Dart format verification", workflow)
        self.assertIn("dart format --output=none --set-exit-if-changed", workflow)
        self.assertIn("working-directory: app", workflow)
        for relative in (
            "lib/connection_sheet.dart",
            "lib/dashboard_home_tab.dart",
            "lib/main.dart",
            "test/connection_sheet_test.dart",
            "test/widget_test.dart",
        ):
            with self.subTest(relative=relative):
                self.assertIn(relative, workflow)
if __name__ == "__main__":
    unittest.main()
