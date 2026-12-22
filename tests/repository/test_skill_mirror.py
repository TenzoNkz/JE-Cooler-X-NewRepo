from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[2]
CANONICAL = ROOT / ".agents/skills"
MIRROR = ROOT / ".github/skills"


def relative_files(base: Path) -> set[str]:
    return {str(p.relative_to(base)) for p in base.rglob("*") if p.is_file()}


class SkillMirrorTests(unittest.TestCase):
    def test_both_skill_trees_exist(self):
        self.assertTrue(CANONICAL.is_dir())
        self.assertTrue(MIRROR.is_dir())

    def test_mirror_contains_the_same_files(self):
        self.assertEqual(relative_files(CANONICAL), relative_files(MIRROR))

    def test_mirror_is_byte_identical(self):
        for name in sorted(relative_files(CANONICAL)):
            self.assertEqual(
                (CANONICAL / name).read_bytes(),
                (MIRROR / name).read_bytes(),
                msg=f"skill mirror differs at {name}",
            )

    def test_every_skill_declares_frontmatter(self):
        skills = [p for p in CANONICAL.glob("*/SKILL.md")]
        self.assertGreater(len(skills), 0)
        for path in skills:
            text = path.read_text()
            self.assertTrue(text.startswith("---"), msg=f"{path} has no frontmatter")
            self.assertIn("\nname:", text, msg=f"{path} has no name field")
            self.assertIn("\ndescription:", text, msg=f"{path} has no description field")


if __name__ == "__main__":
    unittest.main()
