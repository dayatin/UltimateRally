class_name ServiceBayShowroomBuilder
extends RefCounted

## S5.3.2 — Shared gl_compatibility lit motorsport service bay showroom.
## Replaces the dark studio void on both Garage & Main Menu turntables with an
## epoxy-floored rally workshop featuring overhead LED softboxes, steel columns,
## clerestory skylight band, tool cabinet, spare tyre rack, diagnostic cart, and
## ReflectionProbe interior reflections (calibrated to <= 5% white-clip).

const FLOOR_Y: float = -0.17


static func build_showroom(
	parent: Node3D,
	ring_color: Color = Color(0.96, 0.44, 0.12),
	turntable_yaw_deg: float = 152.0
) -> Node3D:
	var bay: Node3D = Node3D.new()
	bay.name = "MotorsportServiceBay"
	parent.add_child(bay)

	# Calibrated ACES interior daylight-assisted service bay environment
	var env: Environment = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.14, 0.17, 0.22)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.50, 0.56, 0.64)
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.98
	env.tonemap_white = 6.5
	env.glow_enabled = true
	env.glow_intensity = 0.14
	env.glow_bloom = 0.0
	var w_env: WorldEnvironment = WorldEnvironment.new()
	w_env.name = "BayEnvironment"
	w_env.environment = env
	bay.add_child(w_env)

	# 3-point softbox lighting: warm-neutral overhead key, cool skylight fill, subtle accent rim
	var key_light: DirectionalLight3D = DirectionalLight3D.new()
	key_light.name = "BayKeyLight"
	key_light.rotation_degrees = Vector3(-36.0, 26.0, 0.0)
	key_light.light_color = Color(1.0, 0.97, 0.92)
	key_light.light_energy = 1.40
	key_light.shadow_enabled = true
	bay.add_child(key_light)

	var fill_light: DirectionalLight3D = DirectionalLight3D.new()
	fill_light.name = "BayFillLight"
	fill_light.rotation_degrees = Vector3(-20.0, -142.0, 0.0)
	fill_light.light_color = Color(0.76, 0.86, 1.0)
	fill_light.light_energy = 0.78
	bay.add_child(fill_light)

	var rim_spot: SpotLight3D = SpotLight3D.new()
	rim_spot.name = "BayRimSpot"
	rim_spot.position = Vector3(-4.4, 3.8, -4.8)
	rim_spot.look_at_from_position(rim_spot.position, Vector3(0.0, 0.65, 0.0), Vector3.UP)
	rim_spot.light_color = ring_color.lerp(Color(1.0, 0.92, 0.82), 0.55)
	rim_spot.light_energy = 2.4
	rim_spot.spot_range = 18.0
	rim_spot.spot_angle = 52.0
	bay.add_child(rim_spot)

	# Overhead pool light + balanced rear bay fill lights so props & bay walls read crisply
	var bay_pool: OmniLight3D = OmniLight3D.new()
	bay_pool.name = "BayOverheadLight"
	bay_pool.position = Vector3(0.0, 4.3, 0.4)
	bay_pool.light_color = Color(0.96, 0.98, 1.0)
	bay_pool.light_energy = 1.65
	bay_pool.omni_range = 15.0
	bay_pool.omni_attenuation = 1.1
	bay.add_child(bay_pool)

	for bx_f: float in [-4.8, 4.8]:
		var back_fill: OmniLight3D = OmniLight3D.new()
		back_fill.name = "BayBackFill_%.0f" % bx_f
		back_fill.position = Vector3(bx_f, 3.2, -4.4)
		back_fill.light_color = Color(0.90, 0.94, 1.0)
		back_fill.light_energy = 1.45
		back_fill.omni_range = 14.0
		back_fill.omni_attenuation = 1.0
		bay.add_child(back_fill)

	# Shared low-draw-call materials (linear albedos calibrated to prevent blowout)
	var floor_mat: StandardMaterial3D = _make_mat(Color(0.23, 0.26, 0.30), 0.08, 0.52)
	var line_mat: StandardMaterial3D = _make_mat(Color(0.76, 0.50, 0.14), 0.02, 0.72)
	var seam_mat: StandardMaterial3D = _make_mat(Color(0.18, 0.20, 0.24), 0.04, 0.76)
	var wall_upper_mat: StandardMaterial3D = _make_mat(Color(0.32, 0.36, 0.42), 0.06, 0.74)
	var wall_lower_mat: StandardMaterial3D = _make_mat(Color(0.21, 0.24, 0.29), 0.10, 0.66)
	var steel_mat: StandardMaterial3D = _make_mat(Color(0.28, 0.31, 0.36), 0.52, 0.42)
	var stripe_mat: StandardMaterial3D = _make_mat(ring_color.clamp(Color(0.08, 0.08, 0.08), Color(0.78, 0.78, 0.78)), 0.05, 0.55)
	var ceiling_mat: StandardMaterial3D = _make_mat(Color(0.18, 0.21, 0.26), 0.12, 0.78)
	var led_mat: StandardMaterial3D = _make_emissive_mat(Color(0.78, 0.80, 0.82), Color(0.92, 0.96, 1.0), 1.45)
	var skylight_mat: StandardMaterial3D = _make_emissive_mat(Color(0.56, 0.66, 0.78), Color(0.66, 0.78, 0.94), 0.68)

	# 1. Epoxy concrete bay floor + expansion seams + yellow/orange safety apron
	var floor_mi: MeshInstance3D = _add_box(bay, "BayFloor", Vector3(24.0, 0.08, 20.0), Vector3(0.0, FLOOR_Y - 0.04, 0.0), floor_mat)
	floor_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for sx: float in [-8.0, -4.0, 4.0, 8.0]:
		_add_box(bay, "FloorSeamX_%.0f" % sx, Vector3(0.04, 0.008, 18.0), Vector3(sx, FLOOR_Y + 0.004, 0.0), seam_mat)
	for sz: float in [-6.0, -3.0, 3.0, 6.0]:
		_add_box(bay, "FloorSeamZ_%.0f" % sz, Vector3(20.0, 0.008, 0.04), Vector3(0.0, FLOOR_Y + 0.004, sz), seam_mat)

	# Bay safety perimeter strips flanking the turntable work zone
	_add_box(bay, "SafetyLineBack", Vector3(8.4, 0.01, 0.10), Vector3(0.0, FLOOR_Y + 0.005, -4.2), line_mat)
	_add_box(bay, "SafetyLineLeft", Vector3(0.10, 0.01, 8.4), Vector3(-4.2, FLOOR_Y + 0.005, 0.0), line_mat)
	_add_box(bay, "SafetyLineRight", Vector3(0.10, 0.01, 8.4), Vector3(4.2, FLOOR_Y + 0.005, 0.0), line_mat)

	# 2. Enclosing workshop walls (back, left, right) + wainscot + motorsport stripe + clerestory skylights
	var wall_h: float = 5.8
	# Back wall (Z = -7.6)
	_add_box(bay, "WallBackLower", Vector3(22.0, 1.8, 0.30), Vector3(0.0, FLOOR_Y + 0.9, -7.6), wall_lower_mat)
	_add_box(bay, "WallBackStripe", Vector3(22.0, 0.16, 0.33), Vector3(0.0, FLOOR_Y + 1.85, -7.58), stripe_mat)
	_add_box(bay, "WallBackUpper", Vector3(22.0, 2.7, 0.30), Vector3(0.0, FLOOR_Y + 3.25, -7.6), wall_upper_mat)
	_add_box(bay, "WallBackSkylight", Vector3(17.5, 0.72, 0.14), Vector3(0.0, FLOOR_Y + 5.05, -7.48), skylight_mat)

	# Roll-up motorsport bay door recessed in back wall
	var door_mat: StandardMaterial3D = _make_mat(Color(0.21, 0.24, 0.29), 0.35, 0.56)
	_add_box(bay, "BayDoorPanel", Vector3(5.6, 3.6, 0.18), Vector3(0.0, FLOOR_Y + 1.8, -7.42), door_mat)
	for dy: float in [0.6, 1.2, 1.8, 2.4, 3.0]:
		_add_box(bay, "BayDoorSlat_%.1f" % dy, Vector3(5.56, 0.05, 0.21), Vector3(0.0, FLOOR_Y + dy, -7.40), seam_mat)
	_add_box(bay, "BayDoorFrameL", Vector3(0.24, 3.75, 0.28), Vector3(-2.92, FLOOR_Y + 1.88, -7.40), steel_mat)
	_add_box(bay, "BayDoorFrameR", Vector3(0.24, 3.75, 0.28), Vector3(2.92, FLOOR_Y + 1.88, -7.40), steel_mat)
	_add_box(bay, "BayDoorHeader", Vector3(6.10, 0.28, 0.30), Vector3(0.0, FLOOR_Y + 3.75, -7.38), steel_mat)

	# Side walls (X = ±9.6)
	for sx: float in [-9.6, 9.6]:
		var side_tag: String = "L" if sx < 0.0 else "R"
		_add_box(bay, "WallSide%sLower" % side_tag, Vector3(0.30, 1.8, 20.0), Vector3(sx, FLOOR_Y + 0.9, 1.0), wall_lower_mat)
		_add_box(bay, "WallSide%sStripe" % side_tag, Vector3(0.34, 0.16, 20.0), Vector3(sx, FLOOR_Y + 1.85, 1.0), stripe_mat)
		_add_box(bay, "WallSide%sUpper" % side_tag, Vector3(0.30, 4.0, 20.0), Vector3(sx, FLOOR_Y + 3.9, 1.0), wall_upper_mat)
		var win_x: float = sx + (0.16 if sx < 0.0 else -0.16)
		_add_box(bay, "WallSide%sSkylight" % side_tag, Vector3(0.10, 0.62, 12.0), Vector3(win_x, FLOOR_Y + 5.05, -0.8), skylight_mat)

	# Structural steel columns framing the bay
	for cx: float in [-9.3, -4.8, 4.8, 9.3]:
		_add_box(bay, "BayColumnBack_%.1f" % cx, Vector3(0.36, wall_h, 0.36), Vector3(cx, FLOOR_Y + wall_h * 0.5, -7.32), steel_mat)

	# 3. Ceiling deck + steel truss girders + overhead LED softbox light bars
	_add_box(bay, "BayCeiling", Vector3(22.0, 0.25, 20.0), Vector3(0.0, FLOOR_Y + wall_h + 0.1, 1.0), ceiling_mat)
	for tz: float in [-4.5, -1.5, 1.5, 4.5]:
		_add_box(bay, "RoofTruss_%.1f" % tz, Vector3(19.6, 0.24, 0.22), Vector3(0.0, FLOOR_Y + wall_h - 0.18, tz), steel_mat)
	var led_idx: int = 0
	for lx: float in [-3.2, 0.0, 3.2]:
		for lz: float in [-2.2, 2.2]:
			_add_box(bay, "LedHousing_%d" % led_idx, Vector3(2.4, 0.10, 0.42), Vector3(lx, FLOOR_Y + 5.25, lz), steel_mat)
			_add_box(bay, "LedTube_%d" % led_idx, Vector3(2.26, 0.05, 0.32), Vector3(lx, FLOOR_Y + 5.19, lz), led_mat)
			led_idx += 1

	# 4. Ground-seated motorsport workshop props
	_build_tool_cabinet(bay, Vector3(-5.8, FLOOR_Y, -6.5), steel_mat)
	_build_tyre_rack(bay, Vector3(5.6, FLOOR_Y, -6.6), steel_mat)
	_build_diagnostic_cart(bay, Vector3(-4.8, FLOOR_Y, -3.6), steel_mat, ring_color)
	_build_wall_banners(bay, ring_color)

	# 5. Flush rotating turntable pad + subtle emissive ring
	var turntable: Node3D = Node3D.new()
	turntable.name = "Turntable"
	turntable.rotation_degrees = Vector3(0.0, turntable_yaw_deg, 0.0)
	bay.add_child(turntable)

	var pad_mi: MeshInstance3D = MeshInstance3D.new()
	pad_mi.name = "TurntablePad"
	var pad_mesh: CylinderMesh = CylinderMesh.new()
	pad_mesh.top_radius = 3.25
	pad_mesh.bottom_radius = 3.45
	pad_mesh.height = 0.16
	pad_mesh.radial_segments = 64
	pad_mesh.material = _make_mat(Color(0.14, 0.16, 0.20), 0.18, 0.62)
	pad_mi.mesh = pad_mesh
	pad_mi.position = Vector3(0.0, -0.08, 0.0)
	turntable.add_child(pad_mi)

	var ring_mi: MeshInstance3D = MeshInstance3D.new()
	ring_mi.name = "TurntableRing"
	var ring_mesh: TorusMesh = TorusMesh.new()
	ring_mesh.inner_radius = 3.22
	ring_mesh.outer_radius = 3.27
	ring_mesh.rings = 64
	ring_mesh.ring_segments = 12
	ring_mesh.material = _make_emissive_mat(ring_color, ring_color, 1.55)
	ring_mi.mesh = ring_mesh
	turntable.add_child(ring_mi)

	# Interior reflection probe capturing service bay softboxes onto car paint & glass
	var probe: ReflectionProbe = LightingAndQualityManager.create_vehicle_reflection_probe(
		Vector3(18.0, 6.2, 14.0),
		ReflectionProbe.UPDATE_ONCE
	)
	probe.name = "GarageReflectionProbe"
	probe.position = Vector3(0.0, 2.2, -0.5)
	bay.add_child(probe)

	return turntable


static func _build_tool_cabinet(parent: Node3D, base_pos: Vector3, steel_mat: StandardMaterial3D) -> void:
	var cab: Node3D = Node3D.new()
	cab.name = "ToolCabinet"
	cab.position = base_pos
	parent.add_child(cab)
	var red_mat: StandardMaterial3D = _make_mat(Color(0.68, 0.11, 0.09), 0.25, 0.38)
	var top_mat: StandardMaterial3D = _make_mat(Color(0.16, 0.18, 0.21), 0.40, 0.45)
	_add_box(cab, "Body", Vector3(1.85, 1.02, 0.68), Vector3(0.0, 0.51, 0.0), red_mat)
	_add_box(cab, "Worktop", Vector3(1.90, 0.06, 0.72), Vector3(0.0, 1.05, 0.0), top_mat)
	for dy: float in [0.20, 0.42, 0.64, 0.86]:
		_add_box(cab, "DrawerHandle_%.2f" % dy, Vector3(1.52, 0.03, 0.04), Vector3(0.0, dy, 0.36), steel_mat)


static func _build_tyre_rack(parent: Node3D, base_pos: Vector3, steel_mat: StandardMaterial3D) -> void:
	var rack: Node3D = Node3D.new()
	rack.name = "TyreRack"
	rack.position = base_pos
	parent.add_child(rack)
	var tyre_mat: StandardMaterial3D = _make_mat(Color(0.11, 0.12, 0.13), 0.04, 0.88)
	_add_box(rack, "PostL", Vector3(0.08, 1.85, 0.55), Vector3(-1.15, 0.925, 0.0), steel_mat)
	_add_box(rack, "PostR", Vector3(0.08, 1.85, 0.55), Vector3(1.15, 0.925, 0.0), steel_mat)
	_add_box(rack, "ShelfBot", Vector3(2.38, 0.07, 0.55), Vector3(0.0, 0.55, 0.0), steel_mat)
	_add_box(rack, "ShelfTop", Vector3(2.38, 0.07, 0.55), Vector3(0.0, 1.45, 0.0), steel_mat)
	for i: int in range(4):
		var tx: float = -0.82 + float(i) * 0.54
		var wheel_mi: MeshInstance3D = MeshInstance3D.new()
		wheel_mi.name = "SpareTyre_%d" % i
		var cm: CylinderMesh = CylinderMesh.new()
		cm.top_radius = 0.34
		cm.bottom_radius = 0.34
		cm.height = 0.24
		cm.radial_segments = 20
		cm.material = tyre_mat
		wheel_mi.mesh = cm
		wheel_mi.position = Vector3(tx, 0.92, 0.0)
		wheel_mi.rotation_degrees = Vector3(0.0, 0.0, 90.0)
		rack.add_child(wheel_mi)


static func _build_diagnostic_cart(
	parent: Node3D,
	base_pos: Vector3,
	steel_mat: StandardMaterial3D,
	accent_col: Color
) -> void:
	var cart: Node3D = Node3D.new()
	cart.name = "DiagnosticCart"
	cart.position = base_pos
	cart.rotation_degrees = Vector3(0.0, 28.0, 0.0)
	parent.add_child(cart)
	_add_box(cart, "Base", Vector3(0.76, 0.88, 0.52), Vector3(0.0, 0.44, 0.0), steel_mat)
	_add_box(cart, "Stand", Vector3(0.08, 0.48, 0.08), Vector3(0.0, 1.12, -0.06), steel_mat)
	_add_box(cart, "MonitorFrame", Vector3(0.68, 0.42, 0.06), Vector3(0.0, 1.40, -0.04), steel_mat)
	var screen_mat: StandardMaterial3D = _make_emissive_mat(
		Color(0.10, 0.28, 0.38),
		accent_col.lerp(Color(0.20, 0.78, 0.96), 0.65),
		1.05
	)
	_add_box(cart, "MonitorScreen", Vector3(0.60, 0.34, 0.02), Vector3(0.0, 1.40, 0.0), screen_mat)


static func _build_wall_banners(parent: Node3D, accent_col: Color) -> void:
	var banner_bg: StandardMaterial3D = _make_mat(Color(0.10, 0.13, 0.18), 0.08, 0.76)
	var trim_mat: StandardMaterial3D = _make_mat(accent_col.clamp(Color(0.08, 0.08, 0.08), Color(0.78, 0.78, 0.78)), 0.05, 0.55)
	for i: int in range(2):
		var bx: float = -6.2 if i == 0 else 6.2
		_add_box(parent, "BayBanner_%d" % i, Vector3(2.8, 1.4, 0.08), Vector3(bx, FLOOR_Y + 3.25, -7.40), banner_bg)
		_add_box(parent, "BayBannerTrim_%d" % i, Vector3(2.8, 0.10, 0.10), Vector3(bx, FLOOR_Y + 3.92, -7.39), trim_mat)


static func _make_mat(col: Color, metallic: float, roughness: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = PbrMaterialFactory.clamp_pbr_albedo(col)
	m.metallic = metallic
	m.roughness = roughness
	return m


static func _make_emissive_mat(albedo: Color, emission: Color, energy: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = albedo
	m.emission_enabled = true
	m.emission = emission
	m.emission_energy_multiplier = energy
	m.roughness = 0.28
	return m


static func _add_box(
	parent: Node3D,
	node_name: String,
	size: Vector3,
	pos: Vector3,
	mat: Material
) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = node_name
	var bm: BoxMesh = BoxMesh.new()
	bm.size = size
	bm.material = mat
	mi.mesh = bm
	mi.position = pos
	# Prevent enclosing workshop walls/ceiling from blocking interior directional softbox lights
	if node_name.begins_with("Wall") or node_name.begins_with("BayCeiling") or node_name.begins_with("BayDoor") or node_name.begins_with("FloorSeam") or node_name.begins_with("SafetyLine") or node_name.begins_with("Led") or node_name.begins_with("RoofTruss"):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi
