#!/usr/bin/env python3
"""Render a design mock at an exact dp size so it can be compared with a golden.

    python3 docs/design/mocks/render.py home_direction_c.html --width 360 --height 800

The mock is authored in dp at the 360 dp design canvas; rendering at
``--scale 3`` produces the same pixel size as a 3x golden, which is what makes
``scripts/ui_diff.py`` able to compare mock and app frame directly.
"""

from __future__ import annotations

import argparse
import pathlib
import subprocess
import sys

CHROMIUM_CANDIDATES = ("chromium", "chromium-browser", "google-chrome")


def find_chromium() -> str:
    for name in CHROMIUM_CANDIDATES:
        from shutil import which

        found = which(name)
        if found:
            return found
    raise SystemExit("no chromium binary found; install chromium or pass --chromium")


def main(argv: list[str]) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mock", type=pathlib.Path, help="HTML mock in this directory")
    parser.add_argument("--width", type=int, default=360, help="design width in dp")
    parser.add_argument("--height", type=int, default=800, help="design height in dp")
    parser.add_argument("--scale", type=float, default=3.0, help="device pixel ratio")
    parser.add_argument("--out", type=pathlib.Path, help="output PNG path")
    parser.add_argument("--chromium", help="explicit chromium binary")
    args = parser.parse_args(argv)

    source = args.mock if args.mock.is_absolute() else (pathlib.Path(__file__).parent / args.mock)
    if not source.exists():
        raise SystemExit(f"missing mock: {source}")

    out = args.out or source.with_suffix(".png")
    width = int(args.width * args.scale)
    height = int(args.height * args.scale)

    subprocess.run(
        [
            args.chromium or find_chromium(),
            "--headless",
            "--disable-gpu",
            # Container images usually ship without a usable sandbox; this only
            # renders a local, trusted HTML file.
            "--no-sandbox",
            "--hide-scrollbars",
            "--force-device-scale-factor=1",
            f"--window-size={width},{height}",
            f"--screenshot={out}",
            source.as_uri(),
        ],
        check=True,
    )
    print(f"rendered {source.name} at {args.width}x{args.height} dp -> {out} ({width}x{height} px)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
