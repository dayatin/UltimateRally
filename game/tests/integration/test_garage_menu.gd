extends RefCounted

var _tree: SceneTree


func set_scene_tree(tree: SceneTree) -> void:
	_tree = tree


func test_garage_menu_3d_turntable_livery_and_tuning_persistence() -> String:
	var test_save: String = "user://test_saves/garage_test_profile.json"
	for suf: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(test_save + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save + suf))

	var packed: PackedScene = load("res://scenes/garage/garage_menu.tscn") as PackedScene
	if packed == null:
		return "Failed to load garage_menu.tscn"
	var garage: Node3D = packed.instantiate() as Node3D
	garage.save_path = test_save
	_tree.root.add_child(garage)
	await _tree.physics_frame

	garage.apply_livery_preset(1) # Nordic Blue
	garage.apply_wheel_finish("Gold", Color(0.88, 0.70, 0.20))
	garage.apply_tyre_compound(&"tarmac_soft", "Tarmac Soft")
	garage.current_tuning.spring_stiffness_scale = 1.20
	garage.current_tuning.lsd_lock_ratio = 0.75
	garage.current_tuning.steer_angle_scale = 1.15
	garage.current_tuning.rear_wing_installed = false
	garage.current_tuning.mudflaps_installed = false
	var up_res: Dictionary = garage.buy_upgrade_for_selected("engine_upgrade_level")
	var specs_updated: bool = garage.car_specs_label.text.contains("ENG:1")
	garage._refresh_rig_visuals()
	var saved_ok: bool = garage.save_current_setup()
	var wing_hidden: bool = not garage.preview_rig.rear_wing.visible
	var cfg_tuned: VehicleConfig = garage.current_tuning.apply_to_config(VehicleRoster.get_vehicle_by_id(garage.selected_vehicle_id)["config"] as VehicleConfig)
	var params_applied: bool = is_equal_approx(cfg_tuned.lsd_lock_ratio, 0.75) and cfg_tuned.max_steer_angle_deg > 35.0

	garage.queue_free()
	await _tree.physics_frame

	var loaded: Dictionary = SaveManager.load_profile(test_save)
	var prof: SaveProfileData = loaded["profile"] as SaveProfileData
	var key: String = String(prof.active_vehicle_id)
	var persisted_tuning: VehicleTuningSetup = VehicleTuningSetup.from_dict(prof.vehicle_tunings.get(key, {}) as Dictionary)

	for suf: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(test_save + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save + suf))

	if not saved_ok or not wing_hidden or not bool(up_res["ok"]) or not specs_updated or not params_applied:
		return "Garage save, upgrade, live specs, params, or wing update failed"
	if persisted_tuning.livery_name != "Nordic Blue" or not is_equal_approx(persisted_tuning.spring_stiffness_scale, 1.20) or persisted_tuning.engine_upgrade_level != 1:
		return "Garage livery/tuning/upgrade did not persist cleanly (%s, %.2f, eng=%d)" % [persisted_tuning.livery_name, persisted_tuning.spring_stiffness_scale, persisted_tuning.engine_upgrade_level]
	if not is_equal_approx(persisted_tuning.lsd_lock_ratio, 0.75) or not is_equal_approx(persisted_tuning.steer_angle_scale, 1.15) or persisted_tuning.tyre_compound != &"tarmac_soft" or persisted_tuning.mudflaps_installed:
		return "New Garage controls (LSD/steer/tyre/mudflaps) did not persist cleanly"
	return ""


func test_free_glb_vehicle_selection_persists_without_buy_click() -> String:
	var test_save: String = "user://test_saves/garage_selection_persist.json"
	for suf: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(test_save + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save + suf))

	var packed: PackedScene = load("res://scenes/garage/garage_menu.tscn") as PackedScene
	if packed == null:
		return "Failed to load garage_menu.tscn"
	var garage: Node3D = packed.instantiate() as Node3D
	garage.save_path = test_save
	_tree.root.add_child(garage)
	await _tree.physics_frame

	var target_id: StringName = &"car_ext_quaternius_sportscar"
	garage.select_vehicle_preview(target_id)
	var saved_ok: bool = garage.save_current_setup()
	garage.queue_free()
	await _tree.physics_frame

	var loaded: Dictionary = SaveManager.load_profile(test_save)
	var prof: SaveProfileData = loaded["profile"] as SaveProfileData
	var ok_id: bool = prof.active_vehicle_id == target_id
	var ok_unlocked: bool = target_id in prof.unlocked_vehicles

	for suf: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(test_save + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save + suf))

	if not saved_ok or not ok_unlocked or not ok_id:
		return "Free CC0 vehicle selection did not persist (saved=%s, unlocked=%s, active=%s)" % [
			str(saved_ok), str(ok_unlocked), String(prof.active_vehicle_id)
		]
	return ""


func test_distinct_vehicles_apply_unique_specs_and_models() -> String:
	var ids: Array[StringName] = [&"rally_fwd_junior", &"rally_dune_raider", &"car_ext_quaternius_sportscar"]
	var torques: Array[float] = []
	var glb_loaded: bool = false
	for vid: StringName in ids:
		var entry: Dictionary = VehicleRoster.get_vehicle_by_id(vid)
		var cfg: VehicleConfig = entry["config"] as VehicleConfig
		torques.append(cfg.peak_torque_nm)
		if entry.has("external_glb_path"):
			var ad: GlbVehicleAdapter = GlbVehicleAdapter.new()
			glb_loaded = ad.load_glb_vehicle(
				str(entry["external_glb_path"]),
				float(entry.get("glb_scale", 1.0)),
				float(entry.get("glb_yaw_offset_deg", 180.0))
			)
			ad.free()
	if not (torques[0] < torques[2] and torques[2] < torques[1]):
		return "Expected distinct vehicle torque progression (junior=%.0f, q_gt=%.0f, raider=%.0f)" % [torques[0], torques[2], torques[1]]
	if not glb_loaded:
		return "Expected external CC0 GLB vehicle adapter to load cleanly"
	# Confirm audio synthesizer initializes buses and reacts to telemetry RPM/boost differences
	var synth: VehicleAudioSynthesizer = VehicleAudioSynthesizer.new()
	var t_low: VehicleTelemetry = VehicleTelemetry.new()
	t_low.rpm = 1800.0
	t_low.speed_mps = 12.0
	t_low.boost_bar = 0.2
	t_low.throttle_load = 0.2
	synth.update_from_telemetry(t_low, WeatherState.new(), 0.016)
	var low_gain: float = float(synth.last_mix.get("engine_gain", 0.0))
	var t_high: VehicleTelemetry = VehicleTelemetry.new()
	t_high.rpm = 7200.0
	t_high.speed_mps = 65.0
	t_high.boost_bar = 1.9
	t_high.throttle_load = 1.0
	synth.update_from_telemetry(t_high, WeatherState.new(), 0.016)
	var high_gain: float = float(synth.last_mix.get("engine_gain", 0.0))
	synth.free()
	if high_gain <= low_gain:
		return "Expected higher engine audio gain at high RPM/boost (low=%.3f, high=%.3f)" % [low_gain, high_gain]
	return ""
