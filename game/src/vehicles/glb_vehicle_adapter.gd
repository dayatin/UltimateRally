class_name GlbVehicleAdapter
extends Node3D

## Plug-in adapter binding an external CC0/commercial .glb vehicle scene to
## Ultimate Rally's existing VehicleTelemetry / RallyVehicleBody physics without
## altering drivetrain, turbo, TC, or suspension calculations.

const WHEEL_PATTERNS: Dictionary = {
	0: ["wheel_fl", "front_left", "frontleft", "fl_wheel", "wheelfl"],
	1: ["wheel_fr", "front_right", "frontright", "fr_wheel", "wheelfr"],
	2: ["wheel_rl", "rear_left", "rearleft", "back_left", "backleft", "rl_wheel", "wheelrl", "backwheels", "back_wheels", "rearwheels", "rear_wheels"],
	3: ["wheel_rr", "rear_right", "rearright", "back_right", "backright", "rr_wheel", "wheelrr"],
}

var glb_path: String = ""
var _model_root: Node3D = null
var _body_pivot: Node3D = null
var _contact_shadow: MeshInstance3D = null
var _wheel_nodes: Array[Node3D] = [null, null, null, null]
var _wheel_rest_y: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _wheel_spin_rad: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _is_loaded: bool = false
var applied_build_spec: VehicleBuildSpec = null
var _paint_mats: Array[StandardMaterial3D] = []
var _base_paint_colors: Array[Color] = []
var _base_paint_roughness: Array[float] = []
var _taillight_mat: StandardMaterial3D = null
var _headlight_mat: StandardMaterial3D = null
var _caliper_mat: StandardMaterial3D = null
var _dirt_wear: float = 0.0
var _dirt_tint: Color = Color(0.42, 0.34, 0.24)
var _brake_heat: float = 0.0
var _cockpit_handles: Dictionary = {}
var _prev_gear: int = 1
var _shifter_kick_s: float = 0.0


func load_glb_vehicle(res_path: String, scale_factor: float = 1.0, yaw_offset_deg: float = 0.0) -> bool:
	clear_model()
	glb_path = res_path
	if res_path.is_empty() or not ResourceLoader.exists(res_path):
		return false

	var packed: PackedScene = load(res_path) as PackedScene
	if packed == null:
		return false

	_body_pivot = Node3D.new()
	_body_pivot.name = "BodyPivot"
	add_child(_body_pivot)

	var inst: Node = packed.instantiate()
	var root3d: Node3D = inst as Node3D
	if root3d == null:
		inst.queue_free()
		return false

	_model_root = root3d
	_model_root.name = "ExternalGlbModel"
	_model_root.scale = Vector3.ONE * maxf(scale_factor, 0.05)
	_model_root.rotation_degrees = Vector3(0.0, yaw_offset_deg, 0.0)
	_body_pivot.add_child(_model_root)

	_discover_wheels(_model_root)
	_apply_weighted_smooth_normals(_model_root)
	_polish_glb_materials(_model_root)
	_attach_exterior_microdetails(_model_root)
	var b_cp: AABB = compute_model_bounds()
	var sc_cp: float = clampf(b_cp.size.x * _model_root.scale.x / 1.82, 0.78, 1.18)
	_cockpit_handles = CockpitInteriorBuilder.build_cockpit_extras(_body_pivot, 0.0, true, sc_cp, 0.0, 0.12)
	_build_contact_shadow(_model_root)
	_is_loaded = true
	return true


func is_loaded() -> bool:
	return _is_loaded


func get_bound_wheel_count() -> int:
	var count: int = 0
	for w: Node3D in _wheel_nodes:
		if w != null:
			count += 1
	return count


func clear_model() -> void:
	if _contact_shadow != null and is_instance_valid(_contact_shadow):
		_contact_shadow.queue_free()
	_contact_shadow = null
	if _body_pivot != null and is_instance_valid(_body_pivot):
		_body_pivot.queue_free()
	_body_pivot = null
	_model_root = null
	_wheel_nodes = [null, null, null, null]
	_wheel_rest_y = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	_wheel_spin_rad = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	_paint_mats.clear()
	_base_paint_colors.clear()
	_base_paint_roughness.clear()
	_taillight_mat = null
	_headlight_mat = null
	_caliper_mat = null
	_dirt_wear = 0.0
	_brake_heat = 0.0
	_cockpit_handles.clear()
	_prev_gear = 1
	_shifter_kick_s = 0.0
	_is_loaded = false


func update_from_telemetry(telemetry: VehicleTelemetry, config: VehicleConfig, delta: float) -> void:
	if not _is_loaded or telemetry == null or _body_pivot == null:
		return

	var travel_m: float = config.suspension_travel_m if config != null else 0.24
	var fl_comp: float = telemetry.wheel_states[0].compression if telemetry.wheel_states.size() >= 4 else 0.0
	var fr_comp: float = telemetry.wheel_states[1].compression if telemetry.wheel_states.size() >= 4 else 0.0
	var rl_comp: float = telemetry.wheel_states[2].compression if telemetry.wheel_states.size() >= 4 else 0.0
	var rr_comp: float = telemetry.wheel_states[3].compression if telemetry.wheel_states.size() >= 4 else 0.0

	# Drive chassis roll, pitch & clamped vertical heave bounce (fixes Q-Dakar suspension clipping)
	var avg_comp: float = (fl_comp + fr_comp + rl_comp + rr_comp) * 0.25
	var heave_m: float = clampf((avg_comp - 0.55) * travel_m * 0.24, -0.045, 0.045)
	var roll_rad: float = clampf(((fl_comp + rl_comp) - (fr_comp + rr_comp)) * 0.048, -0.075, 0.075)
	var pitch_rad: float = clampf(((rl_comp + rr_comp) - (fl_comp + fr_comp)) * 0.040, -0.06, 0.06)
	var blend: float = clampf(delta * 14.0, 0.0, 1.0)
	_body_pivot.position.y = lerpf(_body_pivot.position.y, heave_m, blend)
	_body_pivot.rotation.z = lerpf(_body_pivot.rotation.z, roll_rad, blend)
	_body_pivot.rotation.x = lerpf(_body_pivot.rotation.x, pitch_rad, blend)

	var grounded_count: int = 0
	for i: int in range(mini(4, telemetry.wheel_states.size())):
		var wt: WheelTelemetry = telemetry.wheel_states[i]
		if wt.grounded:
			grounded_count += 1
		var wn: Node3D = _wheel_nodes[i]
		if wn == null:
			continue
		_wheel_spin_rad[i] = fmod(_wheel_spin_rad[i] + wt.angular_vel_rad_s * delta, TAU)
		# Tucked suspension articulation clamp prevents wheels from clipping fender arches or ground
		var target_y_off: float = (
			clampf((clampf(wt.compression, 0.0, 1.0) - 0.35) * travel_m * 0.52, -0.075, 0.085)
			if wt.grounded
			else clampf(-travel_m * 0.24, -0.085, -0.02)
		)
		var wheel_blend: float = clampf(delta * 20.0, 0.0, 1.0)
		wn.position.y = lerpf(wn.position.y, _wheel_rest_y[i] + target_y_off, wheel_blend)
		var steer_rad: float = wt.steer_angle_rad if i < 2 else 0.0
		wn.rotation = Vector3(-_wheel_spin_rad[i], steer_rad, 0.0)

	# Fade grounded contact shadow naturally when wheels leave the road surface
	if _contact_shadow != null and is_instance_valid(_contact_shadow):
		var sh_mat: StandardMaterial3D = _contact_shadow.material_override as StandardMaterial3D
		if sh_mat != null:
			var target_a: float = lerpf(0.08, 0.42, float(grounded_count) * 0.25)
			sh_mat.albedo_color.a = lerpf(sh_mat.albedo_color.a, target_a, clampf(delta * 10.0, 0.0, 1.0))

	# S5.1.2: Progressive surface-matched dirt/mud/snow wear mask + brake-heat caliper glow & taillights
	if telemetry.speed_mps > 3.0 and grounded_count > 0 and delta > 0.0:
		var dom_surf: RallyEnums.SurfaceType = RallyEnums.SurfaceType.GRAVEL
		var dirt_rate: float = 0.0012
		for wt_d: WheelTelemetry in telemetry.wheel_states:
			if wt_d.grounded:
				dom_surf = wt_d.surface_type
				if wt_d.surface_type == RallyEnums.SurfaceType.MUD:
					dirt_rate = maxf(dirt_rate, 0.012)
				elif wt_d.surface_type == RallyEnums.SurfaceType.SAND or wt_d.surface_type == RallyEnums.SurfaceType.VOLCANIC_ASH:
					dirt_rate = maxf(dirt_rate, 0.009)
				elif wt_d.surface_type == RallyEnums.SurfaceType.SNOW or wt_d.surface_type == RallyEnums.SurfaceType.SLUSH:
					dirt_rate = maxf(dirt_rate, 0.007)
				elif wt_d.surface_type != RallyEnums.SurfaceType.TARMAC and wt_d.surface_type != RallyEnums.SurfaceType.WET_TARMAC:
					dirt_rate = maxf(dirt_rate, 0.005)
		_dirt_wear = clampf(_dirt_wear + delta * dirt_rate, 0.0, 1.0)
		_dirt_tint = _dirt_tint.lerp(PbrMaterialFactory.get_surface_dirt_color(dom_surf), clampf(delta * 0.85, 0.0, 1.0))
		apply_wear_state(_dirt_wear, _dirt_tint)

	var braking_on: bool = telemetry.braking_active
	var target_heat: float = clampf(telemetry.speed_mps / 38.0, 0.0, 1.0) if braking_on else 0.0
	_brake_heat = lerpf(_brake_heat, target_heat, clampf(delta * 3.5, 0.0, 1.0))
	if _taillight_mat != null:
		_taillight_mat.emission_energy_multiplier = 3.2 if braking_on else 0.85
	if _caliper_mat != null:
		_caliper_mat.emission_enabled = _brake_heat > 0.12
		_caliper_mat.emission = Color(1.0, 0.24, 0.04)
		_caliper_mat.emission_energy_multiplier = _brake_heat * 1.4
	# S5.2.1: Drive shared CC0 GLB cockpit digital display, shift LEDs, steering wheel & handbrake
	var cp_st: Dictionary = CockpitInteriorBuilder.update_cockpit_telemetry(_cockpit_handles, telemetry, config, _prev_gear, _shifter_kick_s, delta)
	_prev_gear = int(cp_st["gear"])
	_shifter_kick_s = float(cp_st["kick_s"])
	var g_sw: Node3D = _cockpit_handles.get("steering_wheel") as Node3D
	if g_sw != null and telemetry.wheel_states.size() >= 2:
		var avg_knuckle: float = 0.5 * (telemetry.wheel_states[0].steer_angle_rad + telemetry.wheel_states[1].steer_angle_rad)
		g_sw.rotation.z = lerpf(g_sw.rotation.z, clampf(avg_knuckle * 10.0, -3.5, 3.5), clampf(delta * 16.0, 0.0, 1.0))
	var g_hb: Node3D = _cockpit_handles.get("handbrake_lever") as Node3D
	if g_hb != null:
		g_hb.rotation.x = lerpf(g_hb.rotation.x, 0.55 if braking_on else 0.0, clampf(delta * 18.0, 0.0, 1.0))


func _discover_wheels(node: Node) -> void:
	for child: Node in node.get_children():
		var c3d: Node3D = child as Node3D
		if c3d != null:
			var lname: String = c3d.name.to_lower().replace("-", "_").replace(" ", "_")
			for idx: int in range(4):
				if _wheel_nodes[idx] != null:
					continue
				var patterns: Array = WHEEL_PATTERNS[idx] as Array
				for pat: String in patterns:
					if lname.contains(pat):
						_wheel_nodes[idx] = c3d
						_wheel_rest_y[idx] = c3d.position.y
						break
		_discover_wheels(child)


func compute_model_bounds() -> AABB:
	if _model_root == null:
		return AABB(Vector3(-0.9, 0.0, -2.0), Vector3(1.8, 1.4, 4.0))
	var found: bool = false
	var combined: AABB = AABB()
	var stack: Array[Node] = [_model_root]
	while not stack.is_empty():
		var cur: Node = stack.pop_back()
		var mi: MeshInstance3D = cur as MeshInstance3D
		if mi != null and mi.mesh != null:
			var aabb: AABB = mi.mesh.get_aabb()
			var rel_xf: Transform3D = _model_root.global_transform.affine_inverse() * mi.global_transform if _model_root.is_inside_tree() and mi.is_inside_tree() else mi.transform
			var xformed: AABB = rel_xf * aabb
			combined = xformed if not found else combined.merge(xformed)
			found = true
		for ch: Node in cur.get_children():
			stack.append(ch)
	return combined if found else AABB(Vector3(-0.9, 0.0, -2.0), Vector3(1.8, 1.4, 4.0))


func _build_contact_shadow(root3d: Node3D) -> void:
	if root3d == null:
		return
	var bounds: AABB = compute_model_bounds()
	var sx: float = clampf(bounds.size.x * 1.18, 1.6, 3.2)
	var sz: float = clampf(bounds.size.z * 1.12, 3.2, 6.2)

	var quad: PlaneMesh = PlaneMesh.new()
	quad.size = Vector2(sx, sz)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	mat.albedo_color = Color(0.0, 0.0, 0.0, 0.42)
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var grad: Gradient = Gradient.new()
	grad.colors = PackedColorArray([Color(0.0, 0.0, 0.0, 0.68), Color(0.0, 0.0, 0.0, 0.0)])
	grad.offsets = PackedFloat32Array([0.32, 1.0])
	var gtex: GradientTexture2D = GradientTexture2D.new()
	gtex.gradient = grad
	gtex.fill = GradientTexture2D.FILL_RADIAL
	gtex.fill_from = Vector2(0.5, 0.5)
	gtex.fill_to = Vector2(0.5, 0.0)
	gtex.width = 64
	gtex.height = 64
	mat.albedo_texture = gtex

	_contact_shadow = MeshInstance3D.new()
	_contact_shadow.name = "ContactShadowQuad"
	_contact_shadow.mesh = quad
	_contact_shadow.material_override = mat
	_contact_shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_contact_shadow.position = Vector3(0.0, 0.03, 0.0)
	add_child(_contact_shadow)


func _polish_glb_materials(node: Node) -> void:
	var mi: MeshInstance3D = node as MeshInstance3D
	if mi != null and mi.mesh != null:
		var surf_count: int = mi.mesh.get_surface_count()
		for si: int in range(surf_count):
			var base_mat: Material = mi.get_active_material(si)
			var std: StandardMaterial3D = base_mat as StandardMaterial3D
			if std == null:
				continue
			var mat: StandardMaterial3D = std.duplicate() as StandardMaterial3D
			var mname: String = mat.resource_name.to_lower()
			var nname: String = mi.name.to_lower()
			if mname.contains("glass") or mname.contains("window") or mname.contains("windshield"):
				# S5.1.2: Transparent tinted safety glass (fixes opaque pitch-black windshields)
				mat.albedo_color = Color(0.14, 0.22, 0.30, 0.46)
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
				mat.roughness = 0.05
				mat.metallic = 0.28
				mat.metallic_specular = 0.94
				mat.clearcoat_enabled = true
				mat.clearcoat = 0.96
				mat.clearcoat_roughness = 0.03
			elif mname.contains("tire") or mname.contains("tyre") or mname.contains("rubber") or nname.contains("wheel") and (mname.contains("black") or mname.contains("dark")):
				mat.roughness = 0.88
				mat.metallic = 0.0
				mat.metallic_specular = 0.25
				mat.clearcoat_enabled = false
			elif mname.contains("chrome") or mname.contains("rim") or mname.contains("metal") or mname.contains("exhaust") or mname.contains("steel"):
				mat.roughness = 0.22
				mat.metallic = 0.88
				mat.metallic_specular = 0.80
			elif mname.contains("light") or mname.contains("lamp") or mname.contains("head") or mname.contains("tail"):
				mat.roughness = 0.14
				mat.clearcoat_enabled = true
				mat.clearcoat = 0.75
			elif mname.contains("plastic") or mname.contains("trim") or mname.contains("bumper") or mname.contains("grill"):
				mat.roughness = 0.62
				mat.metallic = 0.10
			else:
				# Automotive clearcoat body paint response + panel-gap normal map (S5.1.1)
				mat.albedo_color = PbrMaterialFactory.clamp_pbr_albedo(mat.albedo_color)
				mat.roughness = clampf(mat.roughness, 0.24, 0.38)
				mat.metallic = maxf(mat.metallic, 0.35)
				mat.metallic_specular = 0.65
				mat.clearcoat_enabled = true
				mat.clearcoat = 0.88
				mat.clearcoat_roughness = 0.12
				mat.normal_enabled = true
				mat.normal_texture = PbrMaterialFactory.get_panel_gap_normal_map()
				mat.normal_scale = 0.26
				mat.uv1_triplanar = true
				mat.uv1_scale = Vector3(0.55, 0.55, 0.55)
				_paint_mats.append(mat)
				_base_paint_colors.append(mat.albedo_color)
				_base_paint_roughness.append(mat.roughness)
			mi.set_surface_override_material(si, mat)
	for child: Node in node.get_children():
		_polish_glb_materials(child)


## Computes area-weighted crease-aware smooth normals across CC0 GLB body meshes (52 deg crease cap)
## eliminating faceted flat-shaded triangles while preserving crisp bumper/arch edges (S5.1.1).
static func _apply_weighted_smooth_normals(node: Node) -> void:
	var mi: MeshInstance3D = node as MeshInstance3D
	if mi != null and mi.mesh != null and not mi.name.to_lower().contains("wheel"):
		var src_mesh: Mesh = mi.mesh
		var surf_cnt: int = src_mesh.get_surface_count()
		if surf_cnt > 0:
			var new_mesh: ArrayMesh = ArrayMesh.new()
			var cos_crease: float = cos(deg_to_rad(52.0))
			for si: int in range(surf_cnt):
				var arr: Array = src_mesh.surface_get_arrays(si)
				if arr.is_empty():
					continue
				var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX] as PackedVector3Array
				if verts.is_empty():
					continue
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX] as PackedInt32Array
				var norms: PackedVector3Array = arr[Mesh.ARRAY_NORMAL] as PackedVector3Array
				if norms.size() != verts.size():
					norms.resize(verts.size())
				var face_accum: Dictionary = {} # Vector3i quantized pos -> Array[Vector3]
				var tri_count: int = (idx.size() / 3) if not idx.is_empty() else (verts.size() / 3)
				var tri_norms: PackedVector3Array = PackedVector3Array()
				tri_norms.resize(tri_count)
				for ti: int in range(tri_count):
					var i0: int = idx[ti * 3] if not idx.is_empty() else ti * 3
					var i1: int = idx[ti * 3 + 1] if not idx.is_empty() else ti * 3 + 1
					var i2: int = idx[ti * 3 + 2] if not idx.is_empty() else ti * 3 + 2
					var fn: Vector3 = (verts[i1] - verts[i0]).cross(verts[i2] - verts[i0]) # area-weighted!
					tri_norms[ti] = fn
					for vi: int in [i0, i1, i2]:
						var p: Vector3 = verts[vi]
						var key: Vector3i = Vector3i(int(round(p.x * 1000.0)), int(round(p.y * 1000.0)), int(round(p.z * 1000.0)))
						if not face_accum.has(key):
							face_accum[key] = []
						(face_accum[key] as Array).append(fn)
				for ti: int in range(tri_count):
					var fn_t: Vector3 = tri_norms[ti]
					var fn_dir: Vector3 = fn_t.normalized() if fn_t.length_squared() > 1e-8 else Vector3.UP
					for k: int in range(3):
						var vi: int = idx[ti * 3 + k] if not idx.is_empty() else ti * 3 + k
						var p: Vector3 = verts[vi]
						var key: Vector3i = Vector3i(int(round(p.x * 1000.0)), int(round(p.y * 1000.0)), int(round(p.z * 1000.0)))
						var acc: Vector3 = Vector3.ZERO
						for cand_v: Variant in (face_accum[key] as Array):
							var cand: Vector3 = cand_v as Vector3
							if cand.length_squared() > 1e-8 and fn_dir.dot(cand.normalized()) >= cos_crease:
								acc += cand
						norms[vi] = acc.normalized() if acc.length_squared() > 1e-8 else fn_dir
				arr[Mesh.ARRAY_NORMAL] = norms
				new_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
				var s_mat: Material = src_mesh.surface_get_material(si)
				if s_mat != null:
					new_mesh.surface_set_material(si, s_mat)
			mi.mesh = new_mesh
	for child: Node in node.get_children():
		_apply_weighted_smooth_normals(child)


## Attaches crisp motorsport exterior microdetails scaled to each CC0 GLB's actual AABB (S5.1.1):
## splitter, radiator grille, mirrors, door handles, wipers, tow hooks, mudflaps & twin exhaust tips.
func _attach_exterior_microdetails(root3d: Node3D) -> void:
	if root3d == null or _body_pivot == null:
		return
	var b: AABB = compute_model_bounds()
	var sc: float = maxf(root3d.scale.x, 0.25)
	var hw: float = clampf(b.size.x * sc * 0.5, 0.72, 1.15)
	var hl: float = clampf(b.size.z * sc * 0.5, 1.70, 2.45)
	var top_y: float = clampf(b.size.y * sc, 1.15, 2.10)
	var belt_y: float = clampf(top_y * 0.56, 0.56, 1.05)

	var det: Node3D = Node3D.new()
	det.name = "ExteriorMicrodetails"
	_body_pivot.add_child(det)

	var trim_mat: StandardMaterial3D = PbrMaterialFactory.create_matte_plastic_material(Color(0.11, 0.12, 0.14))
	var chrome_mat: StandardMaterial3D = PbrMaterialFactory.create_brushed_metal_material(Color(0.84, 0.86, 0.88), 0.18)
	var tow_mat: StandardMaterial3D = PbrMaterialFactory.create_anodized_metal_material(Color(0.88, 0.12, 0.08))

	_add_detail_box(det, "FrontSplitter", Vector3(hw * 1.94, 0.045, 0.24), Vector3(0.0, 0.18, -hl - 0.02), trim_mat)
	_add_detail_box(det, "FrontGrille", Vector3(hw * 1.12, 0.20, 0.05), Vector3(0.0, 0.42, -hl + 0.04), trim_mat)
	_add_detail_box(det, "FrontTowHook", Vector3(0.08, 0.025, 0.09), Vector3(-hw * 0.42, 0.26, -hl - 0.04), tow_mat)
	_add_detail_box(det, "RearTowHook", Vector3(0.08, 0.025, 0.09), Vector3(hw * 0.42, 0.28, hl + 0.04), tow_mat)
	_add_detail_box(det, "Wiper_L", Vector3(0.42, 0.02, 0.025), Vector3(-0.22, belt_y + 0.18, -hl * 0.36), trim_mat)
	_add_detail_box(det, "Wiper_R", Vector3(0.42, 0.02, 0.025), Vector3(0.24, belt_y + 0.18, -hl * 0.36), trim_mat)
	for side: float in [-1.0, 1.0]:
		var tag: String = "L" if side < 0.0 else "R"
		_add_detail_box(det, "Mirror_%s" % tag, Vector3(0.16, 0.085, 0.11), Vector3(side * (hw + 0.07), belt_y + 0.12, -hl * 0.28), trim_mat)
		_add_detail_box(det, "DoorHandle_%s" % tag, Vector3(0.035, 0.035, 0.15), Vector3(side * (hw + 0.01), belt_y - 0.04, hl * 0.06), chrome_mat)
		_add_detail_box(det, "ExhaustTip_%s" % tag, Vector3(0.09, 0.09, 0.16), Vector3(side * 0.36, 0.24, hl + 0.02), chrome_mat)
	for wi: int in range(4):
		var ws: float = -1.0 if (wi % 2 == 0) else 1.0
		var wz: float = (-hl * 0.56 + 0.34) if wi < 2 else (hl * 0.56 + 0.34)
		_add_detail_box(det, "Mudflap_%d" % wi, Vector3(0.26, 0.22, 0.024), Vector3(ws * (hw - 0.06), 0.24, wz), tow_mat)

	# S5.1.2: 3D recessed headlight housings + LED projector lenses & multi-segment emissive taillights
	_headlight_mat = StandardMaterial3D.new()
	_headlight_mat.albedo_color = Color(0.92, 0.95, 0.98)
	_headlight_mat.emission_enabled = true
	_headlight_mat.emission = Color(1.0, 0.96, 0.86)
	_headlight_mat.emission_energy_multiplier = 1.4

	_taillight_mat = StandardMaterial3D.new()
	_taillight_mat.albedo_color = Color(0.76, 0.06, 0.06)
	_taillight_mat.emission_enabled = true
	_taillight_mat.emission = Color(1.0, 0.09, 0.05)
	_taillight_mat.emission_energy_multiplier = 0.85

	_caliper_mat = PbrMaterialFactory.create_anodized_metal_material(Color(0.86, 0.14, 0.08))
	var rotor_mat: StandardMaterial3D = PbrMaterialFactory.create_brushed_metal_material(Color(0.56, 0.58, 0.62), 0.34)

	for side_l: float in [-1.0, 1.0]:
		var ltag: String = "L" if side_l < 0.0 else "R"
		_add_detail_box(det, "HeadlightHousing_%s" % ltag, Vector3(0.32, 0.14, 0.08), Vector3(side_l * hw * 0.62, 0.48, -hl + 0.05), trim_mat)
		_add_detail_box(det, "HeadlightProjector_%s" % ltag, Vector3(0.24, 0.085, 0.05), Vector3(side_l * hw * 0.62, 0.48, -hl + 0.02), _headlight_mat)
		_add_detail_box(det, "TaillightOuter_%s" % ltag, Vector3(0.26, 0.09, 0.05), Vector3(side_l * hw * 0.66, 0.52, hl + 0.02), _taillight_mat)
		_add_detail_box(det, "TaillightInner_%s" % ltag, Vector3(0.20, 0.075, 0.05), Vector3(side_l * hw * 0.36, 0.52, hl + 0.02), _taillight_mat)
	_add_detail_box(det, "TaillightCenterBar", Vector3(hw * 0.52, 0.042, 0.045), Vector3(0.0, 0.52, hl + 0.02), _taillight_mat)

	# Visible brake rotors + glowing painted calipers tucked inside each wheel arch
	for wi2: int in range(4):
		var ws2: float = -1.0 if (wi2 % 2 == 0) else 1.0
		var wz2: float = -hl * 0.56 if wi2 < 2 else hl * 0.56
		_add_detail_box(det, "BrakeRotor_%d" % wi2, Vector3(0.04, 0.32, 0.32), Vector3(ws2 * (hw - 0.14), 0.34, wz2), rotor_mat)
		_add_detail_box(det, "BrakeCaliper_%d" % wi2, Vector3(0.08, 0.14, 0.10), Vector3(ws2 * (hw - 0.12), 0.36, wz2 - 0.10), _caliper_mat)


func apply_wear_state(dirt_amount: float, tint_color: Color) -> void:
	var d: float = clampf(dirt_amount, 0.0, 1.0)
	for i: int in range(_paint_mats.size()):
		var pm: StandardMaterial3D = _paint_mats[i]
		if pm == null:
			continue
		var base_c: Color = _base_paint_colors[i]
		var base_r: float = _base_paint_roughness[i]
		pm.albedo_color = base_c.lerp(tint_color, d * 0.62)
		pm.roughness = lerpf(base_r, 0.88, d * 0.78)
		pm.clearcoat = lerpf(0.88, 0.12, d * 0.85)


func apply_damage_state(
	crumple_scale: Vector3,
	splitter_off: bool,
	mirror_l_off: bool,
	mirror_r_off: bool,
	lights_broken: bool,
	glass_cracked: bool
) -> void:
	if _body_pivot == null:
		return
	_body_pivot.scale = crumple_scale
	var det: Node3D = _body_pivot.get_node_or_null("ExteriorMicrodetails") as Node3D
	if det != null:
		var sp: Node3D = det.get_node_or_null("FrontSplitter") as Node3D
		if sp != null:
			sp.visible = not splitter_off
		var ml: Node3D = det.get_node_or_null("Mirror_L") as Node3D
		if ml != null:
			ml.visible = not mirror_l_off
		var mr: Node3D = det.get_node_or_null("Mirror_R") as Node3D
		if mr != null:
			mr.visible = not mirror_r_off
	if _headlight_mat != null:
		_headlight_mat.emission_energy_multiplier = 0.0 if lights_broken else 1.4
	if _model_root != null:
		_set_glb_glass_cracked(_model_root, glass_cracked)


static func _set_glb_glass_cracked(node: Node, cracked: bool) -> void:
	var mi: MeshInstance3D = node as MeshInstance3D
	if mi != null and mi.mesh != null:
		for si: int in range(mi.mesh.get_surface_count()):
			var std: StandardMaterial3D = mi.get_active_material(si) as StandardMaterial3D
			if std == null:
				continue
			var mname: String = std.resource_name.to_lower()
			if mname.contains("glass") or mname.contains("window") or mname.contains("windshield"):
				if cracked:
					std.albedo_texture = VehicleDamageController.get_cracked_glass_texture()
					std.albedo_color = Color(0.86, 0.90, 0.94, 0.72)
				else:
					std.albedo_texture = null
					std.albedo_color = Color(0.14, 0.22, 0.30, 0.46)
	for ch: Node in node.get_children():
		_set_glb_glass_cracked(ch, cracked)


static func _add_detail_box(parent: Node3D, node_name: String, sz: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = node_name
	var bm: BoxMesh = BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


var applied_plate_text: String = ""


func apply_build_spec(spec: VehicleBuildSpec) -> void:
	if spec == null:
		return
	applied_build_spec = spec
	applied_plate_text = VehicleBuildSpec.sanitize_plate(spec.plate_text, spec.vehicle_id)
	if not _is_loaded or _model_root == null:
		return
	if _caliper_mat != null:
		_caliper_mat.albedo_color = PbrMaterialFactory.clamp_pbr_albedo(spec.get_caliper_color())
	_paint_mats.clear()
	_base_paint_colors.clear()
	_base_paint_roughness.clear()
	_apply_spec_to_glb_nodes(_model_root, spec)


func _apply_spec_to_glb_nodes(node: Node, spec: VehicleBuildSpec) -> void:
	var mi: MeshInstance3D = node as MeshInstance3D
	if mi != null and mi.mesh != null:
		var surf_count: int = mi.mesh.get_surface_count()
		for si: int in range(surf_count):
			var base_mat: Material = mi.get_active_material(si)
			var std: StandardMaterial3D = base_mat as StandardMaterial3D
			if std == null:
				continue
			var mname: String = std.resource_name.to_lower()
			var nname: String = mi.name.to_lower()
			if mname.contains("tire") or mname.contains("tyre") or mname.contains("rubber") or (nname.contains("wheel") and (mname.contains("black") or mname.contains("dark"))):
				continue
			elif mname.contains("light") or mname.contains("lamp") or mname.contains("head") or mname.contains("tail"):
				continue
			elif mname.contains("plastic") or mname.contains("trim") or mname.contains("bumper") or mname.contains("grill"):
				continue
			elif mname.contains("glass") or mname.contains("window") or mname.contains("windshield"):
				var gmat: StandardMaterial3D = std.duplicate() as StandardMaterial3D
				gmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				gmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
				gmat.albedo_color = Color(0.14, 0.22, 0.30, clampf(0.32 + spec.window_tint * 0.48, 0.30, 0.72))
				mi.set_surface_override_material(si, gmat)
			elif mname.contains("chrome") or mname.contains("rim") or mname.contains("metal") or mname.contains("steel"):
				var rmat: StandardMaterial3D = std.duplicate() as StandardMaterial3D
				rmat.albedo_color = PbrMaterialFactory.clamp_pbr_albedo(spec.get_rim_color())
				mi.set_surface_override_material(si, rmat)
			else:
				var pmat: StandardMaterial3D = std.duplicate() as StandardMaterial3D
				pmat.albedo_color = PbrMaterialFactory.clamp_pbr_albedo(spec.get_paint_color())
				pmat.metallic = spec.get_paint_metallic()
				pmat.roughness = spec.get_paint_roughness()
				_paint_mats.append(pmat)
				_base_paint_colors.append(pmat.albedo_color)
				_base_paint_roughness.append(pmat.roughness)
				mi.set_surface_override_material(si, pmat)
	for child: Node in node.get_children():
		_apply_spec_to_glb_nodes(child, spec)


func apply_lod_policy(tier: RallyEnums.QualityTier, is_player: bool = true) -> void:
	if _model_root == null:
		return
	var cp_root: Node3D = _cockpit_handles.get("root") as Node3D
	if cp_root != null:
		cp_root.visible = is_player
	var det_root: Node3D = _body_pivot.get_node_or_null("ExteriorMicrodetails") as Node3D if _body_pivot != null else null
	if det_root != null:
		det_root.visible = is_player or tier != RallyEnums.QualityTier.LOW
	var vis_end: float = 0.0 if is_player else 260.0
	if not is_player:
		match tier:
			RallyEnums.QualityTier.LOW:
				vis_end = 140.0
			RallyEnums.QualityTier.MEDIUM:
				vis_end = 190.0
			RallyEnums.QualityTier.HIGH:
				vis_end = 260.0
			RallyEnums.QualityTier.ULTRA:
				vis_end = 340.0
	var cast_sh: GeometryInstance3D.ShadowCastingSetting = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if not is_player and tier == RallyEnums.QualityTier.LOW:
		cast_sh = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_apply_lod_recursive(_model_root, vis_end, cast_sh)


func _apply_lod_recursive(node: Node, vis_end: float, cast_sh: GeometryInstance3D.ShadowCastingSetting) -> void:
	var g: GeometryInstance3D = node as GeometryInstance3D
	if g != null:
		g.visibility_range_end = vis_end
		g.visibility_range_end_margin = 18.0 if vis_end > 0.0 else 0.0
		g.cast_shadow = cast_sh
	for ch: Node in node.get_children():
		_apply_lod_recursive(ch, vis_end, cast_sh)
