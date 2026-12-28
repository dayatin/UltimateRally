#!/usr/bin/env python3
"""Fetch verified CC0-1.0 Poly Haven photogrammetry PBR textures & HDRIs, pack ORM maps,
generate owned utility VFX/tyre/foliage textures, and update game/assets/LICENSES.json."""

from __future__ import annotations

import io
import json
import math
import urllib.request
from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
ASSETS_DIR = ROOT / "game" / "assets"
MANIFEST_PATH = ASSETS_DIR / "LICENSES.json"
UA = {"User-Agent": "UltimateRallyAssetPipeline/1.0"}

POLYHAVEN_TEXTURES = {
    "gravel": "rocky_trail",
    "tarmac": "asphalt_02",
    "mud": "brown_mud_leaves_01",
    "snow": "snow_02",
    "grass": "leafy_grass",
    "rock": "aerial_rocks_02",
    "bark": "pine_bark",
}

POLYHAVEN_HDRIS = {
    "day_clear": "mud_road_puresky",
    "dusk_mountain": "lilienstein",
    "overcast_rain": "overcast_soil_puresky",
}


def http_get_bytes(url: str) -> bytes:
    req = urllib.request.Request(url, headers=UA)
    with urllib.request.urlopen(req, timeout=30) as r:
        return r.read()


def http_get_json(url: str) -> dict:
    return json.loads(http_get_bytes(url).decode("utf-8"))


def pick_map_url(files_json: dict, map_keys: list[str], res: str = "1k") -> str | None:
    for mk in map_keys:
        if mk in files_json and res in files_json[mk]:
            formats = files_json[mk][res]
            for ext in ("png", "jpg"):
                if ext in formats and "url" in formats[ext]:
                    return formats[ext]["url"]
    return None


def fetch_pbr_textures(entries: list[dict]) -> None:
    tex_root = ASSETS_DIR / "textures" / "pbr"
    tex_root.mkdir(parents=True, exist_ok=True)

    for local_name, slug in POLYHAVEN_TEXTURES.items():
        print(f"Fetching Poly Haven CC0 texture '{local_name}' ({slug}) ...")
        files = http_get_json(f"https://api.polyhaven.com/files/{slug}")
        mat_dir = tex_root / local_name
        mat_dir.mkdir(parents=True, exist_ok=True)

        diff_url = pick_map_url(files, ["Diffuse", "diff", "albedo"])
        nor_url = pick_map_url(files, ["nor_gl", "Normal"])
        ao_url = pick_map_url(files, ["AO", "ao"])
        rough_url = pick_map_url(files, ["Rough", "rough"])
        arm_url = pick_map_url(files, ["arm"])

        if not diff_url or not nor_url:
            raise RuntimeError(f"Missing Diffuse or nor_gl for Poly Haven slug '{slug}'")

        # Save 1024x1024 Albedo
        alb_img = Image.open(io.BytesIO(http_get_bytes(diff_url))).convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)
        alb_path = mat_dir / f"{local_name}_albedo.png"
        alb_img.save(alb_path, optimize=True)

        # Save 1024x1024 OpenGL Normal map
        nor_img = Image.open(io.BytesIO(http_get_bytes(nor_url))).convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)
        nor_path = mat_dir / f"{local_name}_normal.png"
        nor_img.save(nor_path, optimize=True)

        # Pack ORM (R=AO, G=Roughness, B=Metallic=0)
        orm_path = mat_dir / f"{local_name}_orm.png"
        if arm_url:
            orm_img = Image.open(io.BytesIO(http_get_bytes(arm_url))).convert("RGB").resize((1024, 1024), Image.Resampling.LANCZOS)
            orm_img.save(orm_path, optimize=True)
        else:
            ao_img = Image.open(io.BytesIO(http_get_bytes(ao_url))).convert("L").resize((1024, 1024), Image.Resampling.LANCZOS) if ao_url else Image.new("L", (1024, 1024), 255)
            r_img = Image.open(io.BytesIO(http_get_bytes(rough_url))).convert("L").resize((1024, 1024), Image.Resampling.LANCZOS) if rough_url else Image.new("L", (1024, 1024), 210)
            m_img = Image.new("L", (1024, 1024), 0)
            Image.merge("RGB", (ao_img, r_img, m_img)).save(orm_path, optimize=True)

        for p, kind in [(alb_path, "Albedo"), (nor_path, "Normal"), (orm_path, "ORM")]:
            entries.append({
                "name": f"Poly Haven {slug} ({kind})",
                "path": p.relative_to(ASSETS_DIR).as_posix(),
                "author": "Poly Haven",
                "license": "CC0-1.0",
                "source": f"https://polyhaven.com/a/{slug}",
            })


def fetch_hdris(entries: list[dict]) -> None:
    hdri_dir = ASSETS_DIR / "hdri"
    hdri_dir.mkdir(parents=True, exist_ok=True)

    for local_name, slug in POLYHAVEN_HDRIS.items():
        print(f"Fetching Poly Haven CC0 HDRI '{local_name}' ({slug}) ...")
        files = http_get_json(f"https://api.polyhaven.com/files/{slug}")
        hdr_url = files.get("hdri", {}).get("2k", {}).get("hdr", {}).get("url")
        if not hdr_url:
            hdr_url = files.get("hdri", {}).get("1k", {}).get("hdr", {}).get("url")
        if not hdr_url:
            raise RuntimeError(f"No .hdr URL found for HDRI '{slug}'")

        out_path = hdri_dir / f"{local_name}.hdr"
        out_path.write_bytes(http_get_bytes(hdr_url))
        entries.append({
            "name": f"Poly Haven HDRI {slug}",
            "path": out_path.relative_to(ASSETS_DIR).as_posix(),
            "author": "Poly Haven",
            "license": "CC0-1.0",
            "source": f"https://polyhaven.com/a/{slug}",
        })


def generate_owned_utility_textures(entries: list[dict]) -> None:
    rng = np.random.default_rng(202609)

    # 1. Soft multi-octave volumetric dust/smoke puff sprite (256x256 RGBA)
    vfx_dir = ASSETS_DIR / "textures" / "vfx"
    vfx_dir.mkdir(parents=True, exist_ok=True)
    y, x = np.mgrid[-1:1:256j, -1:1:256j]
    r = np.sqrt(x * x + y * y)
    # Multi-frequency smooth cloud turbulence
    noise = np.zeros((256, 256), dtype=np.float32)
    for freq, amp in [(4, 0.45), (8, 0.30), (16, 0.15), (32, 0.10)]:
        grid = rng.random((freq, freq), dtype=np.float32)
        up = np.array(Image.fromarray((grid * 255).astype(np.uint8)).resize((256, 256), Image.Resampling.BICUBIC), dtype=np.float32) / 255.0
        noise += up * amp
    radial = np.clip(1.0 - r, 0.0, 1.0) ** 1.65
    alpha = np.clip(radial * (0.55 + 0.65 * noise), 0.0, 1.0)
    shade = np.clip(0.75 + 0.25 * (noise - 0.5) - 0.15 * y, 0.55, 1.0)
    rgba = np.stack([shade, shade, shade, alpha], axis=-1)
    dust_path = vfx_dir / "dust_puff.png"
    Image.fromarray((rgba * 255).astype(np.uint8), mode="RGBA").save(dust_path, optimize=True)

    # 2. Tyre skid mark tread decal (256x256 RGBA)
    sy, sx = np.mgrid[0:1:256j, 0:1:256j]
    grooves = (
        np.exp(-((sx - 0.22) / 0.06) ** 2)
        + np.exp(-((sx - 0.42) / 0.055) ** 2)
        + np.exp(-((sx - 0.58) / 0.055) ** 2)
        + np.exp(-((sx - 0.78) / 0.06) ** 2)
    )
    tread_blocks = 0.72 + 0.28 * np.sin(sy * 28.0 * math.pi + np.abs(sx - 0.5) * 8.0)
    edge_fade = np.sin(np.clip(sy, 0.0, 1.0) * math.pi) ** 0.35
    skid_a = np.clip(grooves * tread_blocks * edge_fade * 0.92, 0.0, 1.0)
    skid_rgba = np.stack([np.ones_like(skid_a), np.ones_like(skid_a), np.ones_like(skid_a), skid_a], axis=-1)
    skid_path = vfx_dir / "skid_mark.png"
    Image.fromarray((skid_rgba * 255).astype(np.uint8), mode="RGBA").save(skid_path, optimize=True)

    # 3. Raindrop streak (64x256 RGBA)
    ry, rx = np.mgrid[-1:1:256j, -1:1:64j]
    rain_a = np.clip((1.0 - np.abs(rx) * 1.4), 0.0, 1.0) ** 2.0 * np.clip(1.0 - np.abs(ry), 0.0, 1.0) ** 1.2
    rain_rgba = np.stack([np.full_like(rain_a, 0.85), np.full_like(rain_a, 0.92), np.ones_like(rain_a), rain_a * 0.65], axis=-1)
    rain_path = vfx_dir / "rain_streak.png"
    Image.fromarray((rain_rgba * 255).astype(np.uint8), mode="RGBA").save(rain_path, optimize=True)

    # 4. Rally tyre tread Albedo + Normal (512x512)
    veh_dir = ASSETS_DIR / "textures" / "vehicles"
    veh_dir.mkdir(parents=True, exist_ok=True)
    ty, tx = np.mgrid[0:1:512j, 0:1:512j]
    chevron = np.sin((ty * 24.0 + np.abs(tx - 0.5) * 6.0) * math.pi * 2.0)
    ribs = np.where((np.abs(tx - 0.25) < 0.03) | (np.abs(tx - 0.5) < 0.025) | (np.abs(tx - 0.75) < 0.03), -1.0, 1.0)
    height = np.clip(0.5 + 0.45 * np.tanh(chevron * 2.5) * ribs, 0.0, 1.0)
    tyre_val = (0.045 + 0.045 * height)
    tyre_alb = np.stack([tyre_val, tyre_val, tyre_val * 1.05], axis=-1)
    tyre_alb_path = veh_dir / "tyre_tread_albedo.png"
    Image.fromarray((tyre_alb * 255).astype(np.uint8), mode="RGB").save(tyre_alb_path, optimize=True)

    gx = np.gradient(height, axis=1) * 4.0
    gy = np.gradient(height, axis=0) * 4.0
    nz = np.ones_like(height)
    norm_len = np.sqrt(gx * gx + gy * gy + nz * nz)
    tnorm = np.stack([(-gx / norm_len) * 0.5 + 0.5, (-gy / norm_len) * 0.5 + 0.5, (nz / norm_len) * 0.5 + 0.5], axis=-1)
    tyre_nor_path = veh_dir / "tyre_tread_normal.png"
    Image.fromarray((np.clip(tnorm, 0.0, 1.0) * 255).astype(np.uint8), mode="RGB").save(tyre_nor_path, optimize=True)

    # 5. Conifer pine needle foliage texture (512x512 RGBA)
    prop_dir = ASSETS_DIR / "textures" / "props"
    prop_dir.mkdir(parents=True, exist_ok=True)
    fy, fx = np.mgrid[0:1:512j, 0:1:512j]
    cx = fx - 0.5
    # Layered pine needles fanning from central twig
    twig_dist = np.abs(cx)
    needle_wave = np.sin(fy * 64.0 * math.pi + np.abs(cx) * 28.0 * math.pi)
    cone_width = 0.46 * (1.0 - fy * 0.72)
    mask = (twig_dist < cone_width) & ((needle_wave > -0.25) | (twig_dist < 0.035))
    edge_soft = np.clip((cone_width - twig_dist) / 0.08, 0.0, 1.0)
    pine_a = np.where(mask, np.clip(0.85 + 0.15 * needle_wave, 0.0, 1.0) * np.clip(edge_soft + 0.35, 0.0, 1.0), 0.0)
    r_c = np.where(twig_dist < 0.025, 0.24, 0.08 + 0.05 * (1.0 - fy) + 0.03 * needle_wave)
    g_c = np.where(twig_dist < 0.025, 0.16, 0.20 + 0.12 * (1.0 - fy) + 0.04 * needle_wave)
    b_c = np.where(twig_dist < 0.025, 0.10, 0.08 + 0.04 * (1.0 - fy))
    pine_rgba = np.stack([np.clip(r_c, 0.03, 0.85), np.clip(g_c, 0.03, 0.85), np.clip(b_c, 0.03, 0.85), np.clip(pine_a, 0.0, 1.0)], axis=-1)
    pine_path = prop_dir / "pine_foliage_albedo.png"
    Image.fromarray((pine_rgba * 255).astype(np.uint8), mode="RGBA").save(pine_path, optimize=True)

    for p, title in [
        (dust_path, "Volumetric Dust Puff Sprite"),
        (skid_path, "Rally Tyre Skid Mark Decal"),
        (rain_path, "Rain Streak Particle Sprite"),
        (tyre_alb_path, "Rally Tyre Tread Albedo"),
        (tyre_nor_path, "Rally Tyre Tread Normal"),
        (pine_path, "Conifer Pine Needle Foliage Albedo"),
    ]:
        entries.append({
            "name": title,
            "path": p.relative_to(ASSETS_DIR).as_posix(),
            "author": "Ultimate Rally Team (Generated)",
            "license": "PROPRIETARY-OWNED",
            "source": "scripts/fetch_cc0_assets.py",
        })


def main() -> int:
    entries: list[dict] = []
    fetch_pbr_textures(entries)
    fetch_hdris(entries)
    generate_owned_utility_textures(entries)

    manifest = {
        "schema_version": "1.0.0",
        "project": "Ultimate Rally: Infinite Horizons",
        "assets": entries,
    }
    MANIFEST_PATH.write_text(json.dumps(manifest, indent=2) + "\n", encoding="utf-8")
    print(f"OK: Acquired/generated {len(entries)} licensed assets and updated {MANIFEST_PATH}.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
