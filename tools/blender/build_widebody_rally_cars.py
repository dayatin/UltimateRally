"""Headless Blender 3.4.1 generator for sculpted, beveled widebody rally car GLBs (S2.1.1 & S2.1.2).

Exports Y-up, ground-seated (min_y == 0.0), vertex-AO-baked GLBs with <= 3 shared material slots:
  0: WidebodyPaint   (overridden per car by RallyVehicleRig.paint_material)
  1: WidebodyCarbon  (overridden per car by RallyVehicleRig.carbon_material)
  2: WidebodyLights  (overridden per car by RallyVehicleRig.brake_light_material)

Usage inside Podman:
  podman run --rm -v H:\\rally:/workspace localhost/ultimaterally-blender:latest \
    --background --python /workspace/tools/blender/build_widebody_rally_cars.py -- --batch=1
"""

from __future__ import annotations

import math
import sys
from pathlib import Path

import bmesh
import bpy
from mathutils import Vector

SCRIPT_DIR = Path(__file__).resolve().parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

from blender_pipeline import (  # noqa: E402
    add_box,
    bake_vertex_ao,
    clear_scene,
    export_asset_glb,
    make_pbr_mat,
)

# Coordinate mapping (export_yup=True):
#   Blender (X, Y, Z) -> Godot (X, Z, -Y)
# So in Blender:
#   +Y is FRONT (-Z in Godot), -Y is REAR (+Z in Godot), +Z is UP (+Y in Godot).
# To pass validate_glb.py --check-ground cleanly, lowest point sits at Blender Z = 0.0
# (RallyVehicleRig shifts the mounted visual root down by -0.10 m to align with body_root).

BATCH_1_SPECS: list[dict[str, object]] = [
    {"id": "wb_rally_fwd_junior", "style": "wrc_hatch", "len": 4.18, "width": 1.98, "roof_z": 1.14, "flare": 0.11, "f_axle": 1.28, "r_axle": -1.28, "louver": 4, "wing_z": 1.12, "wing_w": 1.72, "exhaust_sep": 0.42},
    {"id": "wb_rally_rwd_classic", "style": "wedge_coupe", "len": 4.02, "width": 1.96, "roof_z": 1.00, "flare": 0.12, "f_axle": 1.21, "r_axle": -1.21, "louver": 6, "wing_z": 0.88, "wing_w": 1.66, "exhaust_sep": 0.34},
    {"id": "wb_rally_awd_group_a", "style": "sedan_evo", "len": 4.20, "width": 1.98, "roof_z": 1.12, "flare": 0.12, "f_axle": 1.31, "r_axle": -1.31, "louver": 3, "wing_z": 0.96, "wing_w": 1.68, "exhaust_sep": 0.48},
    {"id": "wb_rally_awd_wrc", "style": "wrc_hatch", "len": 4.22, "width": 2.04, "roof_z": 1.15, "flare": 0.14, "f_axle": 1.28, "r_axle": -1.28, "louver": 5, "wing_z": 1.16, "wing_w": 1.84, "exhaust_sep": 0.44},
    {"id": "wb_rally_corsa_037", "style": "wedge_coupe", "len": 4.08, "width": 2.02, "roof_z": 0.98, "flare": 0.13, "f_axle": 1.24, "r_axle": -1.24, "louver": 6, "wing_z": 0.90, "wing_w": 1.72, "exhaust_sep": 0.38},
    {"id": "wb_rally_alpine_rgt", "style": "fastback_coupe", "len": 4.14, "width": 1.98, "roof_z": 1.04, "flare": 0.11, "f_axle": 1.24, "r_axle": -1.24, "louver": 5, "wing_z": 0.94, "wing_w": 1.70, "exhaust_sep": 0.28},
    {"id": "wb_rally_bavaria_m3", "style": "sedan_evo", "len": 4.18, "width": 1.96, "roof_z": 1.10, "flare": 0.12, "f_axle": 1.31, "r_axle": -1.31, "louver": 4, "wing_z": 0.98, "wing_w": 1.64, "exhaust_sep": 0.46},
]

BATCH_2_SPECS: list[dict[str, object]] = [
    {"id": "wb_rally_nordic_gr4", "style": "wrc_hatch", "len": 4.16, "width": 2.00, "roof_z": 1.14, "flare": 0.13, "f_axle": 1.28, "r_axle": -1.28, "louver": 4, "wing_z": 1.14, "wing_w": 1.78, "exhaust_sep": 0.44},
    {"id": "wb_rally_fuji_sti", "style": "sedan_evo", "len": 4.22, "width": 2.02, "roof_z": 1.12, "flare": 0.14, "f_axle": 1.31, "r_axle": -1.31, "louver": 4, "wing_z": 1.04, "wing_w": 1.74, "exhaust_sep": 0.50},
    {"id": "wb_rally_kansai_evo9", "style": "sedan_evo", "len": 4.24, "width": 2.02, "roof_z": 1.13, "flare": 0.13, "f_axle": 1.31, "r_axle": -1.31, "louver": 5, "wing_z": 1.08, "wing_w": 1.76, "exhaust_sep": 0.52},
    {"id": "wb_rally_stuttgart_dakar", "style": "fastback_coupe", "len": 4.16, "width": 2.00, "roof_z": 1.08, "flare": 0.13, "f_axle": 1.24, "r_axle": -1.24, "louver": 5, "wing_z": 0.96, "wing_w": 1.66, "exhaust_sep": 0.36},
    {"id": "wb_rally_valhalla_s1", "style": "group_b_box", "len": 4.12, "width": 2.06, "roof_z": 1.14, "flare": 0.16, "f_axle": 1.19, "r_axle": -1.19, "louver": 5, "wing_z": 1.14, "wing_w": 1.88, "exhaust_sep": 0.48},
    {"id": "wb_rally_outback_v8", "style": "raid_pickup", "len": 4.30, "width": 2.06, "roof_z": 1.26, "flare": 0.14, "f_axle": 1.42, "r_axle": -1.42, "louver": 3, "wing_z": 1.08, "wing_w": 1.76, "exhaust_sep": 0.62},
    {"id": "wb_rally_dune_raider", "style": "hyper_rally", "len": 4.26, "width": 2.08, "roof_z": 1.06, "flare": 0.16, "f_axle": 1.33, "r_axle": -1.33, "louver": 6, "wing_z": 1.08, "wing_w": 1.90, "exhaust_sep": 0.40},
]


def _profile_at_y(spec: dict[str, object], y_pos: float) -> tuple[float, float, float, float]:
    """Return (half_w_lower, half_w_belt, z_bottom, z_top) for station y_pos."""
    half_l = float(spec["len"]) * 0.5
    t = (y_pos + half_l) / (2.0 * half_l)  # 0 = rear bumper, 1 = front nose
    base_hw = float(spec["width"]) * 0.5 - float(spec["flare"]) * 0.55
    flare = float(spec["flare"])
    roof_z = float(spec["roof_z"])
    style = str(spec["style"])
    f_ax = float(spec["f_axle"])
    r_ax = float(spec["r_axle"])

    # Widebody box-flare Gaussian swells around front & rear axles
    f_sw = math.exp(-((y_pos - f_ax) / 0.46) ** 2) * flare
    r_sw = math.exp(-((y_pos - r_ax) / 0.48) ** 2) * (flare * 1.12)
    taper = 1.0 - 0.12 * max(0.0, (t - 0.85) / 0.15) - 0.08 * max(0.0, (0.12 - t) / 0.12)
    hw_bot = (base_hw + f_sw + r_sw) * taper
    hw_belt = (base_hw * 0.94 + (f_sw + r_sw) * 0.65) * taper

    # Semicircular wheel-arch cutouts lifting lower sill smoothly above wheel radius
    arch_lift = 0.0
    for ax in (f_ax, r_ax):
        dy = abs(y_pos - ax)
        arch_r = 0.42
        if dy < arch_r:
            arch_lift = max(arch_lift, math.sqrt(max(0.0, arch_r * arch_r - dy * dy)) * 0.52)
    z_bot = 0.06 + arch_lift

    # Sculpted roofline profile per archetype
    if style == "wrc_hatch":
        if t < 0.06:
            z_top = 0.66 + (t / 0.06) * 0.24
        elif t < 0.24:
            z_top = 0.90 + ((t - 0.06) / 0.18) * (roof_z - 0.90)
        elif t < 0.62:
            z_top = roof_z
        elif t < 0.78:
            z_top = roof_z - ((t - 0.62) / 0.16) * (roof_z - 0.68)
        else:
            z_top = 0.68 - ((t - 0.78) / 0.22) * 0.24
    elif style == "wedge_coupe":
        if t < 0.10:
            z_top = 0.56 + (t / 0.10) * 0.16
        elif t < 0.36:
            z_top = 0.72 + ((t - 0.10) / 0.26) * (roof_z - 0.72)
        elif t < 0.60:
            z_top = roof_z
        elif t < 0.76:
            z_top = roof_z - ((t - 0.60) / 0.16) * (roof_z - 0.58)
        else:
            z_top = 0.58 - ((t - 0.76) / 0.24) * 0.22
    elif style == "fastback_coupe":
        if t < 0.08:
            z_top = 0.58 + (t / 0.08) * 0.14
        elif t < 0.42:
            z_top = 0.72 + ((t - 0.08) / 0.34) * (roof_z - 0.72)
        elif t < 0.60:
            z_top = roof_z
        elif t < 0.76:
            z_top = roof_z - ((t - 0.60) / 0.16) * (roof_z - 0.64)
        else:
            z_top = 0.64 - ((t - 0.76) / 0.24) * 0.22
    elif style == "raid_pickup":
        if t < 0.32:
            z_top = 0.78
        elif t < 0.40:
            z_top = 0.78 + ((t - 0.32) / 0.08) * (roof_z - 0.78)
        elif t < 0.64:
            z_top = roof_z
        elif t < 0.74:
            z_top = roof_z - ((t - 0.64) / 0.10) * (roof_z - 0.76)
        else:
            z_top = 0.76 - ((t - 0.74) / 0.26) * 0.18
    elif style == "group_b_box":
        if t < 0.06:
            z_top = 0.64 + (t / 0.06) * 0.22
        elif t < 0.30:
            z_top = 0.86 + ((t - 0.06) / 0.24) * (roof_z - 0.86)
        elif t < 0.62:
            z_top = roof_z
        elif t < 0.76:
            z_top = roof_z - ((t - 0.62) / 0.14) * (roof_z - 0.68)
        else:
            z_top = 0.68 - ((t - 0.76) / 0.24) * 0.18
    elif style == "hyper_rally":
        if t < 0.12:
            z_top = 0.56 + (t / 0.12) * 0.24
        elif t < 0.40:
            z_top = 0.80 + ((t - 0.12) / 0.28) * (roof_z - 0.80)
        elif t < 0.62:
            z_top = roof_z
        elif t < 0.78:
            z_top = roof_z - ((t - 0.62) / 0.16) * (roof_z - 0.58)
        else:
            z_top = 0.58 - ((t - 0.78) / 0.22) * 0.22
    else:  # sedan_evo
        if t < 0.18:
            z_top = 0.72 + (t / 0.18) * 0.04
        elif t < 0.30:
            z_top = 0.76 + ((t - 0.18) / 0.12) * (roof_z - 0.76)
        elif t < 0.62:
            z_top = roof_z
        elif t < 0.76:
            z_top = roof_z - ((t - 0.62) / 0.14) * (roof_z - 0.66)
        else:
            z_top = 0.66 - ((t - 0.76) / 0.24) * 0.20

    return (hw_bot, hw_belt, z_bot, z_top)


def _finalize_car_mesh(
    name: str,
    bm: bmesh.types.BMesh,
    mat: bpy.types.Material,
    smooth: bool = True,
    uv_scale: float = 0.5,
) -> bpy.types.Object:
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if smooth:
        # Split sharp automotive creases (> 34 deg) so panels look crisp and sculpted instead of pillowy
        sharp_edges = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0.0) > math.radians(34.0)]
        if sharp_edges:
            bmesh.ops.split_edges(bm, edges=sharp_edges)
    uv_layer = bm.loops.layers.uv.verify()
    for f in bm.faces:
        f.smooth = smooth
        n = f.normal
        ax, ay, az = abs(n.x), abs(n.y), abs(n.z)
        for loop in f.loops:
            co = loop.vert.co
            if az >= ax and az >= ay:
                loop[uv_layer].uv = (co.x * uv_scale, co.y * uv_scale)
            elif ax >= ay:
                loop[uv_layer].uv = (co.y * uv_scale, co.z * uv_scale)
            else:
                loop[uv_layer].uv = (co.x * uv_scale, co.z * uv_scale)
    bake_vertex_ao(bm, ground_z=0.0, ao_height=1.25, recess_strength=0.42)
    mesh = bpy.data.meshes.new(name)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    obj.data.materials.append(mat)
    bpy.context.collection.objects.link(obj)
    return obj


def _build_body_shell(spec: dict[str, object], paint_mat: bpy.types.Material) -> bpy.types.Object:
    bm = bmesh.new()
    half_l = float(spec["len"]) * 0.5
    n_stations = 24
    rings: list[list[bmesh.types.BMVert]] = []
    for i in range(n_stations + 1):
        y_pos = -half_l + (2.0 * half_l) * (i / n_stations)
        hw_bot, hw_belt, z_bot, z_top = _profile_at_y(spec, y_pos)
        # Pull upper greenhouse slightly narrower than RallyVehicleRig's transparent GreenhouseGlass
        # so safety glass sits visibly proud without bodywork poking through side/rear windows.
        hw_roof = hw_belt * 0.67
        z_mid = min(z_bot + 0.34, z_top - 0.14)
        # 10-point crisp widebody cross-section (CCW viewed from +Y toward -Y)
        pts = [
            (-hw_bot * 0.90, y_pos, z_bot),
            (-hw_bot, y_pos, z_bot + 0.12),
            (-hw_belt * 0.98, y_pos, z_mid),
            (-hw_roof, y_pos, z_top - 0.03),
            (-hw_roof * 0.82, y_pos, z_top),
            (hw_roof * 0.82, y_pos, z_top),
            (hw_roof, y_pos, z_top - 0.03),
            (hw_belt * 0.98, y_pos, z_mid),
            (hw_bot, y_pos, z_bot + 0.12),
            (hw_bot * 0.90, y_pos, z_bot),
        ]
        rings.append([bm.verts.new(p) for p in pts])

    m = len(rings[0])
    for i in range(n_stations):
        r0 = rings[i]
        r1 = rings[i + 1]
        for j in range(m):
            jn = (j + 1) % m
            bm.faces.new((r0[j], r1[j], r1[jn], r0[jn]))

    # Watertight rear & front caps
    bm.faces.new(tuple(reversed(rings[0])))
    bm.faces.new(tuple(rings[-1]))

    # Ground-seated front chin / rocker anchor edge is handled by carbon splitter at z=0.0
    return _finalize_car_mesh("WidebodyShell", bm, paint_mat, smooth=True, uv_scale=0.55)


def _build_carbon_trim(spec: dict[str, object], carbon_mat: bpy.types.Material) -> bpy.types.Object:
    bm = bmesh.new()
    half_l = float(spec["len"]) * 0.5
    hw = float(spec["width"]) * 0.5
    roof_z = float(spec["roof_z"])
    f_ax = float(spec["f_axle"])
    r_ax = float(spec["r_axle"])
    wing_z = float(spec["wing_z"])
    wing_w = float(spec["wing_w"])
    ex_sep = float(spec["exhaust_sep"])
    n_louvers = int(spec["louver"])

    # Ground-seated front splitter (lowest z == 0.0 for --check-ground)
    add_box(bm, (0.0, half_l + 0.04, 0.03), (hw * 1.94, 0.28, 0.06), bevel=0.015)
    # Recessed front radiator intake grille frame
    add_box(bm, (0.0, half_l + 0.01, 0.25), (1.16, 0.07, 0.22), bevel=0.012)
    # Lower side skirts cleanly between wheel arches
    skirt_len = abs(f_ax - r_ax) - 0.88
    for sx in (-1.0, 1.0):
        add_box(bm, (sx * (hw - 0.05), 0.0, 0.05), (0.10, skirt_len, 0.08), bevel=0.01)
    # Widebody mudflaps behind all 4 wheel arches
    for ax in (f_ax, r_ax):
        for sx in (-1.0, 1.0):
            add_box(bm, (sx * (hw - 0.16), ax - 0.41, 0.16), (0.28, 0.03, 0.30))
    # Rear diffuser + 5 aero strakes
    add_box(bm, (0.0, -half_l - 0.01, 0.12), (hw * 1.62, 0.22, 0.16), bevel=0.015)
    for fi in range(-2, 3):
        add_box(bm, (fi * 0.28, -half_l - 0.04, 0.10), (0.03, 0.26, 0.14))
    # Recessed dual exhaust bezels & tips
    for sx in (-1.0, 1.0):
        add_box(bm, (sx * ex_sep, -half_l - 0.05, 0.16), (0.14, 0.14, 0.11), bevel=0.018)
        add_box(bm, (sx * ex_sep, -half_l - 0.08, 0.16), (0.09, 0.08, 0.07))
    # Roof air scoop
    add_box(bm, (0.0, 0.18, roof_z + 0.045), (0.34, 0.46, 0.09), bevel=0.018)
    # Rear window louvers
    for li in range(n_louvers):
        ly = -half_l * 0.48 - li * 0.11
        lz = roof_z - 0.06 - li * 0.042
        add_box(bm, (0.0, ly, lz), (0.98, 0.07, 0.022), rot_x=-0.34)
    # Sculpted carbon rear wing: twin swan-neck pylons, airfoil deck, Gurney flap & endplates
    add_box(bm, (0.0, -half_l + 0.14, wing_z), (wing_w, 0.32, 0.045), rot_x=0.14, bevel=0.01)
    add_box(bm, (0.0, -half_l - 0.01, wing_z + 0.03), (wing_w, 0.04, 0.035))
    for sx in (-1.0, 1.0):
        add_box(bm, (sx * (wing_w * 0.5), -half_l + 0.14, wing_z - 0.02), (0.035, 0.40, 0.24), bevel=0.008)
        add_box(bm, (sx * 0.38, -half_l + 0.20, wing_z - 0.20), (0.045, 0.14, 0.36))
    # Wing mirrors
    for sx in (-1.0, 1.0):
        add_box(bm, (sx * (hw - 0.02), 0.38, 0.72), (0.19, 0.13, 0.09), bevel=0.015)

    return _finalize_car_mesh("WidebodyCarbonTrim", bm, carbon_mat, smooth=False, uv_scale=1.0)


def _build_lights_and_hooks(spec: dict[str, object], lights_mat: bpy.types.Material) -> bpy.types.Object:
    bm = bmesh.new()
    half_l = float(spec["len"]) * 0.5
    hw = float(spec["width"]) * 0.5
    # Multi-segment HDR taillight bars seated flush into rear transom (left, right, center rain-light LED array)
    for sx in (-1.0, 1.0):
        add_box(bm, (sx * (hw * 0.56), -half_l + 0.035, 0.52), (0.46, 0.075, 0.082), bevel=0.006)
        add_box(bm, (sx * (hw * 0.56), -half_l + 0.030, 0.45), (0.28, 0.070, 0.030))
    # FIA center rain light
    add_box(bm, (0.0, -half_l + 0.015, 0.22), (0.16, 0.06, 0.072), bevel=0.005)
    # Front & rear tow hooks
    add_box(bm, (-0.48, half_l + 0.05, 0.17), (0.08, 0.09, 0.028))
    add_box(bm, (0.32, -half_l - 0.04, 0.17), (0.08, 0.09, 0.028))
    return _finalize_car_mesh("WidebodyLights", bm, lights_mat, smooth=False, uv_scale=1.0)


def build_vehicle(spec: dict[str, object]) -> None:
    clear_scene()
    paint_mat = make_pbr_mat("WidebodyPaint", (0.86, 0.87, 0.86), roughness=0.22, metallic=0.45)
    carbon_mat = make_pbr_mat("WidebodyCarbon", (0.10, 0.11, 0.13), roughness=0.48, metallic=0.25)
    lights_mat = make_pbr_mat(
        "WidebodyLights",
        (0.88, 0.08, 0.06),
        roughness=0.18,
        metallic=0.10,
        emission=(1.0, 0.12, 0.06),
        emission_strength=2.8,
    )
    _build_body_shell(spec, paint_mat)
    _build_carbon_trim(spec, carbon_mat)
    _build_lights_and_hooks(spec, lights_mat)
    export_asset_glb("vehicles_widebody", str(spec["id"]), max_material_slots=3)


def main() -> None:
    batch = "1"
    for arg in sys.argv:
        if arg.startswith("--batch="):
            batch = arg.split("=", 1)[1].strip()
    specs = BATCH_1_SPECS if batch == "1" else (BATCH_2_SPECS if batch == "2" else BATCH_1_SPECS + BATCH_2_SPECS)
    for sp in specs:
        build_vehicle(sp)
    print(f"WIDEBODY_DONE batch={batch} count={len(specs)}")


if __name__ == "__main__":
    main()
