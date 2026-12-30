extends RefCounted

## S7.2.1 — Competitive 12-car Desktop / 8-car Mobile racing AI grid integration test.

var _tree: SceneTree


func set_scene_tree(tree: SceneTree) -> void:
	_tree = tree


func test_ai_full_grid_12_desktop_8_mobile_personas_and_racecraft() -> String:
	# 1. Verify Desktop High vs Mobile Low/Medium grid caps
	if AiRaceCoordinator.get_max_grid_cars(RallyEnums.QualityTier.HIGH) != 12:
		return "Desktop HIGH max grid cars must be 12"
	if AiRaceCoordinator.get_max_grid_cars(RallyEnums.QualityTier.ULTRA) != 12:
		return "Desktop ULTRA max grid cars must be 12"
	if AiRaceCoordinator.get_max_grid_cars(RallyEnums.QualityTier.LOW) != 8 or AiRaceCoordinator.get_max_grid_cars(RallyEnums.QualityTier.MEDIUM) != 8:
		return "Mobile LOW/MEDIUM max grid cars must be 8"

	# 2. Verify live 12-car NYC GP grid spawns with unique plates & distinct driver personas
	var nyc_tc: TrackConfig = TrackConfig.get_track_by_event_id(&"new_york_city_gp")
	StageLaunchConfig.configure_track(nyc_tc)
	var stage_packed: PackedScene = load("res://scenes/rally_stage/rally_stage.tscn") as PackedScene
	if stage_packed == null:
		return "Failed to load rally_stage.tscn"
	var stage: Node3D = stage_packed.instantiate() as Node3D
	_tree.root.add_child(stage)
	await _tree.physics_frame

	var total_cars: int = 1 + stage.ai_vehicles.size()
	var coord: AiRaceCoordinator = stage.ai_coordinator
	var seen_plates: Dictionary = {}
	var seen_names: Dictionary = {}
	var unique_plates_ok: bool = true
	for sp: VehicleBuildSpec in stage.ai_build_specs:
		if sp.plate_text == "UR-07" or seen_plates.has(sp.plate_text):
			unique_plates_ok = false
		seen_plates[sp.plate_text] = true
	for ag: Dictionary in coord.agents:
		var drv: AiDriverController = ag["driver"] as AiDriverController
		seen_names[drv.difficulty.driver_name] = true

	var slot0: Dictionary = coord.get_start_grid_slot(0)
	var slot2: Dictionary = coord.get_start_grid_slot(2)
	var long_gap_ok: bool = true
	if not slot0.is_empty() and not slot2.is_empty():
		var gap_m: float = float(slot2["spline_dist"]) - float(slot0["spline_dist"])
		long_gap_ok = gap_m >= 13.0

	stage.queue_free()
	await _tree.physics_frame
	WorldOrigin.reset_origin()
	StageLaunchConfig.configure_endless()

	if total_cars != 12:
		return "Expected 12 active racing cars on NYC GP Desktop grid, got %d" % total_cars
	if not unique_plates_ok:
		return "Duplicate or UR-07 plate detected in 12-car AI grid"
	if seen_names.size() < 11:
		return "Expected 11 distinct AI driver personas, got %d" % seen_names.size()
	if not long_gap_ok:
		return "Staggered grid longitudinal spacing insufficient"

	# 3. Verify slipstreaming, strategic nitrous, pack separation & fast stuck recovery
	var biome: BiomeDefinition = BiomeDefinition.create_default(RallyEnums.BiomeType.NEW_YORK_CITY)
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(12345, [biome])
	spline.configure_closed_loop(12345, 2400.0, [biome])

	var prof_agg: AiDifficultyProfile = AiDifficultyProfile.create_driver_persona(1, AiDifficultyProfile.SkillTier.PRO)
	var drv_agg: AiDriverController = AiDriverController.new(prof_agg)
	var test_d: float = 50.0
	for probe_i: int in range(80):
		var cand_d: float = 40.0 + float(probe_i) * 20.0
		var c0: SplineSample = spline.sample_at_distance(cand_d)
		var c1: SplineSample = spline.sample_at_distance(cand_d + 20.0)
		if absf(c0.curvature) < 0.003 and absf(c1.curvature) < 0.004:
			test_d = cand_d
			break
	var s_self: SplineSample = spline.sample_at_distance(test_d)
	var s_lead: SplineSample = spline.sample_at_distance(test_d + 14.0)
	var opps: Array[Dictionary] = [
		{"spline_dist": test_d + 14.0, "pos": s_lead.position, "speed_mps": 24.0},
	]
	drv_agg.current_spline_distance_m = test_d
	var ai_in: InputState = drv_agg.compute_input(s_self.position, s_self.forward, s_self.right, 26.0, spline, 0.0, 0.0, opps, 0.85)
	if not drv_agg.is_slipstreaming or not ai_in.nitrous:
		return "Expected AI slipstream draft + strategic nitrous request on straight (slip=%s n2o=%s)" % [str(drv_agg.is_slipstreaming), str(ai_in.nitrous)]

	var planner: AiTacticalPlanner = AiTacticalPlanner.new()
	planner.update_recovery_state(0.3, 0.0, 1.9)
	if not planner.is_recovering:
		return "Expected fast AI stuck recovery trigger within 1.9 s (trigger=%.2f s)" % AiTacticalPlanner.STUCK_TRIGGER_TIME_S
	var sep_opps: Array[Dictionary] = [{"spline_dist": test_d + 1.0, "pos": s_self.position + s_self.right * 0.5, "speed_mps": 22.0}]
	var lat_sep: float = planner.evaluate_lateral_offset(s_self.position, test_d, 22.0, spline, sep_opps, [], 0.5)
	if is_zero_approx(lat_sep):
		return "Expected pack separation lateral push when adjacent car is within 0.5 m"
	return ""
