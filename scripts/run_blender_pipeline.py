#!/usr/bin/env python3
"""Run a Blender generator script in Podman and immediately validate exported GLBs.

Usage:
  python scripts/run_blender_pipeline.py tools/blender/build_buildings.py game/assets/models/buildings
"""

from __future__ import annotations

import glob
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
BLENDER_IMAGE = "localhost/ultimaterally-blender:latest"


def main() -> int:
    if len(sys.argv) < 3:
        print("Usage: python scripts/run_blender_pipeline.py <script_rel_path> <models_dir_rel_path>")
        return 2

    script_rel = sys.argv[1].replace("\\", "/")
    models_rel = sys.argv[2]

    cmd = [
        "podman",
        "run",
        "--rm",
        "-v",
        f"{ROOT}:/workspace",
        BLENDER_IMAGE,
        "-b",
        "-P",
        f"/workspace/{script_rel}",
    ]
    print(f"Running Blender generator: {' '.join(cmd)}")
    res = subprocess.run(cmd, cwd=ROOT)
    if res.returncode != 0:
        return res.returncode

    glbs = sorted(glob.glob(str(ROOT / models_rel / "**" / "*.glb"), recursive=True))
    if not glbs:
        print(f"No .glb files found under {models_rel}")
        return 1

    val_cmd = [sys.executable, str(ROOT / "scripts" / "validate_glb.py"), "--check-ground", *glbs]
    print(f"Validating {len(glbs)} GLB asset(s)...")
    return subprocess.run(val_cmd, cwd=ROOT).returncode


if __name__ == "__main__":
    raise SystemExit(main())
