#!/usr/bin/env python3
from pathlib import Path
import sys

ROOT = Path(__file__).resolve().parents[1]
REQUIRED = (
    "AGENTS.md",
    "README.md",
    ".github/workflows/documentation-validation.yml",
    ".github/workflows/android-validation.yml",
    ".github/workflows/android-debug-apk.yml",
    ".github/workflows/release.yml",
    "docs/validation/RELEASE_CHECKLIST.md",
    "docs/product/APP_SPECIFICATION.md",
    "docs/architecture/APP_ARCHITECTURE.md",
    "docs/validation/APP_VALIDATION_PLAN.md",
    "brain/policy/MASTER_POLICY.md",
    "brain/policy/OPERATING_MODEL.md",
    "brain/policy/CHAT_RULES.md",
    "brain/maps/REPOSITORY_LOAD_MANIFEST.md",
    "brain/operations/CHAT_TRANSFER_PROMPTS.md",
    "brain/operations/AI_AGENT_MASTER_PROMPT.md",
    "brain/operations/AI_AGENT_SESSION_STATE.md",
    "brain/memory/MEMORY_INDEX.md",
    "scripts/check_repository_inventory.py",
    "scripts/check_markdown_links.py",
    "tests/repository/test_brain_master_prompt_adoption.py",
    "tests/repository/test_android_workflows.py",
    "tests/repository/test_repository_inventory.py",
    "tests/repository/test_markdown_links.py",
    "app/pubspec.yaml",
    "app/pubspec.lock",
    "app/analysis_options.yaml",
    "app/lib/main.dart",
    "app/lib/domain/device_state_reducer.dart",
    "app/lib/domain/protocol/p1_ack_waiters.dart",
    "app/lib/data/ble/je_ble_repository.dart",
    "app/lib/ui/dashboard_shell.dart",
    "app/android/app/src/main/AndroidManifest.xml",
    "app/test/domain/protocol_test.dart",
    "app/test/domain/reducer_test.dart",
    "app/test/data/storage_test.dart",
    "app/test/ui/dashboard_test.dart",
)

def missing_paths(root: Path = ROOT) -> list[str]:
    return [path for path in REQUIRED if not (root / path).is_file()]

def main() -> int:
    missing = missing_paths()
    if missing:
        print("Missing required repository paths:")
        for path in missing:
            print(f"- {path}")
        return 1
    print(f"Repository layout PASS ({len(REQUIRED)} required files)")
    return 0

if __name__ == "__main__":
    sys.exit(main())
