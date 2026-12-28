extends RefCounted

var _tree: SceneTree


func set_scene_tree(tree: SceneTree) -> void:
	_tree = tree


func test_50km_endless_streaming_and_floating_origin_soak() -> String:
	WorldOrigin.reset_origin()

	var streamer: WorldStreamer = WorldStreamer.new()
	streamer.world_seed = 202602
	streamer.chunks_ahead = 4
	streamer.chunks_behind = 2
	streamer.use_background_threads = false
	streamer.build_collision_shapes = false # Focus soak test on streaming/pooling/origin math speed
	_tree.root.add_child(streamer)
	await _tree.physics_frame

	var rebase_count: int = 0
	var max_active_seen: int = 0
	var max_local_chunk_dist: float = 0.0

	# Simulate 50,000 meters (50 km) of continuous rally travel in 100m steps
	var dist_m: float = 0.0
	while dist_m <= 50000.0:
		var target_sample: SplineSample = streamer.spline.sample_at_distance(dist_m)
		var local_pos: Vector3 = target_sample.position - WorldOrigin.accumulated_world_offset
		var shift: Vector3 = WorldOrigin.check_and_rebase(local_pos)
		if shift != Vector3.ZERO:
			rebase_count += 1
			local_pos += shift

		streamer.update_for_focus(local_pos)

		var m: Dictionary = streamer.get_metrics()
		var active: int = int(m["active_chunks"])
		if active > max_active_seen:
			max_active_seen = active
		dist_m += 100.0

	var final_metrics: Dictionary = streamer.get_metrics()
	var final_origin_len: float = WorldOrigin.accumulated_world_offset.length()

	# Check local focus stays near origin after 50km
	var end_sample: SplineSample = streamer.spline.sample_at_distance(50000.0)
	var end_local_pos: Vector3 = end_sample.position - WorldOrigin.accumulated_world_offset
	max_local_chunk_dist = Vector3(end_local_pos.x, 0.0, end_local_pos.z).length()

	streamer.queue_free()
	await _tree.physics_frame
	WorldOrigin.reset_origin()

	if max_active_seen > 9:
		return "Active chunk count unbounded during 50km soak: max=%d" % max_active_seen
	if int(final_metrics["pool_reuses"]) < 400:
		return "Expected >= 400 pooled chunk reuses over 50km, got %d" % int(final_metrics["pool_reuses"])
	if int(final_metrics["spline_cached_samples"]) > 400:
		return "Spline sample cache grew unbounded: %d samples" % int(final_metrics["spline_cached_samples"])
	if rebase_count < 40 or final_origin_len < 25000.0:
		return "Floating-origin rebasing did not trigger properly (rebases=%d, offset_len=%.1fm)" % [rebase_count, final_origin_len]
	if max_local_chunk_dist > 550.0:
		return "Local coordinates drifted far from origin after 50km: %.1fm" % max_local_chunk_dist
	return ""


func test_async_worker_thread_chunk_streaming() -> String:
	WorldOrigin.reset_origin()

	var streamer: WorldStreamer = WorldStreamer.new()
	streamer.world_seed = 7777
	streamer.chunks_ahead = 3
	streamer.chunks_behind = 1
	streamer.use_background_threads = true
	streamer.build_collision_shapes = true
	_tree.root.add_child(streamer)

	# Pump frames until worker threads finish and time-sliced attachments populate chunks
	var max_pending_seen: int = 0
	for _i: int in range(30):
		streamer.update_for_focus(Vector3.ZERO)
		max_pending_seen = maxi(max_pending_seen, int(streamer.get_metrics()["pending_jobs"]))
		await _tree.physics_frame

	# Advance 350m down the road while streaming asynchronously across chunk boundaries
	for d_step: float in [120.0, 240.0, 350.0]:
		var s: SplineSample = streamer.spline.sample_at_distance(d_step)
		for _j: int in range(10):
			streamer.update_for_focus(s.position)
			max_pending_seen = maxi(max_pending_seen, int(streamer.get_metrics()["pending_jobs"]))
			await _tree.physics_frame

	var metrics: Dictionary = streamer.get_metrics()
	var job_cap: int = streamer.max_in_flight_jobs
	streamer.queue_free()
	await _tree.physics_frame
	WorldOrigin.reset_origin()

	if max_pending_seen > job_cap:
		return "In-flight async jobs exceeded cap (%d > %d)" % [max_pending_seen, job_cap]
	if int(metrics["active_chunks"]) < 4:
		return "Async worker-thread streaming failed to attach expected chunks (got %d)" % int(metrics["active_chunks"])
	if int(metrics["total_chunks_built"]) < 6:
		return "Expected >= 6 total async chunks built after advancing 350m (got %d)" % int(metrics["total_chunks_built"])
	return ""


func test_deterministic_world_digest_and_cross_seed_uniqueness() -> String:
	var chunks: Array[int] = [0, 1, 14, 15, 30, 45]
	var digest_a: int = WorldStreamer.compute_world_digest(202609, chunks)
	var digest_b: int = WorldStreamer.compute_world_digest(202609, chunks)
	var digest_other: int = WorldStreamer.compute_world_digest(906202, chunks)

	if digest_a != digest_b:
		return "Identical world_seed produced divergent digests (%d vs %d)" % [digest_a, digest_b]
	if digest_a == digest_other:
		return "Distinct world seeds collided on identical world digest (%d)" % digest_a

	# Verify portable chunk seed derivation is stable and unique across chunk indices
	var s0_a: int = PropScatterGenerator.derive_chunk_seed(202609, 0)
	var s0_b: int = PropScatterGenerator.derive_chunk_seed(202609, 0)
	var s1: int = PropScatterGenerator.derive_chunk_seed(202609, 1)
	if s0_a != s0_b or s0_a == s1 or s0_a < 0:
		return "derive_chunk_seed failed determinism/uniqueness/non-negative check (%d, %d, %d)" % [s0_a, s0_b, s1]

	# Verify sequential vs random-access generation order yields identical chunk 15 terrain & props
	var sp_seq: RoadSplineGenerator = RoadSplineGenerator.new(202609)
	var tb_seq: TerrainChunkBuilder = TerrainChunkBuilder.new(202609)
	for i: int in range(15):
		tb_seq.build_chunk(i, sp_seq)
	var c15_seq: TerrainChunkData = tb_seq.build_chunk(15, sp_seq)
	var p15_seq: PropScatterData = PropScatterGenerator.generate_for_chunk(c15_seq, sp_seq, 202609)

	var sp_jump: RoadSplineGenerator = RoadSplineGenerator.new(202609)
	var tb_jump: TerrainChunkBuilder = TerrainChunkBuilder.new(202609)
	var c15_jump: TerrainChunkData = tb_jump.build_chunk(15, sp_jump)
	var p15_jump: PropScatterData = PropScatterGenerator.generate_for_chunk(c15_jump, sp_jump, 202609)

	if not c15_seq.vertices[0].is_equal_approx(c15_jump.vertices[0]):
		return "Chunk 15 terrain diverged between sequential and jump generation"
	if p15_seq.total_instance_count() != p15_jump.total_instance_count():
		return "Chunk 15 prop count diverged between sequential and jump generation"
	if not p15_seq.tree_transforms[0].origin.is_equal_approx(p15_jump.tree_transforms[0].origin):
		return "Chunk 15 tree placement diverged between sequential and jump generation"
	return ""


func test_chunk_collision_sync_across_streaming_and_origin_shifts() -> String:
	WorldOrigin.reset_origin()

	var streamer: WorldStreamer = WorldStreamer.new()
	streamer.world_seed = 4096
	streamer.chunks_ahead = 3
	streamer.chunks_behind = 1
	streamer.use_background_threads = false
	streamer.build_collision_shapes = true
	_tree.root.add_child(streamer)
	await _tree.physics_frame

	var rebase_triggered: bool = false
	var dist_m: float = 0.0
	while dist_m <= 1600.0:
		var s: SplineSample = streamer.spline.sample_at_distance(dist_m)
		var local_pos: Vector3 = s.position - WorldOrigin.accumulated_world_offset
		var shift: Vector3 = WorldOrigin.check_and_rebase(local_pos)
		if shift != Vector3.ZERO:
			rebase_triggered = true
			local_pos += shift
		streamer.update_for_focus(local_pos)

		var status: Dictionary = streamer.get_collision_sync_status()
		if int(status["active_count"]) == 0 or int(status["synced_count"]) != int(status["active_count"]):
			streamer.queue_free()
			await _tree.physics_frame
			WorldOrigin.reset_origin()
			return "Collision desync at %.0fm: synced=%d/%d unsynced=%s" % [
				dist_m, int(status["synced_count"]), int(status["active_count"]), str(status["unsynced_chunks"])
			]
		if int(status["leaked_pooled_collisions"]) > 0:
			streamer.queue_free()
			await _tree.physics_frame
			WorldOrigin.reset_origin()
			return "Pooled chunk retained active collision shape at %.0fm (count=%d)" % [
				dist_m, int(status["leaked_pooled_collisions"])
			]
		dist_m += 100.0

	streamer.queue_free()
	await _tree.physics_frame
	WorldOrigin.reset_origin()

	if not rebase_triggered:
		return "Expected floating-origin rebase during 1600m collision sync check"
	return ""


func test_extended_distance_100km_stability_and_origin_precision() -> String:
	WorldOrigin.reset_origin()

	var streamer: WorldStreamer = WorldStreamer.new()
	streamer.world_seed = 20260931
	streamer.chunks_ahead = 4
	streamer.chunks_behind = 2
	streamer.use_background_threads = false
	streamer.build_collision_shapes = false
	_tree.root.add_child(streamer)
	await _tree.physics_frame

	var max_active_seen: int = 0
	var max_samples_seen: int = 0
	var max_roundtrip_err: float = 0.0
	var seen_biomes: Dictionary = {}

	var dist_m: float = 0.0
	while dist_m <= 100000.0:
		var s: SplineSample = streamer.spline.sample_at_distance(dist_m)
		seen_biomes[int(s.biome_id)] = true
		if not is_finite(s.position.x) or not is_finite(s.position.y) or not is_finite(s.position.z):
			streamer.queue_free()
			await _tree.physics_frame
			WorldOrigin.reset_origin()
			return "Non-finite spline position at %.0fm" % dist_m

		var local_pos: Vector3 = WorldOrigin.world_to_local(s.position)
		var shift: Vector3 = WorldOrigin.check_and_rebase(local_pos)
		if shift != Vector3.ZERO:
			local_pos += shift

		streamer.update_for_focus(local_pos)
		var rt_err: float = WorldOrigin.world_to_local(WorldOrigin.local_to_world(local_pos)).distance_to(local_pos)
		max_roundtrip_err = maxf(max_roundtrip_err, rt_err)

		var m: Dictionary = streamer.get_metrics()
		max_active_seen = maxi(max_active_seen, int(m["active_chunks"]))
		max_samples_seen = maxi(max_samples_seen, int(m["spline_cached_samples"]))
		dist_m += 100.0

	var final_metrics: Dictionary = streamer.get_metrics()
	var origin_status: Dictionary = WorldOrigin.get_status()
	var end_s: SplineSample = streamer.spline.sample_at_distance(100000.0)
	var end_local: Vector3 = WorldOrigin.world_to_local(end_s.position)
	var end_horiz_dist: float = Vector3(end_local.x, 0.0, end_local.z).length()

	streamer.queue_free()
	await _tree.physics_frame
	WorldOrigin.reset_origin()

	if seen_biomes.size() < 4:
		return "Expected all 4 biomes visited across 100km, got %d" % seen_biomes.size()
	if max_active_seen > 9:
		return "Active chunks exceeded bound over 100km: %d" % max_active_seen
	if max_samples_seen > 400:
		return "Spline cache exceeded bound over 100km: %d" % max_samples_seen
	if int(final_metrics["pool_reuses"]) < 900:
		return "Expected >= 900 pooled chunk reuses over 100km, got %d" % int(final_metrics["pool_reuses"])
	if int(origin_status["rebase_count"]) < 80:
		return "Expected >= 80 floating-origin rebases over 100km, got %d" % int(origin_status["rebase_count"])
	if end_horiz_dist > 550.0:
		return "Local coordinates drifted beyond 550m at 100km: %.1fm" % end_horiz_dist
	if max_roundtrip_err > 0.02:
		return "Floating-origin coordinate roundtrip error too high at 100km: %.5fm" % max_roundtrip_err
	return ""


func test_memory_cleanup_and_chunk_unloading_bounds() -> String:
	WorldOrigin.reset_origin()
	await _tree.physics_frame
	var baseline_nodes: float = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var mem_after_cycle_1: float = 0.0
	var mem_after_cycle_3: float = 0.0

	for cycle: int in range(3):
		var streamer: WorldStreamer = WorldStreamer.new()
		streamer.world_seed = 9000 + cycle
		streamer.chunks_ahead = 3
		streamer.chunks_behind = 1
		streamer.use_background_threads = false
		streamer.build_collision_shapes = true
		_tree.root.add_child(streamer)
		await _tree.physics_frame

		var dist_m: float = 0.0
		while dist_m <= 3000.0:
			var s: SplineSample = streamer.spline.sample_at_distance(dist_m)
			var local_pos: Vector3 = WorldOrigin.world_to_local(s.position)
			var shift: Vector3 = WorldOrigin.check_and_rebase(local_pos)
			if shift != Vector3.ZERO:
				local_pos += shift
			streamer.update_for_focus(local_pos)
			dist_m += 150.0

		streamer.clear_all_chunks()
		var after_clear: Dictionary = streamer.get_collision_sync_status()
		var clear_metrics: Dictionary = streamer.get_metrics()
		streamer.queue_free()
		await _tree.physics_frame
		WorldOrigin.reset_origin()

		if int(clear_metrics["active_chunks"]) != 0:
			return "clear_all_chunks() left %d active chunks in cycle %d" % [int(clear_metrics["active_chunks"]), cycle]
		if int(after_clear["leaked_pooled_collisions"]) > 0:
			return "Pooled chunk retained collision after clear_all_chunks() in cycle %d" % cycle

		var cur_mem: float = Performance.get_monitor(Performance.MEMORY_STATIC)
		if cycle == 0:
			mem_after_cycle_1 = cur_mem
		elif cycle == 2:
			mem_after_cycle_3 = cur_mem

	await _tree.physics_frame
	var final_nodes: float = Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var node_delta: float = final_nodes - baseline_nodes
	var mem_growth_mb: float = (mem_after_cycle_3 - mem_after_cycle_1) / (1024.0 * 1024.0)
	if node_delta > 2.0:
		return "Node leak detected after 3 stream/unload cycles (delta=%.0f)" % node_delta
	if mem_growth_mb > 4.0:
		return "Static memory grew excessively across cycles 1->3 (%.2f MB)" % mem_growth_mb
	return ""


func test_continuous_multi_biome_zero_terrain_gaps() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(20260933)
	var builder: TerrainChunkBuilder = TerrainChunkBuilder.new(20260933)
	var prev_chunk: TerrainChunkData = null
	var max_seam_gap: float = 0.0
	var seen_biomes: Dictionary = {}

	# Verify 65 consecutive 100m chunks (0..6500m) covering all 4 biomes and loop-back into FOREST_GRAVEL
	for cid: int in range(65):
		var chunk: TerrainChunkData = builder.build_chunk(cid, spline)
		seen_biomes[int(chunk.biome_id)] = true
		if chunk.collision_faces.size() != chunk.indices.size():
			return "Chunk %d collision face mismatch (%d vs %d)" % [cid, chunk.collision_faces.size(), chunk.indices.size()]
		for n: Vector3 in chunk.normals:
			if not is_finite(n.x) or not is_finite(n.y) or not is_finite(n.z) or n.y <= 0.0:
				return "Chunk %d invalid/inverted normal: %s" % [cid, str(n)]
		if prev_chunk != null:
			var last_row: int = (prev_chunk.rows - 1) * prev_chunk.cols
			for c: int in range(chunk.cols):
				var gap: float = prev_chunk.vertices[last_row + c].distance_to(chunk.vertices[c])
				if gap > max_seam_gap:
					max_seam_gap = gap
		prev_chunk = chunk

	if seen_biomes.size() < 4:
		return "Expected all 4 biomes covered in 65-chunk test, got %d" % seen_biomes.size()
	if max_seam_gap > 1e-4:
		return "Terrain seam gap detected across 6.5km multi-biome run: %.6fm" % max_seam_gap
	return ""
