from pathlib import Path
import tempfile
import unittest
from scripts.check_markdown_links import anchors_for, broken_links, heading_anchor


class MarkdownLinkTests(unittest.TestCase):
    def test_heading_anchor_is_github_compatible(self):
        self.assertEqual("native-android-app", heading_anchor("Native Android App"))

    def test_missing_local_file_and_fragment_are_reported(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            page = root / "README.md"
            page.write_text("# Home\n\n[missing](docs/missing.md)\n[bad fragment](#no-such-section)\n", encoding="utf-8")
            failures = broken_links(page, root)
            self.assertEqual(2, len(failures))

    def test_existing_file_and_fragment_pass(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            (root / "docs").mkdir()
            target = root / "docs" / "guide.md"
            target.write_text("# Overview\n", encoding="utf-8")
            page = root / "README.md"
            page.write_text("[guide](docs/guide.md#overview)\n", encoding="utf-8")
            self.assertEqual([], broken_links(page, root))
            self.assertIn("overview", anchors_for(target))


if __name__ == "__main__":
    unittest.main()
