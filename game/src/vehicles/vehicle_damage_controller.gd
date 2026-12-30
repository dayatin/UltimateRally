class_name VehicleDamageController
extends RefCounted

const MIN_IMPACT_IMPULSE_NS: float = 1800.0
const SEVERE_IMPACT_IMPULSE_NS: float = 16000.0

var state: DamageState = DamageState.new()
var rear_wing_detached: bool = false
var front_splitter_detached: bool = false
var mirror_left_detached: bool = false
var mirror_right_detached: bool = false
var glass_cracked: bool = false
var headlights_broken: bool = false
var total_impacts_taken: int = 0
var debris_spawned_count: int = 0

static var _cracked_glass_tex: ImageTexture = null


func reset_damage() -> void:
	state = DamageState.new()
	rear_wing_detached = false
	front_splitter_detached = false
	mirror_left_detached = false
	mirror_right_detached = false
	glass_cracked = false
	headlights_broken = false
	total_impacts_taken = 0
	debris_spawned_count = 0


func apply_impact(local_hit_pos: Vector3, impulse_ns: float, sensitivity: float = 1.0) -> Dictionary:
	if impulse_ns < MIN_IMPACT_IMPULSE_NS:
		return {"damaged": false, "severity": 0.0, "zone": "none", "detached_parts": []}

	total_impacts_taken += 1
	var detached_now: Array[StringName] = []
	var norm_sev: float = clampf(
		((impulse_ns - MIN_IMPACT_IMPULSE_NS) / (SEVERE_IMPACT_IMPULSE_NS - MIN_IMPACT_IMPULSE_NS)) * sensitivity,
		0.03,
		0.85
	)

	var zone: String = "center"
	if local_hit_pos.z < -0.6:
		zone = "front"
		state.body_front = clampf(state.body_front - norm_sev, 0.0, 1.0)
		state.engine = clampf(state.engine - norm_sev * 0.65, 0.0, 1.0)
		state.headlights = clampf(state.headlights - norm_sev * 0.95, 0.0, 1.0)
		if local_hit_pos.x <= 0.0:
			state.suspension_fl = clampf(state.suspension_fl - norm_sev * 0.55, 0.0, 1.0)
			state.tyre_fl = clampf(state.tyre_fl - norm_sev * 0.50, 0.0, 1.0)
		if local_hit_pos.x >= 0.0:
			state.suspension_fr = clampf(state.suspension_fr - norm_sev * 0.55, 0.0, 1.0)
			state.tyre_fr = clampf(state.tyre_fr - norm_sev * 0.50, 0.0, 1.0)
		if state.body_front < 0.35 and not front_splitter_detached:
			front_splitter_detached = true
			detached_now.append(&"front_splitter")
		if state.headlights < 0.25:
			headlights_broken = true
		if state.body_front < 0.60:
			glass_cracked = true
	elif local_hit_pos.z > 0.6:
		zone = "rear"
		state.body_rear = clampf(state.body_rear - norm_sev, 0.0, 1.0)
		state.transmission = clampf(state.transmission - norm_sev * 0.45, 0.0, 1.0)
		if local_hit_pos.x <= 0.0:
			state.suspension_rl = clampf(state.suspension_rl - norm_sev * 0.50, 0.0, 1.0)
			state.tyre_rl = clampf(state.tyre_rl - norm_sev * 0.45, 0.0, 1.0)
		if local_hit_pos.x >= 0.0:
			state.suspension_rr = clampf(state.suspension_rr - norm_sev * 0.50, 0.0, 1.0)
			state.tyre_rr = clampf(state.tyre_rr - norm_sev * 0.45, 0.0, 1.0)
		if state.body_rear < 0.35 and not rear_wing_detached:
			rear_wing_detached = true
			detached_now.append(&"rear_wing")
	elif local_hit_pos.x < 0.0:
		zone = "left"
		state.body_left = clampf(state.body_left - norm_sev, 0.0, 1.0)
		state.suspension_fl = clampf(state.suspension_fl - norm_sev * 0.45, 0.0, 1.0)
		state.suspension_rl = clampf(state.suspension_rl - norm_sev * 0.45, 0.0, 1.0)
		state.tyre_fl = clampf(state.tyre_fl - norm_sev * 0.35, 0.0, 1.0)
		if state.body_left < 0.45 and not mirror_left_detached:
			mirror_left_detached = true
			detached_now.append(&"mirror_left")
	else:
		zone = "right"
		state.body_right = clampf(state.body_right - norm_sev, 0.0, 1.0)
		state.suspension_fr = clampf(state.suspension_fr - norm_sev * 0.45, 0.0, 1.0)
		state.suspension_rr = clampf(state.suspension_rr - norm_sev * 0.45, 0.0, 1.0)
		state.tyre_fr = clampf(state.tyre_fr - norm_sev * 0.35, 0.0, 1.0)
		if state.body_right < 0.45 and not mirror_right_detached:
			mirror_right_detached = true
			detached_now.append(&"mirror_right")

	if state.overall_integrity() < 0.62:
		glass_cracked = true

	return {
		"damaged": true,
		"severity": norm_sev,
		"zone": zone,
		"rear_wing_detached": rear_wing_detached,
		"front_splitter_detached": front_splitter_detached,
		"glass_cracked": glass_cracked,
		"headlights_broken": headlights_broken,
		"detached_parts": detached_now,
		"overall_integrity": state.overall_integrity(),
	}


static func get_cracked_glass_texture() -> ImageTexture:
	if _cracked_glass_tex != null:
		return _cracked_glass_tex
	var sz: int = 128
	var img: Image = Image.create(sz, sz, true, Image.FORMAT_RGBA8)
	img.fill(Color(0.14, 0.22, 0.30, 0.44))
	var center: Vector2 = Vector2(float(sz) * 0.42, float(sz) * 0.48)
	# Draw radial spiderweb windshield fracture lines & concentric impact rings with crisp bevel
	for ray_i: int in range(13):
		var ang: float = float(ray_i) * (TAU / 13.0) + sin(float(ray_i) * 2.1) * 0.14
		var dir: Vector2 = Vector2(cos(ang), sin(ang))
		for step_i: int in range(56):
			var p: Vector2 = center + dir * float(step_i)
			var px: int = clampi(int(round(p.x)), 0, sz - 1)
			var py: int = clampi(int(round(p.y)), 0, sz - 1)
			img.set_pixel(px, py, Color(0.90, 0.94, 0.98, 0.88))
			if px + 1 < sz:
				img.set_pixel(px + 1, py, Color(0.28, 0.34, 0.42, 0.62))
	for rad: float in [9.0, 20.0, 34.0, 46.0]:
		for seg: int in range(72):
			var a: float = float(seg) / 72.0 * TAU
			var p2: Vector2 = center + Vector2(cos(a), sin(a)) * rad
			var px2: int = clampi(int(round(p2.x)), 0, sz - 1)
			var py2: int = clampi(int(round(p2.y)), 0, sz - 1)
			img.set_pixel(px2, py2, Color(0.84, 0.90, 0.95, 0.78))
	img.generate_mipmaps()
	_cracked_glass_tex = ImageTexture.create_from_image(img)
	return _cracked_glass_tex


func spawn_detached_debris(
	parent: Node3D,
	world_pos: Vector3,
	tint: Color = Color(0.14, 0.15, 0.17),
	ground_y: float = NAN
) -> RigidBody3D:
	if parent == null:
		return null
	var rb: RigidBody3D = RigidBody3D.new()
	rb.name = "DetachedDebris_%d" % debris_spawned_count
	rb.mass = 2.4
	rb.collision_layer = 0
	rb.collision_mask = 1
	var clamped_pos: Vector3 = world_pos
	if not is_nan(ground_y):
		clamped_pos.y = maxf(world_pos.y, ground_y + 0.04)
		rb.set_meta("grounded_y", ground_y)
	rb.position = clamped_pos
	var col: CollisionShape3D = CollisionShape3D.new()
	var bx: BoxShape3D = BoxShape3D.new()
	bx.size = Vector3(0.42, 0.06, 0.24)
	col.shape = bx
	rb.add_child(col)
	var mi: MeshInstance3D = MeshInstance3D.new()
	var bm: BoxMesh = BoxMesh.new()
	bm.size = bx.size
	mi.mesh = bm
	var mat: StandardMaterial3D = PbrMaterialFactory.create_carbon_fiber_material() if tint.r < 0.22 and tint.g < 0.22 else PbrMaterialFactory.create_matte_plastic_material(tint)
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rb.add_child(mi)
	parent.add_child(rb)
	rb.apply_central_impulse(Vector3((randf() - 0.5) * 6.0, 4.5, (randf() - 0.5) * 6.0))
	rb.apply_torque_impulse(Vector3(randf() * 2.5, randf() * 3.5, randf() * 2.0))
	debris_spawned_count += 1
	return rb


## S2.1.5 — Lightweight gl_compatibility titanium impact spark burst (0 custom samplers).
func spawn_impact_sparks(
	parent: Node3D,
	world_pos: Vector3,
	impact_normal: Vector3 = Vector3.UP,
	severity: float = 0.65
) -> CPUParticles3D:
	if parent == null:
		return null
	var pts: CPUParticles3D = CPUParticles3D.new()
	pts.name = "ImpactSparks_%d" % total_impacts_taken
	pts.position = world_pos
	pts.amount = clampi(int(round(lerpf(12.0, 32.0, clampf(severity, 0.0, 1.0)))), 10, 36)
	pts.lifetime = 0.36
	pts.one_shot = true
	pts.explosiveness = 0.92
	pts.direction = impact_normal.normalized() if impact_normal.length_squared() > 0.001 else Vector3.UP
	pts.spread = 58.0
	pts.initial_velocity_min = 4.5
	pts.initial_velocity_max = 12.5
	pts.gravity = Vector3(0.0, -14.0, 0.0)
	var bm: BoxMesh = BoxMesh.new()
	bm.size = Vector3(0.025, 0.025, 0.14)
	var smat: StandardMaterial3D = StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.72, 0.24)
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.56, 0.12)
	smat.emission_energy_multiplier = 3.2
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bm.material = smat
	pts.mesh = bm
	parent.add_child(pts)
	pts.emitting = true
	return pts


func compute_mechanical_modifiers() -> Dictionary:
	var tyre_healths: Array[float] = [state.tyre_fl, state.tyre_fr, state.tyre_rl, state.tyre_rr]
	var susp_healths: Array[float] = [state.suspension_fl, state.suspension_fr, state.suspension_rl, state.suspension_rr]

	var wheel_grip_mults: Array[float] = []
	var susp_stiff_mults: Array[float] = []
	for i: int in range(4):
		var th: float = tyre_healths[i]
		# Sharp grip drop below 0.25 simulates a rally tyre puncture
		var grip_m: float = lerpf(0.38, 1.0, th) if th > 0.25 else lerpf(0.28, 0.45, th / 0.25)
		wheel_grip_mults.append(grip_m)
		susp_stiff_mults.append(lerpf(0.55, 1.0, susp_healths[i]))

	# Asymmetric front suspension damage creates slight steering pull
	var steering_pull: float = clampf((state.suspension_fr - state.suspension_fl) * 0.18, -0.18, 0.18)

	return {
		"engine_power_mult": lerpf(0.45, 1.0, state.engine),
		"shift_delay_mult": lerpf(2.4, 1.0, state.transmission),
		"wheel_grip_mults": wheel_grip_mults,
		"suspension_stiffness_mults": susp_stiff_mults,
		"steering_pull_bias": steering_pull,
		"aero_downforce_mult": 0.42 if rear_wing_detached else 1.0,
	}


func apply_visual_damage(rig: RallyVehicleRig, glb_adapter: GlbVehicleAdapter = null) -> void:
	var integrity: float = state.overall_integrity()
	var dmg_frac: float = 1.0 - integrity
	var lon_crush: float = clampf(((1.0 - state.body_front) + (1.0 - state.body_rear)) * 0.045, 0.0, 0.09)
	var lat_crush: float = clampf(((1.0 - state.body_left) + (1.0 - state.body_right)) * 0.040, 0.0, 0.08)
	var hood_drop: float = clampf((1.0 - state.body_front) * 0.035, 0.0, 0.04)
	var crumple_scale: Vector3 = Vector3(1.0 - lat_crush, 1.0 - hood_drop, 1.0 - lon_crush)
	var tilt_x: float = (state.body_front - state.body_rear) * 0.04
	var tilt_z: float = (state.body_left - state.body_right) * 0.04

	if rig != null:
		if rig.rear_wing != null:
			rig.rear_wing.visible = not rear_wing_detached
		rig.apply_wear_state(rig.get_dirt_wear(), dmg_frac, rig._dirt_tint)
		if rig.body_root != null:
			rig.set_damage_tilt(tilt_x, tilt_z)
			rig.body_root.rotation = Vector3(tilt_x, 0.0, tilt_z)
			rig.body_root.scale = crumple_scale
			# Toggle detachable aero/body parts when damaged beyond thresholds
			var split_n: Node3D = rig.body_root.find_child("FrontSplitter", true, false) as Node3D
			if split_n != null:
				split_n.visible = not front_splitter_detached
			var ml_n: Node3D = rig.body_root.find_child("Mirror_L", true, false) as Node3D
			if ml_n != null:
				ml_n.visible = not mirror_left_detached
			var mr_n: Node3D = rig.body_root.find_child("Mirror_R", true, false) as Node3D
			if mr_n != null:
				mr_n.visible = not mirror_right_detached
			# Cracked safety glass overlay on GreenhouseGlass
			var glass_n: MeshInstance3D = rig.body_root.get_node_or_null("GreenhouseGlass") as MeshInstance3D
			if glass_n != null:
				if glass_cracked:
					var cg_mat: StandardMaterial3D = PbrMaterialFactory.create_automotive_glass_material(0.56)
					cg_mat.albedo_texture = get_cracked_glass_texture()
					cg_mat.albedo_color = Color(0.86, 0.90, 0.94, 0.72)
					glass_n.material_override = cg_mat
				else:
					glass_n.material_override = null
		# Broken headlights kill lens & SpotLight3D beams
		if headlights_broken and rig.headlight_lens_material != null:
			rig.headlight_lens_material.emission_energy_multiplier = 0.0
			for spot: SpotLight3D in rig.headlights:
				spot.light_energy = 0.0

	if glb_adapter != null and glb_adapter.is_loaded():
		glb_adapter.apply_damage_state(
			crumple_scale,
			front_splitter_detached,
			mirror_left_detached,
			mirror_right_detached,
			headlights_broken,
			glass_cracked
		)


func estimate_repair_cost(cost_per_damage_percent: int = 25) -> int:
	var dmg_percent: float = (1.0 - state.overall_integrity()) * 100.0
	var wing_fee: int = 400 if rear_wing_detached else 0
	var split_fee: int = 250 if front_splitter_detached else 0
	var glass_fee: int = 200 if glass_cracked else 0
	return int(round(dmg_percent * float(cost_per_damage_percent))) + wing_fee + split_fee + glass_fee


func repair_all(rig: RallyVehicleRig = null, glb_adapter: GlbVehicleAdapter = null) -> void:
	reset_damage()
	if rig != null:
		rig.reset_wear()
		apply_visual_damage(rig, glb_adapter)
	elif glb_adapter != null:
		apply_visual_damage(null, glb_adapter)
