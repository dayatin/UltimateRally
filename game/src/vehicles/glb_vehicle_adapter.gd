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
	_polish_glb_materials(_model_root)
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
	_is_loaded = false


func update_from_telemetry(telemetry: VehicleTelemetry, config: VehicleConfig, delta: float) -> void:
	if not _is_loaded or telemetry == null or _body_pivot == null:
		return

	var travel_m: float = config.suspension_travel_m if config != null else 0.24
	var fl_comp: float = telemetry.wheel_states[0].compression if telemetry.wheel_states.size() >= 4 else 0.0
	var fr_comp: float = telemetry.wheel_states[1].compression if telemetry.wheel_states.size() >= 4 else 0.0
	var rl_comp: float = telemetry.wheel_states[2].compression if telemetry.wheel_states.size() >= 4 else 0.0
	var rr_comp: float = telemetry.wheel_states[3].compression if telemetry.wheel_states.size() >= 4 else 0.0

	# Drive chassis roll, pitch & vertical heave bounce from actual suspension compression differentials
	var avg_comp: float = (fl_comp + fr_comp + rl_comp + rr_comp) * 0.25
	var heave_m: float = clampf((avg_comp - 0.55) * travel_m * 0.35, -0.08, 0.08)
	var roll_rad: float = clampf(((fl_comp + rl_comp) - (fr_comp + rr_comp)) * 0.055, -0.09, 0.09)
	var pitch_rad: float = clampf(((rl_comp + rr_comp) - (fl_comp + fr_comp)) * 0.045, -0.07, 0.07)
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
		# Centered suspension articulation: droop smoothly when airborne, compress upward under load
		var target_y_off: float = (
			(clampf(wt.compression, 0.0, 1.0) - 0.35) * travel_m * 0.72
			if wt.grounded
			else -travel_m * 0.28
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
				mat.roughness = 0.08
				mat.metallic = 0.55
				mat.metallic_specular = 0.85
				mat.clearcoat_enabled = true
				mat.clearcoat = 0.9
				mat.clearcoat_roughness = 0.06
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
				# Automotive clearcoat body paint response
				mat.albedo_color = PbrMaterialFactory.clamp_pbr_albedo(mat.albedo_color)
				mat.roughness = clampf(mat.roughness, 0.24, 0.38)
				mat.metallic = maxf(mat.metallic, 0.35)
				mat.metallic_specular = 0.65
				mat.clearcoat_enabled = true
				mat.clearcoat = 0.88
				mat.clearcoat_roughness = 0.12
			mi.set_surface_override_material(si, mat)
	for child: Node in node.get_children():
		_polish_glb_materials(child)


var applied_plate_text: String = ""


func apply_build_spec(spec: VehicleBuildSpec) -> void:
	if spec == null:
		return
	applied_build_spec = spec
	applied_plate_text = VehicleBuildSpec.sanitize_plate(spec.plate_text, spec.vehicle_id)
	if not _is_loaded or _model_root == null:
		return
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
				gmat.albedo_color = Color(0.08, 0.12, 0.16, clampf(0.45 + spec.window_tint * 0.65, 0.48, 0.88))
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
				mi.set_surface_override_material(si, pmat)
	for child: Node in node.get_children():
		_apply_spec_to_glb_nodes(child, spec)


func apply_lod_policy(tier: RallyEnums.QualityTier, is_player: bool = true) -> void:
	if _model_root == null:
		return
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
