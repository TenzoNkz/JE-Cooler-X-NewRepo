#!/usr/bin/env python3
from pathlib import Path
import re
import sys
from urllib.parse import unquote, urlsplit

ROOT = Path(__file__).resolve().parents[1]
LINK_RE = re.compile(r"(?<!!)\[[^\]]+\]\(([^)]+)\)")
HEADING_RE = re.compile(r"^#{1,6}\s+(.+?)\s*#*\s*$")

def heading_anchor(value: str) -> str:
    value = re.sub(r"\[[^\]]+\]\(([^)]+)\)", r"\1", value)
    value = re.sub(r"[\x60*_~]", "", value)
    value = re.sub(r"[^\w\- ]", "", value.lower(), flags=re.UNICODE)
    return re.sub(r"\s+", "-", value.strip())

def anchors_for(path: Path) -> set[str]:
    anchors = set()
    counts: dict[str, int] = {}
    try:
        lines = path.read_text(encoding="utf-8").splitlines()
    except (OSError, UnicodeError):
        return anchors
    for line in lines:
        match = HEADING_RE.match(line)
        if not match:
            continue
        base = heading_anchor(match.group(1))
        count = counts.get(base, 0)
        counts[base] = count + 1
        anchors.add(base if count == 0 else f"{base}-{count}")
    return anchors

def broken_links(markdown: Path, root: Path = ROOT) -> list[str]:
    failures = []
    try:
        text = markdown.read_text(encoding="utf-8")
    except (OSError, UnicodeError) as error:
        return [f"{markdown}: {error}"]
    for target in LINK_RE.findall(text):
        target = target.strip().split(maxsplit=1)[0].strip("<>")
        parsed = urlsplit(target)
        if parsed.scheme or parsed.netloc or target.startswith("//"):
            continue
        path_part = unquote(parsed.path)
        fragment = unquote(parsed.fragment)
        target_path = (root / path_part.lstrip("/")) if path_part.startswith("/") else (markdown.parent / path_part)
        target_path = target_path.resolve()
        if path_part and not target_path.is_file():
            failures.append(f"{markdown.relative_to(root)}: missing link target {target}")
            continue
        if fragment:
            document = target_path if path_part else markdown
            if fragment not in anchors_for(document):
                failures.append(f"{markdown.relative_to(root)}: missing fragment #{fragment} in {target}")
    return failures

def main() -> int:
    markdown_files = sorted(path for path in ROOT.rglob("*.md") if ".git" not in path.parts)
    failures = [error for path in markdown_files for error in broken_links(path)]
    if failures:
        print("\n".join(failures))
        return 1
    print(f"Markdown links PASS ({len(markdown_files)} files)")
    return 0

if __name__ == "__main__":
    sys.exit(main())
