"""Headless Blender generator for Ultimate Rally bespoke tunnel library (Subphase 17.2.2).

Exports 3 architecturally distinct, PBR-textured, metric Y-up/-Z-forward GLB tunnels
and retains editable .blend source files under assets_src/blender/tunnels/.

Usage:
    podman run --rm -v H:\\rally:/workspace ultimaterally-blender -b -P /workspace/tools/blender/build_tunnels.py
"""

import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = Path("/workspace") if Path("/workspace").exists() else Path(__file__).resolve().parents[2]
SRC_DIR = ROOT / "assets_src" / "blender" / "tunnels"
OUT_DIR = ROOT / "game" / "assets" / "models" / "tunnels"

SRC_DIR.mkdir(parents=True, exist_ok=True)
OUT_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_pbr_mat(
    name: str,
    color: tuple[float, float, float],
    roughness: float = 0.85,
    metallic: float = 0.0,
    emission: tuple[float, float, float] | None = None,
    emission_strength: float = 0.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name=name)
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get("Principled BSDF")
    if bsdf is not None:
        bsdf.inputs["Base Color"].default_value = (color[0], color[1], color[2], 1.0)
        bsdf.inputs["Roughness"].default_value = roughness
        bsdf.inputs["Metallic"].default_value = metallic
        if emission is not None and "Emission" in bsdf.inputs:
            bsdf.inputs["Emission"].default_value = (emission[0], emission[1], emission[2], 1.0)
            if "Emission Strength" in bsdf.inputs:
                bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def add_box(
    bm: bmesh.types.BMesh,
    center: tuple[float, float, float],
    size: tuple[float, float, float],
    rot_x: float = 0.0,
    rot_y: float = 0.0,
    rot_z: float = 0.0,
    bevel: float = 0.0,
) -> None:
    mat = (
        Matrix.Translation(Vector(center))
        @ Matrix.Rotation(rot_z, 4, "Z")
        @ Matrix.Rotation(rot_y, 4, "Y")
        @ Matrix.Rotation(rot_x, 4, "X")
        @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    )
    res = bmesh.ops.create_cube(bm, size=1.0, matrix=mat)
    if bevel > 0.0:
        edges = list({e for v in res["verts"] for e in v.link_edges})
        bmesh.ops.bevel(bm, geom=edges, offset=bevel, segments=1, affect="EDGES", clamp_overlap=True)


def finalize_mesh_obj(name: str, bm: bmesh.types.BMesh, mat: bpy.types.Material) -> bpy.types.Object:
    uv_layer = bm.loops.layers.uv.verify()
    for face in bm.faces:
        n = face.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in face.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                loop[uv_layer].uv = (co.x * 0.2, co.y * 0.2)
            elif ax >= ay:
                loop[uv_layer].uv = (co.y * 0.2, co.z * 0.2)
            else:
                loop[uv_layer].uv = (co.x * 0.2, co.z * 0.2)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def export_tunnel(asset_id: str) -> None:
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


def build_alpine_concrete() -> None:
    """28m reinforced concrete mountain horseshoe tunnel with portal wing-walls & interior LED strips."""
    clear_scene()
    m_conc = make_pbr_mat("Mat_TunnelConcrete", (0.48, 0.49, 0.48), roughness=0.90)
    m_dark = make_pbr_mat("Mat_TunnelInnerWall", (0.26, 0.27, 0.28), roughness=0.94)
    m_light = make_pbr_mat(
        "Mat_TunnelLightStrip",
        (1.0, 0.90, 0.72),
        roughness=0.25,
        emission=(1.0, 0.85, 0.55),
        emission_strength=4.0,
    )

    length = 28.0
    clear_hw = 5.6
    wall_h = 3.2
    arch_r = 5.9
    segs = 12

    bm_outer = bmesh.new()
    # Base side walls + kerbs
    for sx in (-1.0, 1.0):
        add_box(bm_outer, (sx * (clear_hw + 0.55), 0.0, wall_h * 0.5), (1.1, length, wall_h), bevel=0.05)
        add_box(bm_outer, (sx * (clear_hw - 0.35), 0.0, 0.22), (0.7, length, 0.44), bevel=0.03)
    # Vaulted concrete roof shell
    for i in range(segs):
        a0 = math.pi * (float(i) / segs)
        a1 = math.pi * (float(i + 1) / segs)
        am = (a0 + a1) * 0.5
        cx = math.cos(am) * arch_r
        cz = wall_h + math.sin(am) * (arch_r * 0.62)
        seg_w = (arch_r * math.pi / segs) * 1.18
        rot_y = am - math.pi * 0.5
        add_box(bm_outer, (cx, 0.0, cz), (seg_w, length, 0.95), rot_y=rot_y)

    # Portal headwalls, brows & angled wing walls
    for sy in (-1.0, 1.0):
        py = sy * (length * 0.5 + 0.55)
        add_box(bm_outer, (0.0, py, wall_h + arch_r * 0.62 + 0.95), (clear_hw * 2.0 + 4.4, 1.2, 2.0), bevel=0.08)
        for sx in (-1.0, 1.0):
            add_box(bm_outer, (sx * (clear_hw + 1.35), py, wall_h * 0.55 + 1.1), (1.8, 1.2, wall_h + 4.2), bevel=0.08)
            add_box(bm_outer, (sx * (clear_hw + 2.4), py + sy * 2.1, 2.0), (1.0, 4.4, 4.6), rot_z=-sx * sy * 0.35, bevel=0.06)
    finalize_mesh_obj("ConcreteShell", bm_outer, m_conc)

    bm_ribs = bmesh.new()
    for ri in range(6):
        ry = -length * 0.42 + ri * (length * 0.84 / 5.0)
        for sx in (-1.0, 1.0):
            add_box(bm_ribs, (sx * (clear_hw - 0.08), ry, wall_h * 0.5), (0.36, 0.52, wall_h))
        for i in range(0, segs, 1):
            am = math.pi * ((float(i) + 0.5) / segs)
            cx = math.cos(am) * (arch_r - 0.38)
            cz = wall_h + math.sin(am) * (arch_r * 0.62 - 0.32)
            seg_w = (arch_r * math.pi / segs) * 1.12
            add_box(bm_ribs, (cx, ry, cz), (seg_w, 0.52, 0.36), rot_y=am - math.pi * 0.5)
    finalize_mesh_obj("InteriorRibs", bm_ribs, m_dark)

    bm_lights = bmesh.new()
    for li in range(5):
        ly = -length * 0.38 + li * (length * 0.76 / 4.0)
        add_box(bm_lights, (0.0, ly, wall_h + arch_r * 0.62 - 0.45), (0.45, 1.8, 0.14))
    finalize_mesh_obj("TunnelLights", bm_lights, m_light)

    export_tunnel("tunnel_alpine_concrete_01")


def build_nordic_snowshed() -> None:
    """24m asymmetric avalanche snow-shed gallery with open colonnade pillars."""
    clear_scene()
    m_conc = make_pbr_mat("Mat_SnowshedConcrete", (0.58, 0.60, 0.62), roughness=0.88)
    m_snow = make_pbr_mat("Mat_RoofSnowCap", (0.80, 0.83, 0.86), roughness=0.92)
    m_steel = make_pbr_mat("Mat_SnowshedSteel", (0.28, 0.31, 0.34), roughness=0.45, metallic=0.80)

    length = 24.0
    clear_hw = 5.4

    bm_conc = bmesh.new()
    # Heavy rear mountain retaining wall (+X)
    add_box(bm_conc, (clear_hw + 0.65, 0.0, 3.6), (1.3, length, 7.6), bevel=0.06)
    # Open colonnade pillars (-X) letting winter light into the road
    for i in range(7):
        py = -length * 0.46 + i * (length * 0.92 / 6.0)
        add_box(bm_conc, (-clear_hw - 0.45, py, 2.8), (0.95, 0.95, 5.8), bevel=0.06)
    # Continuous edge beam & low outer snow kerb
    add_box(bm_conc, (-clear_hw - 0.45, 0.0, 5.4), (1.1, length, 0.85), bevel=0.05)
    add_box(bm_conc, (-clear_hw - 0.25, 0.0, 0.35), (0.65, length, 0.72), bevel=0.04)
    # Heavy sloped avalanche deflector roof slab
    add_box(bm_conc, (0.2, 0.0, 6.25), (clear_hw * 2.0 + 3.2, length + 0.6, 0.85), rot_y=-0.16, bevel=0.06)
    finalize_mesh_obj("SnowshedStructure", bm_conc, m_conc)

    bm_snow = bmesh.new()
    add_box(bm_snow, (0.25, 0.0, 6.85), (clear_hw * 2.0 + 2.8, length + 0.4, 0.48), rot_y=-0.16, bevel=0.14)
    finalize_mesh_obj("SnowCap", bm_snow, m_snow)

    bm_steel = bmesh.new()
    for i in range(7):
        py = -length * 0.46 + i * (length * 0.92 / 6.0)
        add_box(bm_steel, (0.0, py, 5.65), (clear_hw * 2.0 + 0.6, 0.32, 0.42), rot_y=-0.16)
    finalize_mesh_obj("SteelBeams", bm_steel, m_steel)

    export_tunnel("tunnel_nordic_snowshed_01")


def build_rockcut_bore() -> None:
    """22m rough-hewn basalt/granite rock-cut rally bore with steel crown arches."""
    clear_scene()
    m_rock = make_pbr_mat("Mat_BasaltRock", (0.28, 0.27, 0.26), roughness=0.95)
    m_rib = make_pbr_mat("Mat_CrownSteelRib", (0.34, 0.24, 0.18), roughness=0.65, metallic=0.55)
    m_amber = make_pbr_mat(
        "Mat_AmberBeacon",
        (1.0, 0.62, 0.14),
        roughness=0.25,
        emission=(1.0, 0.56, 0.10),
        emission_strength=5.0,
    )

    length = 22.0
    clear_hw = 5.5
    wall_h = 3.0
    arch_r = 5.7
    segs = 10

    bm_rock = bmesh.new()
    # Thick jagged rock walls & brow blocks
    for yi in range(5):
        ry = -length * 0.4 + yi * (length * 0.8 / 4.0)
        seg_l = length / 4.6
        for sx in (-1.0, 1.0):
            jitter_x = math.sin(yi * 2.1 + sx) * 0.25
            add_box(bm_rock, (sx * (clear_hw + 1.4) + jitter_x, ry, 2.2), (2.8, seg_l, 4.8), rot_z=math.sin(yi) * 0.08, bevel=0.18)
        for i in range(segs):
            am = math.pi * ((float(i) + 0.5) / segs)
            cx = math.cos(am) * (arch_r + 0.65)
            cz = wall_h + math.sin(am) * (arch_r * 0.60 + 0.55) + math.cos(i * 1.7 + yi) * 0.18
            add_box(bm_rock, (cx, ry, cz), (2.1, seg_l, 1.8), rot_y=am - math.pi * 0.5, bevel=0.16)
    finalize_mesh_obj("RockShell", bm_rock, m_rock)

    bm_rib = bmesh.new()
    for ri in range(6):
        ry = -length * 0.44 + ri * (length * 0.88 / 5.0)
        for sx in (-1.0, 1.0):
            add_box(bm_rib, (sx * (clear_hw - 0.1), ry, wall_h * 0.5), (0.30, 0.34, wall_h))
        for i in range(segs):
            am = math.pi * ((float(i) + 0.5) / segs)
            cx = math.cos(am) * (arch_r - 0.32)
            cz = wall_h + math.sin(am) * (arch_r * 0.60 - 0.28)
            add_box(bm_rib, (cx, ry, cz), (1.85, 0.34, 0.30), rot_y=am - math.pi * 0.5)
    finalize_mesh_obj("SteelCrownRibs", bm_rib, m_rib)

    bm_amber = bmesh.new()
    for sy in (-1.0, 1.0):
        for sx in (-1.0, 1.0):
            add_box(bm_amber, (sx * (clear_hw - 0.25), sy * (length * 0.5 + 0.08), 2.8), (0.28, 0.18, 0.42))
    finalize_mesh_obj("AmberBeacons", bm_amber, m_amber)

    export_tunnel("tunnel_rockcut_01")


def main() -> None:
    build_alpine_concrete()
    build_nordic_snowshed()
    build_rockcut_bore()
    print("ALL_TUNNELS_COMPLETE")


if __name__ == "__main__":
    main()
