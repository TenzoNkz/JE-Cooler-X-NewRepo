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
    "app/lib/app_root.dart",
    "app/lib/app_security.dart",
    "app/lib/jex_design_tokens.dart",
    "app/lib/dashboard_home_tab.dart",
    "app/lib/p1_ack_waiters.dart",
    "app/lib/p1_command_contract.dart",
    "app/lib/usage_statistics.dart",
    "app/android/app/src/main/AndroidManifest.xml",
    "app/android/app/src/main/kotlin/com/horizontalzzz/jexfyz/MainActivity.kt",
    "app/test/widget_test.dart",
    "app/test/p1_ack_waiters_test.dart",
    "app/test/p1_command_contract_test.dart",
    "app/test/jex_design_tokens_test.dart",
    "app/test/localization_contract_test.dart",
)

REQUIRED_DIRS = (
    ".agents/skills",
    ".github/skills",
    "brain/integration",
    "brain/registries",
    "docs/architecture",
    "docs/decisions",
    "docs/design",
    "docs/engineering",
    "docs/glossary",
    "docs/interfaces",
    "docs/legal",
    "docs/product",
    "docs/records",
    "docs/requirements",
    "docs/research",
    "docs/safety",
    "docs/templates",
    "docs/validation",
    "evidence/app",
    "evidence/firmware",
    "evidence/hardware",
    "evidence/repository",
    "firmware/sketches",
    "hardware/components",
    "hardware/datasheets",
    "hardware/interfaces",
    "hardware/pinout",
    "hardware/power",
    "hardware/thermal",
    "hardware/hydraulic",
    "tests/app",
    "tests/firmware",
    "tests/integration",
    "tests/repository",
)

REQUIRED_CANONICAL_FILES = (
    "brain/operations/SYNC_PROTOCOL.md",
    "brain/memory/CHANGELOG.md",
    "brain/maps/REPOSITORY_GUIDE.md",
    "brain/maps/REPOSITORY_LAYOUT_PROFILE.md",
    "brain/maps/REPOSITORY_UPGRADE_PLAN.md",
    "brain/integration/PARENT_BRAIN.md",
    "docs/records/LEGACY_REFERENCE_SET.md",
    "firmware/README.md",
    "firmware/sketches/JEXFYZ-V7.3/JEXFYZ-V7.3.ino",
)

def missing_canonical_paths(root: Path = ROOT) -> list[str]:
    missing = [path for path in REQUIRED_DIRS if not (root / path).is_dir()]
    missing += [path for path in REQUIRED_CANONICAL_FILES if not (root / path).is_file()]
    return missing

def missing_paths(root: Path = ROOT) -> list[str]:
    return [path for path in REQUIRED if not (root / path).is_file()]

def main() -> int:
    missing = missing_paths()
    canonical = missing_canonical_paths()
    if missing or canonical:
        print("Missing required repository paths:")
        for path in missing + canonical:
            print(f"- {path}")
        return 1
    print(
        f"Repository layout PASS ({len(REQUIRED)} required files, "
        f"{len(REQUIRED_DIRS)} canonical directories, "
        f"{len(REQUIRED_CANONICAL_FILES)} canonical files)"
    )
    return 0

if __name__ == "__main__":
    sys.exit(main())
