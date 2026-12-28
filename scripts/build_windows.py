#!/usr/bin/env python3
"""Export Windows x86_64 debug build and execute headless smoke launch verification."""

from __future__ import annotations

import subprocess
import sys
from pathlib import Path

from godot_env import find_godot_console

ROOT = Path(__file__).resolve().parent.parent
GAME_DIR = ROOT / "game"
BUILD_DIR = ROOT / "builds" / "windows"
EXE_PATH = BUILD_DIR / "UltimateRally.exe"
CONSOLE_EXE_PATH = BUILD_DIR / "UltimateRally.console.exe"


def main() -> int:
    godot = find_godot_console()
    BUILD_DIR.mkdir(parents=True, exist_ok=True)

    print(f"Exporting Windows Desktop x86_64 via {godot.name} ...")
    export_cmd = [
        str(godot),
        "--headless",
        "--path",
        str(GAME_DIR),
        "--export-debug",
        "Windows Desktop",
        str(EXE_PATH),
    ]
    exp = subprocess.run(export_cmd, capture_output=True, text=True)
    if exp.stdout:
        print(exp.stdout.rstrip())
    if exp.stderr:
        print(exp.stderr.rstrip(), file=sys.stderr)
    if exp.returncode != 0 or not EXE_PATH.exists():
        print("ERROR: Windows export failed.", file=sys.stderr)
        return exp.returncode or 1

    runner = CONSOLE_EXE_PATH if CONSOLE_EXE_PATH.exists() else EXE_PATH
    print(f"Running smoke test on {runner.name} ...")
    smoke = subprocess.run(
        [str(runner), "--headless", "--", "--smoke-test"],
        capture_output=True,
        text=True,
        timeout=30,
    )
    if smoke.stdout:
        print(smoke.stdout.rstrip())
    if smoke.stderr:
        print(smoke.stderr.rstrip(), file=sys.stderr)
    if smoke.returncode != 0 or "BOOT_OK" not in smoke.stdout:
        print("ERROR: Exported Windows binary smoke test failed.", file=sys.stderr)
        return smoke.returncode or 1

    print(f"OK: Windows x86_64 export and smoke launch verified ({EXE_PATH}).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
