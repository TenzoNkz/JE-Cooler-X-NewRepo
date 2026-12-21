#!/usr/bin/env python3
from pathlib import Path
import subprocess
import sys

ROOT = Path(__file__).resolve().parents[1]
FORBIDDEN_SUFFIXES = (".apk", ".aab", ".aar", ".jar", ".so", ".jks", ".keystore", ".p12", ".pfx", ".pem", ".key", ".crt", ".cer")
WRAPPER_JAR = "gradle/wrapper/gradle-wrapper.jar"

def tracked_paths(root: Path = ROOT) -> list[str]:
    result = subprocess.run(
        ["git", "ls-files", "-z"],
        cwd=root,
        check=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )
    return [item.decode("utf-8") for item in result.stdout.split(b"\0") if item]

def forbidden_paths(paths: list[str]) -> list[str]:
    failures = []
    for path in paths:
        lowered = path.lower()
        name = lowered.rsplit("/", 1)[-1]
        if path != WRAPPER_JAR and lowered.endswith(FORBIDDEN_SUFFIXES):
            failures.append(path)
        if name in {"google-services.json", "key.properties", ".env", ".env.production"}:
            failures.append(path)
        if any(part in {"build", ".gradle", ".idea"} for part in path.split("/")):
            failures.append(path)
    return sorted(set(failures))

def main() -> int:
    paths = tracked_paths()
    failures = forbidden_paths(paths)
    if failures:
        print("Forbidden build artifacts, signing material, credentials or generated directories:")
        for path in failures:
            print(f"- {path}")
        return 1
    print(f"Repository inventory PASS ({len(paths)} tracked files; no forbidden artifacts)")
    return 0

if __name__ == "__main__":
    sys.exit(main())
