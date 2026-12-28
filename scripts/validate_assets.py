#!/usr/bin/env python3
"""Validate all third-party assets under game/assets/ against game/assets/LICENSES.json."""

from __future__ import annotations

import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ASSETS_DIR = ROOT / "game" / "assets"
MANIFEST_PATH = ASSETS_DIR / "LICENSES.json"

TRACKED_EXTENSIONS = {
    ".glb", ".gltf", ".fbx", ".obj",
    ".png", ".jpg", ".jpeg", ".webp", ".exr", ".hdr", ".ktx2",
    ".ogg", ".wav", ".mp3",
    ".ttf", ".otf",
}

ALLOWED_LICENSES = {
    "CC0-1.0",
    "CC-BY-4.0",
    "MIT",
    "Apache-2.0",
    "OFL-1.1",
    "PROPRIETARY-OWNED",
}

MAX_SINGLE_ASSET_MB = 25.0


def main() -> int:
    if not MANIFEST_PATH.exists():
        print(f"ERROR: Missing {MANIFEST_PATH}", file=sys.stderr)
        return 1

    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    entries = manifest.get("assets", [])
    if not isinstance(entries, list):
        print("ERROR: 'assets' in LICENSES.json must be a list.", file=sys.stderr)
        return 1

    errors: list[str] = []
    registered_paths: set[str] = set()

    for idx, entry in enumerate(entries):
        rel = str(entry.get("path", "")).replace("\\", "/")
        lic = str(entry.get("license", ""))
        if not rel:
            errors.append(f"Entry #{idx} missing 'path'.")
            continue
        registered_paths.add(rel)
        if lic not in ALLOWED_LICENSES:
            errors.append(f"Entry '{rel}' has disallowed license '{lic}'.")
        full = ASSETS_DIR / rel
        if not full.exists():
            errors.append(f"Registered asset does not exist on disk: {rel}")

    # Check every tracked asset file on disk is registered and within size budget
    asset_count = 0
    for f in ASSETS_DIR.rglob("*"):
        if not f.is_file():
            continue
        if f.suffix.lower() not in TRACKED_EXTENSIONS:
            continue
        asset_count += 1
        rel = f.relative_to(ASSETS_DIR).as_posix()
        if rel not in registered_paths:
            errors.append(f"Untracked asset file (missing from LICENSES.json): {rel}")
        size_mb = f.stat().st_size / (1024 * 1024)
        if size_mb > MAX_SINGLE_ASSET_MB:
            errors.append(f"Asset exceeds {MAX_SINGLE_ASSET_MB} MB budget: {rel} ({size_mb:.1f} MB)")

    if errors:
        print("ASSET VALIDATION FAILED:", file=sys.stderr)
        for e in errors:
            print(f"  - {e}", file=sys.stderr)
        return 1

    print(f"OK: Validated {asset_count} asset files and {len(entries)} manifest entries in {MANIFEST_PATH}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
