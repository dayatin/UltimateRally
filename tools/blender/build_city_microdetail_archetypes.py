"""Blender 3.4.1 generator for S4.1.2 Urban Building Overhaul (12 new archetypes).

Expands each city (NYC, Desert City, Russian City) to 8 distinct GLB archetypes
with recessed shopfronts, entry doors, signage boards, bracketed awnings,
cornices, fire escapes (NYC), mashrabiya/archways (Desert), pilasters/snow-drifts
(Russian), and rooftop HVAC/water towers. Every building stays within 3 material
slots (Facade, MetalTrim, ParallaxWindow) with baked vertex AO.

Coordinate convention: Blender Z-up -> glTF Y-up (`export_yup=True`), ground pivot Z=0.
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import bmesh

SCRIPT_DIR = Path(__file__).resolve().parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

from mathutils import Matrix

from blender_pipeline import (
    add_box,
    clear_scene,
    consolidate_scene_materials,
    export_asset_glb,
    finalize_mesh_obj,
    make_pbr_mat,
)


def add_cylinder(bm: bmesh.types.BMesh, center: tuple[float, float, float], radius: float, height: float, segs: int = 12) -> None:
    bmesh.ops.create_cone(
        bm,
        cap_ends=True,
        cap_tris=False,
        segments=segs,
        radius1=radius,
        radius2=radius,
        depth=height,
        matrix=Matrix.Translation(center),
    )


def _add_street_shopfront(
    bm_facade: bmesh.types.BMesh,
    bm_trim: bmesh.types.BMesh,
    bm_glass: bmesh.types.BMesh,
    width: float,
    depth: float,
    bays: int = 3,
    awning_z: float = 3.8,
) -> None:
    """Add recessed ground-floor shopfronts, entry doors, signage fascia & bracketed awnings."""
    step_x = (width * 0.84) / max(1, bays)
    x0 = -width * 0.42 + step_x * 0.5
    for side in (-1.0, 1.0):
        fy = side * (depth * 0.5)
        # Signage fascia board above storefronts
        add_box(bm_trim, (0.0, fy + side * 0.14, awning_z + 0.65), (width * 0.88, 0.20, 0.62), bevel=0.03)
        # Sloped bracketed awning
        add_box(bm_trim, (0.0, fy + side * 0.82, awning_z), (width * 0.84, 1.45, 0.14), rot_x=-side * 0.22, bevel=0.02)
        for bx in range(bays + 1):
            px = -width * 0.42 + bx * step_x
            # Vertical shopfront pilaster & awning support bracket
            add_box(bm_facade, (px, fy + side * 0.18, 2.1), (0.55, 0.45, 4.2), bevel=0.04)
            add_box(bm_trim, (px, fy + side * 0.55, awning_z - 0.35), (0.12, 0.90, 0.12), rot_x=side * 0.48)
        for bi in range(bays):
            cx = x0 + bi * step_x
            # Recessed storefront glazing + central entry door frame
            add_box(bm_glass, (cx, fy - side * 0.05, 1.9), (step_x * 0.78, 0.16, 3.2))
            add_box(bm_trim, (cx, fy + side * 0.04, 1.25), (1.15, 0.22, 2.5), bevel=0.02)


def _add_rooftop_hvac(bm_trim: bmesh.types.BMesh, roof_z: float, width: float, depth: float) -> None:
    """Add mechanical penthouse, dual rooftop HVAC chillers & ducting."""
    add_box(bm_trim, (-width * 0.18, 0.0, roof_z + 1.1), (width * 0.28, depth * 0.26, 2.2), bevel=0.06)
    add_box(bm_trim, (width * 0.20, -depth * 0.14, roof_z + 0.65), (2.4, 1.8, 1.3), bevel=0.05)
    add_box(bm_trim, (width * 0.20, depth * 0.14, roof_z + 0.65), (2.4, 1.8, 1.3), bevel=0.05)
    add_box(bm_trim, (0.0, 0.0, roof_z + 0.35), (width * 0.34, 0.55, 0.45))


def _add_nyc_fire_escape(bm_trim: bmesh.types.BMesh, x_pos: float, y_face: float, floors: int, z_base: float, dz: float) -> None:
    """Add classic Manhattan zigzag steel fire-escape balconies & diagonal ladders."""
    for f in range(floors):
        zf = z_base + f * dz
        add_box(bm_trim, (x_pos, y_face - 0.55, zf), (3.4, 1.05, 0.12))
        add_box(bm_trim, (x_pos, y_face - 1.02, zf + 0.50), (3.4, 0.08, 0.92))
        add_box(bm_trim, (x_pos - 1.66, y_face - 0.55, zf + 0.50), (0.08, 1.02, 0.92))
        add_box(bm_trim, (x_pos + 1.66, y_face - 0.55, zf + 0.50), (0.08, 1.02, 0.92))
        if f < floors - 1:
            diag_sign = 1.0 if (f % 2 == 0) else -1.0
            add_box(bm_trim, (x_pos, y_face - 0.65, zf + dz * 0.5), (0.28, 0.10, dz * 1.12), rot_y=diag_sign * 0.55)


def _add_water_tower(bm_facade: bmesh.types.BMesh, bm_trim: bmesh.types.BMesh, cx: float, cy: float, roof_z: float) -> None:
    """Add classic NYC wooden rooftop water tower on steel stilts."""
    for sx in (-0.85, 0.85):
        for sy in (-0.85, 0.85):
            add_box(bm_trim, (cx + sx, cy + sy, roof_z + 1.4), (0.16, 0.16, 2.8))
    add_cylinder(bm_facade, (cx, cy, roof_z + 4.3), 1.45, 3.2, segs=12)
    add_cylinder(bm_trim, (cx, cy, roof_z + 6.4), 1.62, 1.1, segs=12)


def _add_window_bands(bm_glass: bmesh.types.BMesh, w: float, d: float, z0: float, z1: float, floors: int, cols_x: int) -> None:
    dz = (z1 - z0) / max(1, floors)
    step_x = (w * 0.82) / max(1, cols_x)
    x0 = -w * 0.41 + step_x * 0.5
    for f in range(floors):
        zc = z0 + (f + 0.5) * dz
        for cx in range(cols_x):
            xp = x0 + cx * step_x
            add_box(bm_glass, (xp, -d * 0.5 - 0.05, zc), (step_x * 0.68, 0.12, min(1.85, dz * 0.58)))
            add_box(bm_glass, (xp, d * 0.5 + 0.05, zc), (step_x * 0.68, 0.12, min(1.85, dz * 0.58)))
        add_box(bm_glass, (-w * 0.5 - 0.05, 0.0, zc), (0.12, d * 0.72, min(1.85, dz * 0.58)))
        add_box(bm_glass, (w * 0.5 + 0.05, 0.0, zc), (0.12, d * 0.72, min(1.85, dz * 0.58)))


# ---------------------------------------------------------------------------
# NEW YORK CITY (+4 archetypes -> 8 total)
# ---------------------------------------------------------------------------
def build_nyc_soho_loft() -> None:
    clear_scene()
    m_fac = make_pbr_mat("SoHoCastIron", (0.72, 0.70, 0.66), roughness=0.76)
    m_trim = make_pbr_mat("DarkIronTrim", (0.16, 0.18, 0.20), roughness=0.38, metallic=0.82)
    m_win = make_pbr_mat("LoftWindowGlass", (0.14, 0.22, 0.30), roughness=0.10, metallic=0.50)

    bm_f, bm_t, bm_g = bmesh.new(), bmesh.new(), bmesh.new()
    add_box(bm_f, (0.0, 0.0, 11.5), (18.0, 13.0, 23.0), bevel=0.14)
    add_box(bm_f, (0.0, 0.0, 23.4), (19.0, 14.0, 0.85), bevel=0.08) # Projecting roof cornice
    for sx in (-8.4, -4.2, 0.0, 4.2, 8.4):
        add_box(bm_f, (sx, -6.62, 13.5), (0.62, 0.32, 19.0), bevel=0.04)
        add_box(bm_f, (sx, 6.62, 13.5), (0.62, 0.32, 19.0), bevel=0.04)
    _add_street_shopfront(bm_f, bm_t, bm_g, 18.0, 13.0, bays=4)
    _add_window_bands(bm_g, 18.0, 13.0, 5.2, 22.0, floors=5, cols_x=4)
    _add_nyc_fire_escape(bm_t, -4.2, -6.55, floors=4, z_base=6.4, dz=3.4)
    _add_rooftop_hvac(bm_t, 23.8, 18.0, 13.0)

    finalize_mesh_obj("SoHoBody", bm_f, m_fac, uv_scale=0.16)
    finalize_mesh_obj("SoHoTrim", bm_t, m_trim)
    finalize_mesh_obj("SoHoWindows", bm_g, m_win)
    consolidate_scene_materials(3)
    export_asset_glb("buildings_nyc", "bldg_nyc_soho_loft_01")


def build_nyc_tenement() -> None:
    clear_scene()
    m_fac = make_pbr_mat("ManhattanRedBrick", (0.56, 0.28, 0.22), roughness=0.86)
    m_trim = make_pbr_mat("TenementIronTrim", (0.15, 0.16, 0.18), roughness=0.40, metallic=0.80)
    m_win = make_pbr_mat("TenementWindow", (0.14, 0.20, 0.26), roughness=0.12, metallic=0.45)

    bm_f, bm_t, bm_g = bmesh.new(), bmesh.new(), bmesh.new()
    add_box(bm_f, (0.0, 0.0, 9.5), (16.0, 12.0, 19.0), bevel=0.12)
    add_box(bm_f, (0.0, 0.0, 19.35), (16.8, 12.8, 0.72), bevel=0.06)
    _add_street_shopfront(bm_f, bm_t, bm_g, 16.0, 12.0, bays=3)
    _add_window_bands(bm_g, 16.0, 12.0, 5.0, 18.2, floors=4, cols_x=4)
    _add_nyc_fire_escape(bm_t, 3.2, -6.05, floors=3, z_base=6.0, dz=3.3)
    _add_water_tower(bm_f, bm_t, -4.2, 2.0, 19.7)
    _add_rooftop_hvac(bm_t, 19.7, 14.0, 10.0)

    finalize_mesh_obj("TenementBrick", bm_f, m_fac, uv_scale=0.18)
    finalize_mesh_obj("TenementIron", bm_t, m_trim)
    finalize_mesh_obj("TenementWindows", bm_g, m_win)
    consolidate_scene_materials(3)
    export_asset_glb("buildings_nyc", "bldg_nyc_tenement_01")


def build_nyc_flatiron() -> None:
    clear_scene()
    m_fac = make_pbr_mat("MidtownLimestone", (0.72, 0.68, 0.60), roughness=0.80)
    m_trim = make_pbr_mat("BronzeSteelTrim", (0.28, 0.30, 0.34), roughness=0.32, metallic=0.84)
    m_win = make_pbr_mat("OfficeWindowGlass", (0.14, 0.24, 0.34), roughness=0.10, metallic=0.58)

    bm_f, bm_t, bm_g = bmesh.new(), bmesh.new(), bmesh.new()
    add_box(bm_f, (0.0, 0.0, 21.0), (14.0, 18.0, 42.0), bevel=0.35)
    add_box(bm_f, (0.0, 0.0, 42.4), (15.0, 19.0, 0.90), bevel=0.08)
    for zc in (6.0, 24.0, 36.0):
        add_box(bm_f, (0.0, 0.0, zc), (14.6, 18.6, 0.50), bevel=0.05)
    _add_street_shopfront(bm_f, bm_t, bm_g, 14.0, 18.0, bays=3)
    _add_window_bands(bm_g, 14.0, 18.0, 6.8, 41.0, floors=10, cols_x=3)
    _add_rooftop_hvac(bm_t, 42.8, 13.0, 16.0)

    finalize_mesh_obj("FlatironStone", bm_f, m_fac, uv_scale=0.14)
    finalize_mesh_obj("FlatironTrim", bm_t, m_trim)
    finalize_mesh_obj("FlatironWindows", bm_g, m_win)
    consolidate_scene_materials(3)
    export_asset_glb("buildings_nyc", "bldg_nyc_flatiron_01")


def build_nyc_financial_tower() -> None:
    clear_scene()
    m_fac = make_pbr_mat("GraniteCladding", (0.34, 0.36, 0.40), roughness=0.72)
    m_trim = make_pbr_mat("BrushedSteelFins", (0.52, 0.56, 0.62), roughness=0.26, metallic=0.88)
    m_win = make_pbr_mat("FinancialCurtainGlass", (0.12, 0.24, 0.36), roughness=0.08, metallic=0.65)

    bm_f, bm_t, bm_g = bmesh.new(), bmesh.new(), bmesh.new()
    add_box(bm_f, (0.0, 0.0, 3.2), (21.0, 17.0, 6.4), bevel=0.16)
    add_box(bm_g, (0.0, 0.0, 25.0), (18.4, 14.8, 38.0), bevel=0.18)
    add_box(bm_g, (0.0, 0.0, 50.0), (13.6, 11.2, 14.0), bevel=0.14)
    for sx in (-8.4, -4.2, 0.0, 4.2, 8.4):
        add_box(bm_t, (sx, -7.52, 25.0), (0.36, 0.35, 38.2))
        add_box(bm_t, (sx, 7.52, 25.0), (0.36, 0.35, 38.2))
    _add_street_shopfront(bm_f, bm_t, bm_g, 21.0, 17.0, bays=4)
    _add_rooftop_hvac(bm_t, 57.0, 12.0, 10.0)
    add_box(bm_t, (0.0, 0.0, 63.0), (0.48, 0.48, 12.0))

    finalize_mesh_obj("FinBase", bm_f, m_fac, uv_scale=0.14)
    finalize_mesh_obj("FinSteel", bm_t, m_trim)
    finalize_mesh_obj("FinGlass", bm_g, m_win)
    consolidate_scene_materials(3)
    export_asset_glb("buildings_nyc", "bldg_nyc_financial_01")


# ---------------------------------------------------------------------------
# DESERT CITY (+4 archetypes -> 8 total)
# ---------------------------------------------------------------------------
def build_desert_mashrabiya() -> None:
    clear_scene()
    m_fac = make_pbr_mat("DesertLimestone", (0.80, 0.70, 0.54), roughness=0.84)
    m_trim = make_pbr_mat("MashrabiyaBronze", (0.54, 0.38, 0.22), roughness=0.34, metallic=0.78)
    m_win = make_pbr_mat("DesertSolarWindow", (0.14, 0.28, 0.34), roughness=0.10, metallic=0.62)

    bm_f, bm_t, bm_g = bmesh.new(), bmesh.new(), bmesh.new()
    add_box(bm_f, (0.0, 0.0, 16.0), (17.0, 14.0, 32.0), bevel=0.16)
    add_box(bm_f, (0.0, 0.0, 32.4), (17.8, 14.8, 0.85), bevel=0.06)
    # Mashrabiya lattice sunscreen frames along front & back facades
    for sx in (-6.0, -2.0, 2.0, 6.0):
        add_box(bm_t, (sx, -7.22, 18.5), (0.28, 0.32, 24.0))
        add_box(bm_t, (sx, 7.22, 18.5), (0.28, 0.32, 24.0))
    for sz in (9.0, 14.0, 19.0, 24.0, 29.0):
        add_box(bm_t, (0.0, -7.22, sz), (16.4, 0.32, 0.30))
        add_box(bm_t, (0.0, 7.22, sz), (16.4, 0.32, 0.30))
    _add_street_shopfront(bm_f, bm_t, bm_g, 17.0, 14.0, bays=4)
    _add_window_bands(bm_g, 17.0, 14.0, 6.2, 30.8, floors=7, cols_x=4)
    _add_rooftop_hvac(bm_t, 32.8, 15.0, 12.0)

    finalize_mesh_obj("MashrabiyaStone", bm_f, m_fac, uv_scale=0.16)
    finalize_mesh_obj("MashrabiyaLattice", bm_t, m_trim)
    finalize_mesh_obj("MashrabiyaGlass", bm_g, m_win)
    consolidate_scene_materials(3)
    export_asset_glb("buildings_desert_city", "bldg_desert_mashrabiya_01")


def build_desert_courtyard_villa() -> None:
    clear_scene()
    m_fac = make_pbr_mat("SandstoneStucco", (0.82, 0.72, 0.56), roughness=0.88)
    m_trim = make_pbr_mat("ArchwayTerracottaTrim", (0.58, 0.36, 0.24), roughness=0.72, metallic=0.25)
    m_win = make_pbr_mat("VillaWindowGlass", (0.16, 0.24, 0.30), roughness=0.12, metallic=0.52)

    bm_f, bm_t, bm_g = bmesh.new(), bmesh.new(), bmesh.new()
    add_box(bm_f, (0.0, 0.0, 6.0), (20.0, 13.0, 12.0), bevel=0.16)
    add_box(bm_f, (0.0, 1.5, 14.0), (14.0, 9.0, 5.0), bevel=0.12)
    # Street-level arched colonnade piers
    for sx in (-8.4, -4.2, 0.0, 4.2, 8.4):
        add_box(bm_f, (sx, -7.2, 2.6), (0.92, 0.92, 5.2), bevel=0.05)
    add_box(bm_t, (0.0, -7.2, 5.3), (18.4, 1.1, 0.65), bevel=0.05)
    add_box(bm_t, (0.0, 0.0, 12.3), (20.8, 13.8, 0.65), bevel=0.06)
    _add_street_shopfront(bm_f, bm_t, bm_g, 20.0, 13.0, bays=4)
    _add_window_bands(bm_g, 20.0, 13.0, 6.0, 11.4, floors=2, cols_x=4)
    _add_rooftop_hvac(bm_t, 16.5, 12.0, 8.0)

    finalize_mesh_obj("VillaStucco", bm_f, m_fac, uv_scale=0.18)
    finalize_mesh_obj("VillaTrim", bm_t, m_trim)
    finalize_mesh_obj("VillaWindows", bm_g, m_win)
    consolidate_scene_materials(3)
    export_asset_glb("buildings_desert_city", "bldg_desert_courtyard_villa_01")


def build_desert_hotel() -> None:
    clear_scene()
    m_fac = make_pbr_mat("DesertTravertine", (0.80, 0.74, 0.62), roughness=0.80)
    m_trim = make_pbr_mat("HotelChampagneGold", (0.76, 0.62, 0.34), roughness=0.28, metallic=0.85)
    m_win = make_pbr_mat("HotelTintedGlass", (0.14, 0.28, 0.36), roughness=0.08, metallic=0.66)

    bm_f, bm_t, bm_g = bmesh.new(), bmesh.new(), bmesh.new()
    add_box(bm_f, (0.0, 0.0, 12.0), (22.0, 15.0, 24.0), bevel=0.18)
    add_box(bm_f, (0.0, 0.0, 28.5), (16.5, 12.0, 10.0), bevel=0.16)
    for z in (5.6, 12.0, 18.4, 24.3, 33.8):
        add_box(bm_t, (0.0, 0.0, z), (22.8 if z < 25.0 else 17.2, 15.8 if z < 25.0 else 12.8, 0.50), bevel=0.05)
    _add_street_shopfront(bm_f, bm_t, bm_g, 22.0, 15.0, bays=4)
    _add_window_bands(bm_g, 22.0, 15.0, 6.2, 23.4, floors=5, cols_x=5)
    _add_window_bands(bm_g, 16.5, 12.0, 25.0, 33.0, floors=2, cols_x=4)
    _add_rooftop_hvac(bm_t, 34.0, 14.0, 10.0)

    finalize_mesh_obj("HotelStone", bm_f, m_fac, uv_scale=0.15)
    finalize_mesh_obj("HotelBrass", bm_t, m_trim)
    finalize_mesh_obj("HotelGlass", bm_g, m_win)
    consolidate_scene_materials(3)
    export_asset_glb("buildings_desert_city", "bldg_desert_hotel_01")


def build_desert_emirate_tower() -> None:
    clear_scene()
    m_fac = make_pbr_mat("EmirateSandstone", (0.76, 0.68, 0.56), roughness=0.78)
    m_trim = make_pbr_mat("EmirateGoldDiagrid", (0.80, 0.66, 0.34), roughness=0.24, metallic=0.88)
    m_win = make_pbr_mat("EmirateSolarGlass", (0.12, 0.28, 0.38), roughness=0.08, metallic=0.68)

    bm_f, bm_t, bm_g = bmesh.new(), bmesh.new(), bmesh.new()
    add_box(bm_f, (0.0, 0.0, 3.0), (20.0, 16.0, 6.0), bevel=0.18)
    add_box(bm_g, (0.0, 0.0, 28.0), (15.6, 13.4, 44.0), bevel=0.22)
    add_box(bm_g, (0.0, 0.0, 56.0), (10.4, 9.2, 14.0), bevel=0.18)
    for z in (14.0, 26.0, 38.0, 50.0, 63.2):
        w = 16.2 if z < 51.0 else 11.0
        d = 14.0 if z < 51.0 else 9.8
        add_box(bm_t, (0.0, 0.0, z), (w, d, 0.58), bevel=0.05)
    add_box(bm_t, (0.0, 0.0, 69.5), (0.52, 0.52, 13.0))
    _add_street_shopfront(bm_f, bm_t, bm_g, 20.0, 16.0, bays=4)

    finalize_mesh_obj("EmirateBase", bm_f, m_fac, uv_scale=0.15)
    finalize_mesh_obj("EmirateGold", bm_t, m_trim)
    finalize_mesh_obj("EmirateGlass", bm_g, m_win)
    consolidate_scene_materials(3)
    export_asset_glb("buildings_desert_city", "bldg_desert_emirate_tower_01")


# ---------------------------------------------------------------------------
# RUSSIAN CITY (+4 archetypes -> 8 total)
# ---------------------------------------------------------------------------
def build_russian_winter_palace() -> None:
    clear_scene()
    m_fac = make_pbr_mat("BaroqueTurquoisePlaster", (0.38, 0.56, 0.58), roughness=0.82)
    m_trim = make_pbr_mat("SnowPilasterTrim", (0.76, 0.79, 0.84), roughness=0.84)
    m_win = make_pbr_mat("PalaceWindowGlass", (0.16, 0.22, 0.30), roughness=0.12, metallic=0.52)

    bm_f, bm_t, bm_g = bmesh.new(), bmesh.new(), bmesh.new()
    add_box(bm_f, (0.0, 0.0, 9.5), (22.0, 13.0, 19.0), bevel=0.14)
    # Fluted Baroque pilasters & snow-draped cornice
    for sx in (-9.6, -6.4, -3.2, 0.0, 3.2, 6.4, 9.6):
        add_box(bm_t, (sx, -6.68, 10.5), (0.68, 0.42, 16.0), bevel=0.04)
        add_box(bm_t, (sx, 6.68, 10.5), (0.68, 0.42, 16.0), bevel=0.04)
    add_box(bm_t, (0.0, 0.0, 19.45), (23.0, 14.0, 0.90), bevel=0.08) # Snow-drift cornice
    add_box(bm_t, (0.0, -6.5, 21.0), (10.5, 1.2, 2.4), bevel=0.12)    # Central pediment
    _add_street_shopfront(bm_f, bm_t, bm_g, 22.0, 13.0, bays=4)
    _add_window_bands(bm_g, 22.0, 13.0, 5.2, 18.2, floors=4, cols_x=6)
    _add_rooftop_hvac(bm_t, 19.9, 18.0, 10.0)

    finalize_mesh_obj("WinterPalaceBody", bm_f, m_fac, uv_scale=0.16)
    finalize_mesh_obj("WinterPalacePilasters", bm_t, m_trim)
    finalize_mesh_obj("WinterPalaceWindows", bm_g, m_win)
    consolidate_scene_materials(3)
    export_asset_glb("buildings_russian_city", "bldg_russian_winter_palace_01")


def build_russian_imperial_arcade() -> None:
    clear_scene()
    m_fac = make_pbr_mat("ImperialSandstone", (0.76, 0.70, 0.60), roughness=0.84)
    m_trim = make_pbr_mat("ArcadeSnowGoldTrim", (0.74, 0.77, 0.82), roughness=0.76, metallic=0.22)
    m_win = make_pbr_mat("ArcadeVaultGlass", (0.16, 0.24, 0.34), roughness=0.10, metallic=0.58)

    bm_f, bm_t, bm_g = bmesh.new(), bmesh.new(), bmesh.new()
    add_box(bm_f, (0.0, 0.0, 8.5), (24.0, 14.0, 17.0), bevel=0.16)
    add_box(bm_t, (0.0, 0.0, 17.4), (24.8, 14.8, 0.82), bevel=0.06)
    # Ribbed glass barrel vault skylight + snow-dusted eaves
    add_box(bm_g, (0.0, 0.0, 19.4), (21.0, 9.0, 3.2), bevel=0.32)
    for sx in (-8.0, -4.0, 0.0, 4.0, 8.0):
        add_box(bm_t, (sx, 0.0, 19.5), (0.45, 9.4, 3.4), bevel=0.05)
    _add_street_shopfront(bm_f, bm_t, bm_g, 24.0, 14.0, bays=5)
    _add_window_bands(bm_g, 24.0, 14.0, 5.2, 16.4, floors=3, cols_x=5)

    finalize_mesh_obj("ArcadeStone", bm_f, m_fac, uv_scale=0.16)
    finalize_mesh_obj("ArcadeTrim", bm_t, m_trim)
    finalize_mesh_obj("ArcadeGlass", bm_g, m_win)
    consolidate_scene_materials(3)
    export_asset_glb("buildings_russian_city", "bldg_russian_imperial_arcade_01")


def build_russian_constructivist() -> None:
    clear_scene()
    m_fac = make_pbr_mat("ConstructivistPlaster", (0.64, 0.56, 0.50), roughness=0.86)
    m_trim = make_pbr_mat("ConstructivistSteelSnow", (0.70, 0.74, 0.80), roughness=0.62, metallic=0.35)
    m_win = make_pbr_mat("ConstructivistRibbonGlass", (0.14, 0.22, 0.30), roughness=0.10, metallic=0.56)

    bm_f, bm_t, bm_g = bmesh.new(), bmesh.new(), bmesh.new()
    add_box(bm_f, (0.0, 0.0, 12.5), (18.0, 13.0, 25.0), bevel=0.12)
    # Iconic cantilevered horizontal bay & corner cylinder drum
    add_box(bm_f, (-3.0, -7.2, 15.0), (11.0, 2.2, 14.0), bevel=0.10)
    add_cylinder(bm_g, (7.6, -5.6, 13.0), 2.8, 22.0, segs=12)
    add_box(bm_t, (0.0, 0.0, 25.35), (18.6, 13.6, 0.65), bevel=0.06)
    _add_street_shopfront(bm_f, bm_t, bm_g, 18.0, 13.0, bays=4)
    _add_window_bands(bm_g, 18.0, 13.0, 5.2, 24.0, floors=6, cols_x=4)
    _add_rooftop_hvac(bm_t, 25.7, 16.0, 11.0)

    finalize_mesh_obj("ConstructivistBody", bm_f, m_fac, uv_scale=0.16)
    finalize_mesh_obj("ConstructivistTrim", bm_t, m_trim)
    finalize_mesh_obj("ConstructivistGlass", bm_g, m_win)
    consolidate_scene_materials(3)
    export_asset_glb("buildings_russian_city", "bldg_russian_constructivist_01")


def build_russian_moscow_tower() -> None:
    clear_scene()
    m_fac = make_pbr_mat("MoscowGraniteBase", (0.36, 0.38, 0.44), roughness=0.72)
    m_trim = make_pbr_mat("MoscowChromeSnowTrim", (0.64, 0.70, 0.78), roughness=0.28, metallic=0.82)
    m_win = make_pbr_mat("MoscowIceGlass", (0.14, 0.26, 0.40), roughness=0.08, metallic=0.68)

    bm_f, bm_t, bm_g = bmesh.new(), bmesh.new(), bmesh.new()
    add_box(bm_f, (0.0, 0.0, 3.2), (20.0, 16.0, 6.4), bevel=0.16)
    add_box(bm_g, (0.0, 0.0, 27.0), (16.2, 13.8, 42.0), bevel=0.24)
    add_box(bm_g, (0.0, 0.0, 54.0), (11.8, 10.2, 14.0), bevel=0.20)
    for z in (16.0, 32.0, 48.2, 61.2):
        w = 16.8 if z < 49.0 else 12.4
        d = 14.4 if z < 49.0 else 10.8
        add_box(bm_t, (0.0, 0.0, z), (w, d, 0.55), bevel=0.05)
    add_box(bm_t, (0.0, 0.0, 67.5), (0.50, 0.50, 12.0))
    _add_street_shopfront(bm_f, bm_t, bm_g, 20.0, 16.0, bays=4)

    finalize_mesh_obj("MoscowBase", bm_f, m_fac, uv_scale=0.15)
    finalize_mesh_obj("MoscowTrim", bm_t, m_trim)
    finalize_mesh_obj("MoscowGlass", bm_g, m_win)
    consolidate_scene_materials(3)
    export_asset_glb("buildings_russian_city", "bldg_russian_moscow_tower_01")


def main() -> None:
    builders = [
        build_nyc_soho_loft,
        build_nyc_tenement,
        build_nyc_flatiron,
        build_nyc_financial_tower,
        build_desert_mashrabiya,
        build_desert_courtyard_villa,
        build_desert_hotel,
        build_desert_emirate_tower,
        build_russian_winter_palace,
        build_russian_imperial_arcade,
        build_russian_constructivist,
        build_russian_moscow_tower,
    ]
    for fn in builders:
        fn()
    print(f"OK: Exported {len(builders)} S4.1.2 urban microdetail building archetypes.")


if __name__ == "__main__":
    main()
