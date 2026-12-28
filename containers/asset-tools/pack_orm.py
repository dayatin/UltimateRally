#!/usr/bin/env python3
"""Pack separate Ambient Occlusion, Roughness, and Metallic maps into an ORM PNG texture."""

from __future__ import annotations

import argparse
from pathlib import Path

from PIL import Image


def main() -> int:
    parser = argparse.ArgumentParser(description="Pack AO (R), Roughness (G), Metallic (B) into ORM texture.")
    parser.add_argument("--ao", type=Path, required=True, help="Path to AO grayscale image")
    parser.add_argument("--roughness", type=Path, required=True, help="Path to Roughness grayscale image")
    parser.add_argument("--metallic", type=Path, default=None, help="Optional Metallic grayscale image (defaults to 0)")
    parser.add_argument("--max-size", type=int, default=2048, help="Max texture dimension (default 2048)")
    parser.add_argument("--out", type=Path, required=True, help="Output ORM PNG path")
    args = parser.parse_args()

    ao = Image.open(args.ao).convert("L")
    rough = Image.open(args.roughness).convert("L")
    size = (min(ao.width, args.max_size), min(ao.height, args.max_size))
    ao = ao.resize(size, Image.Resampling.LANCZOS)
    rough = rough.resize(size, Image.Resampling.LANCZOS)
    if args.metallic and args.metallic.exists():
        metal = Image.open(args.metallic).convert("L").resize(size, Image.Resampling.LANCZOS)
    else:
        metal = Image.new("L", size, 0)

    orm = Image.merge("RGB", (ao, rough, metal))
    args.out.parent.mkdir(parents=True, exist_ok=True)
    orm.save(args.out, optimize=True)
    print(f"OK: Packed ORM texture {args.out} ({size[0]}x{size[1]})")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
