class_name RallyVehicleRig
extends Node3D

const MAX_STEERING_WHEEL_RAD: float = deg_to_rad(450.0)
const WIPER_SWEEP_RAD: float = deg_to_rad(78.0)

var config: VehicleConfig = VehicleConfig.new()

var body_root: Node3D
var paint_material: StandardMaterial3D
var wear_shader_material: ShaderMaterial
var secondary_paint_material: StandardMaterial3D
var carbon_material: StandardMaterial3D
var brake_light_material: StandardMaterial3D
var reverse_light_material: StandardMaterial3D
var headlight_lens_material: StandardMaterial3D
var indicator_left_material: StandardMaterial3D
var indicator_right_material: StandardMaterial3D
var rain_fog_light_material: StandardMaterial3D
var exhaust_flame_material: StandardMaterial3D
var exhaust_flames: Array[MeshInstance3D] = []

var wheel_pivots: Array[Node3D] = []
var wheel_spindles: Array[Node3D] = []
var suspension_arms: Array[Node3D] = []
var headlights: Array[SpotLight3D] = []
var rally_pod_spot: SpotLight3D
var brake_bounce_light: OmniLight3D
var _low_beam_cones: Array[MeshInstance3D] = []
var _rally_pod_cone: MeshInstance3D
var _headlight_cone_mat: ShaderMaterial
var _rally_pod_cone_mat: ShaderMaterial
var high_beam_enabled: bool = true
var steering_wheel: Node3D
var driver_head: Node3D
var codriver_head: Node3D
var handbrake_lever: Node3D
var dash_shift_material: StandardMaterial3D
var wiper_left: Node3D
var wiper_right: Node3D
var rear_wing: Node3D
var far_lod_proxy: MeshInstance3D
var _lod2_proxy_mat: ShaderMaterial
var contact_shadow_quad: MeshInstance3D
var lod_config: LodChainConfig = LodChainConfig.new()

var _lod_micro_nodes: Array[GeometryInstance3D] = []
var _lod_mid_nodes: Array[GeometryInstance3D] = []
var _lod_core_nodes: Array[GeometryInstance3D] = []
var _is_player_rig: bool = true
var _lod_tier: RallyEnums.QualityTier = RallyEnums.QualityTier.HIGH

var _wheel_spin_angles: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _wiper_phase: float = 0.0
var _indicator_phase: float = 0.0
var _engine_vib_phase: float = 0.0
var _backfire_timer: float = 0.0
var _prev_throttle: float = 0.0
var _flicker_phase: float = 0.0
var _damage_tilt: Vector2 = Vector2.ZERO
var _dirt_wear: float = 0.0
var _edge_wear: float = 0.0
var _wetness_sheen: float = 0.0
var _brake_heat: float = 0.0
var _mudflap_nodes: Array[Node3D] = []
var _brake_disc_materials: Array[StandardMaterial3D] = []
var _roof_antenna: Node3D
var _cockpit_handles: Dictionary = {}
var _prev_gear: int = 1
var _shifter_kick_s: float = 0.0
var _base_paint_color: Color = Color(0.84, 0.08, 0.06)
var _dirt_tint: Color = Color(0.42, 0.34, 0.24)
var _headlights_enabled: bool = false
var applied_build_spec: VehicleBuildSpec = null
var applied_plate_text: String = ""
var applied_race_number: String = ""
var caliper_material: StandardMaterial3D
var glass_material: StandardMaterial3D


func apply_build_spec(spec: VehicleBuildSpec) -> void:
	if spec == null:
		return
	applied_build_spec = spec
	apply_livery_colors(spec.get_paint_color(), spec.get_secondary_color(), spec.get_paint_metallic(), spec.get_paint_roughness())
	apply_aero_kit(spec.aero_kit)
	apply_wheel_rim_color(spec.get_rim_color())
	apply_caliper_color(spec.get_caliper_color())
	apply_window_tint(spec.window_tint)
	set_mudflaps_visible(spec.mudflaps_installed)
	apply_plate_and_number(spec.plate_text, spec.get_race_number(), spec.get_paint_color())


func apply_aero_kit(aero_kit: StringName) -> void:
	if rear_wing != null:
		rear_wing.visible = (aero_kit != &"clean_street")
		match aero_kit:
			&"widebody_gp":
				rear_wing.scale = Vector3(1.14, 1.08, 1.12)
			&"stock":
				rear_wing.scale = Vector3(0.92, 0.88, 0.92)
			_:
				rear_wing.scale = Vector3.ONE
	if body_root != null:
		var splitter: Node3D = body_root.find_child("FrontSplitter", true, false) as Node3D
		if splitter != null:
			splitter.scale = Vector3(1.08, 1.15, 1.22) if aero_kit == &"widebody_gp" else Vector3.ONE


func apply_caliper_color(caliper_col: Color) -> void:
	if caliper_material != null:
		caliper_material.albedo_color = PbrMaterialFactory.clamp_pbr_albedo(caliper_col)


func apply_window_tint(tint: float) -> void:
	if glass_material != null:
		var t: float = clampf(tint, 0.08, 0.65)
		glass_material.albedo_color = Color(0.11, 0.16, 0.22, clampf(0.26 + t * 0.62, 0.28, 0.72))


func apply_plate_and_number(plate_text: String, race_number: String = "", accent_color: Color = Color(0.84, 0.12, 0.08)) -> void:
	var vid: StringName = config.vehicle_id if config != null else &"rally_wrc_default"
	var clean_plate: String = VehicleBuildSpec.sanitize_plate(plate_text, vid)
	applied_plate_text = clean_plate
	var clean_num: String = race_number.strip_edges()
	if clean_num.is_empty() or clean_num == "07":
		var tmp: VehicleBuildSpec = VehicleBuildSpec.new()
		tmp.vehicle_id = vid
		tmp.plate_text = clean_plate
		clean_num = tmp.get_race_number()
	applied_race_number = clean_num
	if body_root == null:
		return
	var plate_tex: Texture2D = RallyCarMeshBuilder.create_rally_plate_texture(clean_plate)
	var num_tex: Texture2D = RallyCarMeshBuilder.create_race_number_texture(clean_num, accent_color)
	var plate_nodes: Array[String] = ["RearPlate", "ArchRearPlate"]
	for pname: String in plate_nodes:
		var mi: MeshInstance3D = body_root.find_child(pname, true, false) as MeshInstance3D
		if mi != null:
			var pmat: StandardMaterial3D = StandardMaterial3D.new()
			pmat.albedo_color = Color(0.95, 0.95, 0.92)
			pmat.albedo_texture = plate_tex
			pmat.roughness = 0.42
			mi.set_surface_override_material(0, pmat)
	var num_nodes: Array[String] = ["DoorNumber_L", "DoorNumber_R", "RoofNumberPlate", "ArchDoorNum_-1", "ArchDoorNum_1"]
	for nname: String in num_nodes:
		var mi: MeshInstance3D = body_root.find_child(nname, true, false) as MeshInstance3D
		if mi != null:
			var nmat: StandardMaterial3D = StandardMaterial3D.new()
			nmat.albedo_color = Color(0.96, 0.96, 0.94)
			nmat.albedo_texture = num_tex
			nmat.roughness = 0.65
			mi.set_surface_override_material(0, nmat)


func _init(vehicle_config: VehicleConfig = null) -> void:
	config = vehicle_config if vehicle_config != null else VehicleConfig.new()
	_build_rig()
	_attach_widebody_glb_if_available()
	_batch_static_rig_meshes()
	_collect_lod_groups()
	apply_lod_policy(RallyEnums.QualityTier.HIGH, true)


## Mounts the sculpted, vertex-AO-baked Blender widebody GLB shell (S2.1.1 / S2.1.2) while preserving
## VehicleBuildSpec paint/carbon/lights material overrides, wheel spacing, cockpit & LOD contracts.
func _attach_widebody_glb_if_available() -> void:
	if config == null or body_root == null:
		return
	var wb_path: String = VehicleRoster.get_widebody_glb_path(config.vehicle_id)
	if wb_path.is_empty() or not ResourceLoader.exists(wb_path):
		return
	var packed: PackedScene = load(wb_path) as PackedScene
	if packed == null:
		return
	var wb_inst: Node3D = packed.instantiate() as Node3D
	if wb_inst == null:
		return
	wb_inst.name = "WidebodyGlbShell"
	wb_inst.position = Vector3(0.0, -0.10, 0.0)
	_bind_widebody_materials(wb_inst)
	body_root.add_child(wb_inst)
	# Keep SculptedChassis node alive for AABB checks, hide its flat shell when widebody GLB is active
	var old_shell: MeshInstance3D = body_root.get_node_or_null("SculptedChassis") as MeshInstance3D
	if old_shell != null:
		old_shell.visible = false
	# Disable duplicate procedural aero/trim so only the sculpted Blender widebody GLB aero kit renders
	if rear_wing != null:
		rear_wing.visible = false
	for dup_name: String in ["FrontSplitter", "FrontGrille", "FrontTowHook", "SideSkirtL", "SideSkirtR", "RearDiffuser", "RoofAirScoop", "Mudflap_0", "Mudflap_1", "Mudflap_2", "Mudflap_3"]:
		var dup_n: Node3D = body_root.find_child(dup_name, true, false) as Node3D
		if dup_n != null:
			dup_n.visible = false


func _bind_widebody_materials(node: Node) -> void:
	if node is MeshInstance3D:
		var mi: MeshInstance3D = node as MeshInstance3D
		var nm: String = String(mi.name)
		if nm.contains("WidebodyShell"):
			mi.set_surface_override_material(0, wear_shader_material if wear_shader_material != null else paint_material)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		elif nm.contains("WidebodyCarbon"):
			mi.set_surface_override_material(0, carbon_material)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		elif nm.contains("WidebodyLights"):
			mi.set_surface_override_material(0, brake_light_material)
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for ch: Node in node.get_children():
		_bind_widebody_materials(ch)


func _build_rig() -> void:
	paint_material = PbrMaterialFactory.create_vehicle_paint_material(Color(0.80, 0.11, 0.09), 0.62, 0.19, 0.98)
	wear_shader_material = PbrMaterialFactory.create_vehicle_clearcoat_wear_shader_material(Color(0.80, 0.11, 0.09), 0.62, 0.19, 0.98)
	secondary_paint_material = PbrMaterialFactory.create_vehicle_paint_material(Color(0.11, 0.13, 0.16), 0.40, 0.26, 0.78)
	carbon_material = PbrMaterialFactory.create_carbon_fiber_material()

	brake_light_material = StandardMaterial3D.new()
	brake_light_material.albedo_color = Color(0.55, 0.04, 0.04)
	brake_light_material.emission_enabled = true
	brake_light_material.emission = Color(1.0, 0.08, 0.04)
	brake_light_material.emission_energy_multiplier = 0.35

	reverse_light_material = StandardMaterial3D.new()
	reverse_light_material.albedo_color = Color(0.75, 0.75, 0.78)
	reverse_light_material.emission_enabled = true
	reverse_light_material.emission = Color(1.0, 0.98, 0.92)
	reverse_light_material.emission_energy_multiplier = 0.0

	headlight_lens_material = StandardMaterial3D.new()
	headlight_lens_material.albedo_color = Color(0.88, 0.92, 0.96)
	headlight_lens_material.emission_enabled = true
	headlight_lens_material.emission = Color(1.0, 0.96, 0.86)
	headlight_lens_material.emission_energy_multiplier = 0.6

	indicator_left_material = StandardMaterial3D.new()
	indicator_left_material.albedo_color = Color(0.85, 0.45, 0.05)
	indicator_left_material.emission_enabled = true
	indicator_left_material.emission = Color(1.0, 0.56, 0.06)
	indicator_left_material.emission_energy_multiplier = 0.0

	indicator_right_material = indicator_left_material.duplicate() as StandardMaterial3D

	rain_fog_light_material = StandardMaterial3D.new()
	rain_fog_light_material.albedo_color = Color(0.65, 0.04, 0.04)
	rain_fog_light_material.emission_enabled = true
	rain_fog_light_material.emission = Color(1.0, 0.05, 0.02)
	rain_fog_light_material.emission_energy_multiplier = 0.0

	var chrome_mat: StandardMaterial3D = PbrMaterialFactory.create_brushed_metal_material(Color(0.84, 0.86, 0.88), 0.18)
	caliper_material = PbrMaterialFactory.create_anodized_metal_material(Color(0.86, 0.12, 0.08))
	var caliper_mat: StandardMaterial3D = caliper_material
	glass_material = PbrMaterialFactory.create_automotive_glass_material().duplicate() as StandardMaterial3D
	var mudflap_mat: StandardMaterial3D = PbrMaterialFactory.create_matte_plastic_material(Color(0.76, 0.10, 0.08))

	body_root = Node3D.new()
	body_root.name = "BodyShell"
	add_child(body_root)

	# 1. Sculpted archetype-matched rally chassis + reflective greenhouse glass (shared cached meshes)
	var b_style: StringName = config.body_style
	var chassis_mi: MeshInstance3D = MeshInstance3D.new()
	chassis_mi.name = "SculptedChassis"
	chassis_mi.mesh = RallyCarMeshBuilder.build_sculpted_chassis_mesh(null, b_style)
	chassis_mi.set_surface_override_material(0, paint_material)
	body_root.add_child(chassis_mi)

	var glass_mi: MeshInstance3D = MeshInstance3D.new()
	glass_mi.name = "GreenhouseGlass"
	glass_mi.mesh = RallyCarMeshBuilder.build_glass_greenhouse_mesh(b_style)
	glass_mi.set_surface_override_material(0, glass_material)
	body_root.add_child(glass_mi)

	# Textured, ground-hugging 1-DC LOD2 rally car proxy preserving body color, headlights & brake glow (S2.1.4)
	far_lod_proxy = MeshInstance3D.new()
	far_lod_proxy.name = "FarLodProxy"
	far_lod_proxy.mesh = RallyCarMeshBuilder.build_far_lod_proxy_mesh()
	_lod2_proxy_mat = PbrMaterialFactory.create_lod2_car_proxy_material(_base_paint_color)
	far_lod_proxy.set_surface_override_material(0, _lod2_proxy_mat)
	far_lod_proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	far_lod_proxy.visible = false
	body_root.add_child(far_lod_proxy)

	# 2. Carbon aero trim: front splitter, radiator grille & tow hook on ALL 14 procedural cars (S5.1.1)
	_add_box(body_root, "FrontSplitter", Vector3(1.88, 0.05, 0.26), Vector3(0.0, -0.10, -2.10), carbon_material)
	_add_box(body_root, "FrontGrille", Vector3(1.12, 0.19, 0.06), Vector3(0.0, 0.12, -2.135), carbon_material)
	_add_box(body_root, "FrontTowHook", Vector3(0.08, 0.025, 0.09), Vector3(-0.46, 0.04, -2.16), mudflap_mat)
	if b_style == &"wrc_hatch":
		_add_box(body_root, "HoodVentL", Vector3(0.28, 0.03, 0.36), Vector3(-0.34, 0.53, -1.30), carbon_material)
		_add_box(body_root, "HoodVentR", Vector3(0.28, 0.03, 0.36), Vector3(0.34, 0.53, -1.30), carbon_material)
		_add_box(body_root, "RoofAirScoop", Vector3(0.32, 0.08, 0.42), Vector3(0.0, 1.03, 0.08), carbon_material)
		_add_box(body_root, "LiveryStripeHood", Vector3(0.24, 0.014, 1.12), Vector3(0.0, 0.56, -1.35), secondary_paint_material)
		_add_box(body_root, "LiveryStripeRoof", Vector3(0.24, 0.014, 1.10), Vector3(0.0, 1.055, 0.36), secondary_paint_material)
	# Side skirts (trimmed cleanly between front & rear wheel arches so tyres remain fully open)
	_add_box(body_root, "SideSkirtL", Vector3(0.08, 0.08, 1.72), Vector3(-0.92, -0.10, 0.0), carbon_material)
	_add_box(body_root, "SideSkirtR", Vector3(0.08, 0.08, 1.72), Vector3(0.92, -0.10, 0.0), carbon_material)
	_add_box(body_root, "RearDiffuser", Vector3(1.56, 0.16, 0.16), Vector3(0.0, -0.02, 2.04), carbon_material)

	# Side mirrors
	for side: float in [-1.0, 1.0]:
		_add_box(body_root, "Mirror_%s" % ("L" if side < 0.0 else "R"), Vector3(0.18, 0.09, 0.12), Vector3(side * 0.96, 0.62, -0.52), carbon_material)

	# Curved recessed wheel-well liners, underbody skid plate, exhaust tunnel, subframes & rear diff (R01.2.2)
	var mounts: Array[Vector3] = config.get_wheel_local_positions()
	RallyCarMeshBuilder.build_underbody_and_arch_liners(body_root, carbon_material, chrome_mat, mounts)
	for i: int in range(4):
		var side_sign: float = -1.0 if (i % 2) == 0 else 1.0
		var mf: MeshInstance3D = _add_box(body_root, "Mudflap_%d" % i, Vector3(0.28, 0.24, 0.025), Vector3(side_sign * 0.86, -0.14, mounts[i].z + 0.38), mudflap_mat)
		_mudflap_nodes.append(mf)
		RallyCarMeshBuilder.build_coilover_strut(body_root, side_sign, mounts[i].z, chrome_mat)

	# Twin titanium exhaust tips + anti-lag backfire flame cones
	exhaust_flame_material = StandardMaterial3D.new()
	exhaust_flame_material.albedo_color = Color(1.0, 0.56, 0.14)
	exhaust_flame_material.emission_enabled = true
	exhaust_flame_material.emission = Color(1.0, 0.45, 0.08)
	exhaust_flame_material.emission_energy_multiplier = 4.8
	exhaust_flame_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for ex_side: float in [-0.36, 0.36]:
		var ex: MeshInstance3D = MeshInstance3D.new()
		var cyl: CylinderMesh = CylinderMesh.new()
		cyl.top_radius = 0.048
		cyl.bottom_radius = 0.048
		cyl.height = 0.18
		cyl.material = chrome_mat
		ex.mesh = cyl
		ex.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		ex.position = Vector3(ex_side, -0.04, 2.11)
		body_root.add_child(ex)

		var flame: MeshInstance3D = MeshInstance3D.new()
		flame.name = "ExhaustFlame_%s" % ("L" if ex_side < 0.0 else "R")
		var f_cone: CylinderMesh = CylinderMesh.new()
		f_cone.top_radius = 0.008
		f_cone.bottom_radius = 0.042
		f_cone.height = 0.24
		f_cone.material = exhaust_flame_material
		flame.mesh = f_cone
		flame.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		flame.position = Vector3(ex_side, -0.04, 2.26)
		flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		flame.visible = false
		body_root.add_child(flame)
		exhaust_flames.append(flame)

	# 3. Sculpted curved airfoil swan-neck Rear Wing (seated flush on rear deck per archetype)
	rear_wing = Node3D.new()
	rear_wing.name = "RearWing"
	match b_style:
		&"wedge_coupe":
			rear_wing.position = Vector3(0.0, 0.78, 1.72)
		&"sedan_evo":
			rear_wing.position = Vector3(0.0, 0.80, 1.94)
		&"fastback_coupe":
			rear_wing.position = Vector3(0.0, 0.74, 1.80)
		&"group_b_box":
			rear_wing.position = Vector3(0.0, 0.88, 1.78)
			rear_wing.scale = Vector3(1.04, 1.06, 1.04)
		&"raid_pickup":
			rear_wing.position = Vector3(0.0, 0.96, 1.82)
			rear_wing.scale = Vector3(0.98, 0.82, 0.88)
		&"hyper_rally":
			rear_wing.position = Vector3(0.0, 0.76, 1.92)
			rear_wing.scale = Vector3(1.08, 1.08, 1.08)
		_:
			rear_wing.position = Vector3(0.0, 0.86, 1.86)
	var wing_mi: MeshInstance3D = MeshInstance3D.new()
	wing_mi.name = "WingAeroMesh"
	wing_mi.mesh = RallyCarMeshBuilder.build_aero_wing_mesh()
	wing_mi.set_surface_override_material(0, carbon_material)
	wing_mi.set_surface_override_material(1, paint_material)
	rear_wing.add_child(wing_mi)
	body_root.add_child(rear_wing)

	# 4. Detailed exterior panels, bezels, LED lights, diffuser fins, vortex generators, light pod & trim (R01.1.3)
	if b_style == &"wrc_hatch":
		RallyCarMeshBuilder.build_exterior_trim(
			body_root, paint_material, carbon_material, chrome_mat,
			brake_light_material, reverse_light_material, headlight_lens_material
		)
	RallyCarMeshBuilder.build_panel_seams_and_decals(body_root, chrome_mat, b_style)
	RallyCarMeshBuilder.build_archetype_fascia(
		body_root, b_style, carbon_material, chrome_mat, brake_light_material, headlight_lens_material
	)
	_build_rear_aero_and_fasteners(body_root, rear_wing, carbon_material, chrome_mat, mudflap_mat)
	_roof_antenna = body_root.find_child("RoofAntenna", true, false) as Node3D
	apply_plate_and_number(VehicleBuildSpec.generate_plate_for_id(config.vehicle_id))
	if b_style == &"wrc_hatch":
		_add_box(body_root, "ThirdBrakeLight", Vector3(0.36, 0.036, 0.04), Vector3(0.0, 0.99, 0.97), brake_light_material)
		_add_box(body_root, "ReverseLight", Vector3(0.24, 0.045, 0.04), Vector3(0.0, 0.43, 2.065), reverse_light_material)
		_add_box(body_root, "RainFogLight", Vector3(0.08, 0.075, 0.035), Vector3(0.0, 0.09, 2.09), rain_fog_light_material)
		_add_box(body_root, "IndicatorRearL", Vector3(0.14, 0.042, 0.035), Vector3(-0.76, 0.43, 2.06), indicator_left_material)
		_add_box(body_root, "IndicatorRearR", Vector3(0.14, 0.042, 0.035), Vector3(0.76, 0.43, 2.06), indicator_right_material)
		_add_box(body_root, "IndicatorFrontL", Vector3(0.12, 0.035, 0.035), Vector3(-0.70, 0.24, -2.165), indicator_left_material)
		_add_box(body_root, "IndicatorFrontR", Vector3(0.12, 0.035, 0.035), Vector3(0.70, 0.24, -2.165), indicator_right_material)

	# 5. Dual-beam headlights (Low Beam 62 m + High Beam / Rally Pod 132 m) + Compat volumetric cones + brake bounce (S6.2.1)
	var cone_shader: Shader = load("res://src/rendering/shaders/headlight_cone.gdshader") as Shader
	if cone_shader != null:
		_headlight_cone_mat = ShaderMaterial.new()
		_headlight_cone_mat.shader = cone_shader
		_headlight_cone_mat.set_shader_parameter("beam_color", Color(1.0, 0.96, 0.88, 1.0))
		_headlight_cone_mat.set_shader_parameter("intensity", 0.20)
		_rally_pod_cone_mat = ShaderMaterial.new()
		_rally_pod_cone_mat.shader = cone_shader
		_rally_pod_cone_mat.set_shader_parameter("beam_color", Color(0.94, 0.97, 1.0, 1.0))
		_rally_pod_cone_mat.set_shader_parameter("intensity", 0.16)

	for side: float in [-1.0, 1.0]:
		var s_tag: String = "L" if side < 0.0 else "R"
		if b_style == &"wrc_hatch":
			_add_box(body_root, "HeadlightLens_%s" % s_tag, Vector3(0.28, 0.08, 0.045), Vector3(side * 0.52, 0.24, -2.16), headlight_lens_material)
		var spot: SpotLight3D = SpotLight3D.new()
		spot.name = "HeadlightSpot_%s" % s_tag
		spot.position = Vector3(side * 0.64, 0.42, -2.14)
		spot.rotation_degrees = Vector3(-7.0, 0.0, 0.0)
		spot.spot_range = 62.0
		spot.spot_angle = 48.0
		spot.spot_attenuation = 1.0
		spot.light_energy = 0.0
		spot.light_color = Color(1.0, 0.96, 0.88)
		body_root.add_child(spot)
		headlights.append(spot)

		if _headlight_cone_mat != null:
			var cone: MeshInstance3D = _build_headlight_cone("HeadlightCone_%s" % s_tag, 0.14, 3.1, 24.0, _headlight_cone_mat)
			cone.position = Vector3(side * 0.64, 0.40, -2.18)
			cone.rotation_degrees = Vector3(-97.0, 0.0, 0.0)
			cone.visible = false
			body_root.add_child(cone)
			_low_beam_cones.append(cone)

	# High-beam / Rally Pod long-throw spotlight (132 m reach, focused 26 deg beam)
	rally_pod_spot = SpotLight3D.new()
	rally_pod_spot.name = "RallyPodSpot"
	rally_pod_spot.position = Vector3(0.0, 0.58, -1.96)
	rally_pod_spot.rotation_degrees = Vector3(-2.5, 0.0, 0.0)
	rally_pod_spot.spot_range = 132.0
	rally_pod_spot.spot_angle = 26.0
	rally_pod_spot.spot_attenuation = 0.95
	rally_pod_spot.light_energy = 0.0
	rally_pod_spot.light_color = Color(0.95, 0.97, 1.0)
	body_root.add_child(rally_pod_spot)

	if _rally_pod_cone_mat != null:
		_rally_pod_cone = _build_headlight_cone("RallyPodCone", 0.22, 3.4, 38.0, _rally_pod_cone_mat)
		_rally_pod_cone.position = Vector3(0.0, 0.56, -2.02)
		_rally_pod_cone.rotation_degrees = Vector3(-92.5, 0.0, 0.0)
		_rally_pod_cone.visible = false
		body_root.add_child(_rally_pod_cone)

	# Dynamic crimson brake-light asphalt bounce (shadow-free, player-only LOD)
	brake_bounce_light = OmniLight3D.new()
	brake_bounce_light.name = "BrakeBounceLight"
	brake_bounce_light.position = Vector3(0.0, 0.42, 2.28)
	brake_bounce_light.light_color = Color(1.0, 0.08, 0.05)
	brake_bounce_light.omni_range = 7.5
	brake_bounce_light.omni_attenuation = 1.6
	brake_bounce_light.light_energy = 0.0
	brake_bounce_light.shadow_enabled = false
	body_root.add_child(brake_bounce_light)

	# 6. Interior cockpit (dash, FIA roll cage, bucket seats, animated driver/hands, co-driver, shifter & handbrake — resolves ISS-002)
	var dash_mat: StandardMaterial3D = PbrMaterialFactory.create_matte_plastic_material(Color(0.08, 0.09, 0.10))
	var suit_mat: StandardMaterial3D = PbrMaterialFactory.create_matte_plastic_material(Color(0.14, 0.16, 0.22))
	var helmet_mat: StandardMaterial3D = PbrMaterialFactory.create_vehicle_paint_material(Color(0.86, 0.87, 0.88), 0.15, 0.18, 0.90)
	var visor_mat: StandardMaterial3D = PbrMaterialFactory.create_vehicle_paint_material(Color(0.05, 0.06, 0.08), 0.85, 0.08, 1.0)
	var glove_mat: StandardMaterial3D = PbrMaterialFactory.create_matte_plastic_material(Color(0.82, 0.12, 0.10))

	var cage_drop: float = 0.16 if (b_style == &"wedge_coupe" or b_style == &"hyper_rally") else 0.0
	_add_box(body_root, "DashboardCowl", Vector3(1.42, 0.24, 0.38), Vector3(0.0, 0.56 - cage_drop, -0.58), dash_mat)
	dash_shift_material = StandardMaterial3D.new()
	dash_shift_material.albedo_color = Color(0.12, 0.85, 0.24)
	dash_shift_material.emission_enabled = true
	dash_shift_material.emission = Color(0.12, 0.85, 0.24)
	dash_shift_material.emission_energy_multiplier = 0.8
	_add_box(body_root, "DashShiftBar", Vector3(0.24, 0.032, 0.03), Vector3(-0.34, 0.70 - cage_drop, -0.44), dash_shift_material)

	# FIA Roll cage main hoop & roof crossbar
	_add_box(body_root, "RollCageRearL", Vector3(0.05, 0.72 - cage_drop, 0.05), Vector3(-0.58, 0.62 - cage_drop * 0.5, 0.42), chrome_mat)
	_add_box(body_root, "RollCageRearR", Vector3(0.05, 0.72 - cage_drop, 0.05), Vector3(0.58, 0.62 - cage_drop * 0.5, 0.42), chrome_mat)
	_add_box(body_root, "RollCageTopBar", Vector3(1.20, 0.05, 0.05), Vector3(0.0, 0.96 - cage_drop, 0.42), chrome_mat)
	_add_box(body_root, "RollCageCross", Vector3(1.16, 0.04, 0.04), Vector3(0.0, 0.58 - cage_drop * 0.5, 0.42), chrome_mat)

	# Twin FIA bucket seats + racing harnesses
	for side_x: float in [-0.34, 0.34]:
		var s_tag: String = "Driver" if side_x < 0.0 else "CoDriver"
		_add_box(body_root, "%sSeatBase" % s_tag, Vector3(0.42, 0.12, 0.46), Vector3(side_x, 0.24, 0.08), dash_mat)
		_add_box(body_root, "%sSeatBack" % s_tag, Vector3(0.42, 0.62, 0.10), Vector3(side_x, 0.56, 0.28), dash_mat)
		_add_box(body_root, "%sTorso" % s_tag, Vector3(0.32, 0.38, 0.20), Vector3(side_x, 0.50, 0.14), suit_mat)

	# Animated Driver & Co-Driver helmets
	driver_head = Node3D.new()
	driver_head.name = "DriverHead"
	driver_head.position = Vector3(-0.34, 0.78, 0.12)
	var d_helm: MeshInstance3D = MeshInstance3D.new()
	var d_sph: SphereMesh = SphereMesh.new()
	d_sph.radius = 0.115
	d_sph.height = 0.24
	d_sph.material = helmet_mat
	d_helm.mesh = d_sph
	driver_head.add_child(d_helm)
	_add_box(driver_head, "DriverVisor", Vector3(0.16, 0.06, 0.05), Vector3(0.0, 0.01, -0.105), visor_mat)
	body_root.add_child(driver_head)

	codriver_head = Node3D.new()
	codriver_head.name = "CoDriverHead"
	codriver_head.position = Vector3(0.34, 0.78, 0.12)
	var c_helm: MeshInstance3D = MeshInstance3D.new()
	var c_sph: SphereMesh = SphereMesh.new()
	c_sph.radius = 0.115
	c_sph.height = 0.24
	c_sph.material = helmet_mat
	c_helm.mesh = c_sph
	codriver_head.add_child(c_helm)
	_add_box(codriver_head, "CoDriverVisor", Vector3(0.16, 0.06, 0.05), Vector3(0.0, 0.01, -0.105), visor_mat)
	body_root.add_child(codriver_head)
	_add_box(body_root, "PaceNoteBinder", Vector3(0.22, 0.02, 0.18), Vector3(0.34, 0.42, -0.16), helmet_mat)

	# Sequential shifter & articulated hydraulic handbrake lever
	_add_box(body_root, "SequentialShifter", Vector3(0.03, 0.28, 0.03), Vector3(-0.06, 0.48, -0.18), chrome_mat)
	handbrake_lever = Node3D.new()
	handbrake_lever.name = "HandbrakeLever"
	handbrake_lever.position = Vector3(0.06, 0.34, -0.16)
	_add_box(handbrake_lever, "HandbrakeShaft", Vector3(0.028, 0.32, 0.028), Vector3(0.0, 0.16, 0.0), chrome_mat)
	body_root.add_child(handbrake_lever)
	# S5.2.1: Shared cockpit extras (A-pillars, rearview mirror, live digital speed/gear/RPM, 5 shift LEDs, animated shifter)
	_cockpit_handles = CockpitInteriorBuilder.build_cockpit_extras(body_root, cage_drop, false)

	steering_wheel = Node3D.new()
	steering_wheel.name = "SteeringWheel"
	steering_wheel.position = Vector3(-0.34, 0.66, -0.32)
	var rim: TorusMesh = TorusMesh.new()
	rim.inner_radius = 0.13
	rim.outer_radius = 0.165
	var rim_mi: MeshInstance3D = MeshInstance3D.new()
	rim_mi.mesh = rim
	rim_mi.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	steering_wheel.add_child(rim_mi)
	# Gloved driver hands mounted to wheel rim so they track steering & countersteer automatically
	_add_box(steering_wheel, "DriverHandL", Vector3(0.065, 0.085, 0.065), Vector3(-0.145, 0.01, 0.02), glove_mat)
	_add_box(steering_wheel, "DriverHandR", Vector3(0.065, 0.085, 0.065), Vector3(0.145, 0.01, 0.02), glove_mat)
	body_root.add_child(steering_wheel)

	# 7. Windshield wipers
	wiper_left = Node3D.new()
	wiper_left.name = "WiperLeft"
	wiper_left.position = Vector3(-0.38, 0.60, -0.74)
	_add_box(wiper_left, "BladeL", Vector3(0.42, 0.02, 0.025), Vector3(0.21, 0.0, 0.0), carbon_material)
	body_root.add_child(wiper_left)

	wiper_right = Node3D.new()
	wiper_right.name = "WiperRight"
	wiper_right.position = Vector3(0.12, 0.60, -0.74)
	_add_box(wiper_right, "BladeR", Vector3(0.42, 0.02, 0.025), Vector3(0.21, 0.0, 0.0), carbon_material)
	body_root.add_child(wiper_right)

	# 8. Articulated treaded rally wheels, 10-spoke rims, brake discs, calipers & suspension arms
	var tyre_mat: StandardMaterial3D = RallyCarMeshBuilder.create_treaded_tyre_material()
	var alloy_mat: StandardMaterial3D = PbrMaterialFactory.create_brushed_metal_material(Color(0.86, 0.86, 0.84), 0.24)
	for i: int in range(4):
		var is_left: bool = (i % 2) == 0
		var pivot: Node3D = Node3D.new()
		pivot.name = "WheelPivot_%d" % i
		pivot.position = mounts[i]
		add_child(pivot)
		wheel_pivots.append(pivot)

		var spindle: Node3D = Node3D.new()
		spindle.name = "WheelSpindle_%d" % i
		pivot.add_child(spindle)
		wheel_spindles.append(spindle)

		RallyCarMeshBuilder.build_rally_wheel_visuals(
			spindle, pivot, config.wheel_radius_m, tyre_mat, alloy_mat, chrome_mat, caliper_mat, is_left
		)
		var disc_node: MeshInstance3D = spindle.find_child("BrakeDisc", false, false) as MeshInstance3D
		if disc_node != null:
			var disc_mat_dyn: StandardMaterial3D = chrome_mat.duplicate() as StandardMaterial3D
			disc_mat_dyn.emission_enabled = true
			disc_mat_dyn.emission = Color(1.0, 0.30, 0.05)
			disc_mat_dyn.emission_energy_multiplier = 0.0
			disc_node.material_override = disc_mat_dyn
			_brake_disc_materials.append(disc_mat_dyn)
		# 5 chrome wheel lug nuts rotating with the spindle
		var lug_side_x: float = -0.118 if is_left else 0.118
		for ln: int in range(5):
			var l_ang: float = (TAU / 5.0) * float(ln)
			_add_box(spindle, "LugNut_%d_%d" % [i, ln], Vector3(0.018, 0.018, 0.018), Vector3(lug_side_x, sin(l_ang) * 0.068, cos(l_ang) * 0.068), chrome_mat)

		var arm: Node3D = Node3D.new()
		arm.name = "SuspensionArm_%d" % i
		var side_sign: float = -1.0 if is_left else 1.0
		arm.position = Vector3(side_sign * 0.28, -0.10, mounts[i].z)
		_add_box(arm, "ArmBar", Vector3(0.55, 0.045, 0.07), Vector3(side_sign * 0.27, 0.0, 0.0), carbon_material)
		# Motorsport A-arm rear wishbone leg, sway-bar endlink, and anodized coilover damper/spring
		var rear_link: MeshInstance3D = _add_box(arm, "RearWishboneLeg", Vector3(0.54, 0.036, 0.055), Vector3(side_sign * 0.26, 0.0, 0.11), carbon_material)
		rear_link.rotation_degrees.y = side_sign * -18.0
		_add_box(arm, "SwayEndlink", Vector3(0.022, 0.18, 0.022), Vector3(side_sign * 0.42, 0.09, -0.05), chrome_mat)
		var coilover_cyl: MeshInstance3D = MeshInstance3D.new()
		coilover_cyl.name = "CoiloverDamper"
		var c_mesh: CylinderMesh = CylinderMesh.new()
		c_mesh.top_radius = 0.026
		c_mesh.bottom_radius = 0.024
		c_mesh.height = 0.34
		c_mesh.radial_segments = 8
		c_mesh.material = chrome_mat
		coilover_cyl.mesh = c_mesh
		coilover_cyl.position = Vector3(side_sign * 0.44, 0.17, 0.0)
		coilover_cyl.rotation_degrees.z = side_sign * -8.0
		arm.add_child(coilover_cyl)
		for sr: int in range(3):
			_add_box(arm, "CoilSpringRing_%d" % sr, Vector3(0.072, 0.018, 0.072), Vector3(side_sign * 0.435, 0.12 + float(sr) * 0.055, 0.0), caliper_mat)
		add_child(arm)
		suspension_arms.append(arm)

	# 9. Cross-platform soft contact shadow under chassis (grounded AO on OpenGL3, mobile, and overcast dusk)
	contact_shadow_quad = MeshInstance3D.new()
	contact_shadow_quad.name = "ContactShadowQuad"
	var cs_quad: QuadMesh = QuadMesh.new()
	cs_quad.size = Vector2(2.45, 4.90)
	var cs_mat: StandardMaterial3D = StandardMaterial3D.new()
	cs_mat.albedo_texture = _get_contact_shadow_texture()
	cs_mat.albedo_color = Color(0.0, 0.0, 0.0, 0.52)
	cs_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	cs_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cs_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	cs_mat.render_priority = -1
	cs_quad.material = cs_mat
	contact_shadow_quad.mesh = cs_quad
	contact_shadow_quad.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	contact_shadow_quad.position = Vector3(0.0, -(config.suspension_rest_length_m * 0.65 + config.wheel_radius_m) + 0.03, 0.0)
	contact_shadow_quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(contact_shadow_quad)


func update_from_telemetry(
	telemetry: VehicleTelemetry,
	input: InputState,
	weather: WeatherState,
	damage: DamageState,
	headlights_on: bool,
	delta: float
) -> void:
	var dt: float = maxf(delta, 0.0)
	var mounts: Array[Vector3] = config.get_wheel_local_positions()

	var grounded_wheels: int = 0
	var avg_drop_m: float = 0.0
	for i: int in range(mini(telemetry.wheel_states.size(), 4)):
		var wt: WheelTelemetry = telemetry.wheel_states[i]
		var comp_m: float = clampf(wt.compression, 0.0, 1.0) * config.suspension_travel_m
		var drop_m: float = config.suspension_rest_length_m - comp_m
		avg_drop_m += drop_m
		if wt.grounded:
			grounded_wheels += 1
		var side_sign: float = -1.0 if (i % 2) == 0 else 1.0
		var camber_rad: float = side_sign * clampf((wt.compression - 0.35) * 0.055, -0.025, 0.055)
		wheel_pivots[i].position = mounts[i] - Vector3(0.0, drop_m, 0.0)
		wheel_pivots[i].rotation = Vector3(0.0, wt.steer_angle_rad, camber_rad)

		_wheel_spin_angles[i] = fposmod(_wheel_spin_angles[i] - wt.angular_vel_rad_s * dt, TAU)
		wheel_spindles[i].rotation = Vector3(_wheel_spin_angles[i], 0.0, 0.0)

		var arm_tilt: float = atan2(-drop_m, 0.55)
		suspension_arms[i].rotation = Vector3(0.0, 0.0, -side_sign * arm_tilt)

	if contact_shadow_quad != null:
		var mean_drop: float = avg_drop_m * 0.25
		contact_shadow_quad.position.y = -(mean_drop + config.wheel_radius_m) + 0.03
		var cs_mat: StandardMaterial3D = (contact_shadow_quad.mesh as QuadMesh).material as StandardMaterial3D
		if cs_mat != null:
			var g_alpha: float = clampf(float(grounded_wheels) / 4.0, 0.0, 1.0)
			cs_mat.albedo_color.a = lerpf(0.14, 0.58, g_alpha)

	# Secondary damped chassis roll, pitch (brake dive / accel squat), and heave articulation
	if body_root != null and telemetry.wheel_states.size() >= 4:
		var c_fl: float = clampf(telemetry.wheel_states[0].compression, 0.0, 1.0)
		var c_fr: float = clampf(telemetry.wheel_states[1].compression, 0.0, 1.0)
		var c_rl: float = clampf(telemetry.wheel_states[2].compression, 0.0, 1.0)
		var c_rr: float = clampf(telemetry.wheel_states[3].compression, 0.0, 1.0)
		var front_c: float = 0.5 * (c_fl + c_fr)
		var rear_c: float = 0.5 * (c_rl + c_rr)
		var left_c: float = 0.5 * (c_fl + c_rl)
		var right_c: float = 0.5 * (c_fr + c_rr)
		var target_pitch: float = clampf((rear_c - front_c) * 0.08 + (input.throttle * 0.018 - input.brake * 0.024), -0.055, 0.055)
		var slip_roll: float = clampf(-telemetry.slip_angle_rad * 0.045, -0.025, 0.025) * clampf(telemetry.speed_mps / 18.0, 0.0, 1.0)
		var target_roll: float = clampf((left_c - right_c) * 0.11 + slip_roll, -0.068, 0.068)
		var target_heave: float = clampf(-(front_c + rear_c - 0.8) * 0.03, -0.03, 0.03)
		var body_blend: float = clampf(dt * 14.0, 0.0, 1.0)
		var rpm_n: float = clampf((telemetry.rpm - config.idle_rpm) / maxf(config.redline_rpm - config.idle_rpm, 1.0), 0.0, 1.0)
		_engine_vib_phase = fposmod(_engine_vib_phase + dt * lerpf(16.0, 58.0, rpm_n) * TAU, TAU)
		var vib_amp: float = lerpf(0.0012, 0.0038, rpm_n) * (0.65 + 0.35 * input.throttle)
		var vib_y: float = sin(_engine_vib_phase) * vib_amp
		body_root.rotation.x = lerpf(body_root.rotation.x, target_pitch + _damage_tilt.x, body_blend)
		body_root.rotation.z = lerpf(body_root.rotation.z, target_roll + _damage_tilt.y, body_blend)
		body_root.position.y = lerpf(body_root.position.y, target_heave + vib_y, body_blend)

	# Accumulate progressive surface-matched grime, dust, brake dust & wetness proportional to distance driven (S2.1.3)
	if telemetry.speed_mps > 3.0 and dt > 0.0:
		var step_dist_m: float = telemetry.speed_mps * dt
		var has_grounded_wheel: bool = false
		var dominant_surface: RallyEnums.SurfaceType = RallyEnums.SurfaceType.GRAVEL
		var dirt_per_m: float = 0.00004
		var target_wet: float = weather.rain_intensity if weather != null else 0.0
		for wt_d: WheelTelemetry in telemetry.wheel_states:
			if wt_d.grounded:
				has_grounded_wheel = true
				dominant_surface = wt_d.surface_type
				match wt_d.surface_type:
					RallyEnums.SurfaceType.MUD:
						dirt_per_m = maxf(dirt_per_m, 0.00055)
						target_wet = maxf(target_wet, 0.55)
					RallyEnums.SurfaceType.SLUSH:
						dirt_per_m = maxf(dirt_per_m, 0.00042)
						target_wet = maxf(target_wet, 0.68)
					RallyEnums.SurfaceType.SAND, RallyEnums.SurfaceType.VOLCANIC_ASH:
						dirt_per_m = maxf(dirt_per_m, 0.00040)
					RallyEnums.SurfaceType.SNOW, RallyEnums.SurfaceType.ICE:
						dirt_per_m = maxf(dirt_per_m, 0.00032)
					RallyEnums.SurfaceType.GRAVEL, RallyEnums.SurfaceType.DIRT, RallyEnums.SurfaceType.GRASS:
						dirt_per_m = maxf(dirt_per_m, 0.00024)
					RallyEnums.SurfaceType.WET_TARMAC:
						dirt_per_m = maxf(dirt_per_m, 0.00014 if input.brake > 0.4 else 0.00009)
						target_wet = maxf(target_wet, 0.85)
					RallyEnums.SurfaceType.SHALLOW_WATER:
						dirt_per_m = maxf(dirt_per_m, 0.00010)
						target_wet = maxf(target_wet, 1.0)
					_:
						if input.brake > 0.4:
							dirt_per_m = maxf(dirt_per_m, 0.00010)
		if has_grounded_wheel:
			_dirt_wear = clampf(_dirt_wear + step_dist_m * dirt_per_m, 0.0, 1.0)
			_wetness_sheen = lerpf(_wetness_sheen, clampf(target_wet, 0.0, 1.0), clampf(dt * 0.9, 0.0, 1.0))
			var target_tint: Color = PbrMaterialFactory.get_surface_dirt_color(dominant_surface)
			_dirt_tint = _dirt_tint.lerp(target_tint, clampf(dt * 0.85, 0.0, 1.0))
			var dmg_f: float = (1.0 - damage.overall_integrity()) if damage != null else 0.0
			_edge_wear = maxf(_edge_wear, dmg_f)
			apply_wear_state(_dirt_wear, _edge_wear, _dirt_tint)

	# Exhaust anti-lag backfire flame pulse & active cyan-blue N2O jet flames (S2.3.2)
	if telemetry.rpm > 5000.0 and _prev_throttle > 0.65 and input.throttle < 0.25:
		_backfire_timer = 0.14
	_prev_throttle = input.throttle
	if _backfire_timer > 0.0:
		_backfire_timer = maxf(_backfire_timer - dt, 0.0)
	var n2o_firing: bool = telemetry.nitrous_active
	var flame_on: bool = n2o_firing or (_backfire_timer > 0.01)
	var flame_scale: float = 1.65 if n2o_firing else clampf(_backfire_timer / 0.14, 0.2, 1.0)
	if exhaust_flame_material != null:
		if n2o_firing:
			exhaust_flame_material.albedo_color = Color(0.24, 0.80, 1.0)
			exhaust_flame_material.emission = Color(0.16, 0.68, 1.0)
			exhaust_flame_material.emission_energy_multiplier = 7.2
		else:
			exhaust_flame_material.albedo_color = Color(1.0, 0.56, 0.14)
			exhaust_flame_material.emission = Color(1.0, 0.45, 0.08)
			exhaust_flame_material.emission_energy_multiplier = 4.8
	for flame: MeshInstance3D in exhaust_flames:
		flame.visible = flame_on
		if flame_on:
			flame.scale = Vector3(1.15 if n2o_firing else 1.0, flame_scale, 1.15 if n2o_firing else 1.0)

	# Sync interior steering wheel to actual front wheel knuckle angle (reflects Ackermann + countersteer)
	var avg_knuckle_rad: float = 0.0
	if telemetry.wheel_states.size() >= 2:
		avg_knuckle_rad = 0.5 * (telemetry.wheel_states[0].steer_angle_rad + telemetry.wheel_states[1].steer_angle_rad)
	var max_steer_rad: float = maxf(deg_to_rad(config.max_steer_angle_deg), 0.1)
	var steer_norm: float = clampf(-avg_knuckle_rad / max_steer_rad, -1.0, 1.0)
	if absf(avg_knuckle_rad) < 0.001:
		steer_norm = clampf(input.steer, -1.0, 1.0)
	var target_sw_rot: float = -steer_norm * MAX_STEERING_WHEEL_RAD
	steering_wheel.rotation.z = lerpf(steering_wheel.rotation.z, target_sw_rot, clampf(dt * 18.0, 0.0, 1.0))

	# Animated driver/co-driver head anticipation, brake/accel pitch nod, handbrake lever pull, and dash shift light bar
	if driver_head != null:
		var target_yaw: float = -steer_norm * 0.28
		var target_lean: float = clampf(-telemetry.slip_angle_rad * 0.25, -0.18, 0.18)
		var target_pitch_nod: float = clampf((input.brake - input.throttle * 0.45) * 0.10, -0.06, 0.12)
		driver_head.rotation.y = lerpf(driver_head.rotation.y, target_yaw, clampf(dt * 10.0, 0.0, 1.0))
		driver_head.rotation.z = lerpf(driver_head.rotation.z, target_lean, clampf(dt * 10.0, 0.0, 1.0))
		driver_head.rotation.x = lerpf(driver_head.rotation.x, target_pitch_nod, clampf(dt * 10.0, 0.0, 1.0))
	if codriver_head != null:
		var co_lean: float = clampf(-telemetry.slip_angle_rad * 0.20, -0.14, 0.14)
		codriver_head.rotation.x = lerpf(codriver_head.rotation.x, -0.16, clampf(dt * 6.0, 0.0, 1.0)) # Looking at pace notes
		codriver_head.rotation.z = lerpf(codriver_head.rotation.z, co_lean, clampf(dt * 8.0, 0.0, 1.0))
	if handbrake_lever != null:
		var target_hb: float = clampf(input.handbrake, 0.0, 1.0) * 0.58
		handbrake_lever.rotation.x = lerpf(handbrake_lever.rotation.x, target_hb, clampf(dt * 20.0, 0.0, 1.0))
	if dash_shift_material != null:
		var rpm_ratio: float = clampf((telemetry.rpm - config.idle_rpm) / maxf(config.redline_rpm - config.idle_rpm, 1.0), 0.0, 1.0)
		var shift_col: Color = Color(0.12, 0.85, 0.24)
		if rpm_ratio > 0.86:
			shift_col = Color(0.95, 0.12, 0.08)
		elif rpm_ratio > 0.68:
			shift_col = Color(0.95, 0.68, 0.10)
		dash_shift_material.albedo_color = shift_col
		dash_shift_material.emission = shift_col
		dash_shift_material.emission_energy_multiplier = lerpf(0.6, 2.8, rpm_ratio)
	var cp_state: Dictionary = CockpitInteriorBuilder.update_cockpit_telemetry(_cockpit_handles, telemetry, config, _prev_gear, _shifter_kick_s, dt)
	_prev_gear = int(cp_state["gear"])
	_shifter_kick_s = float(cp_state["kick_s"])

	var precip: float = maxf(weather.rain_intensity, weather.snow_intensity) if weather != null else 0.0
	if precip > 0.12:
		var speed_hz: float = lerpf(1.2, 2.8, precip)
		_wiper_phase = fposmod(_wiper_phase + dt * speed_hz * TAU, TAU)
		var sweep: float = (0.5 - 0.5 * cos(_wiper_phase)) * WIPER_SWEEP_RAD
		wiper_left.rotation = Vector3(0.0, 0.0, sweep)
		wiper_right.rotation = Vector3(0.0, 0.0, sweep)
	else:
		wiper_left.rotation.z = move_toward(wiper_left.rotation.z, 0.0, 4.0 * dt)
		wiper_right.rotation.z = move_toward(wiper_right.rotation.z, 0.0, 4.0 * dt)

	_indicator_phase = fposmod(_indicator_phase + dt * 1.8 * TAU, TAU)
	var blink_on: bool = sin(_indicator_phase) >= 0.0
	var emergency_brake: bool = input.brake > 0.85 and telemetry.speed_mps > 12.0
	brake_light_material.emission_energy_multiplier = (
		(5.0 if blink_on else 2.2) if emergency_brake
		else (3.8 if input.brake > 0.08 else 0.35)
	)
	if _lod2_proxy_mat != null:
		_lod2_proxy_mat.set_shader_parameter("brake_energy", brake_light_material.emission_energy_multiplier)
		_lod2_proxy_mat.set_shader_parameter("headlight_energy", 2.4 if headlights_on else 0.45)
	reverse_light_material.emission_energy_multiplier = 2.8 if telemetry.gear == -1 else 0.0

	var ind_l_active: bool = emergency_brake or input.steer < -0.55
	var ind_r_active: bool = emergency_brake or input.steer > 0.55
	indicator_left_material.emission_energy_multiplier = 3.6 if (ind_l_active and blink_on) else 0.0
	indicator_right_material.emission_energy_multiplier = 3.6 if (ind_r_active and blink_on) else 0.0

	var need_fog_light: bool = weather != null and (weather.rain_intensity > 0.35 or weather.fog_density_mult > 2.5)
	rain_fog_light_material.emission_energy_multiplier = 4.2 if need_fog_light else 0.0

	_headlights_enabled = headlights_on
	var hl_health: float = damage.headlights if damage != null else 1.0
	var hl_energy: float = (11.5 * hl_health) if (_headlights_enabled and hl_health > 0.15) else 0.0
	if _headlights_enabled and hl_health > 0.15 and hl_health < 0.65:
		_flicker_phase = fposmod(_flicker_phase + dt * 19.0 * TAU, TAU)
		if sin(_flicker_phase) * cos(_flicker_phase * 2.3) > 0.45:
			hl_energy *= 0.25
	var pod_energy: float = (16.0 * hl_health) if (_is_player_rig and high_beam_enabled and _headlights_enabled and hl_health > 0.15) else 0.0
	headlight_lens_material.emission_energy_multiplier = 3.2 if pod_energy > 0.1 else (2.4 if hl_energy > 0.1 else 0.45)
	for spot: SpotLight3D in headlights:
		spot.light_energy = hl_energy
	if rally_pod_spot != null:
		rally_pod_spot.light_energy = pod_energy

	var mist_val: float = 0.30
	if weather != null:
		mist_val = clampf(0.28 + weather.rain_intensity * 0.55 + weather.snow_intensity * 0.65 + weather.dust_intensity * 0.55 + maxf(weather.fog_density_mult - 1.0, 0.0) * 0.28, 0.22, 1.5)
	var show_cones: bool = _is_player_rig and hl_energy > 0.1
	if _headlight_cone_mat != null:
		_headlight_cone_mat.set_shader_parameter("mist_strength", mist_val)
	for cone: MeshInstance3D in _low_beam_cones:
		cone.visible = show_cones
	if _rally_pod_cone_mat != null:
		_rally_pod_cone_mat.set_shader_parameter("mist_strength", mist_val)
	if _rally_pod_cone != null:
		_rally_pod_cone.visible = show_cones and pod_energy > 0.1

	# Dynamic crimson brake-light asphalt bounce (visible behind car at night/dusk or hard braking)
	if brake_bounce_light != null:
		var brk_active: bool = input.brake > 0.08
		if _is_player_rig and brk_active:
			var b_scale: float = (1.35 if (emergency_brake and blink_on) else 1.0) * (1.0 if _headlights_enabled else 0.42)
			brake_bounce_light.light_energy = 2.4 * b_scale
			brake_bounce_light.visible = true
		else:
			brake_bounce_light.light_energy = 0.0
			brake_bounce_light.visible = false

	# Dynamic brake-disc thermal glow under hard braking at speed
	if input.brake > 0.30 and telemetry.speed_mps > 7.5:
		_brake_heat = clampf(_brake_heat + dt * input.brake * clampf(telemetry.speed_mps / 28.0, 0.25, 1.5) * 0.95, 0.0, 1.0)
	else:
		_brake_heat = clampf(_brake_heat - dt * (0.28 + clampf(telemetry.speed_mps / 60.0, 0.0, 0.45)), 0.0, 1.0)
	for dm: StandardMaterial3D in _brake_disc_materials:
		dm.emission_energy_multiplier = _brake_heat * _brake_heat * 3.8

	# Dynamic aero mudflap flex & high-speed flutter
	var spd_norm: float = clampf(telemetry.speed_mps / 42.0, 0.0, 1.0)
	var flap_bend: float = spd_norm * 0.42 + sin(_engine_vib_phase * 0.45) * spd_norm * 0.06
	for mf: Node3D in _mudflap_nodes:
		mf.rotation.x = lerpf(mf.rotation.x, flap_bend, clampf(dt * 12.0, 0.0, 1.0))

	# Dynamic whip-antenna flex under acceleration/braking & airflow
	if _roof_antenna != null:
		var ant_target_x: float = clampf(spd_norm * 0.36 + input.throttle * 0.14 - input.brake * 0.24, -0.22, 0.55)
		var ant_target_z: float = clampf(-telemetry.slip_angle_rad * 0.45, -0.28, 0.28)
		_roof_antenna.rotation.x = lerpf(_roof_antenna.rotation.x, ant_target_x, clampf(dt * 10.0, 0.0, 1.0))
		_roof_antenna.rotation.z = lerpf(_roof_antenna.rotation.z, ant_target_z, clampf(dt * 10.0, 0.0, 1.0))


func set_high_beams(enabled: bool) -> void:
	high_beam_enabled = enabled


func is_high_beam_enabled() -> bool:
	return high_beam_enabled


func _build_headlight_cone(cone_name: String, near_r: float, far_r: float, length_m: float, mat: ShaderMaterial) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = cone_name
	var cm: CylinderMesh = CylinderMesh.new()
	cm.top_radius = far_r
	cm.bottom_radius = near_r
	cm.height = length_m
	cm.radial_segments = 16
	cm.rings = 1
	cm.cap_top = false
	cm.cap_bottom = false
	cm.material = mat
	# Shift local origin so narrow tip (bottom_radius) starts at lens (y=0) and extends forward along +Y
	# (rotated -97 deg X => +Y aims forward along -Z, pitched 7 deg downward onto the road)
	var child_mesh: MeshInstance3D = MeshInstance3D.new()
	child_mesh.name = cone_name + "_Mesh"
	child_mesh.mesh = cm
	child_mesh.position = Vector3(0.0, length_m * 0.5, 0.0)
	child_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.add_child(child_mesh)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


func apply_livery_colors(primary: Color, secondary: Color, metallic: float = 0.58, roughness: float = 0.20) -> void:
	_base_paint_color = PbrMaterialFactory.clamp_pbr_albedo(primary)
	var m_clamped: float = clampf(metallic, 0.0, 1.0)
	var r_clamped: float = clampf(roughness, 0.08, 0.92)
	paint_material.albedo_color = _base_paint_color
	paint_material.metallic = m_clamped
	paint_material.roughness = r_clamped
	if wear_shader_material != null:
		wear_shader_material.set_shader_parameter("albedo_color", _base_paint_color)
		wear_shader_material.set_shader_parameter("metallic_val", m_clamped)
		wear_shader_material.set_shader_parameter("roughness_val", r_clamped)
	if _lod2_proxy_mat != null:
		_lod2_proxy_mat.set_shader_parameter("body_color", _base_paint_color)
	secondary_paint_material.albedo_color = PbrMaterialFactory.clamp_pbr_albedo(secondary)


func apply_wheel_rim_color(rim_color: Color) -> void:
	var col: Color = PbrMaterialFactory.clamp_pbr_albedo(rim_color)
	for spindle: Node3D in wheel_spindles:
		if spindle == null:
			continue
		for child: Node in spindle.get_children():
			var nm: String = String(child.name)
			if nm.begins_with("RimSpoke_") or nm == "RimHub" or nm == "RimOpenBarrel":
				var mi: MeshInstance3D = child as MeshInstance3D
				if mi != null and mi.mesh != null and mi.mesh.get_surface_count() > 0:
					var sm: StandardMaterial3D = mi.mesh.surface_get_material(0) as StandardMaterial3D
					if sm != null:
						var dup: StandardMaterial3D = sm.duplicate() as StandardMaterial3D
						dup.albedo_color = col
						mi.material_override = dup


func set_mudflaps_visible(visible_on: bool) -> void:
	for mf: Node3D in _mudflap_nodes:
		if mf != null:
			mf.visible = visible_on


func apply_wear_state(dirt_amount: float, edge_wear_amount: float, dirt_color: Color = Color(0.42, 0.34, 0.24)) -> void:
	_dirt_wear = clampf(dirt_amount, 0.0, 1.0)
	_edge_wear = clampf(edge_wear_amount, 0.0, 1.0)
	_dirt_tint = dirt_color
	if paint_material == null:
		return
	var wear_f: float = clampf(maxf(_edge_wear, _dirt_wear * 0.65), 0.0, 1.0)
	paint_material.clearcoat = lerpf(0.98, 0.40, wear_f)
	paint_material.clearcoat_roughness = lerpf(0.04, 0.48, wear_f)
	paint_material.roughness = clampf(lerpf(0.22, 0.72, wear_f), 0.15, 0.85)
	paint_material.albedo_color = PbrMaterialFactory.clamp_pbr_albedo(
		_base_paint_color.lerp(_dirt_tint, _dirt_wear * 0.38).lerp(Color(0.32, 0.19, 0.14), _edge_wear * 0.22)
	)
	if wear_f > 0.08:
		paint_material.detail_enabled = true
		paint_material.detail_albedo = PbrMaterialFactory.get_edge_wear_grime_texture()
		paint_material.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MIX
		paint_material.detail_uv_layer = BaseMaterial3D.DETAIL_UV_1
	else:
		paint_material.detail_enabled = false
	PbrMaterialFactory.update_vehicle_wear_mask(wear_shader_material, _dirt_wear, _edge_wear, _dirt_tint, _wetness_sheen)


func get_dirt_wear() -> float:
	return _dirt_wear


func get_edge_wear() -> float:
	return _edge_wear


func get_wetness_sheen() -> float:
	return _wetness_sheen


func get_wear_shader_material() -> ShaderMaterial:
	return wear_shader_material


func set_damage_tilt(pitch_rad: float, roll_rad: float) -> void:
	_damage_tilt = Vector2(clampf(pitch_rad, -0.06, 0.06), clampf(roll_rad, -0.06, 0.06))


func reset_wear() -> void:
	_dirt_wear = 0.0
	_edge_wear = 0.0
	_wetness_sheen = 0.0
	_dirt_tint = Color(0.42, 0.34, 0.24)
	_damage_tilt = Vector2.ZERO
	if paint_material != null:
		paint_material.albedo_color = _base_paint_color
		paint_material.roughness = 0.22
		paint_material.clearcoat = 0.98
		paint_material.clearcoat_roughness = 0.04
		paint_material.detail_enabled = false
	PbrMaterialFactory.update_vehicle_wear_mask(wear_shader_material, 0.0, 0.0, _dirt_tint, 0.0)


func _batch_static_rig_meshes() -> void:
	var keep_body: Array[String] = [
		"RearPlate", "ArchRearPlate", "DoorNumber_L", "DoorNumber_R",
		"RoofNumberPlate", "ArchDoorNum_-1", "ArchDoorNum_1",
		"RoofAntenna", "DiffuserFin_0", "WingGurneyFlap",
		"SteeringWheel", "DriverHead", "CodriverHead", "HandbrakeLever", "DashShiftLight",
		"WiperLeft", "WiperRight",
	]
	for sub_name: String in ["ExteriorTrim", "UnderbodyAndLiners", "ArchetypeFascia", "PanelSeamsAndDecals"]:
		var sub: Node3D = body_root.find_child(sub_name, true, false) as Node3D
		if sub != null:
			_merge_static_children_by_material(sub, keep_body, sub_name + "_Batch")

	var keep_root_body: Array[String] = [
		"SculptedChassis", "GreenhouseGlass", "FarLodProxy", "RearWing",
		"Mudflap_0", "Mudflap_1", "Mudflap_2", "Mudflap_3",
		"ExhaustFlame_L", "ExhaustFlame_R", "DiffuserFin_0", "RoofAntenna",
		"RearPlate", "ArchRearPlate", "RollCageTopBar",
		"HeadlightCone_L", "HeadlightCone_R", "RallyPodCone",
		"HeadlightCone_L_Mesh", "HeadlightCone_R_Mesh", "RallyPodCone_Mesh",
	]
	_merge_static_children_by_material(body_root, keep_root_body, "BodyTrim_Batch")

	var keep_wheel: Array[String] = ["RimHub", "RimSpoke_0_0", "LugNut_0_0", "BrakeDisc", "BrakeCaliper", "Tyre", "Tire"]
	for spindle: Node3D in wheel_spindles:
		if spindle != null:
			_merge_static_children_by_material(spindle, keep_wheel, "RimSpoke_Batch")

	var keep_arm: Array[String] = ["CoiloverDamper"]
	for arm: Node3D in suspension_arms:
		if arm != null:
			_merge_static_children_by_material(arm, keep_arm, "Susp_Batch")


func _merge_static_children_by_material(parent_node: Node3D, keep_names: Array[String], batch_prefix: String) -> void:
	var to_merge: Array[MeshInstance3D] = []
	for child: Node in parent_node.get_children():
		var mi: MeshInstance3D = child as MeshInstance3D
		if mi == null or not mi.visible or mi.mesh == null or mi.get_child_count() > 0:
			continue
		var nm: String = String(mi.name)
		if nm in keep_names or nm.begins_with("Tyre") or nm.begins_with("Tire"):
			continue
		# Preserve dynamic emissive lights & brake discs
		var mat0: Material = mi.get_active_material(0)
		if (
			mat0 == brake_light_material
			or mat0 == reverse_light_material
			or mat0 == headlight_lens_material
			or mat0 == indicator_left_material
			or mat0 == indicator_right_material
			or mat0 == rain_fog_light_material
			or mat0 == dash_shift_material
			or mat0 == exhaust_flame_material
		):
			continue
		to_merge.append(mi)
	if to_merge.size() < 2:
		return

	var groups: Dictionary = {} # Material -> Array[MeshInstance3D]
	for mi: MeshInstance3D in to_merge:
		var mat: Material = mi.get_active_material(0)
		if not groups.has(mat):
			groups[mat] = []
		(groups[mat] as Array).append(mi)

	var batch_idx: int = 0
	for mat_key: Variant in groups.keys():
		var list: Array = groups[mat_key] as Array
		if list.size() < 2:
			continue
		var st: SurfaceTool = SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for mi_v: Variant in list:
			var mi: MeshInstance3D = mi_v as MeshInstance3D
			for si: int in range(mi.mesh.get_surface_count()):
				st.append_from(mi.mesh, si, mi.transform)
		var merged: ArrayMesh = st.commit()
		if merged != null and merged.get_surface_count() > 0:
			var mat_obj: Material = mat_key as Material
			if mat_obj != null:
				merged.surface_set_material(0, mat_obj)
			var batch_mi: MeshInstance3D = MeshInstance3D.new()
			batch_mi.name = "%s_%d" % [batch_prefix, batch_idx]
			batch_idx += 1
			batch_mi.mesh = merged
			batch_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent_node.add_child(batch_mi)
			for mi_v: Variant in list:
				var mi: MeshInstance3D = mi_v as MeshInstance3D
				parent_node.remove_child(mi)
				mi.free()


func _collect_lod_groups() -> void:
	_lod_micro_nodes.clear()
	_lod_mid_nodes.clear()
	_lod_core_nodes.clear()
	_classify_lod_subtree(self)


func _classify_lod_subtree(node: Node) -> void:
	if node == far_lod_proxy or node == contact_shadow_quad:
		return
	var gi: GeometryInstance3D = node as GeometryInstance3D
	if gi != null:
		var nm: String = String(node.name)
		var parent_nm: String = String(node.get_parent().name) if node.get_parent() != null else ""
		if (
			parent_nm == "PanelSeamsAndDecals"
			or parent_nm == "WiperLeft"
			or parent_nm == "WiperRight"
			or nm.begins_with("RimSpoke_")
			or nm.begins_with("LugNut_")
			or nm.begins_with("Coilover")
			or nm.begins_with("CoilSpringRing_")
			or nm.begins_with("FlareRivet_")
			or nm.begins_with("RearLouver_")
			or nm.begins_with("MudflapBar_")
			or nm == "SwayEndlink"
			or nm == "RearHatchSeam"
			or nm == "RearTowStrap"
			or nm == "BrakeRotorHat"
			or nm == "RoofAntenna"
			or nm.begins_with("Mirror_")
		):
			_lod_micro_nodes.append(gi)
		elif (
			parent_nm == "ExteriorTrim"
			or parent_nm == "UnderbodyAndLiners"
			or parent_nm == "SteeringWheel"
			or nm == "BrakeDisc"
			or nm == "BrakeCaliper"
			or nm.begins_with("Mudflap_")
			or nm.begins_with("DiffuserFin_")
			or nm.begins_with("WingCenterMount")
			or nm == "WingGurneyFlap"
			or nm == "RearWishboneLeg"
			or nm.begins_with("SideSkirt")
			or nm.begins_with("HoodVent")
			or nm == "FrontSplitter"
			or nm == "FrontGrille"
			or nm == "RoofAirScoop"
			or nm == "RearDiffuser"
		):
			_lod_mid_nodes.append(gi)
		else:
			_lod_core_nodes.append(gi)
	for child: Node in node.get_children():
		_classify_lod_subtree(child)


static func _should_cast_car_shadow(gi: GeometryInstance3D, is_player: bool) -> bool:
	var nm: String = String(gi.name)
	if nm == "SculptedChassis" or nm == "WingAeroMesh":
		return true
	if is_player and (nm.begins_with("Tyre") or nm.begins_with("Tire")):
		return true
	return false


func apply_lod_policy(tier: RallyEnums.QualityTier, is_player: bool = false) -> void:
	_lod_tier = tier
	_is_player_rig = is_player
	var cp_root: Node3D = _cockpit_handles.get("root") as Node3D
	if cp_root != null:
		cp_root.visible = is_player
	# Skip interior cockpit draw calls on distant/AI opponent rigs
	for int_name: String in ["DashboardCowl", "DashShiftBar", "DriverTorso", "CoDriverTorso", "DriverSeatBase", "CoDriverSeatBase", "PaceNoteBinder", "SequentialShifter", "HandbrakeLever"]:
		var int_n: Node3D = body_root.get_node_or_null(int_name) as Node3D if body_root != null else null
		if int_n != null:
			int_n.visible = is_player
	lod_config = LodChainConfig.new().scaled_for_tier(tier)

	if is_player:
		for g_list: Array[GeometryInstance3D] in [_lod_micro_nodes, _lod_mid_nodes, _lod_core_nodes]:
			for gi: GeometryInstance3D in g_list:
				gi.visibility_range_begin = 0.0
				gi.visibility_range_end = 0.0
				gi.visibility_range_begin_margin = 0.0
				gi.visibility_range_end_margin = 0.0
				gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
				gi.cast_shadow = (
					GeometryInstance3D.SHADOW_CASTING_SETTING_ON
					if (g_list == _lod_core_nodes and _should_cast_car_shadow(gi, true))
					else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				)
		if far_lod_proxy != null:
			far_lod_proxy.visible = false
		return

	# AI opponent cars do not need interior dashboards or underbody subframes rendered from exterior views
	if body_root != null:
		for ai_hide: String in ["CockpitInterior", "UnderbodyAndLiners"]:
			var hn: Node3D = body_root.find_child(ai_hide, true, false) as Node3D
			if hn != null:
				hn.visible = false

	_apply_vis_range(_lod_micro_nodes, 0.0, lod_config.lod0_end_m, lod_config.fade_margin_m, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	_apply_vis_range(_lod_mid_nodes, 0.0, lod_config.lod1_end_m, lod_config.fade_margin_m, GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
	for gi: GeometryInstance3D in _lod_core_nodes:
		gi.visibility_range_begin = 0.0
		gi.visibility_range_end = lod_config.lod2_end_m
		gi.visibility_range_begin_margin = 0.0
		gi.visibility_range_end_margin = lod_config.fade_margin_m
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		gi.cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			if _should_cast_car_shadow(gi, false)
			else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)

	if far_lod_proxy != null:
		far_lod_proxy.visible = true
		far_lod_proxy.visibility_range_begin = lod_config.lod2_end_m
		far_lod_proxy.visibility_range_end = lod_config.lod3_end_m
		far_lod_proxy.visibility_range_begin_margin = lod_config.fade_margin_m
		far_lod_proxy.visibility_range_end_margin = lod_config.fade_margin_m
		far_lod_proxy.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		far_lod_proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## S7.2.1 — Ultra-lean 1-draw-call proxy mode for outer grid AI cars (keeps 12-car grids <= 650 DC).
func enable_compact_grid_proxy() -> void:
	for child: Node in body_root.get_children():
		if child != far_lod_proxy and child is Node3D:
			(child as Node3D).visible = false
	for sp: Node3D in wheel_spindles:
		if sp != null:
			sp.visible = false
	for arm: Node3D in suspension_arms:
		if arm != null:
			arm.visible = false
	if contact_shadow_quad != null:
		contact_shadow_quad.visible = false
	if far_lod_proxy != null:
		far_lod_proxy.visible = true
		far_lod_proxy.visibility_range_begin = 0.0
		far_lod_proxy.visibility_range_end = lod_config.lod3_end_m
		far_lod_proxy.visibility_range_begin_margin = 0.0
		far_lod_proxy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _apply_vis_range(
	nodes: Array[GeometryInstance3D],
	range_begin: float,
	range_end: float,
	margin: float,
	shadow_mode: GeometryInstance3D.ShadowCastingSetting
) -> void:
	for gi: GeometryInstance3D in nodes:
		gi.visibility_range_begin = range_begin
		gi.visibility_range_end = range_end
		gi.visibility_range_begin_margin = margin if range_begin > 0.0 else 0.0
		gi.visibility_range_end_margin = margin
		gi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
		gi.cast_shadow = shadow_mode


func get_lod2_proxy_material() -> ShaderMaterial:
	return _lod2_proxy_mat


func get_lod_stats() -> Dictionary:
	return {
		"is_player": _is_player_rig,
		"tier": int(_lod_tier),
		"micro_nodes": _lod_micro_nodes.size(),
		"mid_nodes": _lod_mid_nodes.size(),
		"core_nodes": _lod_core_nodes.size(),
		"lod0_end_m": lod_config.lod0_end_m,
		"lod1_end_m": lod_config.lod1_end_m,
		"lod2_end_m": lod_config.lod2_end_m,
		"lod3_end_m": lod_config.lod3_end_m,
		"mesh_cache": RallyCarMeshBuilder.get_cache_stats(),
	}


static func _get_contact_shadow_texture() -> Texture2D:
	var key: String = "__car_contact_shadow_v2"
	if PbrMaterialFactory._tex_cache.has(key):
		return PbrMaterialFactory._tex_cache[key] as Texture2D
	var sz: int = 128
	var img: Image = Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	var tyre_uvs: Array[Vector2] = [
		Vector2(-0.62, -0.56),
		Vector2( 0.62, -0.56),
		Vector2(-0.62,  0.56),
		Vector2( 0.62,  0.56),
	]
	for py: int in range(sz):
		var v: float = (float(py) + 0.5) / float(sz) * 2.0 - 1.0
		for px: int in range(sz):
			var u: float = (float(px) + 0.5) / float(sz) * 2.0 - 1.0
			# Soft diffused underbody occlusion matching WRC car footprint
			var dx: float = maxf(absf(u) - 0.36, 0.0) / 0.64
			var dy: float = maxf(absf(v) - 0.42, 0.0) / 0.58
			var d: float = sqrt(dx * dx + dy * dy)
			var body_a: float = clampf(1.0 - d, 0.0, 1.0)
			var alpha: float = body_a * body_a * 0.88
			# Sharp dark tyre contact-patch AO lobes anchoring all four wheels to the road
			for t_uv: Vector2 in tyre_uvs:
				var tu: float = (u - t_uv.x) / 0.22
				var tv: float = (v - t_uv.y) / 0.24
				var td: float = tu * tu + tv * tv
				if td < 1.0:
					var ta: float = (1.0 - td)
					alpha = maxf(alpha, ta * ta * 0.98)
			img.set_pixel(px, py, Color(0.0, 0.0, 0.0, clampf(alpha, 0.0, 1.0)))
	var tex: ImageTexture = ImageTexture.create_from_image(img)
	PbrMaterialFactory._tex_cache[key] = tex
	return tex


static func _build_rear_aero_and_fasteners(
	parent: Node3D,
	wing_node: Node3D,
	carbon_mat: Material,
	metal_mat: Material,
	accent_mat: Material
) -> void:
	# 6 vertical carbon diffuser strakes visible from chase camera
	var fin_xs: Array[float] = [-0.58, -0.36, -0.14, 0.14, 0.36, 0.58]
	for fi: int in range(fin_xs.size()):
		var fx: float = fin_xs[fi]
		var fin: MeshInstance3D = _add_box(parent, "DiffuserFin_%d" % fi, Vector3(0.018, 0.14, 0.18), Vector3(fx, -0.025, 2.09), carbon_mat)
		fin.rotation_degrees.x = -10.0

	# Upper trailing-edge Gurney flap & metal stanchion mounts on rear wing
	if wing_node != null:
		_add_box(wing_node, "WingGurneyFlap", Vector3(1.52, 0.036, 0.024), Vector3(0.0, 0.085, 0.24), carbon_mat)
		_add_box(wing_node, "WingCenterMountL", Vector3(0.028, 0.24, 0.08), Vector3(-0.32, -0.11, 0.04), metal_mat)
		_add_box(wing_node, "WingCenterMountR", Vector3(0.028, 0.24, 0.08), Vector3(0.32, -0.11, 0.04), metal_mat)

	# Rear bumper aero louver vents & widebody arch fastener rivets (L/R)
	for side: float in [-1.0, 1.0]:
		var tag: String = "L" if side < 0.0 else "R"
		for lv: int in range(3):
			var slat: MeshInstance3D = _add_box(
				parent,
				"RearLouver_%s_%d" % [tag, lv],
				Vector3(0.14, 0.018, 0.035),
				Vector3(side * 0.72, 0.18 + float(lv) * 0.045, 2.055),
				carbon_mat
			)
			slat.rotation_degrees.z = side * -6.0
		_add_box(parent, "MudflapBar_%s" % tag, Vector3(0.28, 0.022, 0.034), Vector3(side * 0.86, -0.055, 1.66), metal_mat)
		for ri: int in range(5):
			var ang: float = lerpf(0.35, 2.79, float(ri) / 4.0)
			var rz: float = RallyCarMeshBuilder.REAR_AXLE_Z + cos(ang) * 0.45
			var ry: float = 0.02 + sin(ang) * 0.42
			_add_box(parent, "FlareRivet_%s_%d" % [tag, ri], Vector3(0.018, 0.018, 0.018), Vector3(side * 0.995, ry, rz), metal_mat)

	# Recessed rear hatch seam & motorsport tow strap loop
	_add_box(parent, "RearHatchSeam", Vector3(1.18, 0.012, 0.022), Vector3(0.0, 0.56, 1.98), carbon_mat)
	_add_box(parent, "RearTowStrap", Vector3(0.055, 0.095, 0.02), Vector3(0.34, 0.02, 2.13), accent_mat)


static func _add_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
	var mi: MeshInstance3D = MeshInstance3D.new()
	mi.name = node_name
	var box: BoxMesh = BoxMesh.new()
	box.size = size
	box.material = mat
	mi.mesh = box
	mi.position = pos
	parent.add_child(mi)
	return mi
