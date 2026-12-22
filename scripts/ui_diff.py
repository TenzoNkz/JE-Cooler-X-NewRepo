#!/usr/bin/env python3
"""Compare two rendered UI images and report how much actually changed.

Usage:
    python3 scripts/ui_diff.py before.png after.png [--threshold 0.12] [--out diff.png]

Prints the differing-pixel count and percentage, and writes a diff image. Exit
code 1 when the difference exceeds ``--fail-over`` so a caller can gate on it.
This exists so a UI change is reported as a measured delta instead of an
adjective: "it looks better" is not evidence.
"""

from __future__ import annotations

import argparse
import pathlib
import sys

from PIL import Image
from pixelmatch.contrib.PIL import pixelmatch


def load(path: pathlib.Path) -> Image.Image:
    if not path.exists():
        raise SystemExit(f"missing image: {path}")
    # pixelmatch needs both frames in the same mode and size.
    return Image.open(path).convert("RGBA")


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("before", type=pathlib.Path)
    parser.add_argument("after", type=pathlib.Path)
    parser.add_argument(
        "--threshold",
        type=float,
        default=0.12,
        help="per-pixel colour tolerance, 0..1 (default 0.12)",
    )
    parser.add_argument("--out", type=pathlib.Path, help="write a diff image here")
    parser.add_argument(
        "--fail-over",
        type=float,
        default=100.0,
        help="exit 1 when the differing percentage exceeds this value",
    )
    args = parser.parse_args(argv)

    before, after = load(args.before), load(args.after)
    if before.size != after.size:
        raise SystemExit(
            f"size mismatch: {before.size} vs {after.size}; render both at the same size"
        )

    diff = Image.new("RGBA", before.size)
    differing = pixelmatch(
        before, after, diff, threshold=args.threshold, includeAA=False
    )
    total = before.size[0] * before.size[1]
    percent = 100.0 * differing / total

    if args.out:
        args.out.parent.mkdir(parents=True, exist_ok=True)
        diff.save(args.out)

    print(f"{args.before} -> {args.after}")
    print(f"size: {before.size[0]}x{before.size[1]} ({total} px)")
    print(f"differing: {differing} px ({percent:.2f}%)")
    if args.out:
        print(f"diff image: {args.out}")

    return 1 if percent > args.fail_over else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
