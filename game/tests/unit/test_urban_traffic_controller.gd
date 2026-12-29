extends RefCounted

## S4.4.1 — Unit tests for UrbanTrafficController:
## - Free Roam / traffic toggle enables active two-way spline-lane traffic synced to 9s traffic lights
## - Closed GP circuits keep main racing lanes 100% clear while running cross-street traffic & varied parked cars

var _tree: SceneTree


func set_scene_tree(tree: SceneTree) -> void:
	_tree = tree


func test_urban_traffic_controller_free_roam_and_closed_gp_modes() -> String:
	# 1. StageLaunchConfig traffic toggle defaults
	StageLaunchConfig.configure_endless(2026)
	if StageLaunchConfig.traffic_enabled:
		return "Closed/endless mode should default traffic_enabled=false"
	StageLaunchConfig.configure_mode(RaceModeController.RaceMode.FREE_ROAM)
	if not StageLaunchConfig.traffic_enabled:
		return "FREE_ROAM mode should enable traffic_enabled=true"

	# 2. Signal phase sync matches TrackLandmarkLibrary (9s cycle: 0=Green, 1=Amber, 2=Red)
	if UrbanTrafficController.get_signal_phase_at_time(1.0) != UrbanTrafficController.SignalPhase.GREEN:
		return "Expected GREEN at t=1.0s"
	if UrbanTrafficController.get_signal_phase_at_time(4.5) != UrbanTrafficController.SignalPhase.AMBER:
		return "Expected AMBER at t=4.5s"
	if UrbanTrafficController.get_signal_phase_at_time(7.5) != UrbanTrafficController.SignalPhase.RED:
		return "Expected RED at t=7.5s"

	var tc: TrackConfig = TrackConfig.get_track_by_event_id(&"new_york_city_gp")
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(tc.world_seed, [BiomeDefinition.create_default(tc.biome)])
	spline.configure_closed_loop(tc.world_seed, 2400.0, [BiomeDefinition.create_default(tc.biome)])

	# 3. Closed GP mode: 0 main-lane traffic cars, >0 cross-street traffic & >0 varied parked cars
	var gp_traffic: UrbanTrafficController = UrbanTrafficController.new()
	_tree.root.add_child(gp_traffic)
	gp_traffic.setup(spline, tc.biome, 2400.0, false, tc.world_seed)
	if gp_traffic.get_main_lane_agent_count() != 0:
		gp_traffic.queue_free()
		return "Closed GP must keep main racing lanes 100% clear (got %d cars)" % gp_traffic.get_main_lane_agent_count()
	if gp_traffic.get_cross_street_agent_count() < 10 or gp_traffic.get_parked_car_count() < 20:
		gp_traffic.queue_free()
		return "Closed GP missing cross-street (%d) or parked cars (%d)" % [gp_traffic.get_cross_street_agent_count(), gp_traffic.get_parked_car_count()]

	# Verify cross-street cars never intrude onto racing tarmac across full cycle
	for t_i: int in range(90):
		gp_traffic.step(0.1, float(t_i) * 0.1)
	for cg: Dictionary in gp_traffic._cross_agents:
		if absf(float(cg["lat_m"])) < gp_traffic.road_half_width_m + 5.0:
			gp_traffic.queue_free()
			return "Cross-street car intruded onto closed GP track surface (lat=%.2f)" % float(cg["lat_m"])
	gp_traffic.queue_free()

	# 4. Free Roam / Traffic toggle ON: main-lane cars spawn & react to red light
	var fr_traffic: UrbanTrafficController = UrbanTrafficController.new()
	_tree.root.add_child(fr_traffic)
	fr_traffic.setup(spline, tc.biome, 2400.0, true, tc.world_seed)
	if fr_traffic.get_main_lane_agent_count() < 10:
		fr_traffic.queue_free()
		return "Expected >= 10 active main-lane traffic cars in Free Roam"

	# Place lead agent just ahead of an intersection during RED phase and confirm it brakes to stop
	fr_traffic._main_lane_agents[0]["dist_m"] = UrbanTrafficController.INTERSECTION_FIRST_M - 8.0
	fr_traffic._main_lane_agents[0]["lane_sign"] = 1.0
	fr_traffic._main_lane_agents[0]["speed_mps"] = 12.0
	for _s: int in range(30):
		fr_traffic.step(0.08, 7.5) # RED phase
	var stopped_after_red: bool = bool(fr_traffic._main_lane_agents[0]["stopped"])
	# Resume on GREEN phase
	for _g: int in range(25):
		fr_traffic.step(0.08, 0.5) # GREEN phase
	var resumed_spd: float = float(fr_traffic._main_lane_agents[0]["speed_mps"])
	fr_traffic.queue_free()

	if not stopped_after_red:
		return "Expected main-lane traffic car to brake to a stop on RED signal"
	if resumed_spd < 4.0:
		return "Expected main-lane traffic car to accelerate on GREEN signal (spd=%.2f)" % resumed_spd

	StageLaunchConfig.configure_endless(2026)
	return ""
