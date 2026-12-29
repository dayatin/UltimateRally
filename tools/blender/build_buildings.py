"""Headless Blender generator for Ultimate Rally urban/commercial building library (Subphase 17.2.3).

Exports 6 architecturally distinct, PBR-textured, metric Y-up/-Z-forward GLB buildings
and retains editable .blend source files under assets_src/blender/buildings/.

Usage:
    podman run --rm -v H:\\rally:/workspace ultimaterally-blender -b -P /workspace/tools/blender/build_buildings.py
"""

from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = Path("/workspace") if Path("/workspace").exists() else Path(__file__).resolve().parents[2]
SRC_DIR = ROOT / "assets_src" / "blender" / "buildings"
OUT_DIR = ROOT / "game" / "assets" / "models" / "buildings"

SRC_DIR.mkdir(parents=True, exist_ok=True)
OUT_DIR.mkdir(parents=True, exist_ok=True)


def clear_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)


def make_pbr_mat(
    name: str,
    color: tuple[float, float, float],
    roughness: float = 0.80,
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


def add_gable_prism(
    bm: bmesh.types.BMesh,
    half_x: float,
    half_y: float,
    z_base: float,
    z_peak: float,
) -> None:
    """Create a solid watertight triangular gable wall prism from z_base to z_peak."""
    v0 = bm.verts.new((-half_x, -half_y, z_base))
    v1 = bm.verts.new((-half_x, half_y, z_base))
    v2 = bm.verts.new((-half_x, 0.0, z_peak))
    v3 = bm.verts.new((half_x, -half_y, z_base))
    v4 = bm.verts.new((half_x, half_y, z_base))
    v5 = bm.verts.new((half_x, 0.0, z_peak))
    bm.faces.new((v0, v2, v1))
    bm.faces.new((v3, v4, v5))
    bm.faces.new((v0, v1, v4, v3))
    bm.faces.new((v0, v3, v5, v2))
    bm.faces.new((v1, v2, v5, v4))


def finalize_mesh_obj(name: str, bm: bmesh.types.BMesh, mat: bpy.types.Material) -> None:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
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


def export_bldg(asset_id: str) -> None:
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


def build_service_garage() -> None:
    """2-bay rally team service garage with awning, roller doors, and rooftop HVAC."""
    clear_scene()
    m_wall = make_pbr_mat("Mat_GarageSteel", (0.72, 0.74, 0.76), roughness=0.58, metallic=0.35)
    m_dark = make_pbr_mat("Mat_GarageDoor", (0.18, 0.20, 0.23), roughness=0.52, metallic=0.65)
    m_accent = make_pbr_mat("Mat_RallyRedTrim", (0.76, 0.14, 0.12), roughness=0.45, metallic=0.15)

    bm_w = bmesh.new()
    add_box(bm_w, (0.0, 0.0, 2.6), (14.0, 8.6, 5.2), bevel=0.06)
    add_box(bm_w, (0.0, -5.2, 4.3), (14.4, 2.4, 0.32), rot_x=0.10, bevel=0.04)
    # Rooftop HVAC boxes
    add_box(bm_w, (-3.4, 1.2, 5.65), (1.8, 1.5, 0.9), bevel=0.04)
    add_box(bm_w, (3.2, 1.5, 5.55), (1.4, 1.2, 0.7), bevel=0.04)
    finalize_mesh_obj("GarageBody", bm_w, m_wall)

    bm_d = bmesh.new()
    # Two wide roll-up bay doors with horizontal shutter slats & side personnel door
    for sx in (-3.2, 3.2):
        add_box(bm_d, (sx, -4.32, 1.85), (4.6, 0.16, 3.7), bevel=0.02)
        for rz in (0.7, 1.4, 2.1, 2.8, 3.4):
            add_box(bm_d, (sx, -4.41, rz), (4.5, 0.06, 0.08))
    add_box(bm_d, (0.0, -4.32, 1.15), (1.1, 0.16, 2.3))
    # Concrete apron slab & canopy support struts
    add_box(bm_d, (0.0, -5.6, 0.08), (14.4, 2.8, 0.16))
    for sx in (-6.6, 0.0, 6.6):
        add_box(bm_d, (sx, -6.1, 2.15), (0.22, 0.22, 4.3))
    finalize_mesh_obj("DoorsAndStruts", bm_d, m_dark)

    bm_a = bmesh.new()
    add_box(bm_a, (0.0, -4.45, 4.95), (14.3, 0.42, 0.68), bevel=0.03)
    add_box(bm_a, (0.0, -6.38, 4.18), (14.5, 0.18, 0.38))
    finalize_mesh_obj("FasciaTrim", bm_a, m_accent)

    export_bldg("bldg_service_garage_01")


def build_timing_tower() -> None:
    """3-story race control & timing tower with glazed observation deck and comms mast."""
    clear_scene()
    m_conc = make_pbr_mat("Mat_TowerConcrete", (0.64, 0.65, 0.66), roughness=0.86)
    m_glass = make_pbr_mat("Mat_ControlGlass", (0.12, 0.22, 0.30), roughness=0.14, metallic=0.65)
    m_metal = make_pbr_mat("Mat_TowerSteel", (0.25, 0.28, 0.31), roughness=0.45, metallic=0.82)

    bm_c = bmesh.new()
    add_box(bm_c, (0.0, 0.0, 4.2), (5.6, 5.6, 8.4), bevel=0.08)
    add_box(bm_c, (0.0, 0.0, 8.55), (7.6, 7.6, 0.45), bevel=0.05)
    add_box(bm_c, (0.0, 0.0, 11.4), (8.2, 8.2, 0.55), bevel=0.06)
    finalize_mesh_obj("TowerCore", bm_c, m_conc)

    bm_g = bmesh.new()
    add_box(bm_g, (0.0, 0.0, 10.0), (6.8, 6.8, 2.55), bevel=0.02)
    for z_w in (3.2, 6.0):
        add_box(bm_g, (0.0, -2.84, z_w), (3.4, 0.12, 1.4))
    finalize_mesh_obj("ObservationGlass", bm_g, m_glass)

    bm_m = bmesh.new()
    # Exterior balcony rails & mullions + roof antenna mast
    for sy in (-1.0, 1.0):
        add_box(bm_m, (0.0, sy * 3.7, 9.25), (7.5, 0.08, 0.95))
    for sx in (-1.0, 1.0):
        add_box(bm_m, (sx * 3.7, 0.0, 9.25), (0.08, 7.5, 0.95))
    add_box(bm_m, (2.2, 2.2, 13.6), (0.18, 0.18, 4.2))
    add_box(bm_m, (2.2, 2.2, 15.2), (1.4, 0.12, 0.12))
    finalize_mesh_obj("SteelDetails", bm_m, m_metal)

    export_bldg("bldg_timing_tower_01")


def build_grandstand() -> None:
    """Covered tiered spectator grandstand with steel canopy."""
    clear_scene()
    m_conc = make_pbr_mat("Mat_StandConcrete", (0.58, 0.59, 0.58), roughness=0.90)
    m_roof = make_pbr_mat("Mat_CanopySteel", (0.76, 0.78, 0.80), roughness=0.48, metallic=0.60)
    m_seat = make_pbr_mat("Mat_StandSeats", (0.18, 0.34, 0.58), roughness=0.55)

    length = 22.0
    bm_c = bmesh.new()
    for step in range(5):
        y_off = 0.7 + step * 1.1
        h = 0.65 + step * 0.65
        add_box(bm_c, (0.0, y_off, h * 0.5), (length, 1.1, h), bevel=0.03)
    # Back & end walls
    add_box(bm_c, (0.0, 5.75, 2.8), (length, 0.45, 5.6), bevel=0.04)
    for sx in (-1.0, 1.0):
        add_box(bm_c, (sx * (length * 0.5 - 0.2), 3.1, 2.2), (0.4, 5.5, 4.4))
    finalize_mesh_obj("ConcreteTiers", bm_c, m_conc)

    bm_s = bmesh.new()
    for step in range(5):
        add_box(bm_s, (0.0, 0.75 + step * 1.1, 0.78 + step * 0.65), (length - 0.9, 0.55, 0.22))
    finalize_mesh_obj("SeatRows", bm_s, m_seat)

    bm_r = bmesh.new()
    add_box(bm_r, (0.0, 3.0, 6.2), (length + 1.0, 7.6, 0.34), rot_x=-0.14, bevel=0.04)
    for x_p in (-10.0, -3.4, 3.4, 10.0):
        add_box(bm_r, (x_p, 5.6, 5.6), (0.28, 0.28, 0.6))
        add_box(bm_r, (x_p, 0.2, 3.3), (0.24, 0.24, 6.6))
    finalize_mesh_obj("CanopyRoof", bm_r, m_roof)

    export_bldg("bldg_grandstand_01")


def build_alpine_chalet() -> None:
    """Alpine timber chalet with stone plinth, overhanging gable roof, chimney & warm windows."""
    clear_scene()
    m_stone = make_pbr_mat("Mat_ChaletStone", (0.48, 0.46, 0.44), roughness=0.92)
    m_wood = make_pbr_mat("Mat_ChaletTimber", (0.36, 0.23, 0.14), roughness=0.86)
    m_roof = make_pbr_mat("Mat_SlateRoof", (0.22, 0.24, 0.26), roughness=0.78)
    m_win = make_pbr_mat("Mat_WarmWindow", (1.0, 0.80, 0.46), roughness=0.22, emission=(1.0, 0.72, 0.36), emission_strength=2.4)

    bm_st = bmesh.new()
    add_box(bm_st, (0.0, 0.0, 1.3), (9.6, 7.4, 2.6), bevel=0.06)
    add_box(bm_st, (3.2, 1.6, 6.2), (1.1, 1.1, 4.2), bevel=0.04)
    finalize_mesh_obj("StonePlinth", bm_st, m_stone)

    bm_w = bmesh.new()
    add_box(bm_w, (0.0, 0.0, 4.0), (9.4, 7.2, 3.0), bevel=0.05)
    add_gable_prism(bm_w, 4.7, 3.6, 5.45, 7.58)
    # Upper wooden balcony deck, top rail & vertical balusters
    add_box(bm_w, (0.0, -4.25, 2.75), (8.2, 1.4, 0.25), bevel=0.03)
    add_box(bm_w, (0.0, -4.85, 3.72), (8.2, 0.14, 0.12))
    for bx in (-3.9, -2.6, -1.3, 0.0, 1.3, 2.6, 3.9):
        add_box(bm_w, (bx, -4.85, 3.24), (0.12, 0.12, 0.88))
    # Window sills & lintels on front elevation
    for sx in (-2.6, 0.0, 2.6):
        add_box(bm_w, (sx, -3.68, 4.72), (1.38, 0.18, 0.12))
        add_box(bm_w, (sx, -3.68, 3.48), (1.42, 0.22, 0.10))
    # Side elevation gable windows & roof fascia overhang trim
    for sx in (-4.74, 4.74):
        add_box(bm_w, (sx, 0.0, 4.1), (0.12, 1.4, 1.15))
    finalize_mesh_obj("TimberUpper", bm_w, m_wood)

    bm_r = bmesh.new()
    # A-frame pitched gable roof: front (-Y) lifts toward +Y ridge (+rot_x), back (+Y) lifts toward -Y ridge (-rot_x)
    add_box(bm_r, (0.0, -2.25, 6.4), (11.4, 5.8, 0.38), rot_x=0.46, bevel=0.04)
    add_box(bm_r, (0.0, 2.25, 6.4), (11.4, 5.8, 0.38), rot_x=-0.46, bevel=0.04)
    # Ridge cap beam sealing the peak seam
    add_box(bm_r, (0.0, 0.0, 7.72), (11.5, 0.56, 0.34), bevel=0.05)
    finalize_mesh_obj("GableRoof", bm_r, m_roof)

    bm_l = bmesh.new()
    for sx in (-2.6, 0.0, 2.6):
        add_box(bm_l, (sx, -3.65, 4.1), (1.2, 0.12, 1.1))
    for sx in (-2.6, 2.6):
        add_box(bm_l, (sx, -3.72, 1.45), (1.1, 0.12, 1.0))
    finalize_mesh_obj("Windows", bm_l, m_win)

    export_bldg("bldg_alpine_chalet_01")


def build_desert_outpost() -> None:
    """Desert canyon adobe checkpoint outpost with stepped parapet and timber pergola."""
    clear_scene()
    m_adobe = make_pbr_mat("Mat_AdobeWall", (0.76, 0.62, 0.45), roughness=0.94)
    m_wood = make_pbr_mat("Mat_PergolaWood", (0.38, 0.27, 0.18), roughness=0.90)
    m_dark = make_pbr_mat("Mat_ShadeOpening", (0.16, 0.13, 0.11), roughness=0.80)

    bm_a = bmesh.new()
    add_box(bm_a, (0.0, 0.0, 2.1), (10.2, 6.8, 4.2), bevel=0.10)
    add_box(bm_a, (2.4, 0.8, 4.7), (4.6, 4.2, 1.6), bevel=0.08)
    # Corner adobe buttresses & parapet lips
    for sx in (-5.05, 5.05):
        for sy in (-3.35, 3.35):
            add_box(bm_a, (sx, sy, 1.6), (0.55, 0.55, 3.2), bevel=0.05)
    for sy in (-1.0, 1.0):
        add_box(bm_a, (0.0, sy * 3.2, 4.42), (10.2, 0.42, 0.65), bevel=0.05)
    finalize_mesh_obj("AdobeBody", bm_a, m_adobe)

    bm_w = bmesh.new()
    for sx in (-4.4, -1.6, 1.2, 4.0):
        add_box(bm_w, (sx, -5.6, 1.65), (0.24, 0.24, 3.3))
    add_box(bm_w, (0.0, -4.6, 3.35), (9.8, 2.8, 0.20))
    for i in range(7):
        add_box(bm_w, (-4.2 + i * 1.4, -4.6, 3.52), (0.16, 3.0, 0.18))
    # Projecting desert timber viga beam ends along parapet
    for i in range(6):
        add_box(bm_w, (-4.0 + i * 1.6, -3.52, 3.92), (0.18, 0.65, 0.18))
    finalize_mesh_obj("TimberPergola", bm_w, m_wood)

    bm_d = bmesh.new()
    add_box(bm_d, (-1.8, -3.42, 1.15), (1.3, 0.14, 2.3))
    for sx in (1.4, 3.4):
        add_box(bm_d, (sx, -3.42, 2.1), (1.1, 0.14, 1.0))
    finalize_mesh_obj("Openings", bm_d, m_dark)

    export_bldg("bldg_desert_outpost_01")


def build_nordic_cabin() -> None:
    """Falu-red Nordic timber cabin with white trim and heavy snow-capped pitched roof."""
    clear_scene()
    m_red = make_pbr_mat("Mat_FaluRed", (0.54, 0.15, 0.13), roughness=0.86)
    m_trim = make_pbr_mat("Mat_NordicWhiteTrim", (0.82, 0.83, 0.82), roughness=0.72)
    m_snow = make_pbr_mat("Mat_RoofSnow", (0.82, 0.85, 0.88), roughness=0.92)
    m_win = make_pbr_mat("Mat_CabinWarmGlass", (1.0, 0.78, 0.42), roughness=0.20, emission=(1.0, 0.70, 0.30), emission_strength=2.6)

    bm_r = bmesh.new()
    add_box(bm_r, (0.0, 0.0, 1.95), (8.6, 6.2, 3.9), bevel=0.05)
    add_gable_prism(bm_r, 4.3, 3.1, 3.85, 5.92)
    finalize_mesh_obj("CabinWalls", bm_r, m_red)

    bm_t = bmesh.new()
    # Stone/concrete footing plinth base & corner trim boards
    add_box(bm_t, (0.0, 0.0, 0.22), (8.9, 6.5, 0.44), bevel=0.04)
    for sx in (-1.0, 1.0):
        for sy in (-1.0, 1.0):
            add_box(bm_t, (sx * 4.3, sy * 3.1, 1.95), (0.28, 0.28, 4.0))
    # Front porch deck, columns & railing balusters
    add_box(bm_t, (0.0, -3.9, 0.18), (4.0, 1.8, 0.36))
    for sx in (-1.8, 1.8):
        add_box(bm_t, (sx, -4.6, 1.45), (0.18, 0.18, 2.7))
        add_box(bm_t, (sx, -3.9, 0.92), (0.10, 1.4, 0.10))
    # Framed window sills, lintels & cross-mullions (front & rear)
    for sy in (-3.15, 3.15):
        for sx in (-2.5, 2.5):
            add_box(bm_t, (sx, sy, 2.58), (1.38, 0.16, 0.12))
            add_box(bm_t, (sx, sy, 1.42), (1.42, 0.20, 0.10))
            add_box(bm_t, (sx, sy, 2.0), (0.08, 0.16, 1.06))
            add_box(bm_t, (sx, sy, 2.0), (1.16, 0.16, 0.08))
    # Front door casing & chimney stack with cap
    add_box(bm_t, (0.0, -3.15, 2.28), (1.32, 0.18, 0.14))
    add_box(bm_t, (-2.6, 1.1, 5.95), (0.88, 0.88, 1.85), bevel=0.04)
    add_box(bm_t, (-2.6, 1.1, 6.92), (1.06, 1.06, 0.18), bevel=0.03)
    finalize_mesh_obj("WhiteTrim", bm_t, m_trim)

    bm_s = bmesh.new()
    # A-frame snow-capped pitched roof + forward-sloping porch awning + sealed ridge cap
    add_box(bm_s, (0.0, -1.95, 4.85), (9.8, 4.8, 0.62), rot_x=0.50, bevel=0.14)
    add_box(bm_s, (0.0, 1.95, 4.85), (9.8, 4.8, 0.62), rot_x=-0.50, bevel=0.14)
    add_box(bm_s, (0.0, 0.0, 6.08), (9.9, 0.72, 0.44), bevel=0.10)
    add_box(bm_s, (0.0, -4.05, 2.88), (4.4, 2.1, 0.32), rot_x=0.22, bevel=0.08)
    finalize_mesh_obj("SnowRoof", bm_s, m_snow)

    bm_w = bmesh.new()
    for sx in (-2.5, 2.5):
        add_box(bm_w, (sx, -3.12, 2.0), (1.15, 0.12, 1.05))
    add_box(bm_w, (0.0, -3.12, 1.15), (1.05, 0.12, 2.15))
    finalize_mesh_obj("CabinWindows", bm_w, m_win)

    export_bldg("bldg_nordic_cabin_01")


def main() -> None:
    build_service_garage()
    build_timing_tower()
    build_grandstand()
    build_alpine_chalet()
    build_desert_outpost()
    build_nordic_cabin()
    print("ALL_BUILDINGS_COMPLETE")


if __name__ == "__main__":
    main()
