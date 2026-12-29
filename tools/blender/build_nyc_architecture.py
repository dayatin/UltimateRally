"""Blender generator for Subphase 5.1.2 New York City bespoke architectural assets.

Generates:
  - buildings_nyc/bldg_nyc_artdeco_tower_01   (stepped Art Deco skyscraper w/ crown & spire)
  - buildings_nyc/bldg_nyc_glass_tower_01     (modern glass curtain-wall skyscraper w/ mullions)
  - buildings_nyc/bldg_nyc_brownstone_block_01 (storefronts, awnings, fire escapes & water tower)
  - buildings_nyc/bldg_nyc_corner_plaza_01    (limestone mid-rise commercial building w/ arcade)
  - bridges/bridge_nyc_suspension_01          (wide-span Manhattan/Brooklyn suspension arch bridge)

Coordinate convention: Blender Z-up -> glTF Y-up (`export_yup=True`), ground pivot at Z=0 (Y=0 in Godot).
"""

from __future__ import annotations

import math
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


def _add_window_grid(
    bm: bmesh.types.BMesh,
    width: float,
    depth: float,
    z_start: float,
    z_end: float,
    floors: int,
    cols_x: int,
    cols_y: int,
    win_h: float = 1.65,
    inset_out: float = 0.08,
) -> None:
    """Place recessed/proud emissive window strips cleanly around all four facades."""
    if floors <= 0:
        return
    dz = (z_end - z_start) / float(floors)
    win_w_x = (width * 0.72) / max(1, cols_x)
    win_w_y = (depth * 0.72) / max(1, cols_y)
    for f in range(floors):
        zc = z_start + (f + 0.5) * dz
        if cols_x > 0:
            step_x = (width * 0.80) / float(cols_x)
            x0 = -width * 0.40 + step_x * 0.5
            for cx in range(cols_x):
                xp = x0 + cx * step_x
                add_box(bm, (xp, -depth * 0.5 - inset_out, zc), (win_w_x, 0.14, min(win_h, dz * 0.58)))
                add_box(bm, (xp, depth * 0.5 + inset_out, zc), (win_w_x, 0.14, min(win_h, dz * 0.58)))
        if cols_y > 0:
            step_y = (depth * 0.80) / float(cols_y)
            y0 = -depth * 0.40 + step_y * 0.5
            for cy in range(cols_y):
                yp = y0 + cy * step_y
                add_box(bm, (-width * 0.5 - inset_out, yp, zc), (0.14, win_w_y, min(win_h, dz * 0.58)))
                add_box(bm, (width * 0.5 + inset_out, yp, zc), (0.14, win_w_y, min(win_h, dz * 0.58)))


def build_artdeco_tower() -> None:
    clear_scene()
    m_stone = make_pbr_mat("LimestoneFacade", (0.64, 0.62, 0.58), roughness=0.82)
    m_granite = make_pbr_mat("GraniteBase", (0.28, 0.27, 0.26), roughness=0.78)
    m_steel = make_pbr_mat("BrushedSteel", (0.58, 0.62, 0.66), roughness=0.28, metallic=0.88)
    m_glass = make_pbr_mat("WindowWarm", (0.14, 0.18, 0.24), roughness=0.16, metallic=0.35, emission=(0.95, 0.80, 0.52), emission_strength=0.65)
    m_awning = make_pbr_mat("StorefrontAwning", (0.12, 0.26, 0.20), roughness=0.86)

    bm_base = bmesh.new()
    # Ground podium with cornice
    add_box(bm_base, (0.0, 0.0, 3.0), (22.0, 22.0, 6.0), bevel=0.18)
    add_box(bm_base, (0.0, 0.0, 6.2), (22.8, 22.8, 0.5), bevel=0.08)
    # Recessed entrance frames
    add_box(bm_base, (0.0, -11.1, 2.2), (6.4, 0.5, 4.4), bevel=0.06)
    add_box(bm_base, (0.0, 11.1, 2.2), (6.4, 0.5, 4.4), bevel=0.06)
    finalize_mesh_obj("Podium", bm_base, m_granite)

    bm_awn = bmesh.new()
    add_box(bm_awn, (0.0, -11.8, 3.8), (6.8, 1.5, 0.22), rot_x=0.22, bevel=0.04)
    add_box(bm_awn, (0.0, 11.8, 3.8), (6.8, 1.5, 0.22), rot_x=-0.22, bevel=0.04)
    finalize_mesh_obj("Awnings", bm_awn, m_awning)

    bm_stone = bmesh.new()
    # Main tower shaft
    add_box(bm_stone, (0.0, 0.0, 22.0), (17.5, 17.5, 32.0), bevel=0.22)
    # Setback tier 1
    add_box(bm_stone, (0.0, 0.0, 44.0), (13.0, 13.0, 14.0), bevel=0.20)
    # Setback tier 2
    add_box(bm_stone, (0.0, 0.0, 55.0), (8.6, 8.6, 10.0), bevel=0.16)
    # Vertical Art Deco pilasters along shaft corners & centers
    for sx in (-8.8, 0.0, 8.8):
        add_box(bm_stone, (sx, -8.9, 22.0), (1.1, 0.45, 32.2), bevel=0.05)
        add_box(bm_stone, (sx, 8.9, 22.0), (1.1, 0.45, 32.2), bevel=0.05)
    for sy in (-8.8, 0.0, 8.8):
        add_box(bm_stone, (-8.9, sy, 22.0), (0.45, 1.1, 32.2), bevel=0.05)
        add_box(bm_stone, (8.9, sy, 22.0), (0.45, 1.1, 32.2), bevel=0.05)
    # Cornice bands
    add_box(bm_stone, (0.0, 0.0, 38.2), (18.2, 18.2, 0.55), bevel=0.08)
    add_box(bm_stone, (0.0, 0.0, 51.2), (13.6, 13.6, 0.50), bevel=0.08)
    finalize_mesh_obj("ArtDecoShaft", bm_stone, m_stone, uv_scale=0.12)

    bm_steel = bmesh.new()
    # Crown & spire
    add_box(bm_steel, (0.0, 0.0, 62.2), (6.0, 6.0, 4.6), bevel=0.18)
    add_box(bm_steel, (0.0, 0.0, 66.2), (3.4, 3.4, 3.8), bevel=0.12)
    add_box(bm_steel, (0.0, 0.0, 74.5), (0.55, 0.55, 13.5), bevel=0.06)
    add_box(bm_steel, (0.0, 0.0, 68.5), (1.6, 1.6, 1.2), bevel=0.08)
    finalize_mesh_obj("CrownSpire", bm_steel, m_steel)

    bm_win = bmesh.new()
    _add_window_grid(bm_win, 17.5, 17.5, 8.0, 36.5, 8, 4, 4, win_h=1.8, inset_out=0.08)
    _add_window_grid(bm_win, 13.0, 13.0, 39.5, 49.5, 3, 3, 3, win_h=1.6, inset_out=0.08)
    _add_window_grid(bm_win, 8.6, 8.6, 52.2, 58.8, 2, 2, 2, win_h=1.4, inset_out=0.08)
    finalize_mesh_obj("Windows", bm_win, m_glass)

    export_asset_glb("buildings_nyc", "bldg_nyc_artdeco_tower_01")


def build_glass_tower() -> None:
    clear_scene()
    m_curtain = make_pbr_mat("CurtainGlass", (0.12, 0.22, 0.30), roughness=0.08, metallic=0.62, emission=(0.55, 0.72, 0.90), emission_strength=0.35)
    m_mullion = make_pbr_mat("SteelMullion", (0.24, 0.26, 0.30), roughness=0.32, metallic=0.85)
    m_concrete = make_pbr_mat("ConcretePodium", (0.48, 0.49, 0.50), roughness=0.84)

    bm_pod = bmesh.new()
    add_box(bm_pod, (0.0, 0.0, 2.8), (20.0, 18.0, 5.6), bevel=0.14)
    add_box(bm_pod, (0.0, 0.0, 5.8), (20.8, 18.8, 0.5), bevel=0.08)
    # Rooftop mechanical penthouse
    add_box(bm_pod, (0.0, 0.0, 62.5), (10.5, 9.0, 5.0), bevel=0.14)
    finalize_mesh_obj("ConcreteStructure", bm_pod, m_concrete)

    bm_glass = bmesh.new()
    add_box(bm_glass, (0.0, 0.0, 26.0), (18.4, 16.4, 40.4), bevel=0.12)
    # Upper chamfered setback
    add_box(bm_glass, (0.0, 0.0, 53.0), (15.0, 13.6, 14.0), bevel=0.12)
    finalize_mesh_obj("GlassCore", bm_glass, m_curtain, uv_scale=0.18)

    bm_mul = bmesh.new()
    # Horizontal spandrel bands
    for z in range(8, 46, 4):
        add_box(bm_mul, (0.0, 0.0, float(z)), (18.9, 16.9, 0.55), bevel=0.04)
    for z in range(49, 61, 4):
        add_box(bm_mul, (0.0, 0.0, float(z)), (15.5, 14.1, 0.50), bevel=0.04)
    # Corner steel fins
    for sx in (-9.3, 9.3):
        for sy in (-8.3, 8.3):
            add_box(bm_mul, (sx, sy, 26.0), (0.65, 0.65, 41.0), bevel=0.05)
    # Center vertical mullions
    for sx in (-4.6, 0.0, 4.6):
        add_box(bm_mul, (sx, -8.3, 26.0), (0.30, 0.30, 40.8))
        add_box(bm_mul, (sx, 8.3, 26.0), (0.30, 0.30, 40.8))
    finalize_mesh_obj("Mullions", bm_mul, m_mullion)

    export_asset_glb("buildings_nyc", "bldg_nyc_glass_tower_01")


def build_brownstone_block() -> None:
    clear_scene()
    m_brick = make_pbr_mat("BrownstoneBrick", (0.44, 0.24, 0.18), roughness=0.88)
    m_stone = make_pbr_mat("StoneTrim", (0.54, 0.50, 0.45), roughness=0.82)
    m_iron = make_pbr_mat("WroughtIron", (0.12, 0.12, 0.14), roughness=0.45, metallic=0.80)
    m_awn = make_pbr_mat("RetailAwning", (0.66, 0.14, 0.14), roughness=0.85)
    m_win = make_pbr_mat("AptWindow", (0.14, 0.16, 0.20), roughness=0.18, metallic=0.25, emission=(1.0, 0.82, 0.55), emission_strength=0.55)
    m_wood = make_pbr_mat("WaterTowerWood", (0.34, 0.24, 0.16), roughness=0.90)

    bm_brick = bmesh.new()
    add_box(bm_brick, (0.0, 0.0, 8.5), (18.0, 12.0, 17.0), bevel=0.14)
    finalize_mesh_obj("BrickBody", bm_brick, m_brick, uv_scale=0.22)

    bm_stone = bmesh.new()
    # Ground plinth & storefronts
    add_box(bm_stone, (0.0, 0.0, 0.6), (18.5, 12.5, 1.2), bevel=0.06)
    # Upper cornice & parapet coping
    add_box(bm_stone, (0.0, 0.0, 17.2), (18.8, 12.8, 0.75), bevel=0.08)
    add_box(bm_stone, (0.0, 0.0, 17.9), (18.2, 12.2, 0.55), bevel=0.04)
    # Mid floor belt courses
    for z in (4.2, 8.4, 12.6):
        add_box(bm_stone, (0.0, 0.0, z), (18.3, 12.3, 0.26), bevel=0.03)
    finalize_mesh_obj("StoneTrim", bm_stone, m_stone)

    bm_awn = bmesh.new()
    for sx in (-5.4, 0.0, 5.4):
        add_box(bm_awn, (sx, -6.7, 3.6), (4.6, 1.5, 0.22), rot_x=0.26, bevel=0.04)
    finalize_mesh_obj("StoreAwnings", bm_awn, m_awn)

    bm_win = bmesh.new()
    _add_window_grid(bm_win, 18.0, 12.0, 5.2, 16.0, 3, 5, 2, win_h=1.7, inset_out=0.08)
    # Ground-floor storefront display windows
    for sx in (-5.4, 0.0, 5.4):
        add_box(bm_win, (sx, -6.08, 2.0), (4.0, 0.14, 2.4))
    finalize_mesh_obj("Windows", bm_win, m_win)

    bm_iron = bmesh.new()
    # Classic fire escape balconies on front face
    for z in (6.1, 10.3, 14.5):
        add_box(bm_iron, (-3.6, -6.55, z), (3.8, 0.95, 0.12))
        add_box(bm_iron, (-3.6, -7.0, z + 0.55), (3.8, 0.08, 1.0))
        add_box(bm_iron, (3.6, -6.55, z), (3.8, 0.95, 0.12))
        add_box(bm_iron, (3.6, -7.0, z + 0.55), (3.8, 0.08, 1.0))
    # Water tower steel legs
    for lx in (4.8, 6.4):
        for ly in (-2.0, -0.4):
            add_box(bm_iron, (lx, ly, 19.3), (0.18, 0.18, 2.8))
    finalize_mesh_obj("FireEscapes", bm_iron, m_iron)

    bm_wood = bmesh.new()
    # Iconic NYC rooftop wooden water tower barrel & conical cap
    add_box(bm_wood, (5.6, -1.2, 22.1), (2.4, 2.4, 3.0), bevel=0.45)
    add_box(bm_wood, (5.6, -1.2, 23.9), (1.9, 1.9, 0.8), bevel=0.32)
    finalize_mesh_obj("WaterTower", bm_wood, m_wood)

    export_asset_glb("buildings_nyc", "bldg_nyc_brownstone_block_01")


def build_corner_plaza() -> None:
    clear_scene()
    m_limestone = make_pbr_mat("PlazaLimestone", (0.70, 0.67, 0.60), roughness=0.80)
    m_copper = make_pbr_mat("AgedCopper", (0.24, 0.44, 0.38), roughness=0.42, metallic=0.65)
    m_glass = make_pbr_mat("LobbyGlass", (0.14, 0.20, 0.26), roughness=0.14, metallic=0.40, emission=(0.88, 0.84, 0.72), emission_strength=0.45)
    m_steel = make_pbr_mat("RooftopSteel", (0.36, 0.38, 0.40), roughness=0.50, metallic=0.72)

    bm_stone = bmesh.new()
    # Arcade base columns
    add_box(bm_stone, (0.0, 0.0, 12.0), (16.5, 16.5, 24.0), bevel=0.18)
    add_box(bm_stone, (0.0, 0.0, 27.5), (12.6, 12.6, 7.2), bevel=0.16)
    for sx in (-8.3, -4.2, 0.0, 4.2, 8.3):
        add_box(bm_stone, (sx, -8.55, 3.2), (1.1, 0.9, 6.4), bevel=0.06)
        add_box(bm_stone, (sx, 8.55, 3.2), (1.1, 0.9, 6.4), bevel=0.06)
    add_box(bm_stone, (0.0, 0.0, 6.6), (17.5, 17.5, 0.55), bevel=0.08)
    finalize_mesh_obj("LimestoneBody", bm_stone, m_limestone, uv_scale=0.16)

    bm_cop = bmesh.new()
    add_box(bm_cop, (0.0, 0.0, 24.3), (17.2, 17.2, 0.70), bevel=0.10)
    add_box(bm_cop, (0.0, 0.0, 31.3), (13.2, 13.2, 0.65), bevel=0.10)
    finalize_mesh_obj("CopperCornice", bm_cop, m_copper)

    bm_win = bmesh.new()
    _add_window_grid(bm_win, 16.5, 16.5, 8.2, 22.8, 4, 4, 4, win_h=1.8, inset_out=0.08)
    _add_window_grid(bm_win, 12.6, 12.6, 25.4, 30.2, 1, 3, 3, win_h=1.9, inset_out=0.08)
    finalize_mesh_obj("Windows", bm_win, m_glass)

    bm_st = bmesh.new()
    add_box(bm_st, (-2.6, 0.0, 32.1), (3.4, 2.8, 1.4), bevel=0.06)
    add_box(bm_st, (2.4, 1.2, 31.9), (2.2, 2.0, 1.1), bevel=0.06)
    add_box(bm_st, (0.0, 0.0, 35.6), (0.35, 0.35, 8.2))
    finalize_mesh_obj("RooftopHVAC", bm_st, m_steel)

    export_asset_glb("buildings_nyc", "bldg_nyc_corner_plaza_01")


def build_nyc_suspension_bridge() -> None:
    """Wide-span Manhattan/Brooklyn suspension arch bridge over a 16.8m+ avenue (clearance >= 10.5m)."""
    clear_scene()
    m_concrete = make_pbr_mat("BridgeGranite", (0.58, 0.56, 0.52), roughness=0.84)
    m_steel = make_pbr_mat("BridgeSteel", (0.34, 0.38, 0.42), roughness=0.38, metallic=0.82)
    m_lamp = make_pbr_mat("BridgeLampGlow", (0.98, 0.88, 0.66), roughness=0.25, emission=(1.0, 0.86, 0.58), emission_strength=1.4)

    half_span_x = 12.2  # 24.4 m clear center opening for 16.8 m NYC avenue + shoulders
    tower_h = 26.0
    deck_z = 11.4  # clearance well above rally cars and cameras

    bm_con = bmesh.new()
    # Left and right twin gothic masonry towers
    for sx in (-half_span_x, half_span_x):
        add_box(bm_con, (sx, -4.4, tower_h * 0.5), (2.6, 2.2, tower_h), bevel=0.14)
        add_box(bm_con, (sx, 4.4, tower_h * 0.5), (2.6, 2.2, tower_h), bevel=0.14)
        # Upper crossbeam connecting front/back legs
        add_box(bm_con, (sx, 0.0, tower_h - 1.8), (2.8, 11.4, 2.4), bevel=0.12)
        add_box(bm_con, (sx, 0.0, tower_h + 0.2), (3.2, 11.8, 0.9), bevel=0.08)
        # Base plinths
        add_box(bm_con, (sx, 0.0, 1.0), (3.8, 12.2, 2.0), bevel=0.12)
    finalize_mesh_obj("SuspensionTowers", bm_con, m_concrete, uv_scale=0.14)

    bm_st = bmesh.new()
    # High-level cross girder truss & upper railings
    add_box(bm_st, (0.0, -4.6, deck_z), (half_span_x * 2.0 + 3.0, 0.7, 1.2), bevel=0.05)
    add_box(bm_st, (0.0, 4.6, deck_z), (half_span_x * 2.0 + 3.0, 0.7, 1.2), bevel=0.05)
    add_box(bm_st, (0.0, 0.0, deck_z - 0.35), (half_span_x * 2.0 + 2.0, 8.6, 0.45))
    # Parabolic main suspension cables + vertical suspender rods
    segs = 10
    for sy in (-4.4, 4.4):
        for i in range(segs):
            t0 = -1.0 + 2.0 * (i / float(segs))
            t1 = -1.0 + 2.0 * ((i + 1) / float(segs))
            x0 = t0 * half_span_x
            x1 = t1 * half_span_x
            z0 = (deck_z + 1.4) + (tower_h - 2.0 - (deck_z + 1.4)) * (t0 * t0)
            z1 = (deck_z + 1.4) + (tower_h - 2.0 - (deck_z + 1.4)) * (t1 * t1)
            xc = 0.5 * (x0 + x1)
            zc = 0.5 * (z0 + z1)
            dx = x1 - x0
            dz = z1 - z0
            seg_len = math.sqrt(dx * dx + dz * dz) + 0.12
            pitch = -math.atan2(dz, dx)
            add_box(bm_st, (xc, sy, zc), (seg_len, 0.32, 0.32), rot_y=pitch)
            if 0 < i < segs:
                rod_h = max(0.4, z0 - deck_z)
                add_box(bm_st, (x0, sy, deck_z + rod_h * 0.5), (0.14, 0.14, rod_h))
    finalize_mesh_obj("SuspensionSteel", bm_st, m_steel)

    bm_l = bmesh.new()
    for sx in (-half_span_x, half_span_x):
        add_box(bm_l, (sx, -5.6, tower_h + 0.9), (0.7, 0.7, 0.7))
        add_box(bm_l, (sx, 5.6, tower_h + 0.9), (0.7, 0.7, 0.7))
    finalize_mesh_obj("TowerBeacons", bm_l, m_lamp)

    export_asset_glb("bridges", "bridge_nyc_suspension_01")


def main() -> None:
    build_artdeco_tower()
    build_glass_tower()
    build_brownstone_block()
    build_corner_plaza()
    build_nyc_suspension_bridge()


if __name__ == "__main__":
    main()
