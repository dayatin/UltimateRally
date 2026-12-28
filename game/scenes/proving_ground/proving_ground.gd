extends Node3D

var vehicle: RallyVehicleBody
var vehicle_rig: RallyVehicleRig
var camera_rig: RallyCameraRig
var hud: RallyHud
var race_ctrl: RaceModeController


func _ready() -> void:
	_build_environment()
	_build_surface_pads()
	_build_vehicle()
	_build_camera_and_hud()


func _process(delta: float) -> void:
	if vehicle == null:
		return
	var tel: VehicleTelemetry = vehicle.telemetry
	var inp: InputState = vehicle.current_input
	if inp.camera_cycle:
		camera_rig.cycle_mode()
	vehicle_rig.update_from_telemetry(tel, inp, null, null, false, delta)
	camera_rig.update_camera(vehicle.global_transform, tel, delta)
	hud.update_telemetry(tel, race_ctrl, null, 1, 1)


func _build_environment() -> void:
	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46.0, -35.0, 0.0)
	sun.light_energy = 1.65
	sun.shadow_enabled = true
	add_child(sun)

	var w_env: WorldEnvironment = WorldEnvironment.new()
	w_env.environment = Environment.new()
	var hdri: Texture2D = load("res://assets/hdri/day_clear.hdr") as Texture2D if ResourceLoader.exists("res://assets/hdri/day_clear.hdr") else null
	LightingAndQualityManager.configure_environment(w_env.environment, GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH), hdri)
	LightingAndQualityManager.configure_sun_light(sun, GraphicsQualityProfile.create_for_tier(RallyEnums.QualityTier.HIGH))
	add_child(w_env)


func _build_surface_pads() -> void:
	var pads: Array[Dictionary] = [
		{"name": "TarmacPad", "pos": Vector3(0.0, -0.5, 0.0), "size": Vector3(60.0, 1.0, 260.0), "surface": RallyEnums.SurfaceType.TARMAC, "tex": "tarmac", "color": Color(0.55, 0.56, 0.58)},
		{"name": "GravelPad", "pos": Vector3(60.0, -0.5, 0.0), "size": Vector3(60.0, 1.0, 260.0), "surface": RallyEnums.SurfaceType.GRAVEL, "tex": "gravel", "color": Color(0.75, 0.68, 0.58)},
		{"name": "MudPad", "pos": Vector3(-60.0, -0.5, 0.0), "size": Vector3(60.0, 1.0, 260.0), "surface": RallyEnums.SurfaceType.MUD, "tex": "mud", "color": Color(0.65, 0.58, 0.50)},
		{"name": "SnowPad", "pos": Vector3(120.0, -0.5, 0.0), "size": Vector3(60.0, 1.0, 260.0), "surface": RallyEnums.SurfaceType.SNOW, "tex": "snow", "color": Color(0.88, 0.90, 0.94)},
		{"name": "IcePad", "pos": Vector3(-120.0, -0.5, 0.0), "size": Vector3(60.0, 1.0, 260.0), "surface": RallyEnums.SurfaceType.ICE, "tex": "snow", "color": Color(0.70, 0.85, 0.96)},
	]
	for pad: Dictionary in pads:
		var body: StaticBody3D = StaticBody3D.new()
		body.name = str(pad["name"])
		body.position = pad["pos"] as Vector3
		body.set_meta(&"surface_type", int(pad["surface"]))
		body.set_meta(&"wetness", 0.0)

		var col: CollisionShape3D = CollisionShape3D.new()
		var box_shape: BoxShape3D = BoxShape3D.new()
		box_shape.size = pad["size"] as Vector3
		col.shape = box_shape
		body.add_child(col)

		var mi: MeshInstance3D = MeshInstance3D.new()
		var box_mesh: BoxMesh = BoxMesh.new()
		box_mesh.size = pad["size"] as Vector3
		var mat: StandardMaterial3D = _make_pbr_pad_material(str(pad["tex"]), pad["color"] as Color, int(pad["surface"]) == RallyEnums.SurfaceType.ICE)
		box_mesh.material = mat
		mi.mesh = box_mesh
		body.add_child(mi)
		add_child(body)

	var ramp: StaticBody3D = StaticBody3D.new()
	ramp.name = "JumpRamp"
	ramp.position = Vector3(60.0, 0.45, -45.0)
	ramp.rotation_degrees = Vector3(10.0, 0.0, 0.0)
	ramp.set_meta(&"surface_type", int(RallyEnums.SurfaceType.GRAVEL))
	var r_col: CollisionShape3D = CollisionShape3D.new()
	var r_shape: BoxShape3D = BoxShape3D.new()
	r_shape.size = Vector3(12.0, 1.0, 14.0)
	r_col.shape = r_shape
	ramp.add_child(r_col)
	var r_mi: MeshInstance3D = MeshInstance3D.new()
	var r_mesh: BoxMesh = BoxMesh.new()
	r_mesh.size = r_shape.size
	r_mesh.material = _make_pbr_pad_material("gravel", Color(0.75, 0.68, 0.58), false)
	r_mi.mesh = r_mesh
	ramp.add_child(r_mi)
	add_child(ramp)


func _make_pbr_pad_material(tex_name: String, tint: Color, is_ice: bool) -> StandardMaterial3D:
	if not is_ice and tex_name in ["tarmac", "gravel", "mud", "dirt", "snow", "rock", "grass", "sand"]:
		return PbrMaterialFactory.create_surface_pbr_material(tex_name)
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.albedo_color = tint
	mat.roughness = 0.16 if is_ice else 0.88
	var alb_p: String = "res://assets/textures/pbr/%s/%s_albedo.png" % [tex_name, tex_name]
	var nor_p: String = "res://assets/textures/pbr/%s/%s_normal.png" % [tex_name, tex_name]
	if ResourceLoader.exists(alb_p):
		mat.albedo_texture = load(alb_p) as Texture2D
		mat.albedo_color = Color(0.95, 0.95, 0.95) if not is_ice else tint
	if ResourceLoader.exists(nor_p):
		mat.normal_enabled = true
		mat.normal_texture = load(nor_p) as Texture2D
	mat.uv1_triplanar = true
	mat.uv1_scale = Vector3(0.22, 0.22, 0.22)
	return mat


func _build_vehicle() -> void:
	vehicle = RallyVehicleBody.new()
	vehicle.name = "PlayerRallyCar"
	vehicle.use_rally_input_autoload = true
	var spawn_y: float = vehicle.config.suspension_rest_length_m + vehicle.config.wheel_radius_m + 0.04
	vehicle.position = Vector3(0.0, spawn_y, 0.0)

	var chassis_col: CollisionShape3D = CollisionShape3D.new()
	var chassis_shape: BoxShape3D = BoxShape3D.new()
	chassis_shape.size = Vector3(1.78, 0.78, 4.05)
	chassis_col.shape = chassis_shape
	chassis_col.position = Vector3(0.0, 0.42, 0.0)
	vehicle.add_child(chassis_col)

	vehicle_rig = RallyVehicleRig.new(vehicle.config)
	vehicle.add_child(vehicle_rig)
	add_child(vehicle)


func _build_camera_and_hud() -> void:
	camera_rig = RallyCameraRig.new()
	add_child(camera_rig)

	race_ctrl = RaceModeController.new()
	add_child(race_ctrl)
	race_ctrl.configure_race(RaceModeController.RaceMode.ENDLESS_HORIZON)

	hud = RallyHud.new()
	add_child(hud)
	if hud.minimap != null:
		hud.minimap.set_surface_type(RallyEnums.SurfaceType.TARMAC)
