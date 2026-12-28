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
	garage.current_tuning.spring_stiffness_scale = 1.20
	garage.current_tuning.rear_wing_installed = false
	var up_res: Dictionary = garage.buy_upgrade_for_selected("engine_upgrade_level")
	var specs_updated: bool = garage.car_specs_label.text.contains("ENG:1")
	garage._refresh_rig_visuals()
	var saved_ok: bool = garage.save_current_setup()
	var wing_hidden: bool = not garage.preview_rig.rear_wing.visible

	garage.queue_free()
	await _tree.physics_frame

	var loaded: Dictionary = SaveManager.load_profile(test_save)
	var prof: SaveProfileData = loaded["profile"] as SaveProfileData
	var key: String = String(prof.active_vehicle_id)
	var persisted_tuning: VehicleTuningSetup = VehicleTuningSetup.from_dict(prof.vehicle_tunings.get(key, {}) as Dictionary)

	for suf: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(test_save + suf):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(test_save + suf))

	if not saved_ok or not wing_hidden or not bool(up_res["ok"]) or not specs_updated:
		return "Garage save, upgrade, live specs, or wing update failed"
	if persisted_tuning.livery_name != "Nordic Blue" or not is_equal_approx(persisted_tuning.spring_stiffness_scale, 1.20) or persisted_tuning.engine_upgrade_level != 1:
		return "Garage livery/tuning/upgrade did not persist cleanly (%s, %.2f, eng=%d)" % [persisted_tuning.livery_name, persisted_tuning.spring_stiffness_scale, persisted_tuning.engine_upgrade_level]
	return ""
