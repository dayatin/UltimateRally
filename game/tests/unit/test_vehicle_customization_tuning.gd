extends RefCounted


func test_vehicle_roster_has_four_distinct_rally_classes() -> String:
	var roster: Array[Dictionary] = VehicleRoster.get_all_vehicles()
	if roster.size() < 14:
		return "Expected at least 14 vehicles in roster, got %d" % roster.size()
	var seen_ids: Dictionary = {}
	var seen_styles: Dictionary = {}
	for entry: Dictionary in roster:
		var vid: String = String(entry["id"])
		if seen_ids.has(vid):
			return "Duplicate vehicle id in roster: %s" % vid
		seen_ids[vid] = true
		var cfg: VehicleConfig = entry["config"] as VehicleConfig
		seen_styles[String(cfg.body_style)] = true
	if seen_styles.size() < 6:
		return "Expected at least 6 distinct body archetypes, got %d" % seen_styles.size()
	var starter: Dictionary = VehicleRoster.get_vehicle_by_id(&"rally_fwd_junior")
	var pro: Dictionary = VehicleRoster.get_vehicle_by_id(&"rally_awd_wrc")
	var c_starter: VehicleConfig = starter["config"] as VehicleConfig
	var c_pro: VehicleConfig = pro["config"] as VehicleConfig
	if int(starter["cost"]) != 0 or c_starter.drivetrain != VehicleConfig.DrivetrainType.FWD:
		return "Starter vehicle must be free FWD R2 Junior"
	if c_pro.drivetrain != VehicleConfig.DrivetrainType.AWD or c_pro.peak_torque_nm <= c_starter.peak_torque_nm:
		return "Rally1 Pro must be higher-torque AWD than starter"
	return ""


func test_tuning_applies_to_config_without_mutating_base_and_roundtrips() -> String:
	var base: VehicleConfig = (VehicleRoster.get_vehicle_by_id(&"rally_awd_wrc")["config"] as VehicleConfig)
	var orig_spring: float = base.spring_stiffness_front

	var setup: VehicleTuningSetup = VehicleTuningSetup.new()
	setup.spring_stiffness_scale = 1.25
	setup.final_drive_scale = 1.15
	setup.awd_front_split = 0.35
	setup.rear_wing_installed = false

	var tuned: VehicleConfig = setup.apply_to_config(base)
	if not is_equal_approx(base.spring_stiffness_front, orig_spring):
		return "apply_to_config mutated base blueprint!"
	if not is_equal_approx(tuned.spring_stiffness_front, orig_spring * 1.25):
		return "Tuned spring stiffness not applied"
	if tuned.downforce_coefficient >= base.downforce_coefficient * 0.6:
		return "Removing rear wing should reduce downforce coefficient"

	# Verify rig livery & wing visibility
	var rig: RallyVehicleRig = RallyVehicleRig.new(tuned)
	setup.primary_color = Color(0.1, 0.3, 0.7)
	setup.apply_to_rig(rig)
	var wing_vis: bool = rig.rear_wing.visible
	rig.free()
	if wing_vis:
		return "Expected rear_wing hidden when rear_wing_installed == false"

	# Serialization round-trip + tamper clamping
	var raw: Dictionary = setup.to_dict()
	raw["spring_stiffness_scale"] = 99.0
	var loaded: VehicleTuningSetup = VehicleTuningSetup.from_dict(raw)
	if not is_equal_approx(loaded.spring_stiffness_scale, 1.35):
		return "Tampered spring scale was not clamped to 1.35 (got %.2f)" % loaded.spring_stiffness_scale
	if loaded.rear_wing_installed:
		return "rear_wing_installed did not round-trip"
	return ""


func test_livery_presets_and_corrupt_color_sanitization() -> String:
	var presets: Array[Dictionary] = VehicleTuningSetup.get_livery_presets()
	if presets.size() < 4:
		return "Expected >= 4 factory livery presets, got %d" % presets.size()

	var corrupt: Dictionary = {
		"primary_color": "NOT_A_COLOR!!!",
		"secondary_color": "zzz",
		"wheel_rim_color": "badhex",
	}
	var loaded: VehicleTuningSetup = VehicleTuningSetup.from_dict(corrupt)
	var default_setup: VehicleTuningSetup = VehicleTuningSetup.new()
	if not loaded.primary_color.is_equal_approx(default_setup.primary_color):
		return "Corrupt primary_color did not fall back to default"
	if not loaded.wheel_rim_color.is_equal_approx(default_setup.wheel_rim_color):
		return "Corrupt wheel_rim_color did not fall back to default"
	return ""


func test_vehicle_upgrades_purchase_and_config_scaling() -> String:
	var prof: SaveProfileData = SaveProfileData.new()
	prof.credits = 10000
	var base: VehicleConfig = (VehicleRoster.get_vehicle_by_id(&"rally_fwd_junior")["config"] as VehicleConfig)
	var base_torque: float = base.peak_torque_nm
	var base_brake: float = base.max_brake_torque_nm

	var u1: Dictionary = CareerManager.purchase_upgrade(prof, &"rally_fwd_junior", "engine_upgrade_level")
	var u2: Dictionary = CareerManager.purchase_upgrade(prof, &"rally_fwd_junior", "brake_upgrade_level")
	if not bool(u1["ok"]) or not bool(u2["ok"]) or prof.credits != 5000:
		return "Upgrade purchase failed: %s / %s (credits=%d)" % [str(u1), str(u2), prof.credits]

	var setup: VehicleTuningSetup = VehicleTuningSetup.from_dict(prof.vehicle_tunings["rally_fwd_junior"] as Dictionary)
	var tuned: VehicleConfig = setup.apply_to_config(base)
	if not is_equal_approx(base.peak_torque_nm, base_torque):
		return "Upgrade application mutated base config torque"
	if tuned.peak_torque_nm <= base_torque * 1.04 or tuned.max_brake_torque_nm <= base_brake * 1.05:
		return "Upgrades did not scale tuned vehicle stats"
	return ""


func test_vehicle_build_spec_roundtrip_sanitization_and_config_application() -> String:
	var spec: VehicleBuildSpec = VehicleBuildSpec.new()
	spec.vehicle_id = &"car_ext_quaternius_suv"
	spec.livery_id = &"nordic_blue"
	spec.paint_hex = "#1a52b8"
	spec.secondary_hex = "f0c21a"
	spec.paint_finish = &"pearl"
	spec.plate_text = "dakar-99"
	spec.rim_style = &"mesh_gold"
	spec.rim_color_hex = "d8b434"
	spec.caliper_color_hex = "e02020"
	spec.tyre_compound = &"tarmac_soft"
	spec.aero_kit = &"widebody_gp"
	spec.window_tint = 0.34
	spec.engine_level = 3
	spec.turbo_level = 2
	spec.nitrous_level = 3
	spec.suspension_level = 2
	spec.brake_level = 3
	spec.diff_level = 2

	var raw: Dictionary = spec.to_dict()
	var loaded: VehicleBuildSpec = VehicleBuildSpec.from_dict(raw)
	if loaded.vehicle_id != &"car_ext_quaternius_suv" or loaded.paint_hex != "1a52b8":
		return "VehicleBuildSpec identity/paint failed roundtrip"
	if loaded.plate_text != "DAKAR-99" or loaded.nitrous_level != 3 or loaded.diff_level != 2:
		return "VehicleBuildSpec plate/nitrous/diff failed roundtrip"
	if loaded.paint_finish != &"pearl" or loaded.rim_style != &"mesh_gold" or loaded.aero_kit != &"widebody_gp":
		return "VehicleBuildSpec finish/rim/aero failed roundtrip"

	# Corrupt & legacy UR-07 plate sanitization
	var corrupt: VehicleBuildSpec = VehicleBuildSpec.from_dict({
		"vehicle_id": "rally_awd_wrc",
		"paint_hex": "INVALID",
		"paint_finish": "unknown_finish",
		"plate_text": "UR-07",
		"window_tint": 9.5,
		"nitrous_level": 99,
	})
	if corrupt.plate_text == "UR-07" or corrupt.plate_text.is_empty():
		return "Legacy UR-07 plate must be replaced by a unique deterministic plate"
	if corrupt.window_tint > 0.65 or corrupt.nitrous_level != 3 or corrupt.paint_finish != &"metallic":
		return "Corrupt VehicleBuildSpec fields were not sanitized cleanly"

	# Non-mutating config application
	var base: VehicleConfig = (VehicleRoster.get_vehicle_by_id(&"car_ext_quaternius_suv")["config"] as VehicleConfig)
	var base_tq: float = base.peak_torque_nm
	var base_lsd: float = base.lsd_lock_ratio
	var tuned: VehicleConfig = loaded.apply_to_config(base)
	if not is_equal_approx(base.peak_torque_nm, base_tq):
		return "VehicleBuildSpec.apply_to_config mutated base config"
	if tuned.peak_torque_nm <= base_tq * 1.14 or tuned.lsd_lock_ratio <= base_lsd + 0.10:
		return "VehicleBuildSpec upgrades did not scale torque/diff properly"
	return ""
