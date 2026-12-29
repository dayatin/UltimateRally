extends RefCounted


func _get_tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree


func test_closed_loop_mathematical_continuity_across_biomes_and_seeds() -> String:
	var biomes: Array[RallyEnums.BiomeType] = [
		RallyEnums.BiomeType.FOREST_GRAVEL,
		RallyEnums.BiomeType.ALPINE_PASS,
		RallyEnums.BiomeType.DESERT_CANYON,
		RallyEnums.BiomeType.NORDIC_SNOW,
		RallyEnums.BiomeType.NEW_YORK_CITY,
		RallyEnums.BiomeType.DESERT_CITY,
		RallyEnums.BiomeType.RUSSIAN_CITY,
	]
	var seeds: Array[int] = [1337, 2026, 4242]
	var lengths: Array[float] = [2500.0, 3500.0, 4500.0]

	for b_idx: int in range(biomes.size()):
		var b_def: BiomeDefinition = BiomeDefinition.create_default(biomes[b_idx])
		for s_val: int in seeds:
			var len_m: float = lengths[b_idx % lengths.size()]
			var sp: RoadSplineGenerator = RoadSplineGenerator.new(s_val, [b_def])
			sp.configure_closed_loop(s_val, len_m, [b_def])
			var m: Dictionary = sp.get_closure_metrics()
			if not bool(m.get("closed", false)):
				return "Expected closed=true for biome %d seed %d" % [int(biomes[b_idx]), s_val]
			if float(m["pos_gap_m"]) > 0.001:
				return "Loop position gap too large: %.4f m" % float(m["pos_gap_m"])
			if float(m["elev_gap_m"]) > 0.001:
				return "Loop elevation gap too large: %.4f m" % float(m["elev_gap_m"])
			if float(m["tangent_dot"]) < 0.9999:
				return "Loop tangent discontinuity: dot=%.6f" % float(m["tangent_dot"])
			if float(m["curvature_delta"]) > 0.0001:
				return "Loop curvature discontinuity: %.6f" % float(m["curvature_delta"])
			if float(m["width_delta"]) > 0.0001:
				return "Loop road width discontinuity: %.6f" % float(m["width_delta"])
			if absf(float(m["step_dist_m"]) - RoadSplineGenerator.SAMPLE_STEP_M) > 0.5:
				return "Loop closing step length abnormal: %.2f m" % float(m["step_dist_m"])
	return ""


func test_closed_loop_determinism_and_geographical_uniqueness() -> String:
	var forest: BiomeDefinition = BiomeDefinition.create_default(RallyEnums.BiomeType.FOREST_GRAVEL)
	var alpine: BiomeDefinition = BiomeDefinition.create_default(RallyEnums.BiomeType.ALPINE_PASS)

	var a1: RoadSplineGenerator = RoadSplineGenerator.new(2026, [forest])
	a1.configure_closed_loop(2026, 3500.0, [forest])
	var a2: RoadSplineGenerator = RoadSplineGenerator.new(2026, [forest])
	a2.configure_closed_loop(2026, 3500.0, [forest])
	var b1: RoadSplineGenerator = RoadSplineGenerator.new(9090, [alpine])
	b1.configure_closed_loop(9090, 3500.0, [alpine])

	for d: float in [250.0, 900.0, 1750.0, 2900.0]:
		var pa1: Vector3 = a1.sample_at_distance(d).position
		var pa2: Vector3 = a2.sample_at_distance(d).position
		var pb1: Vector3 = b1.sample_at_distance(d).position
		if pa1.distance_to(pa2) > 0.0001:
			return "Closed-loop generation is non-deterministic at d=%.0f" % d
		if pa1.distance_to(pb1) < 25.0:
			return "Different seeds/biomes produced nearly identical geography at d=%.0f (dist=%.2f)" % [d, pa1.distance_to(pb1)]
	return ""


func test_closed_loop_terrain_chunk_boundary_matches_seamlessly() -> String:
	var b_def: BiomeDefinition = BiomeDefinition.create_default(RallyEnums.BiomeType.NORDIC_SNOW)
	var sp: RoadSplineGenerator = RoadSplineGenerator.new(31415, [b_def])
	sp.configure_closed_loop(31415, 2500.0, [b_def])
	var tb: TerrainChunkBuilder = TerrainChunkBuilder.new(31415)

	var chunk_0: TerrainChunkData = tb.build_chunk(0, sp)
	var chunk_wrap: TerrainChunkData = tb.build_chunk(25, sp) # 25 * 100m == exact 2500m loop boundary
	if chunk_0.vertices.size() != chunk_wrap.vertices.size() or chunk_0.vertices.is_empty():
		return "Chunk 0 and wrapped chunk 25 vertex count mismatch (%d vs %d)" % [chunk_0.vertices.size(), chunk_wrap.vertices.size()]

	var max_diff: float = 0.0
	for i: int in range(chunk_0.vertices.size()):
		var diff: float = chunk_0.vertices[i].distance_to(chunk_wrap.vertices[i])
		if diff > max_diff:
			max_diff = diff
	if max_diff > 0.01:
		return "Terrain seam mismatch across loop boundary: max vertex delta %.4f m" % max_diff

	if chunk_0.collision_faces.size() != chunk_wrap.collision_faces.size():
		return "Collision face count mismatch across loop boundary"
	return ""


func test_unlimited_multi_lap_counting_and_checkpoint_anti_cheat() -> String:
	var rc: RaceModeController = RaceModeController.new()
	_get_tree().root.add_child(rc)
	var loop_len: float = 2000.0
	rc.configure_circuit(loop_len, 0, &"test_unlimited_loop") # 0 = unlimited laps
	rc.start_countdown()
	rc.step_race(0.0, Vector3.ZERO, 0.0, 0.0, 0.0, 3.1) # finish countdown

	# Anti-cheat check: jumping straight past start/finish WITHOUT hitting sectors must NOT count a lap
	rc.step_race(loop_len + 10.0, Vector3.ZERO, 0.0, 0.0, 30.0, 1.0)
	if rc.completed_laps != 0:
		rc.queue_free()
		return "Anti-cheat failed: lap counted without clearing 25%/50%/75% sector gates"

	# Reset and run 5 legitimate consecutive laps
	rc.restart_race()
	rc.start_countdown()
	rc.step_race(0.0, Vector3.ZERO, 0.0, 0.0, 0.0, 3.1)
	var completed_events: Array[int] = [0]
	rc.lap_completed.connect(func(_n: int, _t: float, _b: float) -> void: completed_events[0] += 1)

	var dist: float = 0.0
	for _step: int in range(5 * 40):
		dist += 52.0 # ~2080m per 40 steps
		rc.step_race(dist, Vector3(0.0, 0.0, -dist), 0.0, 0.05, 35.0, 1.2)

	var laps_done: int = rc.completed_laps
	var best_lap: float = rc.best_lap_time_s
	var still_racing: bool = (rc.state == RallyEnums.RaceState.RACING)
	rc.queue_free()

	if laps_done < 5:
		return "Expected >= 5 unlimited consecutive laps (got %d)" % laps_done
	if completed_events[0] != laps_done:
		return "lap_completed signal count mismatch (%d vs %d)" % [completed_events[0], laps_done]
	if best_lap <= 0.0:
		return "Expected positive best_lap_time_s (got %.2f)" % best_lap
	if not still_racing:
		return "Expected unlimited circuit (target_laps=0) to remain RACING after 5 laps"
	return ""


func test_closed_loop_minimap_wraps_across_start_finish() -> String:
	var b_def: BiomeDefinition = BiomeDefinition.create_default(RallyEnums.BiomeType.FOREST_GRAVEL)
	var sp: RoadSplineGenerator = RoadSplineGenerator.new(777, [b_def])
	sp.configure_closed_loop(777, 2500.0, [b_def])
	var map_ctrl: RallyMinimap = RallyMinimap.new()
	_get_tree().root.add_child(map_ctrl)
	map_ctrl.size = Vector2(168.0, 168.0)

	var s_near_end: SplineSample = sp.sample_at_distance(2490.0)
	map_ctrl.update_track(sp, 2490.0, s_near_end.position, s_near_end.forward, [])
	var pts: int = map_ctrl.get_track_point_count()
	var has_sf: bool = map_ctrl._has_start_finish
	map_ctrl.queue_free()

	if pts < 15:
		return "Expected wrapped minimap track points across loop seam (got %d)" % pts
	if not has_sf:
		return "Expected Start/Finish marker enabled on closed-loop minimap"
	return ""


func test_multi_lap_streaming_and_collision_sync_soak() -> String:
	WorldOrigin.reset_origin()
	var b_def: BiomeDefinition = BiomeDefinition.create_default(RallyEnums.BiomeType.ALPINE_PASS)
	var ws: WorldStreamer = WorldStreamer.new()
	ws.world_seed = 4040
	ws.use_background_threads = false
	ws.closed_loop = true
	ws.loop_length_m = 2000.0
	ws.custom_biomes = [b_def]
	_get_tree().root.add_child(ws)

	# Drive 3 full consecutive laps (6,000 m) with live floating-origin rebasing
	var total_m: float = 6000.0
	var step_m: float = 120.0
	var d: float = 0.0
	while d <= total_m:
		var sp: SplineSample = ws.spline.sample_at_distance(d)
		var local_p: Vector3 = sp.position - ws._accumulated_origin_offset
		WorldOrigin.check_and_rebase(local_p)
		local_p = sp.position - ws._accumulated_origin_offset
		ws.update_for_focus(local_p)
		d += step_m

	var sync: Dictionary = ws.get_collision_sync_status()
	var metrics: Dictionary = ws.get_metrics()
	ws.queue_free()
	WorldOrigin.reset_origin()

	if int(sync["synced_count"]) != int(sync["active_count"]):
		return "Unsynced colliders during 3-lap closed-loop soak: %s" % str(sync)
	if int(sync["leaked_pooled_collisions"]) != 0:
		return "Leaked pooled collisions during 3-lap soak: %d" % int(sync["leaked_pooled_collisions"])
	if int(metrics["active_chunks"]) > 12:
		return "Active chunk count grew unbounded during 3-lap soak: %d" % int(metrics["active_chunks"])
	return ""
