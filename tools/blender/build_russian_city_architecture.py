"""Blender generator for Subphase 5.3.2 Russian City bespoke architectural assets.

Generates:
  - buildings_russian_city/bldg_russian_sister_tower_01 (stepped Seven-Sisters spire tower)
  - buildings_russian_city/bldg_russian_neoclassical_01 (ochre/white colonnaded winter block)
  - buildings_russian_city/bldg_russian_cathedral_01    (brick & gilded-cupola landmark)
  - buildings_russian_city/bldg_russian_avenue_gate_01  (wide-span red-brick avenue archway)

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


def build_sister_tower() -> None:
    clear_scene()
    m_stone = make_pbr_mat("RussianLimestone", (0.76, 0.72, 0.64), roughness=0.84)
    m_granite = make_pbr_mat("DarkGranite", (0.28, 0.24, 0.22), roughness=0.78)
    m_gold = make_pbr_mat("SpireGold", (0.86, 0.68, 0.24), roughness=0.22, metallic=0.92, emission=(0.95, 0.72, 0.20), emission_strength=0.45)
    m_snow = make_pbr_mat("RoofSnow", (0.88, 0.91, 0.95), roughness=0.92)
    m_win = make_pbr_mat("WarmWindow", (0.14, 0.16, 0.20), roughness=0.18, emission=(1.0, 0.80, 0.48), emission_strength=0.55)

    bm_gran = bmesh.new()
    add_box(bm_gran, (0.0, 0.0, 2.8), (24.0, 18.0, 5.6), bevel=0.16)
    add_box(bm_gran, (0.0, 0.0, 5.8), (24.8, 18.8, 0.5), bevel=0.06)
    finalize_mesh_obj("GranitePodium", bm_gran, m_granite)

    bm_st = bmesh.new()
    # Flanking symmetrical wings + central stepped tower
    add_box(bm_st, (0.0, 0.0, 14.0), (22.0, 14.0, 16.5), bevel=0.18)
    add_box(bm_st, (0.0, 0.0, 31.0), (14.4, 13.0, 18.0), bevel=0.18)
    add_box(bm_st, (0.0, 0.0, 45.5), (9.8, 9.4, 12.0), bevel=0.16)
    add_box(bm_st, (0.0, 0.0, 55.0), (6.0, 5.8, 8.0), bevel=0.12)
    # Corner turrets on main wing terrace
    for sx in (-9.6, 9.6):
        add_box(bm_st, (sx, -5.6, 25.0), (2.4, 2.4, 6.2), bevel=0.08)
        add_box(bm_st, (sx, 5.6, 25.0), (2.4, 2.4, 6.2), bevel=0.08)
    finalize_mesh_obj("LimestoneTower", bm_st, m_stone, uv_scale=0.14)

    bm_snow = bmesh.new()
    add_box(bm_snow, (0.0, 0.0, 22.5), (22.6, 14.6, 0.45))
    add_box(bm_snow, (0.0, 0.0, 40.2), (15.0, 13.6, 0.45))
    add_box(bm_snow, (0.0, 0.0, 51.7), (10.4, 10.0, 0.45))
    finalize_mesh_obj("SnowLedges", bm_snow, m_snow)

    bm_g = bmesh.new()
    add_box(bm_g, (0.0, 0.0, 62.5), (3.2, 3.2, 7.6), bevel=0.14)
    add_box(bm_g, (0.0, 0.0, 72.0), (0.6, 0.6, 12.5))
    add_box(bm_g, (0.0, 0.0, 78.8), (1.8, 0.5, 1.8), bevel=0.08)
    finalize_mesh_obj("GoldenSpire", bm_g, m_gold)

    bm_win = bmesh.new()
    for sx in (-7.2, -2.4, 2.4, 7.2):
        for z in (9.5, 14.0, 18.5):
            add_box(bm_win, (sx, -7.08, z), (2.0, 0.14, 2.2))
            add_box(bm_win, (sx, 7.08, z), (2.0, 0.14, 2.2))
    for sx in (-3.6, 0.0, 3.6):
        for z in (27.0, 32.0, 36.5):
            add_box(bm_win, (sx, -6.58, z), (1.7, 0.14, 2.3))
            add_box(bm_win, (sx, 6.58, z), (1.7, 0.14, 2.3))
    finalize_mesh_obj("Windows", bm_win, m_win)

    export_asset_glb("buildings_russian_city", "bldg_russian_sister_tower_01")


def build_neoclassical_block() -> None:
    clear_scene()
    m_ochre = make_pbr_mat("NeoclassicalOchre", (0.78, 0.66, 0.42), roughness=0.86)
    m_white = make_pbr_mat("WhitePlaster", (0.86, 0.85, 0.82), roughness=0.82)
    m_roof = make_pbr_mat("CopperGreenRoof", (0.18, 0.34, 0.28), roughness=0.55, metallic=0.32)
    m_snow = make_pbr_mat("SnowDrift", (0.90, 0.92, 0.96), roughness=0.92)
    m_win = make_pbr_mat("PalaceWindow", (0.16, 0.16, 0.20), roughness=0.18, emission=(1.0, 0.84, 0.56), emission_strength=0.52)

    bm_b = bmesh.new()
    add_box(bm_b, (0.0, 0.0, 8.0), (22.0, 12.0, 16.0), bevel=0.14)
    finalize_mesh_obj("OchreBody", bm_b, m_ochre, uv_scale=0.18)

    bm_w = bmesh.new()
    add_box(bm_w, (0.0, 0.0, 0.8), (22.6, 12.6, 1.6), bevel=0.06)
    add_box(bm_w, (0.0, 0.0, 5.2), (22.4, 12.4, 0.4))
    add_box(bm_w, (0.0, 0.0, 16.2), (22.8, 12.8, 0.7), bevel=0.08)
    # Classical front portico columns
    for sx in (-6.0, -3.0, 0.0, 3.0, 6.0):
        add_box(bm_w, (sx, -6.55, 8.2), (0.85, 0.85, 11.4), bevel=0.05)
    add_box(bm_w, (0.0, -6.7, 14.3), (14.2, 1.4, 1.1), bevel=0.08)
    finalize_mesh_obj("WhitePortico", bm_w, m_white)

    bm_r = bmesh.new()
    add_box(bm_r, (0.0, 0.0, 17.6), (22.2, 12.2, 2.2), bevel=0.18)
    finalize_mesh_obj("GreenRoof", bm_r, m_roof)

    bm_s = bmesh.new()
    add_box(bm_s, (0.0, 0.0, 18.85), (21.6, 11.6, 0.35), bevel=0.08)
    finalize_mesh_obj("SnowCap", bm_s, m_snow)

    bm_win = bmesh.new()
    for sx in (-7.6, -4.5, -1.5, 1.5, 4.5, 7.6):
        add_box(bm_win, (sx, -6.08, 3.2), (1.7, 0.14, 2.2))
        add_box(bm_win, (sx, -6.08, 8.4), (1.7, 0.14, 2.4))
        add_box(bm_win, (sx, -6.08, 12.6), (1.7, 0.14, 2.2))
    finalize_mesh_obj("Windows", bm_win, m_win)

    export_asset_glb("buildings_russian_city", "bldg_russian_neoclassical_01")


def build_cathedral_landmark() -> None:
    clear_scene()
    m_brick = make_pbr_mat("KremlinRedBrick", (0.52, 0.16, 0.14), roughness=0.88)
    m_white = make_pbr_mat("CathedralStone", (0.86, 0.85, 0.82), roughness=0.82)
    m_gold = make_pbr_mat("CupolaGold", (0.88, 0.70, 0.22), roughness=0.20, metallic=0.94)
    m_blue = make_pbr_mat("CupolaCobalt", (0.14, 0.32, 0.64), roughness=0.30, metallic=0.58)
    m_snow = make_pbr_mat("PlinthSnow", (0.90, 0.92, 0.96), roughness=0.92)

    bm_br = bmesh.new()
    add_box(bm_br, (0.0, 0.0, 7.0), (14.0, 14.0, 14.0), bevel=0.16)
    add_box(bm_br, (0.0, 0.0, 16.5), (8.2, 8.2, 6.2), bevel=0.14)
    for sx in (-4.8, 4.8):
        for sy in (-4.8, 4.8):
            add_box(bm_br, (sx, sy, 15.6), (3.4, 3.4, 4.4), bevel=0.12)
    finalize_mesh_obj("BrickSanctuary", bm_br, m_brick, uv_scale=0.20)

    bm_w = bmesh.new()
    add_box(bm_w, (0.0, 0.0, 1.0), (15.2, 15.2, 2.0), bevel=0.10)
    add_box(bm_w, (0.0, 0.0, 14.2), (14.6, 14.6, 0.65), bevel=0.06)
    add_box(bm_w, (0.0, 0.0, 19.8), (8.8, 8.8, 0.55), bevel=0.06)
    finalize_mesh_obj("WhiteTrim", bm_w, m_white)

    bm_g = bmesh.new()
    # Central gilded onion-style cupola
    add_box(bm_g, (0.0, 0.0, 22.0), (5.2, 5.2, 3.8), bevel=0.95)
    add_box(bm_g, (0.0, 0.0, 24.8), (2.8, 2.8, 2.6), bevel=0.65)
    add_box(bm_g, (0.0, 0.0, 27.6), (0.35, 0.35, 3.6))
    finalize_mesh_obj("GoldCupola", bm_g, m_gold)

    bm_bl = bmesh.new()
    # Four flanking cobalt domes
    for sx in (-4.8, 4.8):
        for sy in (-4.8, 4.8):
            add_box(bm_bl, (sx, sy, 19.2), (2.9, 2.9, 2.8), bevel=0.62)
            add_box(bm_bl, (sx, sy, 21.0), (1.3, 1.3, 1.6), bevel=0.32)
            add_box(bm_bl, (sx, sy, 22.4), (0.24, 0.24, 1.6))
    finalize_mesh_obj("CobaltCupolas", bm_bl, m_blue)

    bm_s = bmesh.new()
    add_box(bm_s, (0.0, 0.0, 14.65), (14.4, 14.4, 0.28))
    finalize_mesh_obj("SnowLedge", bm_s, m_snow)

    export_asset_glb("buildings_russian_city", "bldg_russian_cathedral_01")


def build_russian_avenue_gate() -> None:
    """Grand red-brick & white-stone avenue archway spanning a 16.4m+ Russian City avenue."""
    clear_scene()
    m_brick = make_pbr_mat("GateRedBrick", (0.50, 0.16, 0.14), roughness=0.86)
    m_white = make_pbr_mat("GateWhiteStone", (0.86, 0.85, 0.82), roughness=0.80)
    m_gold = make_pbr_mat("GateStarGold", (0.90, 0.72, 0.22), roughness=0.20, metallic=0.92, emission=(1.0, 0.74, 0.20), emission_strength=0.9)

    half_span_x = 11.9  # 23.8 m clear opening > 16.4 m avenue width
    bm_br = bmesh.new()
    for sx in (-half_span_x, half_span_x):
        add_box(bm_br, (sx, 0.0, 9.0), (3.6, 5.2, 18.0), bevel=0.14)
    add_box(bm_br, (0.0, 0.0, 14.0), (half_span_x * 2.0 + 4.4, 4.6, 3.6), bevel=0.14)
    finalize_mesh_obj("GateBrick", bm_br, m_brick, uv_scale=0.18)

    bm_w = bmesh.new()
    for sx in (-half_span_x, half_span_x):
        add_box(bm_w, (sx, 0.0, 1.2), (4.4, 6.0, 2.4), bevel=0.12)
        add_box(bm_w, (sx, 0.0, 18.4), (4.2, 5.8, 1.1), bevel=0.08)
        add_box(bm_w, (sx, 0.0, 21.0), (2.4, 2.8, 4.2), bevel=0.12)
    add_box(bm_w, (0.0, 0.0, 16.2), (half_span_x * 2.0 + 5.0, 5.0, 0.8), bevel=0.08)
    finalize_mesh_obj("GateStoneTrim", bm_w, m_white)

    bm_g = bmesh.new()
    for sx in (-half_span_x, half_span_x):
        add_box(bm_g, (sx, 0.0, 25.0), (0.38, 0.38, 4.2))
        add_box(bm_g, (sx, 0.0, 27.4), (1.4, 0.45, 1.4), bevel=0.06)
    finalize_mesh_obj("GateStars", bm_g, m_gold)

    export_asset_glb("buildings_russian_city", "bldg_russian_avenue_gate_01")


def main() -> None:
    build_sister_tower()
    build_neoclassical_block()
    build_cathedral_landmark()
    build_russian_avenue_gate()


if __name__ == "__main__":
    main()
