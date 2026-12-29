"""Shared headless Blender modeling, UV, normal-recalc, and glTF 2.0 export helpers for Ultimate Rally.

Used by existing and Stage 5 city architecture generators inside the Podman
`localhost/ultimaterally-blender:latest` container (Blender 3.4.1).
"""

from __future__ import annotations

from pathlib import Path

import bmesh
import bpy
from mathutils import Matrix, Vector

ROOT = Path("/workspace") if Path("/workspace").exists() else Path(__file__).resolve().parents[2]
SRC_BLENDER_DIR = ROOT / "assets_src" / "blender"
GAME_MODELS_DIR = ROOT / "game" / "assets" / "models"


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


def bake_vertex_ao(
    bm: bmesh.types.BMesh,
    ground_z: float = 0.0,
    ao_height: float = 3.2,
    recess_strength: float = 0.35,
) -> None:
    """Bake grounded ambient occlusion into vertex COLOR (S1.2.2) for building bases, curbs, recesses, and wheel wells."""
    color_layer = bm.loops.layers.color.verify()
    inv_h = 1.0 / max(ao_height, 0.25)
    for face in bm.faces:
        fn = face.normal
        # Downward/underside surfaces (overhangs, wheel wells, window soffits) receive deeper cavity AO
        cavity = 1.0 - max(0.0, -fn.z) * recess_strength
        for loop in face.loops:
            z_rel = max(0.0, loop.vert.co.z - ground_z)
            t = min(1.0, z_rel * inv_h)
            ground_ao = 0.54 + 0.46 * (t * t * (3.0 - 2.0 * t))
            ao = max(0.38, min(1.0, ground_ao * cavity))
            loop[color_layer] = (ao, ao, ao, 1.0)


def finalize_mesh_obj(
    name: str,
    bm: bmesh.types.BMesh,
    mat: bpy.types.Material,
    uv_scale: float = 0.25,
    bake_ao: bool = True,
) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    uv_layer = bm.loops.layers.uv.verify()
    for face in bm.faces:
        n = face.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in face.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                loop[uv_layer].uv = (co.x * uv_scale, co.y * uv_scale)
            elif ax >= ay:
                loop[uv_layer].uv = (co.y * uv_scale, co.z * uv_scale)
            else:
                loop[uv_layer].uv = (co.x * uv_scale, co.z * uv_scale)
    if bake_ao:
        bake_vertex_ao(bm)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


MAX_BUILDING_MATERIAL_SLOTS = 3


def consolidate_scene_materials(max_slots: int = MAX_BUILDING_MATERIAL_SLOTS) -> int:
    """Consolidate excess scene materials so every building stays within 2-3 material slots (S1.1.2).

    Groups materials into canonical semantic buckets (glass/window, metal/trim, masonry/facade)
    when the unique material count across scene meshes exceeds `max_slots`.
    """
    mesh_objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    used_mats: list[bpy.types.Material] = []
    for obj in mesh_objs:
        for slot in obj.material_slots:
            if slot.material is not None and slot.material not in used_mats:
                used_mats.append(slot.material)
    if len(used_mats) <= max_slots:
        return len(used_mats)

    buckets: dict[str, bpy.types.Material] = {}
    for mat in used_mats:
        lname = mat.name.lower()
        if any(k in lname for k in ("glass", "window", "pane")):
            key = "glass"
        elif any(k in lname for k in ("metal", "steel", "gold", "brass", "spire", "dome", "trim", "dark")):
            key = "trim"
        else:
            key = "facade"
        if key not in buckets:
            buckets[key] = mat

    remap: dict[bpy.types.Material, bpy.types.Material] = {}
    fallback = next(iter(buckets.values()))
    for mat in used_mats:
        lname = mat.name.lower()
        if any(k in lname for k in ("glass", "window", "pane")):
            remap[mat] = buckets.get("glass", fallback)
        elif any(k in lname for k in ("metal", "steel", "gold", "brass", "spire", "dome", "trim", "dark")):
            remap[mat] = buckets.get("trim", fallback)
        else:
            remap[mat] = buckets.get("facade", fallback)

    for obj in mesh_objs:
        for slot in obj.material_slots:
            if slot.material in remap:
                slot.material = remap[slot.material]

    final_mats = {
        slot.material
        for obj in mesh_objs
        for slot in obj.material_slots
        if slot.material is not None
    }
    return len(final_mats)


def export_asset_glb(category: str, asset_id: str, max_material_slots: int = MAX_BUILDING_MATERIAL_SLOTS) -> Path:
    src_dir = SRC_BLENDER_DIR / category
    out_dir = GAME_MODELS_DIR / category / asset_id
    src_dir.mkdir(parents=True, exist_ok=True)
    out_dir.mkdir(parents=True, exist_ok=True)
    slot_count = (
        consolidate_scene_materials(max_material_slots)
        if category.startswith("buildings")
        else len({s.material for o in bpy.context.scene.objects if o.type == "MESH" for s in o.material_slots if s.material})
    )
    blend_path = src_dir / f"{asset_id}.blend"
    glb_path = out_dir / f"{asset_id}.glb"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))
    bpy.ops.export_scene.gltf(
        filepath=str(glb_path),
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_normals=True,
        export_texcoords=True,
        export_colors=True,
        export_materials="EXPORT",
    )
    print(f"EXPORTED: {glb_path} (MATERIAL_SLOTS={slot_count})")
    return glb_path
