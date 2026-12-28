#!/usr/bin/env python3
"""Acquire verified CC0-1.0 Poly Haven photogrammetry sand PBR maps and 3D rock/fern glTF models,
and register every file in game/assets/LICENSES.json."""

from __future__ import annotations

import io
import json
import urllib.request
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ASSETS_DIR = ROOT / "game" / "assets"
MANIFEST_PATH = ASSETS_DIR / "LICENSES.json"
UA = {"User-Agent": "UltimateRallyAssetPipeline/1.0"}


def http_get_bytes(url: str) -> bytes:
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=45) as r:
        return r.read()


def http_get_json(url: str) -> dict:
    return json.loads(http_get_bytes(url).decode("utf-8"))


def upsert_entry(entries: list[dict], entry: dict) -> None:
    rel = entry["path"]
    for i, existing in enumerate(entries):
        if existing.get("path") == rel:
            entries[i] = entry
            return
    entries.append(entry)


def fetch_sand_pbr(entries: list[dict]) -> None:
    slug = "aerial_sand"
    local_name = "sand"
    print(f"Fetching Poly Haven CC0 PBR texture '{local_name}' ({slug}) ...")
    files = http_get_json(f"https://api.polyhaven.com/files/{slug}")
    out_dir = ASSETS_DIR / "textures" / "pbr" / local_name
    out_dir.mkdir(parents=True, exist_ok=True)

    map_specs = [
        ("Albedo", f"{local_name}_albedo.png", ["Diffuse", "diff", "albedo"]),
        ("Normal", f"{local_name}_normal.png", ["nor_gl", "Normal"]),
        ("ORM", f"{local_name}_orm.png", ["arm"]),
    ]
    for label, fname, keys in map_specs:
        url = None
        for k in keys:
            if k in files and "1k" in files[k]:
                fmts = files[k]["1k"]
                for ext in ("png", "jpg"):
                    if ext in fmts and "url" in fmts[ext]:
                        url = fmts[ext]["url"]
                        break
            if url:
                break
        if not url:
            raise RuntimeError(f"Missing {label} 1k URL for {slug}")
        img = Image.open(io.BytesIO(http_get_bytes(url))).convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)
        dest = out_dir / fname
        img.save(dest, optimize=True)
        rel = dest.relative_to(ASSETS_DIR).as_posix()
        upsert_entry(entries, {
            "name": f"Poly Haven {slug} ({label})",
            "path": rel,
            "author": "Poly Haven",
            "license": "CC0-1.0",
            "source": f"https://polyhaven.com/a/{slug}",
        })


def fetch_gltf_model(entries: list[dict], slug: str) -> None:
    print(f"Fetching Poly Haven CC0 3D model '{slug}' (1k glTF) ...")
    files = http_get_json(f"https://api.polyhaven.com/files/{slug}")
    gltf_entry = files["gltf"]["1k"]["gltf"]
    out_dir = ASSETS_DIR / "models" / "photogrammetry" / slug
    out_dir.mkdir(parents=True, exist_ok=True)

    gltf_url = gltf_entry["url"]
    gltf_name = Path(gltf_url.split("?")[0]).name
    gltf_dest = out_dir / gltf_name
    gltf_dest.write_bytes(http_get_bytes(gltf_url))
    upsert_entry(entries, {
        "name": f"Poly Haven {slug} (1k glTF Model)",
        "path": gltf_dest.relative_to(ASSETS_DIR).as_posix(),
        "author": "Poly Haven",
        "license": "CC0-1.0",
        "source": f"https://polyhaven.com/a/{slug}",
    })

    for inc_rel, inc_info in gltf_entry.get("include", {}).items():
        inc_url = inc_info["url"]
        inc_dest = out_dir / inc_rel
        inc_dest.parent.mkdir(parents=True, exist_ok=True)
        inc_dest.write_bytes(http_get_bytes(inc_url))
        # Register tracked extensions (png/jpg/etc.) in LICENSES.json
        if inc_dest.suffix.lower() in {".png", ".jpg", ".jpeg", ".webp", ".glb", ".gltf"}:
            upsert_entry(entries, {
                "name": f"Poly Haven {slug} ({inc_rel})",
                "path": inc_dest.relative_to(ASSETS_DIR).as_posix(),
                "author": "Poly Haven",
                "license": "CC0-1.0",
                "source": f"https://polyhaven.com/a/{slug}",
            })


def main() -> int:
    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    entries = manifest.setdefault("assets", [])

    fetch_sand_pbr(entries)
    for model_slug in ("rock_07", "fern_02"):
        fetch_gltf_model(entries, model_slug)

    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"OK: Updated {MANIFEST_PATH} ({len(entries)} entries).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
