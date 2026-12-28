#!/usr/bin/env python3
"""Run the Godot headless automated test suite."""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

from godot_env import find_godot_console

ROOT = Path(__file__).resolve().parent.parent
GAME_DIR = ROOT / "game"


def main() -> int:
    godot = find_godot_console()
    # Warm class_name cache / import metadata headless first
    import_cmd = [str(godot), "--headless", "--path", str(GAME_DIR), "--import"]
    imp = subprocess.run(import_cmd, capture_output=True, text=True)
    if imp.returncode != 0:
        print(imp.stdout)
        print(imp.stderr, file=sys.stderr)
        return imp.returncode

    cmd = [
        str(godot),
        "--headless",
        "--path",
        str(GAME_DIR),
        "--script",
        "res://tests/test_runner.gd",
    ]
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.stdout:
        print(res.stdout.rstrip())
    if res.stderr:
        print(res.stderr.rstrip(), file=sys.stderr)
    return res.returncode


if __name__ == "__main__":
    raise SystemExit(main())
