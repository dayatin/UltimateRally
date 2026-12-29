"""
Author 6 bespoke, high-detail urban trees, street furniture, and an urban Grand Prix
Start/Finish arch in Blender 3.4.1 (Podman localhost/ultimaterally-blender:latest).
Outputs Y-up, ground-seated (y=0), normal-validated GLBs under game/assets/models/urban_props/.
"""
import math
import os
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

import bmesh
from mathutils import Matrix, Vector
from blender_pipeline import clear_scene, make_pbr_mat, add_box, finalize_mesh_obj, export_asset_glb


def add_cone(bm, center, r_bot, r_top, depth, segs, rot=(0.0, 0.0, 0.0)):
    mat = (
        Matrix.Translation(Vector(center))
        @ Matrix.Rotation(rot[2], 4, "Z")
        @ Matrix.Rotation(rot[1], 4, "Y")
        @ Matrix.Rotation(rot[0], 4, "X")
    )
    bmesh.ops.create_cone(
        bm, cap_ends=True, cap_tris=False, segments=segs,
        radius1=r_bot, radius2=r_top, depth=depth, matrix=mat
    )


def add_ico(bm, center, rad_xyz, subdiv, rot=(0.0, 0.0, 0.0)):
    mat = (
        Matrix.Translation(Vector(center))
        @ Matrix.Rotation(rot[2], 4, "Z")
        @ Matrix.Rotation(rot[1], 4, "Y")
        @ Matrix.Rotation(rot[0], 4, "X")
        @ Matrix.Diagonal((rad_xyz[0], rad_xyz[1], rad_xyz[2], 1.0))
    )
    bmesh.ops.create_icosphere(bm, subdivisions=subdiv, radius=1.0, matrix=mat)


def build_nyc_maple():
    clear_scene()
    m_bark = make_pbr_mat("Wood_MapleBark", (0.24, 0.18, 0.13), 0.90)
    m_leaf_a = make_pbr_mat("Foliage_MapleDeep", (0.14, 0.34, 0.12), 0.82)
    m_leaf_b = make_pbr_mat("Foliage_MapleSun", (0.22, 0.44, 0.15), 0.80)
    m_grate = make_pbr_mat("Metal_TreeGrate", (0.18, 0.19, 0.21), 0.55, 0.72)

    bm_g = bmesh.new()
    add_box(bm_g, (0.0, 0.0, 0.04), (1.7, 1.7, 0.08))
    finalize_mesh_obj("TreeGrate", bm_g, m_grate)

    bm_t = bmesh.new()
    add_cone(bm_t, (0.0, 0.0, 1.85), 0.24, 0.15, 3.7, 8)
    add_cone(bm_t, (0.35, 0.15, 3.55), 0.11, 0.06, 1.8, 6, (0.2, 0.45, 0.0))
    add_cone(bm_t, (-0.35, -0.20, 3.60), 0.11, 0.06, 1.8, 6, (-0.3, -0.45, 0.0))
    add_cone(bm_t, (0.05, 0.35, 3.70), 0.10, 0.05, 1.6, 6, (-0.42, 0.1, 0.0))
    finalize_mesh_obj("MapleTrunk", bm_t, m_bark)

    bm_la = bmesh.new()
    for pos, rad in [
        ((0.0, 0.0, 5.2), (1.75, 1.65, 1.45)),
        ((-1.10, -0.30, 4.7), (1.30, 1.15, 1.05)),
        ((-0.30, -1.15, 4.5), (1.25, 1.15, 0.95)),
    ]:
        add_ico(bm_la, pos, rad, 2)
    finalize_mesh_obj("MapleCanopyDeep", bm_la, m_leaf_a)

    bm_lb = bmesh.new()
    for pos, rad in [
        ((1.15, 0.35, 4.6), (1.25, 1.15, 1.05)),
        ((0.25, 1.15, 4.8), (1.20, 1.20, 1.00)),
        ((0.55, -0.60, 5.8), (1.15, 1.10, 0.95)),
        ((-0.45, 0.50, 6.0), (1.10, 1.05, 0.90)),
    ]:
        add_ico(bm_lb, pos, rad, 2)
    finalize_mesh_obj("MapleCanopySun", bm_lb, m_leaf_b)

    export_asset_glb("urban_props", "prop_tree_nyc_maple_01")


def build_desert_palm():
    clear_scene()
    m_trunk = make_pbr_mat("Wood_PalmTrunk", (0.44, 0.32, 0.20), 0.92)
    m_frond_a = make_pbr_mat("Foliage_PalmGreen", (0.20, 0.40, 0.14), 0.78)
    m_frond_b = make_pbr_mat("Foliage_PalmSun", (0.28, 0.48, 0.17), 0.76)
    m_planter = make_pbr_mat("Stone_SandPlanter", (0.76, 0.66, 0.50), 0.88)

    bm_p = bmesh.new()
    add_box(bm_p, (0.0, 0.0, 0.18), (1.8, 1.8, 0.36))
    finalize_mesh_obj("PalmPlanter", bm_p, m_planter)

    bm_t = bmesh.new()
    seg_h = 1.08
    for i in range(7):
        z = 0.32 + i * (seg_h * 0.94)
        bend_x = math.sin(i * 0.24) * 0.32
        r0 = 0.30 - i * 0.022
        r1 = 0.27 - i * 0.020
        add_cone(bm_t, (bend_x, 0.0, z + seg_h * 0.5), r0, r1, seg_h, 7, (0.0, 0.05, 0.0))
    top_x = math.sin(6 * 0.24) * 0.32
    top_z = 0.32 + 6.7 * (seg_h * 0.94)
    add_ico(bm_t, (top_x, 0.0, top_z), (0.36, 0.36, 0.32), 1)
    finalize_mesh_obj("PalmTrunk", bm_t, m_trunk)

    bm_fa = bmesh.new()
    bm_fb = bmesh.new()
    for i in range(10):
        ang = (i / 10.0) * math.tau
        bm_f = bm_fa if (i % 2 == 0) else bm_fb
        ca, sa = math.cos(ang), math.sin(ang)
        add_box(bm_f, (top_x + ca * 1.15, sa * 1.15, top_z + 0.55), (2.2, 0.42, 0.07), 0.0, -0.32, ang)
        add_box(bm_f, (top_x + ca * 2.75, sa * 2.75, top_z + 0.20), (1.9, 0.32, 0.06), 0.0, 0.38, ang)
    finalize_mesh_obj("PalmFrondsA", bm_fa, m_frond_a)
    finalize_mesh_obj("PalmFrondsB", bm_fb, m_frond_b)

    export_asset_glb("urban_props", "prop_tree_desert_palm_01")


def build_russian_birch():
    clear_scene()
    m_birch = make_pbr_mat("Wood_BirchWhite", (0.84, 0.83, 0.80), 0.86)
    m_bark_dark = make_pbr_mat("Wood_BirchBand", (0.20, 0.19, 0.18), 0.90)
    m_snow_leaf = make_pbr_mat("Foliage_WinterBirch", (0.70, 0.76, 0.82), 0.84)
    m_twig_green = make_pbr_mat("Foliage_PineTint", (0.28, 0.38, 0.36), 0.84)

    bm_t = bmesh.new()
    add_cone(bm_t, (-0.12, 0.0, 2.2), 0.15, 0.08, 4.4, 7, (0.04, -0.05, 0.0))
    add_cone(bm_t, (0.16, 0.08, 1.9), 0.12, 0.07, 3.8, 7, (-0.05, 0.07, 0.0))
    finalize_mesh_obj("BirchTrunks", bm_t, m_birch)

    bm_b = bmesh.new()
    for bz in [0.6, 1.5, 2.5]:
        add_cone(bm_b, (-0.10, 0.0, bz), 0.148, 0.142, 0.14, 7)
    finalize_mesh_obj("BirchBands", bm_b, m_bark_dark)

    bm_s = bmesh.new()
    for pos, rad in [
        ((0.0, 0.0, 4.8), (1.15, 1.10, 1.65)),
        ((-0.75, -0.25, 4.2), (0.90, 0.85, 1.15)),
        ((0.15, 0.65, 5.7), (0.80, 0.78, 1.05)),
    ]:
        add_ico(bm_s, pos, rad, 2)
    finalize_mesh_obj("BirchCrownSnow", bm_s, m_snow_leaf)

    bm_g = bmesh.new()
    for pos, rad in [
        ((0.70, 0.25, 4.1), (0.85, 0.80, 1.10)),
        ((-0.25, -0.55, 5.3), (0.82, 0.78, 1.00)),
    ]:
        add_ico(bm_g, pos, rad, 2)
    finalize_mesh_obj("BirchCrownTint", bm_g, m_twig_green)

    export_asset_glb("urban_props", "prop_tree_russian_birch_01")


def build_traffic_light():
    clear_scene()
    m_pole = make_pbr_mat("Metal_GalvanizedSteel", (0.34, 0.36, 0.39), 0.38, 0.82)
    m_box = make_pbr_mat("Metal_SignalYellow", (0.78, 0.58, 0.10), 0.35, 0.20)
    m_dark = make_pbr_mat("Metal_VisorDark", (0.10, 0.11, 0.12), 0.55, 0.40)
    m_red = make_pbr_mat("Light_Red", (0.82, 0.10, 0.08), 0.20, 0.0, (0.95, 0.12, 0.08), 1.4)
    m_amber = make_pbr_mat("Light_Amber", (0.85, 0.56, 0.06), 0.20)
    m_green = make_pbr_mat("Light_Green", (0.10, 0.78, 0.26), 0.20, 0.0, (0.12, 0.90, 0.30), 1.6)

    bm_p = bmesh.new()
    add_box(bm_p, (0.0, 0.0, 0.15), (0.65, 0.65, 0.30))
    add_cone(bm_p, (0.0, 0.0, 3.25), 0.14, 0.10, 6.2, 8)
    add_cone(bm_p, (2.4, 0.0, 5.95), 0.09, 0.06, 4.9, 8, (0.0, math.pi * 0.5, 0.0))
    finalize_mesh_obj("SignalMast", bm_p, m_pole)

    bm_y = bmesh.new()
    bm_d = bmesh.new()
    bm_r = bmesh.new()
    bm_a = bmesh.new()
    bm_g = bmesh.new()
    for hx in [2.1, 4.2]:
        add_box(bm_y, (hx, 0.0, 5.35), (0.40, 0.36, 1.05))
        add_box(bm_d, (hx, -0.19, 5.35), (0.32, 0.04, 0.96))
        add_cone(bm_r, (hx, -0.22, 5.65), 0.11, 0.11, 0.05, 8, (math.pi * 0.5, 0.0, 0.0))
        add_cone(bm_a, (hx, -0.22, 5.35), 0.11, 0.11, 0.05, 8, (math.pi * 0.5, 0.0, 0.0))
        add_cone(bm_g, (hx, -0.22, 5.05), 0.11, 0.11, 0.05, 8, (math.pi * 0.5, 0.0, 0.0))
    finalize_mesh_obj("SignalBodies", bm_y, m_box)
    finalize_mesh_obj("SignalFaces", bm_d, m_dark)
    finalize_mesh_obj("LensRed", bm_r, m_red)
    finalize_mesh_obj("LensAmber", bm_a, m_amber)
    finalize_mesh_obj("LensGreen", bm_g, m_green)

    export_asset_glb("urban_props", "prop_urban_traffic_light_01")


def build_urban_bench():
    clear_scene()
    m_iron = make_pbr_mat("Metal_CastIron", (0.14, 0.15, 0.17), 0.45, 0.80)
    m_wood = make_pbr_mat("Wood_BenchSlats", (0.42, 0.25, 0.13), 0.78)
    m_bin = make_pbr_mat("Metal_LitterBin", (0.24, 0.27, 0.30), 0.42, 0.72)

    bm_i = bmesh.new()
    for lx in [-0.85, 0.85]:
        add_box(bm_i, (lx, 0.0, 0.24), (0.10, 0.56, 0.48))
        add_box(bm_i, (lx, 0.24, 0.68), (0.08, 0.08, 0.52))
    finalize_mesh_obj("BenchFrame", bm_i, m_iron)

    bm_w = bmesh.new()
    add_box(bm_w, (0.0, -0.10, 0.48), (1.95, 0.22, 0.06))
    add_box(bm_w, (0.0, 0.14, 0.48), (1.95, 0.22, 0.06))
    add_box(bm_w, (0.0, 0.22, 0.68), (1.95, 0.06, 0.18))
    add_box(bm_w, (0.0, 0.22, 0.88), (1.95, 0.06, 0.18))
    finalize_mesh_obj("BenchSlats", bm_w, m_wood)

    bm_b = bmesh.new()
    add_cone(bm_b, (1.45, 0.0, 0.48), 0.24, 0.27, 0.96, 8)
    finalize_mesh_obj("LitterBin", bm_b, m_bin)

    export_asset_glb("urban_props", "prop_urban_bench_01")


def build_urban_race_arch():
    clear_scene()
    m_steel = make_pbr_mat("Metal_CarbonSteel", (0.16, 0.18, 0.21), 0.36, 0.82)
    m_trim = make_pbr_mat("Metal_SilverTruss", (0.68, 0.70, 0.74), 0.32, 0.80)
    m_accent = make_pbr_mat("Paint_GpRed", (0.76, 0.10, 0.10), 0.35, 0.18)
    m_board = make_pbr_mat("Glass_TimingLed", (0.10, 0.14, 0.20), 0.18, 0.50)

    bm_s = bmesh.new()
    for sx in [-10.6, 10.6]:
        add_box(bm_s, (sx, 0.0, 0.45), (1.8, 2.2, 0.90))
        add_box(bm_s, (sx, 0.0, 4.6), (1.1, 1.4, 7.6))
    add_box(bm_s, (0.0, 0.0, 8.2), (22.6, 1.5, 1.4))
    finalize_mesh_obj("ArchStructure", bm_s, m_steel)

    bm_t = bmesh.new()
    add_box(bm_t, (0.0, 0.0, 9.05), (22.8, 1.6, 0.30))
    finalize_mesh_obj("ArchCap", bm_t, m_trim)

    bm_a = bmesh.new()
    for sx in [-10.6, 10.6]:
        add_box(bm_a, (sx, -0.72, 4.6), (0.35, 0.08, 7.0))
    add_box(bm_a, (0.0, -0.78, 8.65), (21.6, 0.08, 0.24))
    finalize_mesh_obj("ArchAccent", bm_a, m_accent)

    bm_b = bmesh.new()
    add_box(bm_b, (0.0, -0.78, 8.05), (14.5, 0.08, 0.88))
    finalize_mesh_obj("TimingLed", bm_b, m_board)

    export_asset_glb("urban_props", "prop_urban_race_arch_01")


if __name__ == "__main__":
    build_nyc_maple()
    build_desert_palm()
    build_russian_birch()
    build_traffic_light()
    build_urban_bench()
    build_urban_race_arch()
    print("OK: Exported 6 bespoke urban prop GLBs.")
