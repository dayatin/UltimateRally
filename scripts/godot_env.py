#!/usr/bin/env python3
"""Locate the verified Godot 4.7.2 console executable."""

from __future__ import annotations

import os
import shutil
from pathlib import Path

DEFAULT_WINDOWS_GODOT = Path(
    r"C:\Users\dayan\AppData\Local\Programs\Godot\4.7.2-stable\Godot_v4.7.2-stable_win64_console.exe"
)


def find_godot_console() -> Path:
    env_bin = os.environ.get("GODOT_BIN")
    if env_bin:
        p = Path(env_bin)
        if p.exists():
            return p
    if DEFAULT_WINDOWS_GODOT.exists():
        return DEFAULT_WINDOWS_GODOT
    for name in ("godot4", "godot", "Godot_v4.7.2-stable_win64_console.exe"):
        found = shutil.which(name)
        if found:
            return Path(found)
    raise FileNotFoundError(
        "Godot 4.7.2 console executable not found. Set GODOT_BIN or install at default path."
    )
