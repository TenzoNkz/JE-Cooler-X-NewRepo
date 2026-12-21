import re
from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[2]
WORKFLOWS = (
    ".github/workflows/documentation-validation.yml",
    ".github/workflows/android-validation.yml",
    ".github/workflows/android-debug-apk.yml",
)


class AndroidWorkflowTests(unittest.TestCase):
    def read(self, path):
        return (ROOT / path).read_text(encoding="utf-8")

    def test_all_three_jobs_initialize_sha256_before_checkout(self):
        for path in WORKFLOWS:
            with self.subTest(path=path):
                workflow = self.read(path)
                self.assertIn('GIT_CONFIG_COUNT: "1"', workflow)
                self.assertIn("GIT_CONFIG_KEY_0: init.defaultObjectFormat", workflow)
                self.assertIn("GIT_CONFIG_VALUE_0: sha256", workflow)
                self.assertLess(workflow.index("GIT_CONFIG_VALUE_0: sha256"), workflow.index("uses: actions/checkout@"))

    def test_direct_actions_are_pinned_to_full_commit_shas(self):
        for path in WORKFLOWS:
            workflow = self.read(path)
            actions = re.findall(r"(?m)^\s*uses:\s*([^\s]+)", workflow)
            self.assertTrue(actions)
            for action in actions:
                self.assertRegex(action, r"^[^@]+@[0-9a-f]{40}$")

    def test_battery_temperature_uses_sticky_broadcast_extra_and_pure_formatter(self):
        app = (ROOT / "app/src/main/kotlin/com/horizontalzzz/jexfyz/JeCoolerApp.kt").read_text(encoding="utf-8")
        self.assertIn("Intent.ACTION_BATTERY_CHANGED", app)
        self.assertIn("BatteryManager.EXTRA_TEMPERATURE", app)
        self.assertIn("phoneBatteryTemperatureCommand", app)
        self.assertNotIn("BATTERY_PROPERTY_TEMPERATURE", app)
        self.assertIn('"PHONE:BT="', app)
        self.assertIn(".div(10.0)", app)
        self.assertIn("String.format(Locale.US", app)
        self.assertIn('"PHONE:BT=-1.0"', app)

    def test_battery_helper_and_jvm_test_remain_inside_the_exact_parent_allowlist(self):
        self.assertFalse((ROOT / "app/src/main/kotlin/com/horizontalzzz/jexfyz/platform/battery/AndroidBatteryTelemetry.kt").exists())
        self.assertFalse((ROOT / "app/src/test/kotlin/com/horizontalzzz/jexfyz/AndroidBatteryTelemetryTest.kt").exists())
        reducer_test = (ROOT / "app/src/test/kotlin/com/horizontalzzz/jexfyz/DeviceStateReducerTest.kt").read_text(encoding="utf-8")
        self.assertIn("phoneBatteryTemperatureUsesTenthsAndMissingIsNotInvented", reducer_test)

    def test_avd_creation_uses_explicit_home_and_bounded_device_readiness(self):
        workflow = self.read(".github/workflows/android-validation.yml")
        self.assertIn("test -c /dev/kvm", workflow)
        self.assertIn("sudo chown \"$(id -u):$(id -g)\" /dev/kvm", workflow)
        self.assertIn("test -r /dev/kvm && test -w /dev/kvm", workflow)
        self.assertIn("-accel on -avd je-api35", workflow)
        self.assertIn('avd_home="$HOME/.android/avd"', workflow)
        self.assertIn('export ANDROID_AVD_HOME="$avd_home"', workflow)
        self.assertIn('export ANDROID_SDK_HOME="$HOME/.android"', workflow)
        self.assertIn('--path "$avd_path"', workflow)
        self.assertIn('test -s "$avd_home/je-api35.ini"', workflow)
        self.assertIn('test -s "$avd_path/config.ini"', workflow)
        self.assertIn('timeout 10s "$ANDROID_HOME/emulator/emulator" -list-avds', workflow)
        self.assertIn("timeout --signal=TERM --kill-after=2s 8s adb shell getprop sys.boot_completed", workflow)
        self.assertIn("timeout 10s adb devices -l", workflow)

    def test_ble_connect_permission_is_rechecked_inside_async_gatt_callbacks_and_writes(self):
        source = (ROOT / "app/src/main/kotlin/com/horizontalzzz/jexfyz/data/ble/JeBleRepository.kt").read_text(encoding="utf-8")
        self.assertIn("Bluetooth connect permission was revoked during the GATT operation.", source)
        self.assertIn("if (newState == BluetoothProfile.STATE_CONNECTED) gatt = callbackGatt", source)
        self.assertIn("newState == BluetoothProfile.STATE_CONNECTED && !hasConnectPermission()", source)
        self.assertIn("catch (_: SecurityException)", source)
        self.assertIn("if (!hasConnectPermission()) {", source[source.index("onServicesDiscovered"):source.index("onDescriptorWrite")])
        self.assertIn("if (!hasConnectPermission()) return false", source)
        self.assertIn('@get:SuppressLint("MissingPermission")', source)
        self.assertIn("Bluetooth connect permission is unavailable.", source)
        self.assertIn('@SuppressLint("MissingPermission")', source)

    def test_home_instrumentation_uses_supported_accessibility_query(self):
        source = (ROOT / "app/src/androidTest/kotlin/com/horizontalzzz/jexfyz/HomeScreenTest.kt").read_text(encoding="utf-8")
        self.assertIn('onNodeWithContentDescription("Battery temperature: Not available")', source)
        self.assertNotIn(".onFirst()", source)

    def test_android_source_failure_prints_full_lint_report(self):
        workflow = self.read(".github/workflows/android-validation.yml")
        self.assertIn("Print complete Android lint report on failure", workflow)
        self.assertIn("if: failure()", workflow)
        self.assertIn("lint-results-debug.txt", workflow)
        self.assertIn('cat "$report"', workflow)

    def test_ble_scan_checks_connect_permission_before_reading_device_identity(self):
        source = (ROOT / "app/src/main/kotlin/com/horizontalzzz/jexfyz/data/ble/JeBleRepository.kt").read_text(encoding="utf-8")
        permission_check = "val scanIdentityPermissionGranted"
        self.assertIn(permission_check, source)
        guard = source.index("if (!scanIdentityPermissionGranted) return")
        self.assertLess(source.index("ContextCompat.checkSelfPermission", source.index(permission_check)), guard)
        self.assertLess(guard, source.index("device.address", guard))
        self.assertLess(guard, source.index("device.name", guard))

    def test_google_maven_is_first_for_android_gradle_plugin_resolution(self):
        settings = (ROOT / "settings.gradle.kts").read_text(encoding="utf-8")
        self.assertLess(settings.index("google()"), settings.index("gradlePluginPortal()"))
        self.assertLess(settings.index("mavenCentral()"), settings.index("gradlePluginPortal()"))

    def test_source_and_debug_retry_plugin_resolution_with_a_finite_attempt_count(self):
        for path in (".github/workflows/android-validation.yml", ".github/workflows/android-debug-apk.yml"):
            with self.subTest(path=path):
                workflow = self.read(path)
                self.assertIn("Resolve pinned Gradle plugins with bounded retries", workflow)
                self.assertIn("for attempt in 1 2 3", workflow)
                self.assertIn("./gradlew --no-daemon --stacktrace help", workflow)
                self.assertIn("sleep $((attempt * 15))", workflow)
                self.assertIn("after three attempts", workflow)

    def test_android_source_gate_runs_jvm_and_compose_instrumentation(self):
        workflow = self.read(".github/workflows/android-validation.yml")
        for required in ("lint testDebugUnitTest assembleDebug", "connectedDebugAndroidTest",
                         "rev-parse --show-object-format", "timeout --signal=TERM --kill-after=10s 300s adb wait-for-device"):
            self.assertIn(required, workflow)

    def test_androidx_compile_sdk_matches_aar_requirements_and_debug_installs_it(self):
        build = (ROOT / "app/build.gradle.kts").read_text(encoding="utf-8")
        source = self.read(".github/workflows/android-validation.yml")
        debug = self.read(".github/workflows/android-debug-apk.yml")
        self.assertIn("compileSdk = 37", build)
        self.assertIn("compileSdkMinor = 2", build)
        self.assertIn("targetSdk = 35", build)
        self.assertIn('"platforms;android-37.2" "build-tools;36.0.0"', source)
        self.assertIn('"platforms;android-37.2" "build-tools;36.0.0"', debug)
        self.assertNotIn("compileSdk = 36", build)

    def test_compose_ui_tooling_uses_an_explicit_dependency_alias(self):
        catalog = (ROOT / "gradle/libs.versions.toml").read_text(encoding="utf-8")
        build = (ROOT / "app/build.gradle.kts").read_text(encoding="utf-8")
        self.assertIn('compose-ui-tooling = { module = "androidx.compose.ui:ui-tooling" }', catalog)
        self.assertIn("debugImplementation(libs.compose.ui.tooling)", build)
        self.assertNotIn("debugImplementation(libs.androidx.compose.ui.tooling)", build)

    def test_emulator_startup_and_diagnostics_are_bounded_and_cleaned(self):
        workflow = self.read(".github/workflows/android-validation.yml")
        self.assertIn("timeout --signal=TERM --kill-after=10s 300s adb wait-for-device", workflow)
        self.assertIn("boot_deadline=$((SECONDS + 300))", workflow)
        self.assertIn("timeout 10s adb devices -l", workflow)
        self.assertIn("timeout 20s adb logcat -d -t 2500", workflow)
        self.assertIn("Stop emulator and ADB", workflow)
        self.assertIn("if: always()", workflow)
        self.assertLess(workflow.index("connectedDebugAndroidTest"), workflow.index("Stop emulator and ADB"))

    def test_debug_workflow_filters_exact_sha_and_artifact_names_with_tsv(self):
        workflow = self.read(".github/workflows/android-debug-apk.yml")
        checkpoint = self.read("brain/operations/CHAT_TRANSFER.md")
        self.assertIn('[.head_sha, .head_branch, .event, .id] | @tsv', workflow)
        self.assertIn('[.name, .id] | @tsv', workflow)
        self.assertIn("awk -F", workflow)
        self.assertIn('-v source_sha="$SOURCE_SHA"', workflow)
        self.assertIn('-v artifact_name="$NAME"', workflow)
        self.assertIn('$1 == source_sha && $2 == "main" && $3 == "push"', workflow)
        self.assertIn('$1 == artifact_name { print $2; exit }', workflow)
        self.assertNotIn("--arg sha", workflow)
        self.assertNotIn("--arg name", workflow)

    def test_debug_ready_gate_refreshes_origin_main_during_bounded_polling(self):
        workflow = self.read(".github/workflows/android-debug-apk.yml")
        poll = workflow.index("for attempt in $(seq 1 30)")
        fetch = workflow.index("git fetch --no-tags origin main", poll)
        read_checkpoint = workflow.index('["git", "show", "origin/main:brain/operations/CHAT_TRANSFER.md"]', fetch)
        self.assertLess(poll, fetch)
        self.assertLess(fetch, read_checkpoint)
        self.assertIn("subprocess.check_output(", workflow)
        self.assertIn("sleep 30", workflow)

    def test_debug_build_requires_successful_exact_source_and_documentation(self):
        workflow = self.read(".github/workflows/android-debug-apk.yml")
        for required in ("workflow_run:", "Android Source Validation", "READY_FOR_BUILD_COMMAND",
                         "Exact source SHA", "Exact source tree SHA",
                         "Documentation Validation run/job/result", "cmp", "com.horizontalzzz.jexfyz.debug"):
            self.assertIn(required, workflow)
        self.assertNotIn("bundleRelease", workflow)
        self.assertNotIn("signingConfigs", workflow)


    def test_stable_androidx_pins_match_the_supported_toolchain(self):
        catalog = self.read("gradle/libs.versions.toml")
        wrapper = self.read("gradle/wrapper/gradle-wrapper.properties")
        for expected in (
            'coreKtx = "1.20.0"',
            'activityCompose = "1.13.1"',
            'lifecycle = "2.11.1"',
            'coroutines = "1.11.0"',
            'agp = "9.4.1"',
            'kotlin = "2.5.0"',
            'composeBom = "2026.12.00"',
        ):
            with self.subTest(expected=expected):
                self.assertIn(expected, catalog)
        self.assertIn("gradle-9.8.1-bin.zip", wrapper)
        self.assertIn(
            "distributionSha256Sum=dce76f55f8e251a3a1f130eb120f30b3d271de2b76c9b0729d316b5a1b6dc01f",
            wrapper,
        )

    def test_debug_ready_gate_targets_the_new_dependency_refresh_task(self):
        workflow = self.read(".github/workflows/android-debug-apk.yml")
        checkpoint = self.read("brain/operations/CHAT_TRANSFER.md")
        self.assertIn(
            'marker = "### BUILD_APP_TASK — JE-COOLER-X-ANDROID-DEBUG-004"',
            workflow,
        )
        self.assertNotIn("JE-COOLER-X-ANDROID-DEBUG-001", workflow)
        self.assertIn(
            "### BUILD_APP_TASK — JE-COOLER-X-ANDROID-DEBUG-004",
            checkpoint,
        )
        self.assertIn(
            "Status: BLOCKED — AWAITING SAME-SHA DOCUMENTATION AND ANDROID SOURCE VALIDATION.",
            checkpoint,
        )
        self.assertIn("WRITE_SCOPE: NONE", checkpoint)
        doc_job_lookup = next(line for line in workflow.splitlines() if line.strip().startswith("DOC_JOB="))
        self.assertIn('select(.name == "validate" and .conclusion == "success")', doc_job_lookup)
        self.assertIn(".id][0] // empty", doc_job_lookup)
        self.assertNotIn("| head -n1", doc_job_lookup)


if __name__ == "__main__":
    unittest.main()
