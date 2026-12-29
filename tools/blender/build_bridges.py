"""Headless Blender generator for Ultimate Rally bespoke bridge library (Subphase 17.2.1).

Exports 4 architecturally distinct, PBR-textured, metric Y-up/-Z-forward GLB bridges
and retains editable .blend source files under assets_src/blender/bridges/.

Usage:
    podman run --rm -v H:\\rally:/workspace ultimaterally-blender -b -P /workspace/tools/blender/build_bridges.py
"""

import math
import os
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = Path("/workspace") if Path("/workspace").exists() else Path(__file__).resolve().parents[2]
SRC_DIR = ROOT / "assets_src" / "blender" / "bridges"
OUT_DIR = ROOT / "game" / "assets" / "models" / "bridges"

SRC_DIR.mkdir(parents=True, exist_ok=True)
OUT_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_pbr_mat(
    name: str,
    color: tuple[float, float, float],
    roughness: float = 0.78,
    metallic: float = 0.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf is not None:
        bsdf.inputs["Base Color"].default_value = (color[0], color[1], color[2], 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
    return mat


def add_box(
    bm: bmesh.types.BMesh,
    center: tuple[float, float, float],
    size: tuple[float, float, float],
    rot_x: float = 0.0,
    rot_y: float = 0.0,
    rot_z: float = 0.0,
    bevel: float = 0.0,
) -> list[bmesh.types.BMVert]:
    mat = (
        Matrix.Translation(Vector(center))
        @ Matrix.Rotation(rot_z, 4, "Z")
        @ Matrix.Rotation(rot_y, 4, "Y")
        @ Matrix.Rotation(rot_x, 4, "X")
        @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    )
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    verts = res["verts"]
    if bevel > 0.0:
        edges = list({e for v in verts for e in v.link_edges})
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=1, affect="EDGES", clamp_overlap=True)
    return verts


def add_beam(
    bm: bmesh.types.BMesh,
    p0: tuple[float, float, float],
    p1: tuple[float, float, float],
    thickness: float = 0.28,
    width: float | None = None,
) -> None:
    v0 = Vector(p0)
    v1 = Vector(p1)
    diff = v1 - v0
    length = diff.length
    if length < 1e-4:
        return
    w = width if width is not None else thickness
    mid = (v0 + v1) * 0.5
    z_axis = diff.normalized()
    up_ref = Vector((0.0, 0.0, 1.0)) if abs(z_axis.z) < 0.92 else Vector((1.0, 0.0, 0.0))
    x_axis = up_ref.cross(z_axis).normalized()
    y_axis = z_axis.cross(x_axis).normalized()
    rot_mat = Matrix((x_axis, y_axis, z_axis)).transposed().to_4x4()
    xform = Matrix.Translation(mid) @ rot_mat @ Matrix.Diagonal((w, thickness, length, 1.0))
    bmesh.ops.create_cube(bm, size=1.0, matrix=xform)


def finalize_mesh_obj(name: str, bm: bmesh.types.BMesh, mat: bpy.types.Material) -> bpy.types.Object:
    uv_layer = bm.loops.layers.uv.verify()
    for face in bm.faces:
        n = face.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in face.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                loop[uv_layer].uv = (co.x * 0.25, co.y * 0.25)
            elif ax >= ay:
                loop[uv_layer].uv = (co.y * 0.25, co.z * 0.25)
            else:
                loop[uv_layer].uv = (co.x * 0.25, co.z * 0.25)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def export_bridge(asset_id: str) -> None:
    # Ensure clean selection & GLB export (Blender export_yup=True maps Blender Z-up -> glTF Y-up)
    blend_path = SRC_DIR / f"{asset_id}.blend"
    out_folder = OUT_DIR / asset_id
    out_folder.mkdir(parents=True, exist_ok=True)
    glb_path = out_folder / f"{asset_id}.glb"

    bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))
    bpy.ops.export_scene.gltf(
        filepath=str(glb_path),
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_normals=True,
        export_texcoords=True,
        export_materials="EXPORT",
    )
    print(f"EXPORTED: {glb_path}")


def build_alpine_truss() -> None:
    """28m riveted steel Warren through-truss rally bridge."""
    clear_scene()
    m_deck = make_pbr_mat("Mat_AsphaltDeck", (0.20, 0.21, 0.22), roughness=0.86, metallic=0.0)
    m_conc = make_pbr_mat("Mat_AlpineConcrete", (0.50, 0.50, 0.48), roughness=0.90, metallic=0.0)
    m_steel = make_pbr_mat("Mat_PaintedSteel", (0.24, 0.29, 0.33), roughness=0.48, metallic=0.78)
    m_joint = make_pbr_mat("Mat_ExpansionJoint", (0.14, 0.14, 0.15), roughness=0.42, metallic=0.85)

    span = 28.0
    width = 10.8
    half_w = width * 0.5
    deck_z = 0.0
    truss_h = 5.2
    bays = 7
    bay_len = span / bays

    bm_deck = bmesh.new()
    add_box(bm_deck, (0.0, 0.0, deck_z - 0.18), (width - 0.8, span, 0.36), bevel=0.04)
    finalize_mesh_obj("Deck", bm_deck, m_deck)

    bm_conc = bmesh.new()
    for sy in (-1.0, 1.0):
        # Concrete abutments & wing walls extending deep below grade (-6.0m)
        add_box(bm_conc, (0.0, sy * (span * 0.5 + 1.1), -2.8), (width + 2.2, 2.4, 6.2), bevel=0.08)
        for sx in (-1.0, 1.0):
            add_box(bm_conc, (sx * (half_w + 0.65), sy * (span * 0.5 + 0.8), 0.35), (0.8, 2.8, 0.9), bevel=0.05)
    # Raised concrete sidewalks/kerbs along both sides
    for sx in (-1.0, 1.0):
        add_box(bm_conc, (sx * (half_w - 0.38), 0.0, deck_z + 0.12), (0.76, span, 0.32), bevel=0.03)
    finalize_mesh_obj("ConcretePiers", bm_conc, m_conc)

    bm_steel = bmesh.new()
    for sx in (-1.0, 1.0):
        tx = sx * (half_w + 0.15)
        # Bottom & top chords
        add_beam(bm_steel, (tx, -span * 0.5, deck_z - 0.15), (tx, span * 0.5, deck_z - 0.15), 0.42, 0.38)
        add_beam(bm_steel, (tx, -span * 0.5 + bay_len * 0.5, truss_h), (tx, span * 0.5 - bay_len * 0.5, truss_h), 0.38, 0.36)
        # Warren diagonals + verticals
        for i in range(bays):
            y0 = -span * 0.5 + i * bay_len
            y1 = y0 + bay_len
            ym = (y0 + y1) * 0.5
            add_beam(bm_steel, (tx, y0, deck_z), (tx, ym, truss_h), 0.28, 0.28)
            add_beam(bm_steel, (tx, ym, truss_h), (tx, y1, deck_z), 0.28, 0.28)
            if i > 0:
                add_beam(bm_steel, (tx, y0, deck_z), (tx, y0, truss_h * 0.96), 0.22, 0.22)
        # Longitudinal safety handrail
        add_beam(bm_steel, (sx * (half_w - 0.1), -span * 0.5, deck_z + 1.1), (sx * (half_w - 0.1), span * 0.5, deck_z + 1.1), 0.12, 0.10)
        add_beam(bm_steel, (sx * (half_w - 0.1), -span * 0.5, deck_z + 0.65), (sx * (half_w - 0.1), span * 0.5, deck_z + 0.65), 0.10, 0.08)

    # Overhead portal bracing & cross-beams underneath
    for i in range(bays):
        ym = -span * 0.5 + (i + 0.5) * bay_len
        add_beam(bm_steel, (-half_w - 0.15, ym, truss_h), (half_w + 0.15, ym, truss_h), 0.30, 0.26)
        if i < bays - 1:
            ym_next = ym + bay_len
            add_beam(bm_steel, (-half_w - 0.15, ym, truss_h), (half_w + 0.15, ym_next, truss_h), 0.16, 0.16)
            add_beam(bm_steel, (half_w + 0.15, ym, truss_h), (-half_w - 0.15, ym_next, truss_h), 0.16, 0.16)
    for i in range(bays + 1):
        yi = -span * 0.5 + i * bay_len
        add_beam(bm_steel, (-half_w - 0.2, yi, deck_z - 0.52), (half_w + 0.2, yi, deck_z - 0.52), 0.42, 0.32)
    finalize_mesh_obj("SteelTruss", bm_steel, m_steel)

    bm_joint = bmesh.new()
    for sy in (-1.0, 1.0):
        add_box(bm_joint, (0.0, sy * (span * 0.5 - 0.12), deck_z + 0.01), (width - 0.6, 0.28, 0.06))
    finalize_mesh_obj("ExpansionJoints", bm_joint, m_joint)

    export_bridge("bridge_alpine_truss_01")


def build_forest_timber() -> None:
    """18m rustic heavy-timber rally trestle bridge."""
    clear_scene()
    m_plank = make_pbr_mat("Mat_WeatheredDeckPlank", (0.36, 0.26, 0.18), roughness=0.92, metallic=0.0)
    m_beam = make_pbr_mat("Mat_DarkTimberBeam", (0.24, 0.16, 0.10), roughness=0.90, metallic=0.0)
    m_stone = make_pbr_mat("Mat_StoneAbutment", (0.42, 0.40, 0.37), roughness=0.93, metallic=0.0)

    span = 18.0
    width = 10.2
    half_w = width * 0.5

    bm_plank = bmesh.new()
    plank_count = 36
    p_step = span / plank_count
    for i in range(plank_count):
        py = -span * 0.5 + (i + 0.5) * p_step
        jitter_z = math.sin(i * 1.9) * 0.012
        add_box(bm_plank, (0.0, py, -0.09 + jitter_z), (width, p_step * 0.91, 0.18), bevel=0.015)
    # Longitudinal wheel-track wear planks
    for sx in (-1.0, 1.0):
        add_box(bm_plank, (sx * 1.65, 0.0, 0.025), (1.35, span, 0.05), bevel=0.01)
    finalize_mesh_obj("TimberDeck", bm_plank, m_plank)

    bm_beam = bmesh.new()
    # Heavy under-deck stringers
    for tx in (-4.4, -2.2, 0.0, 2.2, 4.4):
        add_box(bm_beam, (tx, 0.0, -0.40), (0.36, span + 1.0, 0.48), bevel=0.02)
    # Timber trestle bents with X cross-bracing
    for by in (-6.0, 0.0, 6.0):
        add_box(bm_beam, (0.0, by, -0.82), (width + 0.6, 0.46, 0.42), bevel=0.02)
        for px in (-4.2, -1.4, 1.4, 4.2):
            add_beam(bm_beam, (px, by, -0.82), (px * 1.08, by, -5.2), 0.36, 0.36)
        add_beam(bm_beam, (-4.2, by, -1.2), (4.5, by, -4.6), 0.18, 0.22)
        add_beam(bm_beam, (4.2, by, -1.2), (-4.5, by, -4.6), 0.18, 0.22)
    # Timber kerbs, posts, and double rails
    for sx in (-1.0, 1.0):
        rx = sx * (half_w - 0.28)
        add_box(bm_beam, (rx, 0.0, 0.18), (0.34, span, 0.26), bevel=0.02)
        add_beam(bm_beam, (rx, -span * 0.5, 1.02), (rx, span * 0.5, 1.02), 0.18, 0.18)
        add_beam(bm_beam, (rx, -span * 0.5, 0.60), (rx, span * 0.5, 0.60), 0.15, 0.15)
        for i in range(10):
            py = -span * 0.5 + i * (span / 9.0)
            add_box(bm_beam, (rx, py, 0.58), (0.24, 0.24, 1.15), bevel=0.015)
    finalize_mesh_obj("TimberStructure", bm_beam, m_beam)

    bm_stone = bmesh.new()
    for sy in (-1.0, 1.0):
        add_box(bm_stone, (0.0, sy * (span * 0.5 + 0.9), -2.6), (width + 1.4, 2.0, 5.4), bevel=0.08)
    finalize_mesh_obj("StoneAbutments", bm_stone, m_stone)

    export_bridge("bridge_forest_timber_01")


def build_coastal_viaduct() -> None:
    """36m classical 3-arch masonry coastal viaduct."""
    clear_scene()
    m_stone = make_pbr_mat("Mat_CoastalLimestone", (0.64, 0.60, 0.53), roughness=0.88, metallic=0.0)
    m_cap = make_pbr_mat("Mat_CopingStone", (0.72, 0.69, 0.62), roughness=0.82, metallic=0.0)
    m_road = make_pbr_mat("Mat_CoastalTarmac", (0.22, 0.23, 0.24), roughness=0.84, metallic=0.0)

    span = 36.0
    width = 11.2
    half_w = width * 0.5

    bm_road = bmesh.new()
    add_box(bm_road, (0.0, 0.0, -0.15), (width - 1.2, span, 0.30))
    finalize_mesh_obj("RoadDeck", bm_road, m_road)

    bm_stone = bmesh.new()
    # Continuous spandrel body + parapet walls
    add_box(bm_stone, (0.0, 0.0, -0.85), (width, span, 1.15), bevel=0.06)
    for sx in (-1.0, 1.0):
        add_box(bm_stone, (sx * (half_w - 0.36), 0.0, 0.52), (0.72, span, 1.15), bevel=0.04)

    # 4 heavy cutwater piers framing 3 masonry arches
    pier_ys = [-18.0, -6.0, 6.0, 18.0]
    for py in pier_ys:
        add_box(bm_stone, (0.0, py, -4.8), (width + 0.4, 2.8, 7.6), bevel=0.10)
        # Triangular cutwater noses on both flanks
        for sx in (-1.0, 1.0):
            add_box(bm_stone, (sx * (half_w + 0.55), py, -5.2), (1.3, 1.9, 6.6), rot_z=math.pi * 0.25, bevel=0.06)

    # Arch ring voussoir segments across each 9.2m clear span
    for arch_cy in (-12.0, 0.0, 12.0):
        arch_r = 4.6
        segs = 10
        for s_i in range(segs):
            a0 = math.pi * (float(s_i) / segs)
            a1 = math.pi * (float(s_i + 1) / segs)
            am = (a0 + a1) * 0.5
            ay = arch_cy + math.cos(am) * arch_r
            az = -5.4 + math.sin(am) * (arch_r * 0.90)
            seg_len = (arch_r * math.pi / segs) * 1.15
            rot_x = am - math.pi * 0.5
            add_box(bm_stone, (0.0, ay, az), (width + 0.16, seg_len, 0.72), rot_x=rot_x, bevel=0.03)
    finalize_mesh_obj("ViaductMasonry", bm_stone, m_stone)

    bm_cap = bmesh.new()
    for sx in (-1.0, 1.0):
        add_box(bm_cap, (sx * (half_w - 0.36), 0.0, 1.18), (0.88, span + 0.2, 0.22), bevel=0.03)
        # Cornice ledge below parapet
        add_box(bm_cap, (sx * (half_w + 0.08), 0.0, -0.22), (0.34, span + 0.2, 0.24), bevel=0.02)
    finalize_mesh_obj("CopingStone", bm_cap, m_cap)

    export_bridge("bridge_coastal_viaduct_01")


def build_nordic_concrete() -> None:
    """24m prestressed concrete box-girder bridge with snow-deflecting jersey barriers."""
    clear_scene()
    m_conc = make_pbr_mat("Mat_FrostedConcrete", (0.62, 0.65, 0.68), roughness=0.86, metallic=0.0)
    m_deck = make_pbr_mat("Mat_NordicDeck", (0.34, 0.37, 0.40), roughness=0.82, metallic=0.0)
    m_rail = make_pbr_mat("Mat_GalvSteel", (0.58, 0.62, 0.66), roughness=0.38, metallic=0.86)

    span = 24.0
    width = 10.8
    half_w = width * 0.5

    bm_deck = bmesh.new()
    add_box(bm_deck, (0.0, 0.0, -0.14), (width - 1.1, span, 0.28))
    finalize_mesh_obj("DeckSurface", bm_deck, m_deck)

    bm_conc = bmesh.new()
    # Tapered box girder underneath deck
    add_box(bm_conc, (0.0, 0.0, -0.82), (width - 2.6, span, 1.15), bevel=0.06)
    # Cantilevered deck wing slabs
    for sx in (-1.0, 1.0):
        add_box(bm_conc, (sx * (half_w - 0.8), 0.0, -0.26), (1.6, span, 0.46), bevel=0.04)
        # Flared snow-deflecting jersey barrier
        add_box(bm_conc, (sx * (half_w - 0.28), 0.0, 0.28), (0.56, span, 0.58), bevel=0.06)
        add_box(bm_conc, (sx * (half_w - 0.24), 0.0, 0.72), (0.34, span, 0.42), bevel=0.04)
    # Flared hammerhead abutments & piers
    for sy in (-1.0, 1.0):
        add_box(bm_conc, (0.0, sy * (span * 0.5 + 0.9), -3.2), (width + 1.2, 2.0, 6.6), bevel=0.08)
    for py in (-7.2, 7.2):
        add_box(bm_conc, (0.0, py, -1.65), (width - 1.8, 1.6, 0.95), bevel=0.06)
        for sx in (-1.0, 1.0):
            add_box(bm_conc, (sx * 2.8, py, -4.6), (1.45, 1.45, 5.6), bevel=0.08)
    finalize_mesh_obj("ConcreteGirder", bm_conc, m_conc)

    bm_rail = bmesh.new()
    for sx in (-1.0, 1.0):
        rx = sx * (half_w - 0.24)
        add_beam(bm_rail, (rx, -span * 0.5, 1.28), (rx, span * 0.5, 1.28), 0.09, 0.09)
        for i in range(9):
            py = -span * 0.5 + i * (span / 8.0)
            add_box(bm_rail, (rx, py, 1.08), (0.09, 0.09, 0.44))
    finalize_mesh_obj("SteelRailings", bm_rail, m_rail)

    export_bridge("bridge_nordic_concrete_01")


def main() -> None:
    build_alpine_truss()
    build_forest_timber()
    build_coastal_viaduct()
    build_nordic_concrete()
    print("ALL_BRIDGES_COMPLETE")


if __name__ == "__main__":
    main()
