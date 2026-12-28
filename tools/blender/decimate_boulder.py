"""Decimate high-density Poly Haven boulder_01_1k.gltf (~66k tris -> ~12k tris).

Preserves UVs, normals, and 1K PBR textures while reducing mobile/desktop GPU load by ~82%.

Usage:
    podman run --rm -v H:\\rally:/workspace ultimaterally-blender -b -P /workspace/tools/blender/decimate_boulder.py
"""

from pathlib import Path
import numpy as np
import bpy

# Compatibility shim for Debian Bookworm Blender 3.4.1 + NumPy 1.24
if not hasattr(np, "bool"):
    np.bool = bool  # type: ignore[attr-defined]

ROOT = Path("/workspace") if Path("/workspace").exists() else Path(__file__).resolve().parents[2]
TARGET = ROOT / "game" / "assets" / "models" / "photogrammetry" / "boulder_01" / "boulder_01_1k.gltf"

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(TARGET))

mesh_objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
for obj in mesh_objs:
    before = len(obj.data.polygons)
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    mod = obj.modifiers.new(name="DecimateLOD", type="DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = 0.18  # ~66,122 -> ~11,900 tris
    mod.use_collapse_triangulate = True
    bpy.ops.object.modifier_apply(modifier=mod.name)
    after = len(obj.data.polygons)
    print(f"DECIMATED {obj.name}: {before} -> {after} polys")

bpy.ops.export_scene.gltf(
    filepath=str(TARGET),
    export_format="GLTF_SEPARATE",
    export_yup=True,
    export_apply=True,
    export_normals=True,
    export_texcoords=True,
    export_materials="EXPORT",
)
print("BOULDER_OPTIMIZATION_COMPLETE")
