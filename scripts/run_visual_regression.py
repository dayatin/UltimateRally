#!/usr/bin/env python3
"""Run deterministic GPU visual regression capture on local host."""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import Path

from godot_env import find_godot_console

ROOT = Path(__file__).resolve().parent.parent
GAME_DIR = ROOT / "game"


def main() -> int:
    godot = find_godot_console()
    cmd = [
        str(godot),
        "--path",
        str(GAME_DIR),
        "--rendering-driver",
        "opengl3",
        "--windowed",
        "--resolution",
        "1280x720",
        "--script",
        "res://tests/visual_regression_capture.gd",
    ]
    res = subprocess.run(cmd, capture_output=True, text=True, timeout=60)
    if res.returncode != 0:
        print(res.stdout)
        print(res.stderr, file=sys.stderr)
        return res.returncode

    stats = None
    for line in res.stdout.splitlines():
        if line.startswith("VISUAL_JSON:"):
            stats = json.loads(line.split("VISUAL_JSON:", 1)[1])
            break
    if stats is None:
        print("ERROR: VISUAL_JSON not found in output.", file=sys.stderr)
        return 1

    day = stats["day"]
    dusk = stats["dusk"]
    print(json.dumps(stats, indent=2))

    if day["width"] <= day["height"] or dusk["width"] <= dusk["height"]:
        print("ERROR: Captured frame is not landscape!", file=sys.stderr)
        return 1
    if day["luma_range"] < 0.05 or dusk["luma_range"] < 0.05:
        print("ERROR: Captured frame appears blank/uniform!", file=sys.stderr)
        return 1
    if dusk["mean_luma"] >= day["mean_luma"]:
        print("ERROR: Dusk Heavy Rain frame was not darker than Day Clear!", file=sys.stderr)
        return 1

    print("OK: Deterministic GPU visual regression baselines captured and validated (Day Clear + Dusk Rain).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
