from pathlib import Path
import unittest
from scripts.check_repository_layout import missing_paths


class RepositoryLayoutTests(unittest.TestCase):
    def test_required_source_policy_docs_and_tests_exist(self):
        self.assertEqual([], missing_paths())

    def test_repository_agent_prompt_and_state_are_required(self):
        required = set(__import__("scripts.check_repository_layout", fromlist=["REQUIRED"]).REQUIRED)
        self.assertIn("brain/operations/AI_AGENT_MASTER_PROMPT.md", required)
        self.assertIn("brain/operations/AI_AGENT_SESSION_STATE.md", required)

    def test_retained_reducer_and_ack_waiter_are_present(self):
        root = Path(__file__).resolve().parents[2]
        self.assertTrue((root / "app/src/main/kotlin/com/horizontalzzz/jexfyz/domain/DeviceStateReducer.kt").is_file())
        self.assertTrue((root / "app/src/main/kotlin/com/horizontalzzz/jexfyz/domain/protocol/P1AckWaiters.kt").is_file())


if __name__ == "__main__":
    unittest.main()
