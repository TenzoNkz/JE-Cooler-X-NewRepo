from pathlib import Path
import unittest

ROOT = Path(__file__).resolve().parents[2]
STANDARD = "https://github.com/TenzoNkz/Brain-Memory/blob/b5aa9cf2408fe07f9c8557e818c8761a66bf2b2b/brain/operations/MASTER_PROMPT_STANDARD.md"


class ParentAdoptionTests(unittest.TestCase):
    def test_parent_policy_and_master_standard_are_linked(self):
        agents = (ROOT / "AGENTS.md").read_text(encoding="utf-8")
        policy = (ROOT / "brain/policy/MASTER_POLICY.md").read_text(encoding="utf-8")
        self.assertIn(STANDARD, agents)
        self.assertIn(STANDARD, policy)
        for relative in ("brain/policy/OPERATING_MODEL.md", "brain/policy/CHAT_RULES.md",
                         "brain/maps/REPOSITORY_LOAD_MANIFEST.md", "brain/operations/CHAT_TRANSFER_PROMPTS.md"):
            self.assertTrue((ROOT / relative).is_file(), relative)

    def test_three_role_starters_are_exact_and_independent(self):
        starters = (ROOT / "brain/operations/CHAT_TRANSFER_PROMPTS.md").read_text(encoding="utf-8")
        self.assertEqual(starters.count("~~~text"), 3)
        self.assertNotIn("Perbaiki!", starters)
        for role in ("Diskusi!", "Eksekusi Code Full!", "Eksekusi Build App!"):
            self.assertIn(f"~~~text\n{role}\n~~~", starters)

    def test_official_app_authorization_remains_fail_closed(self):
        bridge = (ROOT / "app/lib/app_security.dart").read_text(encoding="utf-8")
        # The Dart bridge must fail closed when the native check throws or returns null.
        self.assertIn("return false;", bridge)
        self.assertIn("final result = await securityChannel.invokeMethod<bool>('isOfficialBuild');", bridge)
        self.assertIn("return result == true;", bridge)
        activity = (
            ROOT / "app/android/app/src/main/kotlin/com/horizontalzzz/jexfyz/MainActivity.kt"
        ).read_text(encoding="utf-8")
        self.assertIn('"isOfficialBuild" -> result.success(isOfficialBuild())', activity)

    def test_legacy_repository_is_documented_as_read_only(self):
        agents = (ROOT / "AGENTS.md").read_text(encoding="utf-8")
        archive = (ROOT / "archive/import-request.md").read_text(encoding="utf-8")
        self.assertIn("TenzoNkz/JEXFYZ-App", agents)
        self.assertIn("read-only", agents.lower())
        self.assertIn("NOT REQUESTED", archive)
        self.assertIn("No history import", archive)


    def test_repository_scoped_agent_is_local_and_does_not_replace_chatgpt_roles(self):
        prompt = (ROOT / "brain/operations/AI_AGENT_MASTER_PROMPT.md").read_text(encoding="utf-8")
        state = (ROOT / "brain/operations/AI_AGENT_SESSION_STATE.md").read_text(encoding="utf-8")
        starters = (ROOT / "brain/operations/CHAT_TRANSFER_PROMPTS.md").read_text(encoding="utf-8")
        self.assertIn("TenzoNkz/JE-Cooler-X-NewRepo", prompt)
        self.assertIn("NOT IMPLEMENTED", prompt)
        self.assertIn("CHAT_CREATED | false", state)
        self.assertIn("PROMPT_COUNTER | 0", state)
        self.assertIn("ACTIVE_MODE | NONE", state)
        self.assertEqual(3, starters.count("~~~text"))
    def test_dec_brain_032_role_specific_prompt_budgets(self):
        agents = (ROOT / "AGENTS.md").read_text(encoding="utf-8")
        policy = (ROOT / "brain/policy/MASTER_POLICY.md").read_text(encoding="utf-8")
        operating = (ROOT / "brain/policy/OPERATING_MODEL.md").read_text(encoding="utf-8")
        rules = (ROOT / "brain/policy/CHAT_RULES.md").read_text(encoding="utf-8")
        starters = (ROOT / "brain/operations/CHAT_TRANSFER_PROMPTS.md").read_text(encoding="utf-8")
        status = (ROOT / "brain/operations/00_WORK_STATUS.md").read_text(encoding="utf-8")
        agent_prompt = (ROOT / "brain/operations/AI_AGENT_MASTER_PROMPT.md").read_text(encoding="utf-8")

        for path, text in (
            ("AGENTS.md", agents),
            ("brain/policy/MASTER_POLICY.md", policy),
            ("brain/policy/OPERATING_MODEL.md", operating),
            ("brain/policy/CHAT_RULES.md", rules),
            ("brain/operations/CHAT_TRANSFER_PROMPTS.md", starters),
            ("brain/operations/00_WORK_STATUS.md", status),
            ("brain/operations/AI_AGENT_MASTER_PROMPT.md", agent_prompt),
        ):
            with self.subTest(path=path):
                self.assertIn("DEC-BRAIN-032", text)

        self.assertIn("`Diskusi!` 10", policy)
        self.assertIn("`Eksekusi Code Full!` 5", policy)
        self.assertIn("`Eksekusi Build App!` 5", policy)
        self.assertIn("| `Eksekusi Code Full!` | 5 |", rules)
        self.assertIn("| `Eksekusi Build App!` | 5 |", rules)
        self.assertIn("4 WARNING / complete handoff", rules)
        self.assertIn("5 LIMIT REACHED / close", rules)
        self.assertIn("PROMPT n/5", rules)

        # Bare role starters stay unchanged.
        self.assertEqual(3, starters.count("~~~text"))
        for role in ("Diskusi!", "Eksekusi Code Full!", "Eksekusi Build App!"):
            self.assertIn(f"~~~text\n{role}\n~~~", starters)

        self.assertIn("No fixed 10-message Agent cap applies", agent_prompt)
        self.assertIn("NOT IMPLEMENTED", policy)
        self.assertIn("NOT IMPLEMENTED", status)


if __name__ == "__main__":
    unittest.main()
