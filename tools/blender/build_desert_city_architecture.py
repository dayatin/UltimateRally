"""Blender generator for Subphase 5.2.2 Desert City bespoke architectural assets.

Generates:
  - buildings_desert_city/bldg_desert_spire_01       (stepped glass & gold-fin desert megatower)
  - buildings_desert_city/bldg_desert_windtower_01   (sandstone hotel w/ wind-catcher & louvers)
  - buildings_desert_city/bldg_desert_souk_arcade_01 (shaded commercial arcade w/ domes & awnings)
  - buildings_desert_city/bldg_desert_arch_gate_01   (monumental wide-span boulevard gateway)

Coordinate convention: Blender Z-up -> glTF Y-up (`export_yup=True`), ground pivot at Z=0 (Y=0 in Godot).
"""

from __future__ import annotations

import sys
from pathlib import Path

import bmesh

SCRIPT_DIR = Path(__file__).resolve().parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

from blender_pipeline import (
    add_box,
    clear_scene,
    export_asset_glb,
    finalize_mesh_obj,
    make_pbr_mat,
)


def build_desert_spire() -> None:
    clear_scene()
    m_sandstone = make_pbr_mat("DesertSandstone", (0.76, 0.66, 0.50), roughness=0.84)
    m_glass = make_pbr_mat("DesertSolarGlass", (0.14, 0.30, 0.36), roughness=0.08, metallic=0.68, emission=(0.95, 0.78, 0.48), emission_strength=0.35)
    m_gold = make_pbr_mat("ChampagneBrass", (0.78, 0.62, 0.34), roughness=0.26, metallic=0.88)

    bm_base = bmesh.new()
    # Stepped sandstone podium
    add_box(bm_base, (0.0, 0.0, 2.5), (22.0, 20.0, 5.0), bevel=0.20)
    add_box(bm_base, (0.0, 0.0, 5.5), (19.6, 17.6, 1.4), bevel=0.12)
    finalize_mesh_obj("Podium", bm_base, m_sandstone, uv_scale=0.16)

    bm_glass = bmesh.new()
    # Three tapering setbacks
    add_box(bm_glass, (0.0, 0.0, 19.5), (16.4, 14.8, 27.0), bevel=0.20)
    add_box(bm_glass, (0.0, 0.0, 41.0), (12.2, 11.2, 18.0), bevel=0.18)
    add_box(bm_glass, (0.0, 0.0, 56.5), (8.2, 7.6, 14.0), bevel=0.16)
    finalize_mesh_obj("SolarGlassTiers", bm_glass, m_glass, uv_scale=0.16)

    bm_gold = bmesh.new()
    # Horizontal champagne-brass slab bands & solar shading fins
    for z, w, d in ((33.2, 17.0, 15.4), (50.2, 12.8, 11.8), (63.7, 8.8, 8.2)):
        add_box(bm_gold, (0.0, 0.0, z), (w, d, 0.65), bevel=0.06)
    for sx in (-6.8, -2.3, 2.3, 6.8):
        add_box(bm_gold, (sx, -7.55, 19.5), (0.38, 0.45, 27.2))
        add_box(bm_gold, (sx, 7.55, 19.5), (0.38, 0.45, 27.2))
    # Tapered pinnacle crown
    add_box(bm_gold, (0.0, 0.0, 67.2), (5.0, 4.6, 6.8), bevel=0.18)
    add_box(bm_gold, (0.0, 0.0, 74.5), (2.2, 2.0, 8.2), bevel=0.12)
    add_box(bm_gold, (0.0, 0.0, 82.0), (0.45, 0.45, 10.5))
    finalize_mesh_obj("BrassFinsCrown", bm_gold, m_gold)

    export_asset_glb("buildings_desert_city", "bldg_desert_spire_01")


def build_desert_windtower() -> None:
    clear_scene()
    m_stucco = make_pbr_mat("WarmStucco", (0.82, 0.72, 0.56), roughness=0.88)
    m_terracotta = make_pbr_mat("TerracottaTrim", (0.64, 0.36, 0.24), roughness=0.82)
    m_louver = make_pbr_mat("BronzeLouver", (0.38, 0.28, 0.18), roughness=0.40, metallic=0.72)
    m_win = make_pbr_mat("WarmWindow", (0.16, 0.14, 0.12), roughness=0.18, emission=(1.0, 0.80, 0.48), emission_strength=0.50)

    bm_body = bmesh.new()
    add_box(bm_body, (0.0, 0.0, 11.0), (19.0, 14.0, 22.0), bevel=0.16)
    # Recessed colonnade base piers
    for sx in (-8.8, -4.4, 0.0, 4.4, 8.8):
        add_box(bm_body, (sx, -7.5, 3.0), (1.1, 1.2, 6.0), bevel=0.06)
        add_box(bm_body, (sx, 7.5, 3.0), (1.1, 1.2, 6.0), bevel=0.06)
    # Traditional stepped wind-catcher turret (barjeel)
    add_box(bm_body, (0.0, 0.0, 25.5), (6.4, 6.4, 7.5), bevel=0.12)
    add_box(bm_body, (0.0, 0.0, 29.8), (7.0, 7.0, 0.8), bevel=0.06)
    finalize_mesh_obj("StuccoBody", bm_body, m_stucco, uv_scale=0.16)

    bm_trim = bmesh.new()
    for z in (6.2, 13.8, 22.2):
        add_box(bm_trim, (0.0, 0.0, z), (19.8, 14.8, 0.65), bevel=0.06)
    add_box(bm_trim, (0.0, 0.0, 22.8), (19.4, 14.4, 0.50))
    finalize_mesh_obj("TerracottaTrim", bm_trim, m_terracotta)

    bm_louv = bmesh.new()
    # Mashrabiya-inspired vertical louvers across upper facade
    for sx in (-6.6, -2.2, 2.2, 6.6):
        add_box(bm_louv, (sx, -7.15, 14.2), (3.1, 0.35, 12.6))
        add_box(bm_louv, (sx, 7.15, 14.2), (3.1, 0.35, 12.6))
    # Wind-catcher vent slots
    add_box(bm_louv, (0.0, -3.28, 26.2), (3.8, 0.22, 4.2))
    add_box(bm_louv, (0.0, 3.28, 26.2), (3.8, 0.22, 4.2))
    finalize_mesh_obj("Louvers", bm_louv, m_louver)

    bm_win = bmesh.new()
    for sx in (-6.6, -2.2, 2.2, 6.6):
        add_box(bm_win, (sx, -7.06, 10.0), (2.2, 0.14, 2.6))
        add_box(bm_win, (sx, -7.06, 17.6), (2.2, 0.14, 2.6))
    finalize_mesh_obj("Windows", bm_win, m_win)

    export_asset_glb("buildings_desert_city", "bldg_desert_windtower_01")


def build_desert_souk_arcade() -> None:
    clear_scene()
    m_adobe = make_pbr_mat("DesertAdobe", (0.78, 0.64, 0.46), roughness=0.90)
    m_sail = make_pbr_mat("ShadeCanvas", (0.86, 0.78, 0.64), roughness=0.92)
    m_teal = make_pbr_mat("MosaicTeal", (0.14, 0.44, 0.46), roughness=0.45, metallic=0.25)
    m_win = make_pbr_mat("SoukLantern", (0.18, 0.14, 0.10), roughness=0.22, emission=(1.0, 0.76, 0.40), emission_strength=0.60)

    bm_ad = bmesh.new()
    add_box(bm_ad, (0.0, 0.0, 5.5), (20.0, 13.0, 11.0), bevel=0.16)
    add_box(bm_ad, (0.0, 0.0, 11.4), (20.6, 13.6, 0.8), bevel=0.06)
    # Front arcade pillars
    for sx in (-8.5, -4.25, 0.0, 4.25, 8.5):
        add_box(bm_ad, (sx, -7.6, 2.6), (0.95, 0.95, 5.2), bevel=0.06)
    finalize_mesh_obj("AdobeBody", bm_ad, m_adobe, uv_scale=0.18)

    bm_sail = bmesh.new()
    add_box(bm_sail, (-4.25, -8.2, 5.0), (8.2, 2.4, 0.18), rot_x=0.18)
    add_box(bm_sail, (4.25, -8.2, 5.0), (8.2, 2.4, 0.18), rot_x=0.18)
    finalize_mesh_obj("ShadeSails", bm_sail, m_sail)

    bm_dome = bmesh.new()
    # Stepped ornamental teal tile domes
    for sx in (-5.0, 5.0):
        add_box(bm_dome, (sx, 0.0, 12.6), (4.6, 4.6, 2.0), bevel=0.55)
        add_box(bm_dome, (sx, 0.0, 14.0), (3.2, 3.2, 1.4), bevel=0.45)
        add_box(bm_dome, (sx, 0.0, 15.2), (0.35, 0.35, 1.8))
    finalize_mesh_obj("MosaicDomes", bm_dome, m_teal)

    bm_win = bmesh.new()
    for sx in (-6.4, -2.1, 2.1, 6.4):
        add_box(bm_win, (sx, -6.58, 2.2), (2.8, 0.14, 2.6))
        add_box(bm_win, (sx, -6.58, 8.2), (2.2, 0.14, 2.2))
    finalize_mesh_obj("LanternStorefronts", bm_win, m_win)

    export_asset_glb("buildings_desert_city", "bldg_desert_souk_arcade_01")


def build_desert_arch_gate() -> None:
    """Monumental wide-span boulevard arch spanning a 16.0m+ Desert City avenue."""
    clear_scene()
    m_stone = make_pbr_mat("GateSandstone", (0.80, 0.68, 0.50), roughness=0.82)
    m_gold = make_pbr_mat("GateGoldAccent", (0.82, 0.64, 0.30), roughness=0.25, metallic=0.88)
    m_glow = make_pbr_mat("GateBeacon", (1.0, 0.84, 0.52), roughness=0.20, emission=(1.0, 0.80, 0.44), emission_strength=1.2)

    half_span_x = 11.8  # 23.6 m clear opening > 16.0 m road width
    bm_st = bmesh.new()
    for sx in (-half_span_x, half_span_x):
        add_box(bm_st, (sx, 0.0, 9.5), (3.4, 4.8, 19.0), bevel=0.16)
        add_box(bm_st, (sx, 0.0, 1.2), (4.4, 5.8, 2.4), bevel=0.14)
    # Massive lintel bridge beam at z = 14.2m (underside >= 12.2m)
    add_box(bm_st, (0.0, 0.0, 14.4), (half_span_x * 2.0 + 4.4, 4.4, 3.8), bevel=0.16)
    add_box(bm_st, (0.0, 0.0, 17.6), (half_span_x * 2.0 + 5.2, 5.0, 1.2), bevel=0.10)
    finalize_mesh_obj("ArchStone", bm_st, m_stone, uv_scale=0.14)

    bm_g = bmesh.new()
    add_box(bm_g, (0.0, -2.28, 14.4), (half_span_x * 2.0 + 2.0, 0.25, 1.1))
    add_box(bm_g, (0.0, 2.28, 14.4), (half_span_x * 2.0 + 2.0, 0.25, 1.1))
    for sx in (-half_span_x, half_span_x):
        add_box(bm_g, (sx, 0.0, 20.6), (1.8, 2.4, 3.2), bevel=0.12)
        add_box(bm_g, (sx, 0.0, 24.4), (0.38, 0.38, 5.2))
    finalize_mesh_obj("ArchGoldTrim", bm_g, m_gold)

    bm_l = bmesh.new()
    for sx in (-half_span_x, half_span_x):
        add_box(bm_l, (sx, -2.52, 9.0), (0.45, 0.22, 7.5))
        add_box(bm_l, (sx, 2.52, 9.0), (0.45, 0.22, 7.5))
    finalize_mesh_obj("ArchBeacons", bm_l, m_glow)

    export_asset_glb("buildings_desert_city", "bldg_desert_arch_gate_01")


def main() -> None:
    build_desert_spire()
    build_desert_windtower()
    build_desert_souk_arcade()
    build_desert_arch_gate()


if __name__ == "__main__":
    main()
