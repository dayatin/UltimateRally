extends RefCounted

## S0.3.2 — End-to-End Garage -> SaveManager -> StageLaunchConfig -> RallyStage
## VehicleBuildSpec Persistence Parity Integration Test (EC-11 / QG-11).

var _tree: SceneTree


func set_scene_tree(tree: SceneTree) -> void:
	_tree = tree


func _cleanup_save(save_path: String) -> void:
	for suf: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(save_path + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path + suf))


func test_garage_to_stage_persistence_procedural_and_glb_parity() -> String:
	var test_save: String = "user://test_saves/garage_stage_parity.json"
	_cleanup_save(test_save)

	# 1. Customize a procedural WRC car in Garage, save atomically, and launch live stage
	var garage_packed: PackedScene = load("res://scenes/garage/garage_menu.tscn") as PackedScene
	var stage_packed: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	if garage_packed == null or stage_packed == null:
		return "Failed to load garage_menu.tscn or rally_stage.tscn"

	var garage: Node3D = garage_packed.instantiate() as Node3D
	garage.save_path = test_save
	_tree.root.add_child(garage)
	await _tree.physics_frame

	var target_proc_id: StringName = &"rally_fwd_junior"
	garage.select_vehicle_preview(target_proc_id)
	garage.apply_livery_preset(1) # Nordic Blue
	garage.apply_wheel_finish("Gold", Color(0.88, 0.70, 0.20))
	garage.current_tuning.rear_wing_installed = false
	garage.current_tuning.mudflaps_installed = false
	var proc_spec_edit: VehicleBuildSpec = garage.profile.get_build_spec(target_proc_id)
	proc_spec_edit.plate_text = "NY-909"
	garage.profile.set_build_spec(proc_spec_edit)
	garage._refresh_rig_visuals()
	var saved_proc: bool = garage.save_current_setup()
	garage.queue_free()
	await _tree.physics_frame

	if not saved_proc:
		_cleanup_save(test_save)
		return "Failed to save procedural VehicleBuildSpec from Garage"

	var loaded_proc: Dictionary = SaveManager.load_profile(test_save)
	var prof_proc: SaveProfileData = loaded_proc["profile"] as SaveProfileData
	var persisted_proc_spec: VehicleBuildSpec = prof_proc.get_build_spec(target_proc_id)
	if persisted_proc_spec.plate_text != "NY-909":
		_cleanup_save(test_save)
		return "Procedural plate did not persist through SaveManager: got '%s'" % persisted_proc_spec.plate_text

	StageLaunchConfig.configure_endless()
	StageLaunchConfig.player_build_spec = persisted_proc_spec
	var stage1: Node3D = stage_packed.instantiate() as Node3D
	_tree.root.add_child(stage1)
	await _tree.physics_frame

	var p_rig: RallyVehicleRig = stage1.player_rig
	var proc_plate_ok: bool = (p_rig != null and p_rig.applied_plate_text == "NY-909")
	var proc_wing_ok: bool = (p_rig != null and p_rig.rear_wing != null and not p_rig.rear_wing.visible)
	var proc_spec_ok: bool = (p_rig != null and p_rig.applied_build_spec != null and p_rig.applied_build_spec.vehicle_id == target_proc_id)
	stage1.queue_free()
	await _tree.physics_frame
	WorldOrigin.reset_origin()

	if not proc_plate_ok or not proc_wing_ok or not proc_spec_ok:
		_cleanup_save(test_save)
		StageLaunchConfig.configure_endless()
		return "Procedural stage parity failed (plate_ok=%s wing_ok=%s spec_ok=%s)" % [str(proc_plate_ok), str(proc_wing_ok), str(proc_spec_ok)]

	# 2. Select & customize a CC0 GLB vehicle in Garage, save, and verify live stage GLB parity
	var garage2: Node3D = garage_packed.instantiate() as Node3D
	garage2.save_path = test_save
	_tree.root.add_child(garage2)
	await _tree.physics_frame

	var target_glb_id: StringName = &"car_ext_quaternius_sportscar"
	garage2.select_vehicle_preview(target_glb_id)
	garage2.apply_livery_preset(2)
	var glb_spec_edit: VehicleBuildSpec = garage2.profile.get_build_spec(target_glb_id)
	glb_spec_edit.plate_text = "DX-442"
	garage2.profile.set_build_spec(glb_spec_edit)
	garage2._refresh_rig_visuals()
	var saved_glb: bool = garage2.save_current_setup()
	garage2.queue_free()
	await _tree.physics_frame

	if not saved_glb:
		_cleanup_save(test_save)
		StageLaunchConfig.configure_endless()
		return "Failed to save CC0 GLB VehicleBuildSpec from Garage"

	var loaded_glb: Dictionary = SaveManager.load_profile(test_save)
	var prof_glb: SaveProfileData = loaded_glb["profile"] as SaveProfileData
	var persisted_glb_spec: VehicleBuildSpec = prof_glb.get_build_spec(target_glb_id)

	StageLaunchConfig.configure_endless()
	StageLaunchConfig.player_build_spec = persisted_glb_spec
	var stage2: Node3D = stage_packed.instantiate() as Node3D
	_tree.root.add_child(stage2)
	await _tree.physics_frame

	var g_ad: GlbVehicleAdapter = stage2.player_glb_adapter
	var glb_loaded_ok: bool = (g_ad != null and g_ad.visible)
	var glb_plate_ok: bool = (g_ad != null and g_ad.applied_plate_text == "DX-442")
	var glb_id_ok: bool = (g_ad != null and g_ad.applied_build_spec != null and g_ad.applied_build_spec.vehicle_id == target_glb_id)

	stage2.queue_free()
	await _tree.physics_frame
	WorldOrigin.reset_origin()
	StageLaunchConfig.player_build_spec = null
	StageLaunchConfig.configure_endless()
	_cleanup_save(test_save)

	if not glb_loaded_ok or not glb_plate_ok or not glb_id_ok:
		return "CC0 GLB stage parity failed (loaded=%s plate=%s id=%s)" % [str(glb_loaded_ok), str(glb_plate_ok), str(glb_id_ok)]
	return ""


func test_showroom_service_bay_and_extended_garage_customization() -> String:
	var test_save: String = "user://test_saves/garage_showroom_s532.json"
	_cleanup_save(test_save)

	var garage_packed: PackedScene = load("res://scenes/garage/garage_menu.tscn") as PackedScene
	var stage_packed: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	if garage_packed == null or stage_packed == null:
		return "Failed to load garage_menu.tscn or rally_stage.tscn"

	var garage: Node3D = garage_packed.instantiate() as Node3D
	garage.save_path = test_save
	_tree.root.add_child(garage)
	await _tree.physics_frame

	# 1. Verify lit motorsport service bay replaced the dark turntable void
	var bay: Node3D = garage.find_child("MotorsportServiceBay", true, false) as Node3D
	if bay == null:
		garage.queue_free()
		_cleanup_save(test_save)
		return "Missing MotorsportServiceBay showroom root"
	var required_nodes: Array[String] = [
		"BayFloor", "WallBackLower", "WallBackSkylight", "BayDoorPanel",
		"ToolCabinet", "TyreRack", "DiagnosticCart", "GarageReflectionProbe",
		"LedTube_0", "Turntable", "BayOverheadLight"
	]
	for rn: String in required_nodes:
		if bay.find_child(rn, true, false) == null:
			garage.queue_free()
			_cleanup_save(test_save)
			return "Service bay missing required node: %s" % rn
	var w_env: WorldEnvironment = bay.find_child("BayEnvironment", true, false) as WorldEnvironment
	if w_env == null or w_env.environment == null or w_env.environment.background_color.get_luminance() < 0.12:
		garage.queue_free()
		_cleanup_save(test_save)
		return "Showroom background is still too dark (expected lit slate >= 0.12 luminance)"

	# 2. Exercise all S5.3.2 customization controls + upgrades
	garage.profile.credits = 25000
	garage.select_vehicle_preview(&"rally_fwd_junior")
	garage.apply_paint_color("Papaya", "e86a17")
	garage.apply_paint_finish(&"pearl")
	garage.apply_custom_plate("UR-07") # Must sanitize away shared UR-07
	var sanitized_plate: String = garage.current_build_spec.plate_text
	if sanitized_plate == "UR-07" or sanitized_plate.is_empty():
		garage.queue_free()
		_cleanup_save(test_save)
		return "UR-07 plate was not sanitized away in Garage"
	garage.apply_custom_plate("NY-777")
	garage.apply_rim_style(&"mesh_gold")
	garage.apply_caliper_color("Cyan", "00a8e8")
	garage.apply_aero_kit(&"widebody_gp")
	garage.apply_window_tint(0.52)
	var n2o_res: Dictionary = garage.buy_upgrade_for_selected("nitrous_level")
	var dif_res: Dictionary = garage.buy_upgrade_for_selected("diff_level")
	if not bool(n2o_res.get("ok", false)) or not bool(dif_res.get("ok", false)):
		garage.queue_free()
		_cleanup_save(test_save)
		return "Failed to purchase nitrous/diff upgrades: n2o=%s diff=%s" % [str(n2o_res), str(dif_res)]
	garage.save_current_setup()
	garage.queue_free()
	await _tree.physics_frame

	# 3. Verify atomic round-trip persistence + live stage parity
	var loaded: Dictionary = SaveManager.load_profile(test_save)
	var prof: SaveProfileData = loaded["profile"] as SaveProfileData
	var spec: VehicleBuildSpec = prof.get_build_spec(&"rally_fwd_junior")
	var ok_fields: bool = (
		spec.paint_hex == "e86a17"
		and spec.paint_finish == &"pearl"
		and spec.plate_text == "NY-777"
		and spec.rim_style == &"mesh_gold"
		and spec.caliper_color_hex == "00a8e8"
		and spec.aero_kit == &"widebody_gp"
		and is_equal_approx(spec.window_tint, 0.52)
		and spec.nitrous_level == 1
		and spec.diff_level == 1
	)
	if not ok_fields:
		_cleanup_save(test_save)
		return "Extended VehicleBuildSpec fields failed persistence: %s" % str(spec.to_dict())

	StageLaunchConfig.configure_endless()
	StageLaunchConfig.player_build_spec = spec
	var stage: Node3D = stage_packed.instantiate() as Node3D
	_tree.root.add_child(stage)
	await _tree.physics_frame

	var rig: RallyVehicleRig = stage.player_rig
	var stage_ok: bool = (
		rig != null
		and rig.applied_plate_text == "NY-777"
		and rig.rear_wing != null and rig.rear_wing.visible
		and rig.rear_wing.scale.x > 1.05
		and rig.caliper_material != null
	)
	stage.queue_free()
	await _tree.physics_frame
	WorldOrigin.reset_origin()
	StageLaunchConfig.player_build_spec = null
	StageLaunchConfig.configure_endless()
	_cleanup_save(test_save)
	if not stage_ok:
		return "Stage did not apply extended widebody/plate/caliper spec"
	return ""
