import unittest
from scripts.check_repository_inventory import forbidden_paths


class RepositoryInventoryTests(unittest.TestCase):
    def test_production_artifacts_and_secrets_are_rejected(self):
        failures = forbidden_paths(["app/build/outputs/app.apk", "keys/release.jks", "app/key.properties"])
        self.assertEqual(["app/build/outputs/app.apk", "app/key.properties", "keys/release.jks"], failures)

    def test_gradle_wrapper_jar_is_the_only_jar_exception(self):
        self.assertEqual([], forbidden_paths(["gradle/wrapper/gradle-wrapper.jar"]))
        self.assertEqual(["app/libs/vendor.jar"], forbidden_paths(["app/libs/vendor.jar"]))

    def test_generated_build_directories_are_rejected(self):
        self.assertEqual(["app/build/generated/manifest.xml"], forbidden_paths(["app/build/generated/manifest.xml"]))


if __name__ == "__main__":
    unittest.main()
