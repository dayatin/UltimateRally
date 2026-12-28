extends RefCounted


func _percentile(sorted_vals: Array[float], p: float) -> float:
	if sorted_vals.is_empty():
		return 0.0
	var idx: int = clampi(int(floor(float(sorted_vals.size() - 1) * p)), 0, sorted_vals.size() - 1)
	return sorted_vals[idx]


func run_all(tree: SceneTree) -> void:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(202608)
	var builder: TerrainChunkBuilder = TerrainChunkBuilder.new(202608)

	# 1. Physics + AI + Co-Driver 120Hz step benchmark (1,200 ticks = 10s simulated)
	var car: RallyVehicleBody = RallyVehicleBody.new()
	car._initialize_vehicle()
	var ai: AiDriverController = AiDriverController.new(AiDifficultyProfile.create_for_tier(AiDifficultyProfile.SkillTier.PRO))
	var codriver: CoDriverPaceNoteGenerator = CoDriverPaceNoteGenerator.new()
	codriver.reset(0.0, RallyEnums.SurfaceType.GRAVEL)

	var step_times_us: Array[float] = []
	step_times_us.resize(1200)
	var sim_dist: float = 0.0
	for i: int in range(1200):
		var t0: int = Time.get_ticks_usec()
		var s: SplineSample = spline.sample_at_distance(sim_dist)
		var inp: InputState = ai.compute_input(s.position, s.forward, s.right, 28.0, spline, 0.1)
		car.step_vehicle_physics(inp, 1.0 / 120.0)
		codriver.update_for_vehicle(sim_dist, 28.0, spline)
		var t1: int = Time.get_ticks_usec()
		step_times_us[i] = float(t1 - t0)
		sim_dist += 28.0 / 120.0

	car.free()
	codriver.free()
	step_times_us.sort()

	var phys_sum: float = 0.0
	for v: float in step_times_us:
		phys_sum += v
	var phys_mean_us: float = phys_sum / float(step_times_us.size())
	var phys_p95_us: float = _percentile(step_times_us, 0.95)
	var phys_p99_us: float = _percentile(step_times_us, 0.99)

	# 2. Procedural terrain chunk + prop scatter synthesis benchmark (20 chunks = 2,000m)
	var chunk_times_ms: Array[float] = []
	chunk_times_ms.resize(20)
	for cid: int in range(20):
		var c0: int = Time.get_ticks_usec()
		var c_data: TerrainChunkData = builder.build_chunk(cid, spline)
		var _p_data: PropScatterData = PropScatterGenerator.generate_for_chunk(c_data, spline, 202608)
		var c1: int = Time.get_ticks_usec()
		chunk_times_ms[cid] = float(c1 - c0) / 1000.0
	chunk_times_ms.sort()

	var chunk_sum: float = 0.0
	for v: float in chunk_times_ms:
		chunk_sum += v
	var chunk_mean_ms: float = chunk_sum / float(chunk_times_ms.size())
	var chunk_p95_ms: float = _percentile(chunk_times_ms, 0.95)

	# 3. 25 km steady-state streaming memory soak benchmark (prewarm biomes to exclude one-time cold cache)
	PbrMaterialFactory.prewarm_all_biomes()
	WorldOrigin.reset_origin()
	var streamer: WorldStreamer = WorldStreamer.new()
	streamer.world_seed = 202608
	streamer.chunks_ahead = 4
	streamer.chunks_behind = 2
	streamer.use_background_threads = false
	streamer.build_collision_shapes = false
	tree.root.add_child(streamer)

	streamer.update_for_focus(Vector3.ZERO)
	var mem_start_bytes: int = OS.get_static_memory_usage()

	var d: float = 100.0
	while d <= 25000.0:
		var sp: SplineSample = streamer.spline.sample_at_distance(d)
		var local_p: Vector3 = sp.position - WorldOrigin.accumulated_world_offset
		var sh: Vector3 = WorldOrigin.check_and_rebase(local_p)
		if sh != Vector3.ZERO:
			local_p += sh
		streamer.update_for_focus(local_p)
		d += 100.0

	var mem_end_bytes: int = OS.get_static_memory_usage()
	var peak_mem_mb: float = float(OS.get_static_memory_peak_usage()) / (1024.0 * 1024.0)
	var mem_delta_mb: float = float(mem_end_bytes - mem_start_bytes) / (1024.0 * 1024.0)
	var stream_metrics: Dictionary = streamer.get_metrics()

	tree.root.remove_child(streamer)
	streamer.free()
	WorldOrigin.reset_origin()

	var report: Dictionary = {
		"physics_step_mean_us": snappedf(phys_mean_us, 0.1),
		"physics_step_p95_us": snappedf(phys_p95_us, 0.1),
		"physics_step_p99_us": snappedf(phys_p99_us, 0.1),
		"chunk_gen_mean_ms": snappedf(chunk_mean_ms, 0.01),
		"chunk_gen_p95_ms": snappedf(chunk_p95_ms, 0.01),
		"soak_25km_mem_delta_mb": snappedf(mem_delta_mb, 0.01),
		"static_mem_peak_mb": snappedf(peak_mem_mb, 0.01),
		"soak_active_chunks": int(stream_metrics["active_chunks"]),
		"soak_pool_reuses": int(stream_metrics["pool_reuses"]),
		"soak_spline_samples": int(stream_metrics["spline_cached_samples"]),
	}
	print("BENCHMARK_JSON:" + JSON.stringify(report))
