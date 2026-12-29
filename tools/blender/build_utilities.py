"""Headless Blender generator for Ultimate Rally utility infrastructure library (Subphase 17.2.4).

Exports 5 modular, PBR-textured, metric Y-up/-Z-forward GLB utility assets
and retains editable .blend source files under assets_src/blender/utilities/.

Usage:
    podman run --rm -v H:\\rally:/workspace ultimaterally-blender -b -P /workspace/tools/blender/build_utilities.py
"""

import math
from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = Path("/workspace") if Path("/workspace").exists() else Path(__file__).resolve().parents[2]
SRC_DIR = ROOT / "assets_src" / "blender" / "utilities"
OUT_DIR = ROOT / "game" / "assets" / "models" / "utilities"

SRC_DIR.mkdir(parents=True, exist_ok=True)
OUT_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_pbr_mat(
    name: str,
    color: tuple[float, float, float],
    roughness: float = 0.78,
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
) -> None:
    mat = (
        Matrix.Translation(Vector(center))
        @ Matrix.Rotation(rot_z, 4, "Z")
        @ Matrix.Rotation(rot_y, 4, "Y")
        @ Matrix.Rotation(rot_x, 4, "X")
        @ Matrix.Diagonal((size[0], size[1], size[2], 1.0))
    )
    bmesh.ops.create_cube(bm, size=1.0, matrix=mat)


def add_cyl(
    bm: bmesh.types.BMesh,
    center: tuple[float, float, float],
    r1: float,
    r2: float,
    depth: float,
    segs: int = 8,
    rot_x: float = 0.0,
    rot_y: float = 0.0,
) -> None:
    mat = (
        Matrix.Translation(Vector(center))
        @ Matrix.Rotation(rot_y, 4, "Y")
        @ Matrix.Rotation(rot_x, 4, "X")
    )
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth, matrix=mat)


def add_segment(bm: bmesh.types.BMesh, p0: Vector, p1: Vector, radius: float = 0.03, segs: int = 6) -> None:
    diff = p1 - p0
    length = diff.length
    if length < 1e-4:
        return
    mid = (p0 + p1) * 0.5
    z_axis = diff.normalized()
    up_ref = Vector((0.0, 0.0, 1.0)) if abs(z_axis.z) < 0.92 else Vector((1.0, 0.0, 0.0))
    x_axis = up_ref.cross(z_axis).normalized()
    y_axis = z_axis.cross(x_axis).normalized()
    rot_mat = Matrix((x_axis, y_axis, z_axis)).transposed().to_4x4()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=radius, radius2=radius, depth=length, matrix=Matrix.Translation(mid) @ rot_mat)


def finalize_mesh_obj(name: str, bm: bmesh.types.BMesh, mat: bpy.types.Material) -> None:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_layer = bm.loops.layers.uv.verify()
    for face in bm.faces:
        n = face.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in face.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                loop[uv_layer].uv = (co.x * 0.5, co.y * 0.5)
            elif ax >= ay:
                loop[uv_layer].uv = (co.y * 0.5, co.z * 0.5)
            else:
                loop[uv_layer].uv = (co.x * 0.5, co.z * 0.5)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)


def export_util(asset_id: str) -> None:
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


def build_wood_pole() -> None:
    clear_scene()
    m_wood = make_pbr_mat("Mat_CreosoteWood", (0.28, 0.21, 0.14), roughness=0.92)
    m_metal = make_pbr_mat("Mat_PoleHardware", (0.42, 0.45, 0.47), roughness=0.45, metallic=0.82)
    m_ins = make_pbr_mat("Mat_CeramicInsulator", (0.76, 0.78, 0.80), roughness=0.22, metallic=0.05)

    bm_w = bmesh.new()
    add_cyl(bm_w, (0.0, 0.0, 4.5), 0.18, 0.11, 9.0, segs=8)
    add_box(bm_w, (0.0, 0.18, 8.2), (2.6, 0.14, 0.18))
    add_box(bm_w, (0.0, 0.18, 7.25), (1.9, 0.12, 0.15))
    finalize_mesh_obj("WoodPole", bm_w, m_wood)

    bm_m = bmesh.new()
    add_segment(bm_m, Vector((0.0, 0.16, 7.7)), Vector((-0.75, 0.16, 8.15)), radius=0.025, segs=6)
    add_segment(bm_m, Vector((0.0, 0.16, 7.7)), Vector((0.75, 0.16, 8.15)), radius=0.025, segs=6)
    # Pole-mounted transformer drum
    add_cyl(bm_m, (0.34, -0.22, 6.2), 0.28, 0.28, 0.92, segs=10)
    finalize_mesh_obj("Hardware", bm_m, m_metal)

    bm_i = bmesh.new()
    for x in (-1.1, 0.0, 1.1):
        add_cyl(bm_i, (x, 0.18, 8.42), 0.06, 0.04, 0.26, segs=6)
    for x in (-0.8, 0.8):
        add_cyl(bm_i, (x, 0.18, 7.45), 0.05, 0.035, 0.22, segs=6)
    finalize_mesh_obj("Insulators", bm_i, m_ins)

    export_util("util_wood_pole_01")


def build_concrete_pole() -> None:
    clear_scene()
    m_conc = make_pbr_mat("Mat_PoleConcrete", (0.58, 0.59, 0.58), roughness=0.88)
    m_steel = make_pbr_mat("Mat_GalvCrossarm", (0.54, 0.57, 0.60), roughness=0.38, metallic=0.86)
    m_ins = make_pbr_mat("Mat_GlassInsulator", (0.35, 0.58, 0.56), roughness=0.18)

    bm_c = bmesh.new()
    add_box(bm_c, (0.0, 0.0, 0.14), (0.68, 0.68, 0.28))
    add_cyl(bm_c, (0.0, 0.0, 4.9), 0.22, 0.12, 9.8, segs=8)
    finalize_mesh_obj("ConcreteMast", bm_c, m_conc)

    bm_s = bmesh.new()
    add_box(bm_s, (0.0, 0.0, 9.1), (2.8, 0.14, 0.14))
    add_box(bm_s, (0.0, 0.0, 8.4), (0.38, 0.34, 0.22))
    # Dual diagonal steel crossarm braces & lower telecom bracket
    add_segment(bm_s, Vector((0.0, 0.0, 8.45)), Vector((-0.85, 0.0, 9.08)), radius=0.028, segs=6)
    add_segment(bm_s, Vector((0.0, 0.0, 8.45)), Vector((0.85, 0.0, 9.08)), radius=0.028, segs=6)
    add_box(bm_s, (0.0, 0.16, 7.65), (1.8, 0.10, 0.12))
    finalize_mesh_obj("Crossarm", bm_s, m_steel)

    bm_i = bmesh.new()
    for x in (-1.2, 0.0, 1.2):
        add_cyl(bm_i, (x, 0.0, 9.32), 0.07, 0.045, 0.28, segs=6)
    finalize_mesh_obj("Insulators", bm_i, m_ins)

    export_util("util_concrete_pole_01")


def build_street_lamp() -> None:
    clear_scene()
    m_steel = make_pbr_mat("Mat_LampSteel", (0.48, 0.51, 0.54), roughness=0.40, metallic=0.84)
    m_led = make_pbr_mat(
        "Mat_LampLED",
        (1.0, 0.92, 0.76),
        roughness=0.18,
        emission=(1.0, 0.88, 0.62),
        emission_strength=5.5,
    )

    bm_s = bmesh.new()
    # Base flange plate, octagonal plinth collar, tapered mast, maintenance hatch & gusset brace
    add_box(bm_s, (0.0, 0.0, 0.06), (0.56, 0.56, 0.12))
    add_cyl(bm_s, (0.0, 0.0, 0.28), 0.22, 0.18, 0.44, segs=8)
    add_box(bm_s, (0.0, -0.14, 1.15), (0.14, 0.05, 0.42))
    add_cyl(bm_s, (0.0, 0.0, 3.6), 0.12, 0.075, 6.8, segs=8)
    add_segment(bm_s, Vector((0.0, 0.0, 6.9)), Vector((0.0, -1.65, 7.55)), radius=0.06, segs=6)
    add_segment(bm_s, Vector((0.0, 0.0, 6.45)), Vector((0.0, -0.82, 7.22)), radius=0.032, segs=6)
    add_box(bm_s, (0.0, -1.95, 7.58), (0.40, 0.92, 0.16))
    add_box(bm_s, (0.0, -1.95, 7.68), (0.44, 0.96, 0.06))
    finalize_mesh_obj("LampPole", bm_s, m_steel)

    bm_l = bmesh.new()
    add_box(bm_l, (0.0, -1.95, 7.47), (0.28, 0.68, 0.06))
    finalize_mesh_obj("LampEmitter", bm_l, m_led)

    export_util("util_street_lamp_01")


def build_catenary_cable() -> None:
    """28m sagging 3-wire powerline span for connecting utility poles."""
    clear_scene()
    m_wire = make_pbr_mat("Mat_PowerWire", (0.08, 0.09, 0.10), roughness=0.55, metallic=0.65)
    bm = bmesh.new()
    span = 28.0
    segs = 10
    sag = 0.85
    for x in (-1.1, 0.0, 1.1):
        prev = None
        for i in range(segs + 1):
            t = float(i) / segs
            y = -span * 0.5 + t * span
            # Parabolic catenary approximation anchored at z=8.45 at both ends
            u = (t - 0.5) * 2.0
            z = 8.45 - sag * (1.0 - u * u)
            pt = Vector((x, y, z))
            if prev is not None:
                add_segment(bm, prev, pt, radius=0.022, segs=4)
            prev = pt
    finalize_mesh_obj("PowerCables", bm, m_wire)
    export_util("util_catenary_cable_01")


def build_sign_gantry() -> None:
    """12.2m clear-span overhead steel truss directional/timing gantry."""
    clear_scene()
    m_conc = make_pbr_mat("Mat_GantryBase", (0.54, 0.55, 0.54), roughness=0.90)
    m_steel = make_pbr_mat("Mat_GantrySteel", (0.36, 0.40, 0.44), roughness=0.42, metallic=0.84)
    m_sign = make_pbr_mat("Mat_SignBoard", (0.12, 0.34, 0.24), roughness=0.45, metallic=0.10)

    half_span = 6.2
    bm_c = bmesh.new()
    for sx in (-1.0, 1.0):
        add_box(bm_c, (sx * half_span, 0.0, 0.45), (0.95, 0.95, 0.90))
    finalize_mesh_obj("ConcreteBases", bm_c, m_conc)

    bm_s = bmesh.new()
    for sx in (-1.0, 1.0):
        add_cyl(bm_s, (sx * half_span, 0.0, 3.6), 0.22, 0.18, 6.4, segs=8)
    add_box(bm_s, (0.0, 0.0, 6.25), (half_span * 2.0 + 0.4, 0.26, 0.26))
    add_box(bm_s, (0.0, 0.0, 7.05), (half_span * 2.0 + 0.4, 0.26, 0.26))
    for i in range(9):
        x0 = -half_span + i * (half_span * 2.0 / 8.0)
        add_box(bm_s, (x0, 0.0, 6.65), (0.12, 0.16, 0.80))
        if i < 8:
            x1 = -half_span + (i + 1) * (half_span * 2.0 / 8.0)
            z_a = 6.28 if (i % 2) == 0 else 7.02
            z_b = 7.02 if (i % 2) == 0 else 6.28
            add_segment(bm_s, Vector((x0, 0.0, z_a)), Vector((x1, 0.0, z_b)), radius=0.045, segs=6)
    finalize_mesh_obj("SteelTruss", bm_s, m_steel)

    bm_p = bmesh.new()
    add_box(bm_p, (-2.5, -0.22, 6.65), (4.2, 0.10, 1.55))
    add_box(bm_p, (2.6, -0.22, 6.65), (3.8, 0.10, 1.55))
    finalize_mesh_obj("SignPanels", bm_p, m_sign)

    export_util("util_sign_gantry_01")


def main() -> None:
    build_wood_pole()
    build_concrete_pole()
    build_street_lamp()
    build_catenary_cable()
    build_sign_gantry()
    print("ALL_UTILITIES_COMPLETE")


if __name__ == "__main__":
    main()
