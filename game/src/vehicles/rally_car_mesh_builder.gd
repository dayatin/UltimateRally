class_name RallyCarMeshBuilder
extends Object

const TYRE_ALBEDO_PATH: String = "res://assets/textures/vehicles/tyre_tread_albedo.png"
const TYRE_NORMAL_PATH: String = "res://assets/textures/vehicles/tyre_tread_normal.png"

const FRONT_AXLE_Z: float = -1.28
const REAR_AXLE_Z: float = 1.28

static var _mesh_cache: Dictionary = {}


static func get_cache_stats() -> Dictionary:
	return {
		"cached_meshes": _mesh_cache.size(),
		"keys": _mesh_cache.keys(),
	}


static func clear_mesh_cache() -> void:
	_mesh_cache.clear()


static func build_sculpted_chassis_mesh(_paint_mat: Material = null, body_style: StringName = &"wrc_hatch") -> ArrayMesh:
	var cache_key: String = "chassis_shell_%s" % String(body_style)
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key] as ArrayMesh
	var spec: Dictionary = _get_body_style_spec(body_style)
	var ctrl: Array = spec["ctrl"] as Array
	var f_axle_z: float = float(spec["f_axle_z"])
	var r_axle_z: float = float(spec["r_axle_z"])
	var f_flare_amp: float = float(spec["f_flare"])
	var r_flare_amp: float = float(spec["r_flare"])
	var arch_r: float = float(spec["arch_r"])
	var door_tuck_amp: float = float(spec["door_tuck"])

	# Smoothly resample to 31 longitudinal stations via Catmull-Rom
	var num_samples: int = 31
	var rings: Array[Array] = []
	for si: int in range(num_samples):
		var u: float = float(si) / float(num_samples - 1)
		var f: Array = _sample_spline_array(ctrl, u)
		var z: float = float(f[0])
		var wb: float = float(f[1])
		var yb: float = float(f[2])
		var wm: float = float(f[3])
		var ym: float = float(f[4])
		var wbl: float = float(f[5])
		var ybl: float = float(f[6])
		var wr: float = float(f[7])
		var yr: float = float(f[8])
		var crown: float = float(f[9])

		# Organic box-fender flare swell over front & rear axles
		var f_swell: float = exp(-pow((z - f_axle_z) / 0.46, 2.0)) * f_flare_amp
		var r_swell: float = exp(-pow((z - r_axle_z) / 0.48, 2.0)) * r_flare_amp
		var flare: float = f_swell + r_swell

		# Real semicircular wheel-arch cutouts lifting lower side skirt smoothly around front & rear tyres
		var arch_lift: float = 0.0
		var dz_f: float = absf(z - f_axle_z)
		var dz_r: float = absf(z - r_axle_z)
		if dz_f < arch_r:
			arch_lift = maxf(arch_lift, sqrt(maxf(arch_r * arch_r - dz_f * dz_f, 0.0)) * 0.90)
		if dz_r < arch_r:
			arch_lift = maxf(arch_lift, sqrt(maxf(arch_r * arch_r - dz_r * dz_r, 0.0)) * 0.90)

		# Subtle door scallop tuck between axles for sculpted motorsport flanks
		var door_tuck: float = exp(-pow(z / 0.62, 2.0)) * door_tuck_amp

		wb += flare * 0.75 - door_tuck * 0.5
		wm += flare - door_tuck
		wbl += flare * 0.85 - door_tuck * 0.4

		var y_skirt: float = yb + arch_lift
		var y_mid_l: float = maxf(ym - 0.02, y_skirt + 0.04)
		var y_mid_h: float = maxf(ym + 0.09, y_mid_l + 0.05)

		# 22-point rounded cross-section ring (CW outward winding when lofted along +Z)
		var ring: Array[Vector3] = [
			Vector3(0.0, yb - 0.02, z),
			Vector3(-wb * 0.65, yb - 0.015, z),
			Vector3(-wb * 0.94, y_skirt, z),
			Vector3(-wb, y_skirt + 0.055, z),
			Vector3(-wm * 1.01, y_mid_l, z),
			Vector3(-wm, y_mid_h, z),
			Vector3(-wbl * 1.01, ybl - 0.06, z),
			Vector3(-wbl, ybl, z),
			Vector3(-lerpf(wbl, wr, 0.48), lerpf(ybl, yr, 0.48), z),
			Vector3(-wr * 0.94, yr - 0.015, z),
			Vector3(-wr * 0.46, yr + crown * 0.78, z),
			Vector3(0.0, yr + crown, z),
			Vector3(wr * 0.46, yr + crown * 0.78, z),
			Vector3(wr * 0.94, yr - 0.015, z),
			Vector3(lerpf(wbl, wr, 0.48), lerpf(ybl, yr, 0.48), z),
			Vector3(wbl, ybl, z),
			Vector3(wbl * 1.01, ybl - 0.06, z),
			Vector3(wm, y_mid_h, z),
			Vector3(wm * 1.01, y_mid_l, z),
			Vector3(wb, y_skirt + 0.055, z),
		]
		# Close right rocker back to bottom center
		ring.append(Vector3(wb * 0.94, y_skirt, z))
		ring.append(Vector3(wb * 0.65, yb - 0.015, z))
		rings.append(ring)

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var pts: int = rings[0].size()
	for i: int in range(rings.size() - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		var v0: float = float(i) / float(rings.size() - 1)
		var v1: float = float(i + 1) / float(rings.size() - 1)
		for j: int in range(pts):
			var jn: int = (j + 1) % pts
			var u0: float = float(j) / float(pts)
			var u1: float = float(j + 1) / float(pts)
			var a: Vector3 = r0[j] as Vector3
			var b: Vector3 = r0[jn] as Vector3
			var c: Vector3 = r1[j] as Vector3
			var d: Vector3 = r1[jn] as Vector3
			_add_tri_uv(st, a, b, c, Vector2(u0, v0), Vector2(u1, v0), Vector2(u0, v1))
			_add_tri_uv(st, b, d, c, Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1))

	_add_cap(st, rings[0], false)
	_add_cap(st, rings[rings.size() - 1], true)

	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	_mesh_cache[cache_key] = mesh
	return mesh


static func _get_body_style_spec(body_style: StringName) -> Dictionary:
	match body_style:
		&"wedge_coupe":
			# Low, dramatic mid-engine Italian 70s/80s rally wedge (Stratos / 037)
			return {
				"f_axle_z": -1.21, "r_axle_z": 1.21,
				"f_flare": 0.065, "r_flare": 0.115,
				"arch_r": 0.40, "door_tuck": 0.040,
				"ctrl": [
					[-2.08, 0.72, -0.10, 0.78, 0.02, 0.74, 0.12, 0.62, 0.16, 0.015],
					[-1.92, 0.84, -0.12, 0.91, 0.09, 0.87, 0.22, 0.72, 0.26, 0.02],
					[-1.58, 0.90, -0.13, 0.97, 0.14, 0.93, 0.34, 0.78, 0.38, 0.025],
					[-1.21, 0.91, -0.13, 0.98, 0.17, 0.94, 0.40, 0.80, 0.44, 0.025],
					[-0.78, 0.90, -0.13, 0.96, 0.18, 0.92, 0.44, 0.76, 0.49, 0.02],
					[-0.42, 0.89, -0.13, 0.95, 0.19, 0.90, 0.46, 0.67, 0.80, 0.03],
					[ 0.12, 0.89, -0.13, 0.96, 0.20, 0.92, 0.47, 0.64, 0.86, 0.04],
					[ 0.62, 0.91, -0.13, 0.99, 0.21, 0.96, 0.49, 0.69, 0.78, 0.03],
					[ 1.21, 0.94, -0.13, 1.02, 0.21, 0.99, 0.50, 0.77, 0.62, 0.025],
					[ 1.66, 0.92, -0.11, 0.99, 0.20, 0.95, 0.48, 0.79, 0.56, 0.02],
					[ 1.98, 0.83, -0.06, 0.89, 0.17, 0.86, 0.42, 0.74, 0.49, 0.015],
				],
			}
		&"sedan_evo":
			# Classic 3-box homologation rally sedan (Integrale / STI / Evo / E30)
			return {
				"f_axle_z": -1.31, "r_axle_z": 1.31,
				"f_flare": 0.072, "r_flare": 0.078,
				"arch_r": 0.41, "door_tuck": 0.030,
				"ctrl": [
					[-2.18, 0.76, -0.10, 0.82, 0.09, 0.80, 0.28, 0.68, 0.34, 0.02],
					[-1.98, 0.86, -0.12, 0.92, 0.15, 0.90, 0.39, 0.78, 0.44, 0.025],
					[-1.62, 0.89, -0.12, 0.95, 0.18, 0.92, 0.45, 0.80, 0.50, 0.025],
					[-1.31, 0.90, -0.12, 0.96, 0.20, 0.93, 0.48, 0.81, 0.52, 0.02],
					[-0.82, 0.89, -0.12, 0.94, 0.21, 0.91, 0.51, 0.78, 0.55, 0.02],
					[-0.56, 0.88, -0.12, 0.93, 0.22, 0.90, 0.52, 0.73, 0.66, 0.025],
					[-0.18, 0.88, -0.12, 0.93, 0.22, 0.90, 0.53, 0.66, 0.96, 0.04],
					[ 0.46, 0.88, -0.12, 0.93, 0.22, 0.91, 0.54, 0.65, 0.97, 0.04],
					[ 0.90, 0.89, -0.12, 0.94, 0.22, 0.92, 0.54, 0.70, 0.82, 0.03],
					[ 1.26, 0.90, -0.12, 0.96, 0.21, 0.94, 0.53, 0.80, 0.57, 0.02],
					[ 1.78, 0.89, -0.10, 0.95, 0.20, 0.92, 0.51, 0.80, 0.56, 0.02],
					[ 2.16, 0.80, -0.05, 0.86, 0.18, 0.84, 0.45, 0.74, 0.50, 0.015],
				],
			}
		&"fastback_coupe":
			# Sleek GT / Safari coupe with sweeping roofline (A110 / 911 Dakar)
			return {
				"f_axle_z": -1.24, "r_axle_z": 1.24,
				"f_flare": 0.068, "r_flare": 0.095,
				"arch_r": 0.415, "door_tuck": 0.045,
				"ctrl": [
					[-2.10, 0.70, -0.09, 0.78, 0.07, 0.76, 0.22, 0.64, 0.28, 0.025],
					[-1.90, 0.84, -0.11, 0.92, 0.14, 0.88, 0.34, 0.74, 0.39, 0.03],
					[-1.56, 0.89, -0.12, 0.96, 0.19, 0.92, 0.43, 0.77, 0.46, 0.028],
					[-1.24, 0.90, -0.12, 0.97, 0.21, 0.93, 0.46, 0.79, 0.49, 0.025],
					[-0.74, 0.88, -0.12, 0.94, 0.21, 0.90, 0.49, 0.74, 0.54, 0.025],
					[-0.44, 0.88, -0.12, 0.93, 0.22, 0.89, 0.50, 0.68, 0.78, 0.035],
					[ 0.02, 0.88, -0.12, 0.94, 0.22, 0.90, 0.52, 0.64, 0.92, 0.05],
					[ 0.54, 0.89, -0.12, 0.95, 0.22, 0.92, 0.52, 0.65, 0.87, 0.045],
					[ 1.06, 0.91, -0.12, 0.98, 0.22, 0.95, 0.51, 0.70, 0.70, 0.03],
					[ 1.44, 0.92, -0.11, 0.99, 0.21, 0.95, 0.49, 0.75, 0.56, 0.025],
					[ 1.84, 0.86, -0.09, 0.92, 0.19, 0.88, 0.44, 0.72, 0.49, 0.02],
					[ 2.08, 0.76, -0.04, 0.82, 0.17, 0.79, 0.39, 0.66, 0.43, 0.015],
				],
			}
		&"group_b_box":
			# Brutalist widebody short-wheelbase Group B monster (S1 Quattro)
			return {
				"f_axle_z": -1.19, "r_axle_z": 1.19,
				"f_flare": 0.105, "r_flare": 0.112,
				"arch_r": 0.425, "door_tuck": 0.022,
				"ctrl": [
					[-2.04, 0.82, -0.10, 0.90, 0.12, 0.88, 0.32, 0.76, 0.38, 0.02],
					[-1.80, 0.91, -0.12, 0.99, 0.18, 0.96, 0.44, 0.84, 0.49, 0.022],
					[-1.19, 0.94, -0.12, 1.02, 0.21, 0.99, 0.50, 0.86, 0.55, 0.02],
					[-0.72, 0.92, -0.12, 0.98, 0.22, 0.95, 0.53, 0.82, 0.57, 0.02],
					[-0.24, 0.92, -0.12, 0.98, 0.23, 0.95, 0.55, 0.70, 0.99, 0.035],
					[ 0.42, 0.92, -0.12, 0.98, 0.23, 0.95, 0.56, 0.70, 1.00, 0.035],
					[ 0.92, 0.94, -0.12, 1.01, 0.22, 0.98, 0.56, 0.74, 0.92, 0.03],
					[ 1.38, 0.95, -0.12, 1.03, 0.22, 1.00, 0.55, 0.82, 0.62, 0.02],
					[ 1.84, 0.90, -0.09, 0.97, 0.20, 0.94, 0.50, 0.80, 0.56, 0.02],
					[ 2.02, 0.82, -0.05, 0.88, 0.18, 0.85, 0.44, 0.72, 0.49, 0.015],
				],
			}
		&"raid_pickup":
			# Wide-track Baja/Dakar Trophy Raid Pickup
			return {
				"f_axle_z": -1.42, "r_axle_z": 1.42,
				"f_flare": 0.115, "r_flare": 0.115,
				"arch_r": 0.49, "door_tuck": 0.020,
				"ctrl": [
					[-2.28, 0.86, 0.02, 0.95, 0.24, 0.92, 0.50, 0.82, 0.58, 0.025],
					[-1.98, 0.94, -0.04, 1.04, 0.28, 1.00, 0.60, 0.88, 0.68, 0.025],
					[-1.42, 0.96, -0.06, 1.06, 0.31, 1.02, 0.66, 0.90, 0.72, 0.022],
					[-0.76, 0.95, -0.06, 1.04, 0.32, 1.00, 0.68, 0.86, 0.75, 0.02],
					[-0.30, 0.94, -0.06, 1.03, 0.32, 0.99, 0.69, 0.76, 1.24, 0.04],
					[ 0.52, 0.94, -0.06, 1.03, 0.32, 0.99, 0.69, 0.76, 1.25, 0.04],
					[ 0.80, 0.95, -0.06, 1.04, 0.31, 1.00, 0.68, 0.88, 0.76, 0.02],
					[ 1.42, 0.97, -0.06, 1.07, 0.31, 1.03, 0.68, 0.90, 0.74, 0.02],
					[ 1.98, 0.94, -0.04, 1.02, 0.28, 0.99, 0.64, 0.86, 0.70, 0.02],
					[ 2.26, 0.86, 0.04, 0.94, 0.26, 0.90, 0.56, 0.78, 0.62, 0.015],
				],
			}
		&"hyper_rally":
			# Extreme Dakar/Pikes Peak widebody prototype
			return {
				"f_axle_z": -1.33, "r_axle_z": 1.33,
				"f_flare": 0.12, "r_flare": 0.13,
				"arch_r": 0.44, "door_tuck": 0.060,
				"ctrl": [
					[-2.24, 0.74, -0.10, 0.84, 0.05, 0.80, 0.16, 0.64, 0.20, 0.02],
					[-1.96, 0.90, -0.12, 1.00, 0.13, 0.96, 0.30, 0.78, 0.35, 0.03],
					[-1.33, 0.94, -0.12, 1.05, 0.18, 1.01, 0.41, 0.82, 0.45, 0.03],
					[-0.78, 0.90, -0.12, 0.98, 0.19, 0.94, 0.44, 0.72, 0.52, 0.03],
					[-0.22, 0.90, -0.12, 0.98, 0.20, 0.94, 0.46, 0.60, 0.88, 0.055],
					[ 0.42, 0.92, -0.12, 1.01, 0.21, 0.97, 0.48, 0.58, 0.86, 0.05],
					[ 1.02, 0.95, -0.12, 1.06, 0.21, 1.02, 0.50, 0.66, 0.68, 0.035],
					[ 1.44, 0.96, -0.12, 1.07, 0.21, 1.02, 0.49, 0.76, 0.54, 0.025],
					[ 1.94, 0.90, -0.09, 0.99, 0.18, 0.94, 0.44, 0.78, 0.49, 0.02],
					[ 2.20, 0.80, -0.04, 0.88, 0.16, 0.84, 0.38, 0.70, 0.42, 0.015],
				],
			}
		_:
			# Default WRC Rally1 widebody hatchback (Z: front -2.14m -> rear +2.08m)
			return {
				"f_axle_z": FRONT_AXLE_Z, "r_axle_z": REAR_AXLE_Z,
				"f_flare": 0.068, "r_flare": 0.075,
				"arch_r": 0.415, "door_tuck": 0.028,
				"ctrl": [
					[-2.14, 0.72, -0.09, 0.80, 0.08, 0.78, 0.24, 0.64, 0.30, 0.02],
					[-2.00, 0.84, -0.11, 0.92, 0.14, 0.88, 0.36, 0.74, 0.42, 0.03],
					[-1.68, 0.89, -0.12, 0.96, 0.18, 0.93, 0.44, 0.78, 0.49, 0.03],
					[-1.28, 0.90, -0.12, 0.97, 0.20, 0.94, 0.48, 0.80, 0.53, 0.03],
					[-0.86, 0.88, -0.12, 0.94, 0.22, 0.92, 0.52, 0.77, 0.58, 0.02],
					[-0.64, 0.88, -0.12, 0.93, 0.22, 0.91, 0.54, 0.74, 0.66, 0.02],
					[-0.22, 0.88, -0.12, 0.93, 0.23, 0.91, 0.55, 0.66, 0.97, 0.04],
					[ 0.38, 0.88, -0.12, 0.93, 0.23, 0.91, 0.56, 0.65, 1.00, 0.05],
					[ 0.96, 0.89, -0.12, 0.95, 0.23, 0.93, 0.56, 0.66, 0.96, 0.04],
					[ 1.32, 0.91, -0.12, 0.98, 0.22, 0.96, 0.55, 0.71, 0.82, 0.03],
					[ 1.66, 0.91, -0.11, 0.97, 0.21, 0.94, 0.52, 0.74, 0.67, 0.025],
					[ 1.94, 0.87, -0.09, 0.93, 0.19, 0.90, 0.48, 0.75, 0.59, 0.02],
					[ 2.08, 0.78, -0.04, 0.85, 0.18, 0.82, 0.42, 0.69, 0.50, 0.015],
				],
			}


static func build_glass_greenhouse_mesh(body_style: StringName = &"wrc_hatch") -> ArrayMesh:
	var cache_key: String = "glass_greenhouse_%s" % String(body_style)
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key] as ArrayMesh
	var glass_mat: StandardMaterial3D = PbrMaterialFactory.create_automotive_glass_material()

	# Archetype-matched greenhouse coordinates
	var ws_bot_z: float = -0.68
	var ws_bot_y: float = 0.675
	var ws_top_z: float = -0.24
	var ws_top_y: float = 0.995
	var rw_top_z: float = 0.95
	var rw_top_y: float = 1.005
	var rw_bot_z: float = 1.62
	var rw_bot_y: float = 0.72
	var side_y_bot: float = 0.585
	var side_y_top: float = 0.955
	var side_x_bot: float = 0.915
	var side_x_top: float = 0.695
	var side_z_f_bot: float = -0.44
	var side_z_f_top: float = -0.10
	var side_z_r_top: float = 0.78
	var side_z_r_bot: float = 0.86

	match body_style:
		&"wedge_coupe":
			ws_bot_z = -0.78; ws_bot_y = 0.50; ws_top_z = -0.18; ws_top_y = 0.86
			rw_top_z = 0.58; rw_top_y = 0.84; rw_bot_z = 1.24; rw_bot_y = 0.62
			side_y_bot = 0.48; side_y_top = 0.81; side_x_bot = 0.92; side_x_top = 0.67
			side_z_f_bot = -0.46; side_z_f_top = -0.06; side_z_r_top = 0.54; side_z_r_bot = 0.76
		&"sedan_evo":
			ws_bot_z = -0.60; ws_bot_y = 0.66; ws_top_z = -0.20; ws_top_y = 0.98
			rw_top_z = 0.88; rw_top_y = 0.94; rw_bot_z = 1.28; rw_bot_y = 0.60
			side_y_bot = 0.56; side_y_top = 0.94; side_x_bot = 0.90; side_x_top = 0.68
			side_z_f_bot = -0.42; side_z_f_top = -0.10; side_z_r_top = 0.78; side_z_r_bot = 0.96
		&"fastback_coupe":
			ws_bot_z = -0.62; ws_bot_y = 0.62; ws_top_z = -0.12; ws_top_y = 0.94
			rw_top_z = 0.54; rw_top_y = 0.91; rw_bot_z = 1.46; rw_bot_y = 0.58
			side_y_bot = 0.53; side_y_top = 0.89; side_x_bot = 0.90; side_x_top = 0.67
			side_z_f_bot = -0.40; side_z_f_top = 0.02; side_z_r_top = 0.54; side_z_r_bot = 0.92
		&"group_b_box":
			ws_bot_z = -0.66; ws_bot_y = 0.64; ws_top_z = -0.26; ws_top_y = 1.01
			rw_top_z = 0.90; rw_top_y = 0.99; rw_bot_z = 1.42; rw_bot_y = 0.64
			side_y_bot = 0.57; side_y_top = 0.96; side_x_bot = 0.95; side_x_top = 0.72
			side_z_f_bot = -0.48; side_z_f_top = -0.14; side_z_r_top = 0.82; side_z_r_bot = 0.92
		&"raid_pickup":
			ws_bot_z = -0.72; ws_bot_y = 0.76; ws_top_z = -0.32; ws_top_y = 1.26
			rw_top_z = 0.54; rw_top_y = 1.24; rw_bot_z = 0.78; rw_bot_y = 0.78
			side_y_bot = 0.71; side_y_top = 1.21; side_x_bot = 0.99; side_x_top = 0.78
			side_z_f_bot = -0.50; side_z_f_top = -0.20; side_z_r_top = 0.48; side_z_r_bot = 0.68
		&"hyper_rally":
			ws_bot_z = -0.82; ws_bot_y = 0.52; ws_top_z = -0.20; ws_top_y = 0.91
			rw_top_z = 0.46; rw_top_y = 0.89; rw_bot_z = 1.26; rw_bot_y = 0.60
			side_y_bot = 0.48; side_y_top = 0.85; side_x_bot = 0.94; side_x_top = 0.62
			side_z_f_bot = -0.52; side_z_f_top = -0.10; side_z_r_top = 0.42; side_z_r_bot = 0.82

	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Curved wrap-around windshield
	var ws_segs: int = 8
	for i: int in range(ws_segs):
		var t0: float = lerpf(-1.0, 1.0, float(i) / float(ws_segs))
		var t1: float = lerpf(-1.0, 1.0, float(i + 1) / float(ws_segs))
		var curve0: float = (1.0 - t0 * t0) * 0.04
		var curve1: float = (1.0 - t1 * t1) * 0.04
		_add_quad(
			st,
			Vector3(t0 * 0.68, ws_bot_y + curve0 * 0.45, ws_bot_z - curve0),
			Vector3(t1 * 0.68, ws_bot_y + curve1 * 0.45, ws_bot_z - curve1),
			Vector3(t1 * 0.59, ws_top_y + curve1 * 0.55, ws_top_z - curve1 * 0.6),
			Vector3(t0 * 0.59, ws_top_y + curve0 * 0.55, ws_top_z - curve0 * 0.6)
		)

	# Curved rear glass
	for i: int in range(ws_segs):
		var t0: float = lerpf(-1.0, 1.0, float(i) / float(ws_segs))
		var t1: float = lerpf(-1.0, 1.0, float(i + 1) / float(ws_segs))
		var curve0: float = (1.0 - t0 * t0) * 0.032
		var curve1: float = (1.0 - t1 * t1) * 0.032
		_add_quad(
			st,
			Vector3(t0 * 0.54, rw_top_y + curve0 * 0.65, rw_top_z + curve0 * 0.65),
			Vector3(t1 * 0.54, rw_top_y + curve1 * 0.65, rw_top_z + curve1 * 0.65),
			Vector3(t1 * 0.61, rw_bot_y + curve1 * 0.55, rw_bot_z + curve1 * 0.8),
			Vector3(t0 * 0.61, rw_bot_y + curve0 * 0.55, rw_bot_z + curve0 * 0.8)
		)

	# Side greenhouse windows
	_add_quad(
		st,
		Vector3(-side_x_bot, side_y_bot, side_z_f_bot), Vector3(-side_x_top, side_y_top, side_z_f_top),
		Vector3(-side_x_top, side_y_top, side_z_r_top), Vector3(-side_x_bot, side_y_bot + 0.015, side_z_r_bot)
	)
	_add_quad(
		st,
		Vector3(side_x_bot, side_y_bot + 0.015, side_z_r_bot), Vector3(side_x_top, side_y_top, side_z_r_top),
		Vector3(side_x_top, side_y_top, side_z_f_top), Vector3(side_x_bot, side_y_bot, side_z_f_bot)
	)

	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, glass_mat)
	_mesh_cache[cache_key] = mesh
	return mesh


static func build_far_lod_proxy_mesh() -> ArrayMesh:
	var cache_key: String = "far_lod_proxy"
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key] as ArrayMesh
	# S2.1.4 — Single-surface, textured, ground-hugging LOD2 rally car proxy (<= 1 DC, ~288 verts):
	# Vertex COLOR region masks decoded by lod2_car_proxy.gdshader:
	#   body  = Color(1, 0, 0, ao),  glass = Color(0, 0, 0, 1),
	#   trim/tyre/wheel = Color(0, 0, 0, 0.25),
	#   headlights = Color(0, 1, 0, 1), taillights = Color(0, 0, 1, 1).
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var stations: Array[Array] = [
		[-2.08, 0.84, -0.14, 0.42], # Front nose
		[-0.72, 0.94, -0.14, 0.56], # Hood / windshield base
		[-0.14, 0.92, -0.14, 1.02], # Roof front
		[ 1.02, 0.94, -0.14, 0.96], # Roof rear
		[ 2.04, 0.90, -0.10, 0.56], # Rear tail
	]
	var rings: Array[Array] = []
	for s: Array in stations:
		var z: float = float(s[0])
		var w: float = float(s[1])
		var yb: float = float(s[2])
		var yt: float = float(s[3])
		var wt: float = w * (0.76 if yt > 0.7 else 0.90)
		rings.append([
			Vector3(-w, yb, z),
			Vector3( w, yb, z),
			Vector3( wt, yt, z),
			Vector3(-wt, yt, z),
		])

	var c_paint_hi: Color = Color(1.0, 0.0, 0.0, 0.96)
	var c_paint_lo: Color = Color(1.0, 0.0, 0.0, 0.78)
	var c_glass: Color = Color(0.0, 0.0, 0.0, 1.0)
	var c_trim: Color = Color(0.0, 0.0, 0.0, 0.25)
	var c_hl: Color = Color(0.0, 1.0, 0.0, 1.0)
	var c_tl: Color = Color(0.0, 0.0, 1.0, 1.0)

	# Atlas UV bands (kept inset by 0.015 to avoid mipmap bleed across bands)
	var uv_p0: Vector2 = Vector2(0.06, 0.02)
	var uv_p1: Vector2 = Vector2(0.94, 0.02)
	var uv_p2: Vector2 = Vector2(0.94, 0.23)
	var uv_p3: Vector2 = Vector2(0.06, 0.23)
	var uv_g0: Vector2 = Vector2(0.08, 0.27)
	var uv_g1: Vector2 = Vector2(0.92, 0.27)
	var uv_g2: Vector2 = Vector2(0.92, 0.48)
	var uv_g3: Vector2 = Vector2(0.08, 0.48)
	var uv_t0: Vector2 = Vector2(0.04, 0.52)
	var uv_t1: Vector2 = Vector2(0.46, 0.52)
	var uv_t2: Vector2 = Vector2(0.46, 0.73)
	var uv_t3: Vector2 = Vector2(0.04, 0.73)
	var uv_w0: Vector2 = Vector2(0.54, 0.52)
	var uv_w1: Vector2 = Vector2(0.96, 0.52)
	var uv_w2: Vector2 = Vector2(0.96, 0.73)
	var uv_w3: Vector2 = Vector2(0.54, 0.73)
	var uv_h0: Vector2 = Vector2(0.04, 0.77)
	var uv_h1: Vector2 = Vector2(0.46, 0.77)
	var uv_h2: Vector2 = Vector2(0.46, 0.98)
	var uv_h3: Vector2 = Vector2(0.04, 0.98)
	var uv_r0: Vector2 = Vector2(0.54, 0.77)
	var uv_r1: Vector2 = Vector2(0.96, 0.77)
	var uv_r2: Vector2 = Vector2(0.96, 0.98)
	var uv_r3: Vector2 = Vector2(0.54, 0.98)

	# Body shell quads with glass windshield, rear hatch glass & painted sides/roof
	# Compute outward direction per face so winding is guaranteed CW front-facing for cull_back!
	for i: int in range(rings.size() - 1):
		var r0: Array = rings[i]
		var r1: Array = rings[i + 1]
		for j: int in range(4):
			var jn: int = (j + 1) % 4
			var a: Vector3 = r0[j] as Vector3
			var b: Vector3 = r0[jn] as Vector3
			var c: Vector3 = r1[jn] as Vector3
			var d: Vector3 = r1[j] as Vector3
			var out_d: Vector3 = Vector3(0.0, -1.0, 0.0)
			if j == 1:
				out_d = Vector3(1.0, 0.12, 0.0)
			elif j == 2:
				out_d = Vector3(0.0, 1.0, (b.z - c.z) * 0.2)
			elif j == 3:
				out_d = Vector3(-1.0, 0.12, 0.0)
			if j == 0:
				_add_outward_quad(st, a, b, c, d, uv_t0, uv_t1, uv_t2, uv_t3, c_trim, out_d)
			elif j == 2 and (i == 1 or i == 3):
				_add_outward_quad(st, a, b, c, d, uv_g0, uv_g1, uv_g2, uv_g3, c_glass, out_d)
			else:
				_add_outward_quad(st, a, b, c, d, uv_p0, uv_p1, uv_p2, uv_p3, c_paint_hi if j == 2 else c_paint_lo, out_d)

	# Front nose & rear tail painted caps
	var fn: Array = rings[0]
	var rt: Array = rings[rings.size() - 1]
	_add_outward_quad(st, fn[0] as Vector3, fn[1] as Vector3, fn[2] as Vector3, fn[3] as Vector3, uv_p0, uv_p1, uv_p2, uv_p3, c_paint_lo, Vector3(0.0, 0.0, -1.0))
	_add_outward_quad(st, rt[0] as Vector3, rt[1] as Vector3, rt[2] as Vector3, rt[3] as Vector3, uv_p0, uv_p1, uv_p2, uv_p3, c_paint_lo, Vector3(0.0, 0.0, 1.0))

	# Side window decals flush outside upper cabin flanks
	_add_outward_quad(st, Vector3(-0.87, 0.56, -0.58), Vector3(-0.76, 0.92, -0.10), Vector3(-0.76, 0.88, 0.92), Vector3(-0.87, 0.56, 1.05), uv_g0, uv_g1, uv_g2, uv_g3, c_glass, Vector3(-1.0, 0.25, 0.0))
	_add_outward_quad(st, Vector3( 0.87, 0.56, 1.05), Vector3( 0.76, 0.88, 0.92), Vector3( 0.76, 0.92, -0.10), Vector3( 0.87, 0.56, -0.58), uv_g0, uv_g1, uv_g2, uv_g3, c_glass, Vector3( 1.0, 0.25, 0.0))

	# Front dark radiator grille + twin live warm-white headlight strips
	_add_outward_quad(st, Vector3(-0.46, -0.06, -2.095), Vector3(0.46, -0.06, -2.095), Vector3(0.44, 0.20, -2.095), Vector3(-0.44, 0.20, -2.095), uv_t0, uv_t1, uv_t2, uv_t3, c_trim, Vector3(0.0, 0.0, -1.0))
	for sx: float in [-1.0, 1.0]:
		var hx0: float = sx * 0.42
		var hx1: float = sx * 0.76
		var xmin_h: float = minf(hx0, hx1)
		var xmax_h: float = maxf(hx0, hx1)
		_add_outward_quad(st, Vector3(xmin_h, 0.22, -2.095), Vector3(xmax_h, 0.22, -2.095), Vector3(xmax_h, 0.34, -2.095), Vector3(xmin_h, 0.34, -2.095), uv_h0, uv_h1, uv_h2, uv_h3, c_hl, Vector3(0.0, 0.0, -1.0))

	# Rear dark carbon diffuser + twin live crimson HDR taillight bars
	_add_outward_quad(st, Vector3(-0.78, -0.08, 2.055), Vector3(0.78, -0.08, 2.055), Vector3(0.78, 0.14, 2.055), Vector3(-0.78, 0.14, 2.055), uv_t0, uv_t1, uv_t2, uv_t3, c_trim, Vector3(0.0, 0.0, 1.0))
	for sx: float in [-1.0, 1.0]:
		var tx0: float = sx * 0.36
		var tx1: float = sx * 0.80
		var xmin_t: float = minf(tx0, tx1)
		var xmax_t: float = maxf(tx0, tx1)
		_add_outward_quad(st, Vector3(xmin_t, 0.28, 2.055), Vector3(xmax_t, 0.28, 2.055), Vector3(xmax_t, 0.42, 2.055), Vector3(xmin_t, 0.42, 2.055), uv_r0, uv_r1, uv_r2, uv_r3, c_tl, Vector3(0.0, 0.0, 1.0))

	# Elevated rear carbon rally wing (double-sided main blade + 2 endplates + 2 struts)
	_add_outward_quad(st, Vector3(-0.84, 0.96, 1.76), Vector3(0.84, 0.96, 1.76), Vector3(0.84, 0.96, 2.04), Vector3(-0.84, 0.96, 2.04), uv_t0, uv_t1, uv_t2, uv_t3, c_trim, Vector3(0.0, 1.0, 0.0))
	_add_outward_quad(st, Vector3(-0.84, 0.95, 1.76), Vector3(0.84, 0.95, 1.76), Vector3(0.84, 0.95, 2.04), Vector3(-0.84, 0.95, 2.04), uv_t0, uv_t1, uv_t2, uv_t3, c_trim, Vector3(0.0, -1.0, 0.0))
	_add_outward_quad(st, Vector3(-0.84, 0.96, 2.04), Vector3(0.84, 0.96, 2.04), Vector3(0.84, 0.92, 2.04), Vector3(-0.84, 0.92, 2.04), uv_t0, uv_t1, uv_t2, uv_t3, c_trim, Vector3(0.0, 0.0, 1.0))
	_add_outward_quad(st, Vector3(-0.84, 0.72, 1.76), Vector3(-0.84, 0.98, 1.76), Vector3(-0.84, 0.98, 2.06), Vector3(-0.84, 0.72, 2.06), uv_t0, uv_t1, uv_t2, uv_t3, c_trim, Vector3(-1.0, 0.0, 0.0))
	_add_outward_quad(st, Vector3( 0.84, 0.72, 2.06), Vector3( 0.84, 0.98, 2.06), Vector3( 0.84, 0.98, 1.76), Vector3( 0.84, 0.72, 1.76), uv_t0, uv_t1, uv_t2, uv_t3, c_trim, Vector3( 1.0, 0.0, 0.0))
	_add_outward_quad(st, Vector3(-0.42, 0.62, 1.88), Vector3(-0.42, 0.96, 1.88), Vector3(-0.42, 0.96, 1.98), Vector3(-0.42, 0.62, 1.98), uv_t0, uv_t1, uv_t2, uv_t3, c_trim, Vector3(-1.0, 0.0, 0.0))
	_add_outward_quad(st, Vector3( 0.42, 0.62, 1.98), Vector3( 0.42, 0.96, 1.98), Vector3( 0.42, 0.96, 1.88), Vector3( 0.42, 0.62, 1.88), uv_t0, uv_t1, uv_t2, uv_t3, c_trim, Vector3( 1.0, 0.0, 0.0))

	# Ground-hugging 4-wheel blocks reaching road contact plane (y = -0.56 m below body_root)
	var wy_bot: float = -0.56
	var wy_top: float = -0.02
	var w_half_x: float = 0.14
	var w_half_z: float = 0.30
	var w_centers: Array[Vector2] = [
		Vector2(-0.84, -1.28),
		Vector2( 0.84, -1.28),
		Vector2(-0.84,  1.28),
		Vector2( 0.84,  1.28),
	]
	for wc: Vector2 in w_centers:
		var x0: float = wc.x - w_half_x
		var x1: float = wc.x + w_half_x
		var z0: float = wc.y - w_half_z
		var z1: float = wc.y + w_half_z
		# Outer & inner wheel faces (mapped to silver alloy spoke rosette!)
		_add_outward_quad(st, Vector3(x0, wy_bot, z0), Vector3(x0, wy_top, z0), Vector3(x0, wy_top, z1), Vector3(x0, wy_bot, z1), uv_w0, uv_w1, uv_w2, uv_w3, c_trim, Vector3(-1.0, 0.0, 0.0))
		_add_outward_quad(st, Vector3(x1, wy_bot, z1), Vector3(x1, wy_top, z1), Vector3(x1, wy_top, z0), Vector3(x1, wy_bot, z0), uv_w0, uv_w1, uv_w2, uv_w3, c_trim, Vector3( 1.0, 0.0, 0.0))
		# Front & rear tread faces
		_add_outward_quad(st, Vector3(x0, wy_bot, z0), Vector3(x1, wy_bot, z0), Vector3(x1, wy_top, z0), Vector3(x0, wy_top, z0), uv_t0, uv_t1, uv_t2, uv_t3, c_trim, Vector3(0.0, 0.0, -1.0))
		_add_outward_quad(st, Vector3(x1, wy_bot, z1), Vector3(x0, wy_bot, z1), Vector3(x0, wy_top, z1), Vector3(x1, wy_top, z1), uv_t0, uv_t1, uv_t2, uv_t3, c_trim, Vector3(0.0, 0.0,  1.0))

	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	_mesh_cache[cache_key] = mesh
	return mesh


static func _add_outward_quad(
	st: SurfaceTool,
	a: Vector3, b: Vector3, c: Vector3, d: Vector3,
	uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2,
	col: Color,
	outward_dir: Vector3
) -> void:
	# Godot 4 cull_back front-facing winding is CW when viewed from outside:
	# Surface normal computed by generate_normals() is (c - a) x (b - a).
	var n: Vector3 = (c - a).cross(b - a)
	if n.dot(outward_dir) >= 0.0:
		_add_col_uv_quad(st, a, b, c, d, uv0, uv1, uv2, uv3, col)
	else:
		_add_col_uv_quad(st, a, d, c, b, uv0, uv3, uv2, uv1, col)


static func _add_col_uv_quad(
	st: SurfaceTool,
	a: Vector3, b: Vector3, c: Vector3, d: Vector3,
	uv0: Vector2, uv1: Vector2, uv2: Vector2, uv3: Vector2,
	col: Color
) -> void:
	st.set_color(col)
	st.set_uv(uv0)
	st.add_vertex(a)
	st.set_color(col)
	st.set_uv(uv1)
	st.add_vertex(b)
	st.set_color(col)
	st.set_uv(uv2)
	st.add_vertex(c)

	st.set_color(col)
	st.set_uv(uv0)
	st.add_vertex(a)
	st.set_color(col)
	st.set_uv(uv2)
	st.add_vertex(c)
	st.set_color(col)
	st.set_uv(uv3)
	st.add_vertex(d)


static func build_aero_wing_mesh(_carbon_mat: Material = null, _paint_mat: Material = null) -> ArrayMesh:
	var cache_key: String = "aero_wing"
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key] as ArrayMesh
	var mesh: ArrayMesh = ArrayMesh.new()

	# Surface 0: Cambered carbon airfoil main plane + swan-neck pylons
	var st_c: SurfaceTool = SurfaceTool.new()
	st_c.begin(Mesh.PRIMITIVE_TRIANGLES)
	var span_segs: int = 10
	var half_span: float = 0.89
	for i: int in range(span_segs):
		var u0: float = float(i) / float(span_segs)
		var u1: float = float(i + 1) / float(span_segs)
		var x0: float = lerpf(-half_span, half_span, u0)
		var x1: float = lerpf(-half_span, half_span, u1)
		var arch0: float = (1.0 - pow(x0 / half_span, 2.0)) * 0.03
		var arch1: float = (1.0 - pow(x1 / half_span, 2.0)) * 0.03
		# Main airfoil plane (top & bottom faces + LE/TE)
		_add_box_section(st_c, x0, x1, 0.0 + arch0, 0.0 + arch1, 0.04, 0.28, -0.02)

	# Swept swan-neck pylons
	for side: float in [-0.44, 0.44]:
		_add_box_section(st_c, side - 0.02, side + 0.02, -0.19, -0.19, 0.34, 0.16, -0.04)

	st_c.generate_normals()
	st_c.commit(mesh)

	# Surface 1: Painted upper Gurney flap + beveled trapezoidal endplates
	var st_p: SurfaceTool = SurfaceTool.new()
	st_p.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(span_segs):
		var u0: float = float(i) / float(span_segs)
		var u1: float = float(i + 1) / float(span_segs)
		var x0: float = lerpf(-half_span + 0.02, half_span - 0.02, u0)
		var x1: float = lerpf(-half_span + 0.02, half_span - 0.02, u1)
		var arch0: float = (1.0 - pow(x0 / half_span, 2.0)) * 0.03
		var arch1: float = (1.0 - pow(x1 / half_span, 2.0)) * 0.03
		_add_box_section(st_p, x0, x1, 0.075 + arch0, 0.075 + arch1, 0.036, 0.14, 0.10)

	# Sculpted endplates
	for side: float in [-half_span - 0.02, half_span + 0.02]:
		_add_box_section(st_p, side - 0.02, side + 0.02, -0.05, -0.05, 0.34, 0.44, 0.02)

	st_p.generate_normals()
	st_p.commit(mesh)
	_mesh_cache[cache_key] = mesh
	return mesh


static func build_exterior_trim(
	body_root: Node3D,
	paint_mat: Material,
	carbon_mat: Material,
	chrome_mat: Material,
	brake_light_mat: Material,
	reverse_light_mat: Material,
	headlight_mat: Material
) -> void:
	var trim_root: Node3D = Node3D.new()
	trim_root.name = "ExteriorTrim"
	body_root.add_child(trim_root)

	var bezel_mat: StandardMaterial3D = PbrMaterialFactory.create_matte_plastic_material(Color(0.05, 0.052, 0.058))
	var tow_mat: StandardMaterial3D = PbrMaterialFactory.create_anodized_metal_material(Color(0.92, 0.14, 0.08))

	var plate_mat: StandardMaterial3D = StandardMaterial3D.new()
	plate_mat.albedo_color = Color(0.92, 0.92, 0.90)
	plate_mat.roughness = 0.38

	var plate_band_mat: StandardMaterial3D = StandardMaterial3D.new()
	plate_band_mat.albedo_color = Color(0.08, 0.26, 0.72)
	plate_band_mat.roughness = 0.35

	var amber_mat: StandardMaterial3D = StandardMaterial3D.new()
	amber_mat.albedo_color = Color(0.95, 0.56, 0.06)
	amber_mat.emission_enabled = true
	amber_mat.emission = Color(1.0, 0.52, 0.04)
	amber_mat.emission_energy_multiplier = 0.45

	# 1. Rear recessed taillight bezels + full-width smoked trim bar + crisp LED light blades
	_add_trim_box(trim_root, "TailCenterTrimBar", Vector3(1.56, 0.125, 0.045), Vector3(0.0, 0.43, 2.045), bezel_mat)
	for side: float in [-1.0, 1.0]:
		_add_trim_box(trim_root, "TailHousing_%s" % ("L" if side < 0.0 else "R"), Vector3(0.46, 0.135, 0.06), Vector3(side * 0.56, 0.43, 2.052), bezel_mat)
		_add_trim_box(trim_root, "TailLedTop_%s" % ("L" if side < 0.0 else "R"), Vector3(0.40, 0.032, 0.05), Vector3(side * 0.56, 0.468, 2.064), brake_light_mat)
		_add_trim_box(trim_root, "TailLedBot_%s" % ("L" if side < 0.0 else "R"), Vector3(0.36, 0.028, 0.05), Vector3(side * 0.56, 0.398, 2.064), brake_light_mat)
		_add_trim_box(trim_root, "TailAmber_%s" % ("L" if side < 0.0 else "R"), Vector3(0.11, 0.030, 0.05), Vector3(side * 0.43, 0.432, 2.064), amber_mat)
		# Rear bumper aero extractor vents
		_add_trim_box(trim_root, "RearBumperVent_%s" % ("L" if side < 0.0 else "R"), Vector3(0.08, 0.24, 0.06), Vector3(side * 0.78, 0.22, 2.01), bezel_mat)

	# Rear rally plate with recessed frame, blue WRC band & dynamic per-vehicle plate texture
	var plate_tex: Texture2D = create_rally_plate_texture("HRZ-101")
	plate_mat.albedo_texture = plate_tex
	_add_trim_box(trim_root, "RearPlateBezel", Vector3(0.50, 0.13, 0.035), Vector3(0.0, 0.28, 2.065), bezel_mat)
	_add_decal_quad(trim_root, "RearPlate", Vector2(0.45, 0.10), Vector3(0.015, 0.28, 2.088), Vector3.ZERO, plate_mat)
	_add_trim_box(trim_root, "RearPlateBand", Vector3(0.05, 0.10, 0.031), Vector3(-0.20, 0.28, 2.075), plate_band_mat)

	# 2. Rear diffuser with 5 vertical aerodynamic strakes + central FIA rain light + tow hook
	_add_trim_box(trim_root, "DiffuserBase", Vector3(1.52, 0.18, 0.18), Vector3(0.0, -0.01, 2.02), carbon_mat)
	for fin_x: float in [-0.62, -0.31, 0.0, 0.31, 0.62]:
		_add_trim_box(trim_root, "DiffuserFin_%.2f" % fin_x, Vector3(0.025, 0.17, 0.22), Vector3(fin_x, -0.02, 2.05), bezel_mat)
	_add_trim_box(trim_root, "RainStrobeCenter", Vector3(0.09, 0.055, 0.04), Vector3(0.0, 0.04, 2.13), brake_light_mat)
	_add_trim_box(trim_root, "RearTowHook", Vector3(0.08, 0.022, 0.09), Vector3(0.52, 0.06, 2.12), tow_mat)

	# 3. Roof vortex generators (5 shark-fins) & flexible rally whip antenna
	for vx: float in [-0.40, -0.20, 0.0, 0.20, 0.40]:
		_add_trim_box(trim_root, "VortexFin_%.2f" % vx, Vector3(0.024, 0.055, 0.11), Vector3(vx, 1.03, 0.86), carbon_mat)
	var ant: MeshInstance3D = MeshInstance3D.new()
	ant.name = "RoofAntenna"
	var ant_cyl: CylinderMesh = CylinderMesh.new()
	ant_cyl.top_radius = 0.005
	ant_cyl.bottom_radius = 0.009
	ant_cyl.height = 0.38
	ant_cyl.material = bezel_mat
	ant.mesh = ant_cyl
	ant.position = Vector3(0.0, 1.18, 0.72)
	ant.rotation_degrees = Vector3(-18.0, 0.0, 0.0)
	trim_root.add_child(ant)

	# 4. Side quarter-panel aero scoops, door handles & mirror stalks
	for side: float in [-1.0, 1.0]:
		var tag: String = "L" if side < 0.0 else "R"
		_add_trim_box(trim_root, "DoorHandle_%s" % tag, Vector3(0.035, 0.035, 0.15), Vector3(side * 0.94, 0.49, 0.26), bezel_mat)
		_add_trim_box(trim_root, "SideIntakeScoop_%s" % tag, Vector3(0.06, 0.18, 0.28), Vector3(side * 0.98, 0.32, 0.86), bezel_mat)
		_add_trim_box(trim_root, "MirrorStalk_%s" % tag, Vector3(0.11, 0.035, 0.045), Vector3(side * 0.91, 0.59, -0.52), bezel_mat)
		# Front bumper dive-plane canards & recessed fog lamps
		_add_trim_box(trim_root, "FrontCanard_%s" % tag, Vector3(0.10, 0.025, 0.24), Vector3(side * 0.92, 0.12, -1.96), carbon_mat)
		_add_trim_box(trim_root, "HeadlightBezel_%s" % tag, Vector3(0.32, 0.10, 0.05), Vector3(side * 0.52, 0.24, -2.14), bezel_mat)

	# 5. Front intercooler core, hood pins & flush 4-lamp WRC night-rally hood light pod
	_add_trim_box(trim_root, "IntercoolerCore", Vector3(0.96, 0.16, 0.04), Vector3(0.0, 0.12, -2.148), chrome_mat)
	for px: float in [-0.48, 0.48]:
		_add_trim_box(trim_root, "HoodPin_%.2f" % px, Vector3(0.04, 0.015, 0.04), Vector3(px, 0.47, -1.68), chrome_mat)

	_add_trim_box(trim_root, "RallyLightPodHousing", Vector3(1.06, 0.11, 0.24), Vector3(0.0, 0.48, -1.68), carbon_mat)
	for lx: float in [-0.38, -0.13, 0.13, 0.38]:
		var lamp: MeshInstance3D = MeshInstance3D.new()
		lamp.name = "PodLamp_%.2f" % lx
		var l_cyl: CylinderMesh = CylinderMesh.new()
		l_cyl.top_radius = 0.062
		l_cyl.bottom_radius = 0.062
		l_cyl.height = 0.036
		l_cyl.radial_segments = 16
		l_cyl.material = headlight_mat
		lamp.mesh = l_cyl
		lamp.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		lamp.position = Vector3(lx, 0.48, -1.805)
		trim_root.add_child(lamp)

	# Suppress unused parameter warning cleanly via reference
	if paint_mat == null or reverse_light_mat == null:
		return


static func build_underbody_and_arch_liners(
	body_root: Node3D,
	carbon_mat: Material,
	metal_mat: Material,
	mounts: Array[Vector3]
) -> void:
	var mech_root: Node3D = Node3D.new()
	mech_root.name = "UnderbodyAndLiners"
	body_root.add_child(mech_root)

	var skid_mat: StandardMaterial3D = PbrMaterialFactory.create_brushed_metal_material(Color(0.70, 0.72, 0.74), 0.36)
	var liner_mat: StandardMaterial3D = PbrMaterialFactory.create_matte_plastic_material(Color(0.03, 0.032, 0.036))
	liner_mat.roughness = 0.94
	liner_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	# 1. Curved recessed wheel-well arch liners (replaces boxy liners cleanly)
	for i: int in range(4):
		var side_sign: float = -1.0 if (i % 2) == 0 else 1.0
		var arch_mi: MeshInstance3D = MeshInstance3D.new()
		arch_mi.name = "CurvedArchLiner_%d" % i
		arch_mi.mesh = _build_wheel_arch_liner_mesh(0.395, 0.30, liner_mat, side_sign)
		arch_mi.position = Vector3(side_sign * 0.86, 0.01, mounts[i].z)
		mech_root.add_child(arch_mi)

	# 2. Front brushed-aluminum rally sump guard / skid plate (angled up to nose)
	var sump: MeshInstance3D = MeshInstance3D.new()
	sump.name = "FrontSkidPlate"
	var s_box: BoxMesh = BoxMesh.new()
	s_box.size = Vector3(1.12, 0.03, 0.96)
	s_box.material = skid_mat
	sump.mesh = s_box
	sump.position = Vector3(0.0, -0.115, -1.52)
	sump.rotation_degrees = Vector3(8.0, 0.0, 0.0)
	mech_root.add_child(sump)

	# 3. Carbon flat underbody aero pan & central exhaust tunnel
	_add_trim_box(mech_root, "UnderbodyAeroPan", Vector3(1.42, 0.025, 2.35), Vector3(0.0, -0.135, 0.0), carbon_mat)
	_add_trim_box(mech_root, "ExhaustPipeMid", Vector3(0.09, 0.07, 2.85), Vector3(0.0, -0.10, 0.25), metal_mat)
	_add_trim_box(mech_root, "RearDiffHousing", Vector3(0.34, 0.20, 0.28), Vector3(0.0, -0.09, 1.28), metal_mat)
	_add_trim_box(mech_root, "RearSubframe", Vector3(1.18, 0.08, 0.32), Vector3(0.0, -0.07, 1.28), carbon_mat)
	_add_trim_box(mech_root, "FrontSubframe", Vector3(1.18, 0.08, 0.32), Vector3(0.0, -0.07, -1.28), carbon_mat)


static func build_coilover_strut(parent: Node3D, side_sign: float, z_pos: float, metal_mat: Material) -> void:
	var spring_mat: StandardMaterial3D = StandardMaterial3D.new()
	spring_mat.albedo_color = Color(0.95, 0.72, 0.08)
	spring_mat.metallic = 0.25
	spring_mat.roughness = 0.32

	var damper: MeshInstance3D = MeshInstance3D.new()
	damper.name = "CoiloverDamper"
	var d_cyl: CylinderMesh = CylinderMesh.new()
	d_cyl.top_radius = 0.028
	d_cyl.bottom_radius = 0.028
	d_cyl.height = 0.42
	d_cyl.material = metal_mat
	damper.mesh = d_cyl
	damper.position = Vector3(side_sign * 0.64, 0.11, z_pos)
	damper.rotation_degrees = Vector3(0.0, 0.0, side_sign * 10.0)
	parent.add_child(damper)

	# 4 yellow coilover spring rings around damper body
	for r_idx: int in range(4):
		var coil: MeshInstance3D = MeshInstance3D.new()
		coil.name = "CoiloverSpring_%d" % r_idx
		var torus: TorusMesh = TorusMesh.new()
		torus.inner_radius = 0.032
		torus.outer_radius = 0.050
		torus.rings = 10
		torus.ring_segments = 6
		torus.material = spring_mat
		coil.mesh = torus
		coil.position = Vector3(side_sign * 0.64, 0.00 + float(r_idx) * 0.06, z_pos)
		coil.rotation_degrees = Vector3(0.0, 0.0, side_sign * 10.0)
		parent.add_child(coil)


static func _build_wheel_arch_liner_mesh(
	radius: float, depth: float, mat: Material, side_sign: float
) -> ArrayMesh:
	var cache_key: String = "arch_liner_%.3f_%.3f_%d" % [radius, depth, -1 if side_sign < 0.0 else 1]
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key] as ArrayMesh
	var segs: int = 16
	var x_in: float = -side_sign * depth * 0.85
	var x_out: float = side_sign * depth * 0.28
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i: int in range(segs):
		var a0: float = lerpf(0.0, PI, float(i) / float(segs))
		var a1: float = lerpf(0.0, PI, float(i + 1) / float(segs))
		var z0: float = cos(a0) * radius
		var y0: float = sin(a0) * radius
		var z1: float = cos(a1) * radius
		var y1: float = sin(a1) * radius
		_add_quad(
			st,
			Vector3(x_in, y0, z0),
			Vector3(x_out, y0, z0),
			Vector3(x_out, y1, z1),
			Vector3(x_in, y1, z1)
		)
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, mat)
	_mesh_cache[cache_key] = mesh
	return mesh


static func build_panel_seams_and_decals(
	body_root: Node3D,
	metal_mat: Material,
	body_style: StringName = &"wrc_hatch"
) -> void:
	var seam_root: Node3D = Node3D.new()
	seam_root.name = "PanelSeamsAndDecals"
	body_root.add_child(seam_root)

	if body_style != &"wrc_hatch":
		return

	var seam_mat: StandardMaterial3D = StandardMaterial3D.new()
	seam_mat.albedo_color = Color(0.03, 0.015, 0.015)
	seam_mat.roughness = 0.85

	var door_num_mat: StandardMaterial3D = StandardMaterial3D.new()
	door_num_mat.albedo_color = Color(0.96, 0.96, 0.94)
	door_num_mat.albedo_texture = create_race_number_texture("12")
	door_num_mat.roughness = 0.68
	door_num_mat.clearcoat_enabled = false

	var stripe_mat: StandardMaterial3D = StandardMaterial3D.new()
	stripe_mat.albedo_color = Color(0.96, 0.78, 0.12)
	stripe_mat.roughness = 0.24
	stripe_mat.clearcoat_enabled = true
	stripe_mat.clearcoat = 0.75

	var visor_mat: StandardMaterial3D = PbrMaterialFactory.create_matte_plastic_material(Color(0.04, 0.045, 0.055))

	# 1. Door shutline panel seams & quick-release bumper fasteners (both sides)
	for side: float in [-1.0, 1.0]:
		var tag: String = "L" if side < 0.0 else "R"
		_add_trim_box(seam_root, "DoorSeamFront_%s" % tag, Vector3(0.012, 0.44, 0.012), Vector3(side * 0.925, 0.36, -0.60), seam_mat)
		_add_trim_box(seam_root, "DoorSeamRear_%s" % tag, Vector3(0.012, 0.44, 0.012), Vector3(side * 0.935, 0.36, 0.62), seam_mat)
		_add_decal_quad(seam_root, "DoorNumber_%s" % tag, Vector2(0.40, 0.26), Vector3(side * 0.935, 0.30, 0.02), Vector3(0.0, -90.0 if side < 0.0 else 90.0, 0.0), door_num_mat)
		_add_trim_box(seam_root, "DoorStripe_%s" % tag, Vector3(0.012, 0.055, 0.96), Vector3(side * 0.926, 0.13, 0.02), stripe_mat)
		for fz: float in [-1.72, 1.72]:
			_add_trim_box(seam_root, "Fastener_%s_%.1f" % [tag, fz], Vector3(0.016, 0.024, 0.024), Vector3(side * 0.96, 0.38, fz), metal_mat)
		_add_trim_box(seam_root, "WingRivet_%s" % tag, Vector3(0.05, 0.024, 0.024), Vector3(side * 0.91, 1.00, 1.88), metal_mat)

	# 2. Rear hatch panel shutline, emblem badge & yellow rally stripe on rear deck
	_add_trim_box(seam_root, "HatchSeamBottom", Vector3(1.18, 0.010, 0.016), Vector3(0.0, 0.56, 1.98), seam_mat)
	_add_trim_box(seam_root, "RearBadge", Vector3(0.16, 0.036, 0.020), Vector3(0.0, 0.49, 2.056), metal_mat)
	_add_trim_box(seam_root, "RearDeckAccent", Vector3(0.24, 0.012, 0.32), Vector3(0.0, 0.59, 1.84), stripe_mat)

	# 3. Roof competition number plate (uncropped QuadMesh) + windshield top sun-strip visor
	_add_decal_quad(seam_root, "RoofNumberPlate", Vector2(0.42, 0.32), Vector3(0.0, 1.072, 0.46), Vector3(-90.0, 0.0, 0.0), door_num_mat)
	_add_trim_box(seam_root, "WindshieldSunStrip", Vector3(1.22, 0.085, 0.025), Vector3(0.0, 0.955, -0.29), visor_mat)


static func build_archetype_fascia(
	body_root: Node3D,
	body_style: StringName,
	carbon_mat: Material,
	metal_mat: Material,
	brake_mat: Material,
	headlight_mat: Material
) -> void:
	if body_style == &"wrc_hatch":
		return
	var root: Node3D = Node3D.new()
	root.name = "ArchetypeFascia"
	body_root.add_child(root)

	var front_z: float = -2.10
	var rear_z: float = 2.02
	var nose_y: float = 0.08
	var tail_y: float = 0.38
	var half_w: float = 0.84
	var splitter_y: float = -0.11

	match body_style:
		&"wedge_coupe":
			front_z = -2.06; rear_z = 1.98; nose_y = 0.05; tail_y = 0.34; half_w = 0.84; splitter_y = -0.12
		&"sedan_evo":
			front_z = -2.18; rear_z = 2.16; nose_y = 0.14; tail_y = 0.40; half_w = 0.86; splitter_y = -0.11
		&"fastback_coupe":
			front_z = -2.10; rear_z = 2.08; nose_y = 0.12; tail_y = 0.34; half_w = 0.82; splitter_y = -0.11
		&"group_b_box":
			front_z = -2.04; rear_z = 2.02; nose_y = 0.17; tail_y = 0.40; half_w = 0.92; splitter_y = -0.11
		&"raid_pickup":
			front_z = -2.28; rear_z = 2.26; nose_y = 0.30; tail_y = 0.50; half_w = 0.94; splitter_y = 0.03
		&"hyper_rally":
			front_z = -2.24; rear_z = 2.20; nose_y = 0.09; tail_y = 0.34; half_w = 0.90; splitter_y = -0.11

	# Front radiator grille + carbon splitter / bash plate
	_add_trim_box(root, "ArchFrontSplitter", Vector3(half_w * 2.12, 0.05, 0.24), Vector3(0.0, splitter_y, front_z + 0.04), carbon_mat)
	_add_trim_box(root, "ArchFrontGrille", Vector3(half_w * 1.18, 0.17, 0.06), Vector3(0.0, nose_y, front_z + 0.02), carbon_mat)
	# Recessed dark headlight bezels + crisp LED headlamp strips
	for side: float in [-1.0, 1.0]:
		var sx: float = side * (half_w * 0.62)
		_add_trim_box(root, "ArchHLBezel_%d" % int(side), Vector3(0.32, 0.10, 0.055), Vector3(sx, nose_y + 0.14, front_z + 0.05), carbon_mat)
		_add_trim_box(root, "ArchHLLens_%d" % int(side), Vector3(0.26, 0.055, 0.04), Vector3(sx, nose_y + 0.14, front_z + 0.025), headlight_mat)
		# Flush side door handle
		_add_trim_box(root, "ArchHandle_%d" % int(side), Vector3(0.03, 0.03, 0.16), Vector3(side * (half_w + 0.08), tail_y + 0.04, 0.06), carbon_mat)

	# Rear tail-light bar + diffuser + fins + dynamic license plate
	_add_trim_box(root, "ArchTailLightBar", Vector3(half_w * 1.72, 0.065, 0.05), Vector3(0.0, tail_y, rear_z - 0.01), carbon_mat)
	for side: float in [-1.0, 1.0]:
		_add_trim_box(root, "ArchBrakeLamp_%d" % int(side), Vector3(half_w * 0.56, 0.042, 0.04), Vector3(side * half_w * 0.54, tail_y, rear_z + 0.01), brake_mat)
	_add_trim_box(root, "ArchRearDiffuser", Vector3(half_w * 1.76, 0.16, 0.16), Vector3(0.0, splitter_y + 0.08, rear_z - 0.02), carbon_mat)
	for fx: float in [-0.48, -0.16, 0.16, 0.48]:
		_add_trim_box(root, "ArchDiffFin_%.2f" % fx, Vector3(0.022, 0.14, 0.18), Vector3(fx, splitter_y + 0.06, rear_z), carbon_mat)

	var plate_mat: StandardMaterial3D = StandardMaterial3D.new()
	plate_mat.albedo_color = Color(0.95, 0.95, 0.92)
	plate_mat.albedo_texture = create_rally_plate_texture("HRZ-101")
	plate_mat.roughness = 0.55
	_add_decal_quad(root, "ArchRearPlate", Vector2(0.42, 0.11), Vector3(0.0, tail_y - 0.11, rear_z + 0.025), Vector3(0.0, 0.0, 0.0), plate_mat)

	# Crisp racing door number panel matched to flank width
	var door_num_mat: StandardMaterial3D = StandardMaterial3D.new()
	door_num_mat.albedo_color = Color(0.96, 0.96, 0.94)
	door_num_mat.albedo_texture = create_race_number_texture("12")
	door_num_mat.roughness = 0.65
	var door_x: float = half_w + 0.105
	var door_y: float = 0.46 if body_style == &"raid_pickup" else 0.30
	for side: float in [-1.0, 1.0]:
		_add_decal_quad(root, "ArchDoorNum_%d" % int(side), Vector2(0.38, 0.25), Vector3(side * door_x, door_y, 0.02), Vector3(0.0, -90.0 if side < 0.0 else 90.0, 0.0), door_num_mat)

	# Dakar trophy truck rear bed tubular rollbar + roof LED lightbar
	if body_style == &"raid_pickup":
		for side: float in [-0.66, 0.66]:
			_add_trim_box(root, "BedRollBar_%d" % int(side * 10), Vector3(0.06, 0.56, 0.06), Vector3(side, 0.98, 0.92), metal_mat)
		_add_trim_box(root, "BedRollTop", Vector3(1.38, 0.06, 0.06), Vector3(0.0, 1.24, 0.92), metal_mat)
		_add_trim_box(root, "RoofLightBarHousing", Vector3(1.16, 0.07, 0.09), Vector3(0.0, 1.30, -0.26), carbon_mat)
		_add_trim_box(root, "RoofLightBarLED", Vector3(1.06, 0.04, 0.04), Vector3(0.0, 1.30, -0.31), headlight_mat)
	# Iconic mid-engine side intakes on wedge & hyper-rally prototypes
	if body_style == &"wedge_coupe" or body_style == &"hyper_rally":
		for side: float in [-1.0, 1.0]:
			_add_trim_box(root, "SideIntake_%d" % int(side), Vector3(0.06, 0.19, 0.38), Vector3(side * (half_w + 0.10), 0.32, 0.68), carbon_mat)


static func _add_decal_quad(
	parent: Node3D, node_name: String, q_size: Vector2, pos: Vector3, rot_deg: Vector3, mat: Material
) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = node_name
	var q: QuadMesh = QuadMesh.new()
	q.size = q_size
	q.material = mat
	mi.mesh = q
	mi.position = pos
	mi.rotation_degrees = rot_deg
	parent.add_child(mi)


const GLYPH_5X7: Dictionary = {
	"0": ["01110", "10001", "10011", "10101", "11001", "10001", "01110"],
	"1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
	"2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
	"3": ["11110", "00001", "00001", "01110", "00001", "00001", "11110"],
	"4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
	"5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
	"6": ["01110", "10000", "11110", "10001", "10001", "10001", "01110"],
	"7": ["11111", "00001", "00010", "00100", "01000", "01000", "01000"],
	"8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
	"9": ["01110", "10001", "10001", "01111", "00001", "00010", "01100"],
	"A": ["01110", "10001", "10001", "11111", "10001", "10001", "10001"],
	"B": ["11110", "10001", "10001", "11110", "10001", "10001", "11110"],
	"C": ["01110", "10001", "10000", "10000", "10000", "10001", "01110"],
	"D": ["11100", "10010", "10001", "10001", "10001", "10010", "11100"],
	"E": ["11111", "10000", "10000", "11110", "10000", "10000", "11111"],
	"F": ["11111", "10000", "10000", "11110", "10000", "10000", "10000"],
	"G": ["01110", "10001", "10000", "10111", "10001", "10001", "01110"],
	"H": ["10001", "10001", "10001", "11111", "10001", "10001", "10001"],
	"I": ["01110", "00100", "00100", "00100", "00100", "00100", "01110"],
	"J": ["00111", "00010", "00010", "00010", "10010", "10010", "01100"],
	"K": ["10001", "10010", "10100", "11000", "10100", "10010", "10001"],
	"L": ["10000", "10000", "10000", "10000", "10000", "10000", "11111"],
	"M": ["10001", "11011", "10101", "10101", "10001", "10001", "10001"],
	"N": ["10001", "11001", "10101", "10011", "10001", "10001", "10001"],
	"O": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
	"P": ["11110", "10001", "10001", "11110", "10000", "10000", "10000"],
	"Q": ["01110", "10001", "10001", "10001", "10101", "10010", "01101"],
	"R": ["11110", "10001", "10001", "11110", "10100", "10010", "10001"],
	"S": ["01111", "10000", "10000", "01110", "00001", "00001", "11110"],
	"T": ["11111", "00100", "00100", "00100", "00100", "00100", "00100"],
	"U": ["10001", "10001", "10001", "10001", "10001", "10001", "01110"],
	"V": ["10001", "10001", "10001", "10001", "10001", "01010", "00100"],
	"W": ["10001", "10001", "10001", "10101", "10101", "11011", "10001"],
	"X": ["10001", "10001", "01010", "00100", "01010", "10001", "10001"],
	"Y": ["10001", "10001", "01010", "00100", "00100", "00100", "00100"],
	"Z": ["11111", "00001", "00010", "00100", "01000", "10000", "11111"],
	"-": ["00000", "00000", "00000", "11111", "00000", "00000", "00000"],
	" ": ["00000", "00000", "00000", "00000", "00000", "00000", "00000"],
}


static func _draw_bitmap_text(img: Image, text: String, start_x: int, start_y: int, scale_x: int, scale_y: int, spacing: int, col: Color) -> void:
	var cur_x: int = start_x
	var up: String = text.to_upper()
	for idx: int in range(up.length()):
		var ch: String = up.substr(idx, 1)
		var rows: Array = GLYPH_5X7.get(ch, GLYPH_5X7[" "]) as Array
		for r: int in range(rows.size()):
			var row_str: String = str(rows[r])
			for c: int in range(row_str.length()):
				if row_str.substr(c, 1) == "1":
					img.fill_rect(Rect2i(cur_x + c * scale_x, start_y + r * scale_y, scale_x, scale_y), col)
		cur_x += 5 * scale_x + spacing


static func create_rally_plate_texture(plate_text: String = "HRZ-101") -> Texture2D:
	var clean: String = VehicleBuildSpec.sanitize_plate(plate_text)
	var key: String = "__rally_plate_" + clean
	if PbrMaterialFactory._tex_cache.has(key):
		return PbrMaterialFactory._tex_cache[key] as Texture2D
	var img: Image = Image.create(160, 36, false, Image.FORMAT_RGB8)
	img.fill(Color(0.95, 0.95, 0.92))
	# Crisp dark perimeter border + blue regional band on left
	img.fill_rect(Rect2i(0, 0, 160, 2), Color(0.10, 0.11, 0.14))
	img.fill_rect(Rect2i(0, 34, 160, 2), Color(0.10, 0.11, 0.14))
	img.fill_rect(Rect2i(0, 0, 18, 36), Color(0.08, 0.25, 0.72))
	img.fill_rect(Rect2i(158, 0, 2, 36), Color(0.10, 0.11, 0.14))
	var ink: Color = Color(0.07, 0.08, 0.11)
	var char_count: int = clean.length()
	var scale_x: int = 3 if char_count <= 7 else 2
	var scale_y: int = 3
	var spacing: int = 3 if char_count <= 7 else 2
	var total_w: int = char_count * (5 * scale_x) + maxi(0, char_count - 1) * spacing
	var start_x: int = 20 + maxi(0, (136 - total_w) / 2)
	var start_y: int = (36 - 7 * scale_y) / 2
	_draw_bitmap_text(img, clean, start_x, start_y, scale_x, scale_y, spacing, ink)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	PbrMaterialFactory._tex_cache[key] = tex
	return tex


static func create_race_number_texture(race_number: String = "12", accent_color: Color = Color(0.84, 0.12, 0.08)) -> Texture2D:
	var clean_num: String = race_number.strip_edges().substr(0, 2)
	if clean_num.is_empty() or clean_num == "07":
		clean_num = "12"
	var key: String = "__race_number_%s_%s" % [clean_num, accent_color.to_html(false)]
	if PbrMaterialFactory._tex_cache.has(key):
		return PbrMaterialFactory._tex_cache[key] as Texture2D
	var img: Image = Image.create(128, 96, false, Image.FORMAT_RGB8)
	img.fill(Color(0.96, 0.96, 0.94))
	# Top team-accent motorsport header bar & dark outline
	img.fill_rect(Rect2i(0, 0, 128, 18), accent_color)
	img.fill_rect(Rect2i(0, 90, 128, 6), Color(0.08, 0.10, 0.14))
	img.fill_rect(Rect2i(0, 0, 4, 96), Color(0.08, 0.10, 0.14))
	img.fill_rect(Rect2i(124, 0, 4, 96), Color(0.08, 0.10, 0.14))
	var ink: Color = Color(0.06, 0.07, 0.10)
	var scale_x: int = 8
	var scale_y: int = 7
	var spacing: int = 10
	var total_w: int = clean_num.length() * (5 * scale_x) + maxi(0, clean_num.length() - 1) * spacing
	var start_x: int = maxi(8, (128 - total_w) / 2)
	_draw_bitmap_text(img, clean_num, start_x, 28, scale_x, scale_y, spacing, ink)
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	PbrMaterialFactory._tex_cache[key] = tex
	return tex


static func _add_trim_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = node_name
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	box.material = mat
	mi.mesh = box
	mi.position = pos
	parent.add_child(mi)


static func create_treaded_tyre_material() -> StandardMaterial3D:
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = Color(0.18, 0.185, 0.195)
	mat.roughness = 0.88
	mat.metallic = 0.0
	if ResourceLoader.exists(TYRE_ALBEDO_PATH):
		mat.albedo_texture = load(TYRE_ALBEDO_PATH) as Texture2D
		mat.albedo_color = Color(0.58, 0.59, 0.61)
	if ResourceLoader.exists(TYRE_NORMAL_PATH):
		mat.normal_enabled = true
		mat.normal_texture = load(TYRE_NORMAL_PATH) as Texture2D
		mat.normal_scale = 1.45
	mat.uv1_scale = Vector3(3.0, 2.0, 1.0)
	return mat


static func build_rally_wheel_visuals(
	spindle_parent: Node3D,
	knuckle_parent: Node3D,
	wheel_radius: float,
	tyre_mat: Material,
	rim_mat: Material,
	disc_mat: Material,
	caliper_mat: Material,
	is_left: bool
) -> void:
	var tyre_half_w: float = 0.132
	var rim_r: float = wheel_radius * 0.61
	var side_sign: float = -1.0 if is_left else 1.0

	# 1. Profiled radial rally tyre (rounded shoulder bevels, sidewall bulge, bead seat)
	var tyre_mi: MeshInstance3D = MeshInstance3D.new()
	tyre_mi.name = "RadialTyre"
	tyre_mi.mesh = _build_profiled_tyre_mesh(wheel_radius, rim_r, tyre_half_w, tyre_mat)
	spindle_parent.add_child(tyre_mi)

	# 2. Hollow deep-dish alloy rim barrel & stepped outer lip (open face reveals spokes, rotor & caliper)
	var rim_mi: MeshInstance3D = MeshInstance3D.new()
	rim_mi.name = "RimOpenBarrel"
	rim_mi.mesh = _build_hollow_rim_mesh(rim_r, tyre_half_w, rim_mat, side_sign)
	spindle_parent.add_child(rim_mi)

	# 3. 10 sculpted rally spokes (5 twin pairs) radiating from center hub to outer lip
	var spoke_x: float = side_sign * (tyre_half_w - 0.028)
	for s_idx: int in range(10):
		var angle: float = float(s_idx) * (TAU / 10.0) + (0.08 if (s_idx % 2) == 0 else -0.08)
		var spoke: MeshInstance3D = MeshInstance3D.new()
		spoke.name = "RimSpoke_%d" % s_idx
		var sbox: BoxMesh = BoxMesh.new()
		sbox.size = Vector3(0.022, rim_r * 0.88, 0.022)
		sbox.material = rim_mat
		spoke.mesh = sbox
		spoke.position = Vector3(spoke_x, cos(angle) * rim_r * 0.50, sin(angle) * rim_r * 0.50)
		spoke.rotation = Vector3(angle, 0.0, 0.0)
		spindle_parent.add_child(spoke)

	# 4. Center hub boss + 5 steel lug nuts
	var hub_mesh: CylinderMesh = CylinderMesh.new()
	hub_mesh.top_radius = rim_r * 0.28
	hub_mesh.bottom_radius = rim_r * 0.28
	hub_mesh.height = 0.048
	hub_mesh.radial_segments = 16
	hub_mesh.material = rim_mat
	var hub_mi: MeshInstance3D = MeshInstance3D.new()
	hub_mi.name = "RimHub"
	hub_mi.mesh = hub_mesh
	hub_mi.position = Vector3(side_sign * (tyre_half_w - 0.024), 0.0, 0.0)
	hub_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	spindle_parent.add_child(hub_mi)

	var lug_x: float = side_sign * (tyre_half_w + 0.002)
	for l_idx: int in range(5):
		var la: float = float(l_idx) * (TAU / 5.0)
		var lug: MeshInstance3D = MeshInstance3D.new()
		lug.name = "LugNut_%d" % l_idx
		var l_cyl: CylinderMesh = CylinderMesh.new()
		l_cyl.top_radius = 0.011
		l_cyl.bottom_radius = 0.011
		l_cyl.height = 0.018
		l_cyl.radial_segments = 6
		l_cyl.material = disc_mat
		lug.mesh = l_cyl
		lug.position = Vector3(lug_x, cos(la) * rim_r * 0.17, sin(la) * rim_r * 0.17)
		lug.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		spindle_parent.add_child(lug)

	# 5. Two-piece ventilated steel brake disc (dark aluminum rotor hat + steel friction ring)
	var disc_mesh: CylinderMesh = CylinderMesh.new()
	disc_mesh.top_radius = wheel_radius * 0.50
	disc_mesh.bottom_radius = wheel_radius * 0.50
	disc_mesh.height = 0.030
	disc_mesh.radial_segments = 24
	disc_mesh.material = disc_mat
	var disc_mi: MeshInstance3D = MeshInstance3D.new()
	disc_mi.name = "BrakeDisc"
	disc_mi.mesh = disc_mesh
	disc_mi.position = Vector3(-side_sign * 0.03, 0.0, 0.0)
	disc_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	spindle_parent.add_child(disc_mi)

	var hat_mat: StandardMaterial3D = PbrMaterialFactory.create_anodized_metal_material(Color(0.14, 0.15, 0.17))
	var hat_mesh: CylinderMesh = CylinderMesh.new()
	hat_mesh.top_radius = wheel_radius * 0.28
	hat_mesh.bottom_radius = wheel_radius * 0.28
	hat_mesh.height = 0.042
	hat_mesh.radial_segments = 18
	hat_mesh.material = hat_mat
	var hat_mi: MeshInstance3D = MeshInstance3D.new()
	hat_mi.name = "BrakeRotorHat"
	hat_mi.mesh = hat_mesh
	hat_mi.position = Vector3(-side_sign * 0.015, 0.0, 0.0)
	hat_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	spindle_parent.add_child(hat_mi)

	# 6. Non-spinning 6-piston crimson rally brake caliper on steering knuckle
	var cal: MeshInstance3D = MeshInstance3D.new()
	cal.name = "BrakeCaliper"
	var cal_box: BoxMesh = BoxMesh.new()
	cal_box.size = Vector3(0.072, 0.155, 0.095)
	cal_box.material = caliper_mat
	cal.mesh = cal_box
	cal.position = Vector3(-side_sign * 0.02, 0.04, wheel_radius * 0.36)
	knuckle_parent.add_child(cal)


static func _build_hollow_rim_mesh(
	rim_r: float, half_w: float, mat: Material, side_sign: float
) -> ArrayMesh:
	var cache_key: String = "rim_barrel_%.3f_%.3f_%d" % [rim_r, half_w, -1 if side_sign < 0.0 else 1]
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key] as ArrayMesh
	# Revolved open-face stepped alloy barrel (double-sided material so inner dish & lip render cleanly)
	var x_out: float = side_sign * (half_w - 0.008)
	var x_step: float = side_sign * (half_w - 0.042)
	var x_in: float = -side_sign * (half_w * 0.85)
	var ring_prof: Array[Array] = [
		[x_in, rim_r * 0.90],
		[x_step, rim_r * 0.90],
		[x_step, rim_r * 0.98],
		[x_out, rim_r * 1.015],
		[x_out, rim_r * 0.95],
		[x_step, rim_r * 0.86],
	]
	var rim_mat_ds: StandardMaterial3D = mat.duplicate() as StandardMaterial3D
	if rim_mat_ds != null:
		rim_mat_ds.cull_mode = BaseMaterial3D.CULL_DISABLED

	var segs: int = 28
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p_idx: int in range(ring_prof.size() - 1):
		var x0: float = float(ring_prof[p_idx][0])
		var r0: float = float(ring_prof[p_idx][1])
		var x1: float = float(ring_prof[p_idx + 1][0])
		var r1: float = float(ring_prof[p_idx + 1][1])
		for s: int in range(segs):
			var a0: float = float(s) / float(segs) * TAU
			var a1: float = float(s + 1) / float(segs) * TAU
			var p00: Vector3 = Vector3(x0, cos(a0) * r0, sin(a0) * r0)
			var p01: Vector3 = Vector3(x0, cos(a1) * r0, sin(a1) * r0)
			var p10: Vector3 = Vector3(x1, cos(a0) * r1, sin(a0) * r1)
			var p11: Vector3 = Vector3(x1, cos(a1) * r1, sin(a1) * r1)
			_add_tri_uv(st, p00, p10, p01, Vector2(0, 0), Vector2(0, 1), Vector2(1, 0))
			_add_tri_uv(st, p01, p10, p11, Vector2(1, 0), Vector2(0, 1), Vector2(1, 1))
	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, rim_mat_ds if rim_mat_ds != null else mat)
	_mesh_cache[cache_key] = mesh
	return mesh


static func _build_profiled_tyre_mesh(
	outer_r: float, rim_r: float, half_w: float, mat: Material
) -> ArrayMesh:
	var cache_key: String = "tyre_%.3f_%.3f_%.3f" % [outer_r, rim_r, half_w]
	if _mesh_cache.has(cache_key):
		return _mesh_cache[cache_key] as ArrayMesh
	# Cross-section profile [axial_x, radius, v_coord] revolved around X axle
	var profile: Array[Array] = [
		[-half_w * 0.90, rim_r, 0.00],
		[-half_w * 1.06, lerpf(rim_r, outer_r, 0.45), 0.14], # Left sidewall bulge
		[-half_w * 0.96, outer_r * 0.955, 0.28],             # Left shoulder bevel
		[-half_w * 0.78, outer_r, 0.36],                     # Left tread edge
		[ 0.0,           outer_r * 1.008, 0.50],             # Tread crown
		[ half_w * 0.78, outer_r, 0.64],                     # Right tread edge
		[ half_w * 0.96, outer_r * 0.955, 0.72],             # Right shoulder bevel
		[ half_w * 1.06, lerpf(rim_r, outer_r, 0.45), 0.86], # Right sidewall bulge
		[ half_w * 0.90, rim_r, 1.00],
	]
	var segs: int = 32
	var st: SurfaceTool = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	for p_idx: int in range(profile.size() - 1):
		var x0: float = float(profile[p_idx][0])
		var r0: float = float(profile[p_idx][1])
		var v0: float = float(profile[p_idx][2])
		var x1: float = float(profile[p_idx + 1][0])
		var r1: float = float(profile[p_idx + 1][1])
		var v1: float = float(profile[p_idx + 1][2])
		for s: int in range(segs):
			var a0: float = float(s) / float(segs) * TAU
			var a1: float = float(s + 1) / float(segs) * TAU
			var u0: float = float(s) / float(segs)
			var u1: float = float(s + 1) / float(segs)
			var p00: Vector3 = Vector3(x0, cos(a0) * r0, sin(a0) * r0)
			var p01: Vector3 = Vector3(x0, cos(a1) * r0, sin(a1) * r0)
			var p10: Vector3 = Vector3(x1, cos(a0) * r1, sin(a0) * r1)
			var p11: Vector3 = Vector3(x1, cos(a1) * r1, sin(a1) * r1)
			# Outward clockwise winding in Godot (+X axle) so tread & sidewalls face outward
			_add_tri_uv(st, p00, p10, p01, Vector2(u0, v0), Vector2(u0, v1), Vector2(u1, v0))
			_add_tri_uv(st, p01, p10, p11, Vector2(u1, v0), Vector2(u0, v1), Vector2(u1, v1))

	st.generate_normals()
	var mesh: ArrayMesh = st.commit()
	mesh.surface_set_material(0, mat)
	_mesh_cache[cache_key] = mesh
	return mesh


static func _catmull_rom(p0: float, p1: float, p2: float, p3: float, t: float) -> float:
	var t2: float = t * t
	var t3: float = t2 * t
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * t
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3
	)


static func _sample_spline_array(ctrl: Array, u: float) -> Array:
	var n: int = ctrl.size()
	var scaled: float = clampf(u, 0.0, 1.0) * float(n - 1)
	var i1: int = mini(int(floor(scaled)), n - 2)
	var t: float = scaled - float(i1)
	var i0: int = maxi(i1 - 1, 0)
	var i2: int = mini(i1 + 1, n - 1)
	var i3: int = mini(i1 + 2, n - 1)
	var cols: int = ctrl[0].size()
	var out: Array = []
	out.resize(cols)
	for c: int in range(cols):
		out[c] = _catmull_rom(
			float(ctrl[i0][c]), float(ctrl[i1][c]),
			float(ctrl[i2][c]), float(ctrl[i3][c]), t
		)
	return out


static func _add_box_section(
	st: SurfaceTool, x0: float, x1: float, y0: float, y1: float, h: float, d: float, z_off: float
) -> void:
	var hh: float = h * 0.5
	var hd: float = d * 0.5
	var zf: float = z_off - hd
	var zb: float = z_off + hd
	var p000: Vector3 = Vector3(x0, y0 - hh, zf)
	var p001: Vector3 = Vector3(x0, y0 - hh, zb)
	var p010: Vector3 = Vector3(x0, y0 + hh, zf)
	var p011: Vector3 = Vector3(x0, y0 + hh, zb)
	var p100: Vector3 = Vector3(x1, y1 - hh, zf)
	var p101: Vector3 = Vector3(x1, y1 - hh, zb)
	var p110: Vector3 = Vector3(x1, y1 + hh, zf)
	var p111: Vector3 = Vector3(x1, y1 + hh, zb)
	_add_quad(st, p010, p110, p111, p011) # Top
	_add_quad(st, p001, p101, p100, p000) # Bottom
	_add_quad(st, p000, p100, p110, p010) # Front
	_add_quad(st, p101, p001, p011, p111) # Rear
	_add_quad(st, p001, p000, p010, p011) # Left
	_add_quad(st, p100, p101, p111, p110) # Right


static func _add_tri_uv(
	st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3,
	uva: Vector2, uvb: Vector2, uvc: Vector2
) -> void:
	st.set_uv(uva)
	st.add_vertex(a)
	st.set_uv(uvb)
	st.add_vertex(b)
	st.set_uv(uvc)
	st.add_vertex(c)


static func _add_quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	_add_tri_uv(st, a, b, c, Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0))
	_add_tri_uv(st, a, c, d, Vector2(0.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0))


static func _add_cap(st: SurfaceTool, ring: Array, flip: bool) -> void:
	var center: Vector3 = Vector3.ZERO
	for v: Variant in ring:
		center += v as Vector3
	center /= float(ring.size())
	for j: int in range(ring.size()):
		var jn: int = (j + 1) % ring.size()
		var a: Vector3 = ring[j] as Vector3
		var b: Vector3 = ring[jn] as Vector3
		if flip:
			st.add_vertex(center)
			st.add_vertex(a)
			st.add_vertex(b)
		else:
			st.add_vertex(center)
			st.add_vertex(b)
			st.add_vertex(a)
