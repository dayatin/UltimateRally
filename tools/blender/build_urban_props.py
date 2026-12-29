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


def _add_card_quad(bm, center, w, h, rot_xyz):
    """Add a single double-sided foliage card quad with clean [0..1] UVs."""
    mat = (
        Matrix.Translation(Vector(center))
        @ Matrix.Rotation(rot_xyz[2], 4, "Z")
        @ Matrix.Rotation(rot_xyz[1], 4, "Y")
        @ Matrix.Rotation(rot_xyz[0], 4, "X")
    )
    hw, hh = w * 0.5, h * 0.5
    v0 = bm.verts.new(mat @ Vector((-hw, 0.0, -hh)))
    v1 = bm.verts.new(mat @ Vector((hw, 0.0, -hh)))
    v2 = bm.verts.new(mat @ Vector((hw, 0.0, hh)))
    v3 = bm.verts.new(mat @ Vector((-hw, 0.0, hh)))
    face = bm.faces.new((v0, v1, v2, v3))
    uv_layer = bm.loops.layers.uv.verify()
    uvs = ((0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0))
    for loop, uv in zip(face.loops, uvs):
        loop[uv_layer].uv = uv


def _add_leaf_cluster(bm, center, card_w, card_h, yaw_offset=0.0):
    """Place 3 intersecting angled leaf-cluster cards (zero icosphere blobs)."""
    for k in range(3):
        yaw = yaw_offset + (k / 3.0) * math.pi
        tilt = 0.24 if (k % 2 == 0) else -0.22
        _add_card_quad(bm, center, card_w, card_h, (tilt, 0.14 * (k - 1), yaw))


def _finalize_foliage_cards(name, bm, mat):
    """Finalize foliage card mesh preserving explicit [0..1] quad UVs."""
    import bpy
    from blender_pipeline import bake_vertex_ao
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bake_vertex_ao(bm)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def build_nyc_maple():
    clear_scene()
    m_bark = make_pbr_mat("Wood_MapleBark", (0.24, 0.18, 0.13), 0.90)
    m_leaf = make_pbr_mat("FoliageCard_Maple", (0.20, 0.42, 0.14), 0.80)
    m_grate = make_pbr_mat("Metal_TreeGrate", (0.18, 0.19, 0.21), 0.55, 0.72)

    bm_g = bmesh.new()
    add_box(bm_g, (0.0, 0.0, 0.04), (1.7, 1.7, 0.08))
    finalize_mesh_obj("TreeGrate", bm_g, m_grate)

    bm_t = bmesh.new()
    # Tapered root flare + bark trunk + 5 spreading primary limbs
    add_cone(bm_t, (0.0, 0.0, 0.45), 0.34, 0.23, 0.90, 8)
    add_cone(bm_t, (0.0, 0.0, 2.25), 0.23, 0.13, 3.0, 8)
    limbs = [
        ((0.45, 0.18, 3.9), 0.11, 0.045, 2.1, (0.18, 0.52, 0.0)),
        ((-0.45, -0.22, 3.95), 0.11, 0.045, 2.1, (-0.26, -0.50, 0.0)),
        ((0.08, 0.46, 4.1), 0.10, 0.04, 1.9, (-0.50, 0.12, 0.0)),
        ((-0.14, -0.44, 4.05), 0.10, 0.04, 1.85, (0.48, -0.15, 0.0)),
        ((0.04, 0.02, 4.65), 0.09, 0.035, 1.7, (0.05, 0.06, 0.0)),
    ]
    for pos, r0, r1, ln, rot in limbs:
        add_cone(bm_t, pos, r0, r1, ln, 6, rot)
    finalize_mesh_obj("MapleTrunk", bm_t, m_bark)

    bm_cards = bmesh.new()
    clusters = [
        ((0.0, 0.0, 5.8), 2.3, 2.0, 0.2),
        ((1.15, 0.35, 4.9), 2.1, 1.8, 0.7),
        ((-1.15, -0.35, 4.8), 2.1, 1.8, 1.3),
        ((0.25, 1.15, 5.0), 2.0, 1.7, 1.9),
        ((-0.30, -1.10, 4.85), 2.0, 1.7, 2.5),
        ((0.80, -0.75, 5.45), 1.9, 1.6, 0.5),
        ((-0.75, 0.75, 5.50), 1.9, 1.6, 1.1),
        ((0.0, 0.0, 6.45), 1.7, 1.5, 2.2),
    ]
    for pos, cw, ch, yaw in clusters:
        _add_leaf_cluster(bm_cards, pos, cw, ch, yaw)
    _finalize_foliage_cards("MapleLeafCards", bm_cards, m_leaf)

    export_asset_glb("urban_props", "prop_tree_nyc_maple_01")


def build_desert_palm():
    clear_scene()
    m_trunk = make_pbr_mat("Wood_PalmTrunk", (0.44, 0.32, 0.20), 0.92)
    m_frond = make_pbr_mat("FoliageCard_Palm", (0.24, 0.44, 0.16), 0.76)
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
        r1 = 0.26 - i * 0.018
        add_cone(bm_t, (bend_x, 0.0, z + seg_h * 0.5), r0, r1, seg_h, 8, (0.0, 0.05, 0.0))
    top_x = math.sin(6 * 0.24) * 0.32
    top_z = 0.32 + 6.7 * (seg_h * 0.94)
    add_cone(bm_t, (top_x, 0.0, top_z), 0.28, 0.18, 0.55, 8)
    finalize_mesh_obj("PalmTrunk", bm_t, m_trunk)

    bm_f = bmesh.new()
    for i in range(14):
        ang = (i / 14.0) * math.tau + (0.14 if (i % 2 == 1) else 0.0)
        tier_z = 0.45 if (i % 2 == 0) else 0.15
        ca, sa = math.cos(ang), math.sin(ang)
        # Inner ascending + outer drooping pinnate palm frond cards
        _add_card_quad(bm_f, (top_x + ca * 1.15, sa * 1.15, top_z + tier_z + 0.45), 2.3, 1.05, (0.52, -0.25, ang + math.pi * 0.5))
        _add_card_quad(bm_f, (top_x + ca * 2.55, sa * 2.55, top_z + tier_z - 0.15), 2.0, 0.92, (1.18, 0.20, ang + math.pi * 0.5))
    _finalize_foliage_cards("PalmFrondCards", bm_f, m_frond)

    export_asset_glb("urban_props", "prop_tree_desert_palm_01")


def build_russian_birch():
    clear_scene()
    m_birch = make_pbr_mat("Wood_BirchWhite", (0.80, 0.80, 0.78), 0.86)
    m_bark_dark = make_pbr_mat("Wood_BirchBand", (0.18, 0.18, 0.18), 0.90)
    m_leaf = make_pbr_mat("FoliageCard_Birch", (0.56, 0.64, 0.66), 0.84)

    bm_t = bmesh.new()
    # Twin slender silver birch trunks + graceful ascending branches
    add_cone(bm_t, (-0.12, 0.0, 2.5), 0.16, 0.06, 5.0, 8, (0.04, -0.05, 0.0))
    add_cone(bm_t, (0.18, 0.08, 2.15), 0.13, 0.05, 4.3, 8, (-0.05, 0.07, 0.0))
    for bpos, rot in [
        ((-0.45, -0.15, 3.85), (-0.25, -0.45, 0.0)),
        ((0.48, 0.20, 3.65), (0.20, 0.45, 0.0)),
        ((-0.10, 0.38, 4.30), (-0.42, 0.08, 0.0)),
        ((0.12, -0.36, 4.10), (0.40, -0.10, 0.0)),
    ]:
        add_cone(bm_t, bpos, 0.055, 0.02, 1.55, 6, rot)
    finalize_mesh_obj("BirchTrunks", bm_t, m_birch)

    bm_b = bmesh.new()
    for bz in [0.55, 1.35, 2.25, 3.10]:
        add_cone(bm_b, (-0.10, 0.0, bz), 0.152, 0.145, 0.12, 8)
    finalize_mesh_obj("BirchBands", bm_b, m_bark_dark)

    bm_cards = bmesh.new()
    clusters = [
        ((0.0, 0.0, 5.2), 2.0, 1.9, 0.3),
        ((-0.82, -0.25, 4.35), 1.8, 1.65, 1.0),
        ((0.82, 0.28, 4.25), 1.8, 1.65, 1.8),
        ((0.12, 0.72, 4.85), 1.7, 1.6, 2.4),
        ((-0.18, -0.70, 4.75), 1.7, 1.6, 0.6),
        ((0.02, 0.04, 6.05), 1.55, 1.5, 1.5),
    ]
    for pos, cw, ch, yaw in clusters:
        _add_leaf_cluster(bm_cards, pos, cw, ch, yaw)
    _finalize_foliage_cards("BirchLeafCards", bm_cards, m_leaf)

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
