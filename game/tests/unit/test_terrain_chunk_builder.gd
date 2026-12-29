extends RefCounted


func test_chunk_mesh_and_collision_generation() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(2026)
	var builder: TerrainChunkBuilder = TerrainChunkBuilder.new(2026)
	var chunk: TerrainChunkData = builder.build_chunk(0, spline)

	if chunk.vertices.is_empty() or chunk.indices.is_empty() or chunk.collision_faces.is_empty():
		return "Chunk data arrays must be non-empty"
	if chunk.vertices.size() != chunk.rows * chunk.cols:
		return "Vertex count mismatch: %d vs %d" % [chunk.vertices.size(), chunk.rows * chunk.cols]

	for v: Vector3 in chunk.vertices:
		if is_nan(v.x) or is_nan(v.y) or is_nan(v.z):
			return "NaN vertex found in terrain chunk"

	var mesh: ArrayMesh = chunk.build_array_mesh()
	var shape: ConcavePolygonShape3D = chunk.build_collision_shape()
	if mesh.get_surface_count() != 1:
		return "Expected 1 surface on ArrayMesh, got %d" % mesh.get_surface_count()
	if not shape.backface_collision:
		return "Terrain ConcavePolygonShape3D must enable backface_collision to prevent fall-through tunneling"
	if shape.get_faces().size() != chunk.collision_faces.size():
		return "Collision shape face count mismatch"
	return ""


func test_zero_seam_gap_between_adjacent_chunks() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(8888)
	var builder: TerrainChunkBuilder = TerrainChunkBuilder.new(8888)
	var c0: TerrainChunkData = builder.build_chunk(0, spline)
	var c1: TerrainChunkData = builder.build_chunk(1, spline)

	var last_row_start: int = (c0.rows - 1) * c0.cols
	var max_gap: float = 0.0
	for col: int in range(c0.cols):
		var v_end: Vector3 = c0.vertices[last_row_start + col]
		var v_start: Vector3 = c1.vertices[col]
		var gap: float = v_end.distance_to(v_start)
		if gap > max_gap:
			max_gap = gap

	if max_gap > 1e-4:
		return "Seam crack detected between chunk 0 and chunk 1: %.6f m" % max_gap
	return ""


func test_roadbed_carving_preserves_centerline_and_determinism() -> String:
	var spline_a: RoadSplineGenerator = RoadSplineGenerator.new(31415)
	var builder_a: TerrainChunkBuilder = TerrainChunkBuilder.new(31415)
	var chunk_a: TerrainChunkData = builder_a.build_chunk(2, spline_a)

	var spline_b: RoadSplineGenerator = RoadSplineGenerator.new(31415)
	var builder_b: TerrainChunkBuilder = TerrainChunkBuilder.new(31415)
	var chunk_b: TerrainChunkData = builder_b.build_chunk(2, spline_b)

	var center_col: int = TerrainChunkBuilder.LATERAL_OFFSETS_M.find(0.0)
	var s_mid: SplineSample = spline_a.sample_at_distance(chunk_a.start_dist_m + 50.0)
	var mid_row: int = chunk_a.rows / 2
	var road_center_v: Vector3 = chunk_a.vertices[mid_row * chunk_a.cols + center_col]
	if absf(road_center_v.y - (s_mid.position.y + 0.03)) > 0.15:
		return "Roadbed centerline deviated from spline elevation: vert_y=%.3f vs spline_y=%.3f" % [road_center_v.y, s_mid.position.y]

	if not chunk_a.vertices[mid_row * chunk_a.cols].is_equal_approx(chunk_b.vertices[mid_row * chunk_b.cols]):
		return "Terrain chunk generation is not deterministic for identical seed"
	return ""


func test_surface_map_query_road_vs_offroad() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(1337)
	# Alpine Pass starts at 1500m (primary surface TARMAC)
	var s: SplineSample = spline.sample_at_distance(1550.0)
	var on_road: SurfaceSample = TerrainChunkBuilder.query_surface_at_position(s.position, spline, 1550.0, 0.25)
	var off_road: SurfaceSample = TerrainChunkBuilder.query_surface_at_position(s.position + s.right * 15.0, spline, 1550.0, 0.25)

	if on_road.surface_type != s.surface_type:
		return "Expected road surface %d on centerline, got %d" % [s.surface_type, on_road.surface_type]
	if off_road.surface_type != RallyEnums.SurfaceType.GRASS:
		return "Expected GRASS off-road in Alpine Pass, got %d" % off_road.surface_type
	if not is_equal_approx(on_road.wetness, 0.25):
		return "Wetness not propagated to SurfaceSample"
	return ""


func test_multiscale_terrain_height_and_outer_valley_envelope() -> String:
	var spline_a: RoadSplineGenerator = RoadSplineGenerator.new(2026)
	var builder_a: TerrainChunkBuilder = TerrainChunkBuilder.new(2026)
	var c_a: TerrainChunkData = builder_a.build_chunk(0, spline_a)

	var spline_b: RoadSplineGenerator = RoadSplineGenerator.new(9090)
	var builder_b: TerrainChunkBuilder = TerrainChunkBuilder.new(9090)
	var c_b: TerrainChunkData = builder_b.build_chunk(0, spline_b)

	var max_lat_abs: float = maxf(absf(TerrainChunkBuilder.LATERAL_OFFSETS_M[0]), absf(TerrainChunkBuilder.LATERAL_OFFSETS_M[TerrainChunkBuilder.LATERAL_OFFSETS_M.size() - 1]))
	if max_lat_abs < 120.0:
		return "Expected outer terrain lateral extent >= 120m, got %.1fm" % max_lat_abs

	var near_col: int = TerrainChunkBuilder.LATERAL_OFFSETS_M.find(14.0)
	var far_l_col: int = 0
	var far_r_col: int = c_a.cols - 1
	var center_col: int = TerrainChunkBuilder.LATERAL_OFFSETS_M.find(0.0)

	var min_y: float = INF
	var max_y: float = -INF
	var near_sum: float = 0.0
	var far_sum: float = 0.0
	var diff_sum: float = 0.0
	for r: int in range(c_a.rows):
		var cy: float = c_a.vertices[r * c_a.cols + center_col].y
		var ny: float = absf(c_a.vertices[r * c_a.cols + near_col].y - cy)
		var fy: float = 0.5 * (
			absf(c_a.vertices[r * c_a.cols + far_l_col].y - cy)
			+ absf(c_a.vertices[r * c_a.cols + far_r_col].y - cy)
		)
		near_sum += ny
		far_sum += fy
		diff_sum += absf(c_a.vertices[r * c_a.cols + far_r_col].y - c_b.vertices[r * c_b.cols + far_r_col].y)
		for c: int in range(c_a.cols):
			var vy: float = c_a.vertices[r * c_a.cols + c].y
			if not is_finite(vy):
				return "Non-finite terrain vertex height detected"
			min_y = minf(min_y, vy)
			max_y = maxf(max_y, vy)

	var avg_near: float = near_sum / float(c_a.rows)
	var avg_far: float = far_sum / float(c_a.rows)
	if (max_y - min_y) < 10.0:
		return "Terrain relief too flat: span=%.2fm" % (max_y - min_y)
	if avg_far <= avg_near:
		return "Outer valley walls (avg=%.2fm) should exceed near-road verge relief (avg=%.2fm)" % [avg_far, avg_near]
	if diff_sum < 1.0:
		return "Different world seeds produced nearly identical terrain heights"
	return ""


func test_ridged_noise_erosion_and_gullies() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(2026)
	var builder: TerrainChunkBuilder = TerrainChunkBuilder.new(2026)
	var chunk: TerrainChunkData = builder.build_chunk(1, spline)
	var offsets: Array[float] = TerrainChunkBuilder.LATERAL_OFFSETS_M
	var center_col: int = offsets.find(0.0)

	var min_outer_ny: float = 1.0
	var max_outer_y: float = -INF
	for r: int in range(chunk.rows):
		var cy: float = chunk.vertices[r * chunk.cols + center_col].y
		for c: int in range(chunk.cols):
			var lat_abs: float = absf(offsets[c])
			if lat_abs >= 52.0:
				var idx: int = r * chunk.cols + c
				min_outer_ny = minf(min_outer_ny, chunk.normals[idx].y)
				max_outer_y = maxf(max_outer_y, chunk.vertices[idx].y - cy)

	# Confirm ridged slopes reach steep rock-exposing threshold (< 0.82 in pbr_terrain.gdshader)
	if min_outer_ny > 0.82:
		return "Ridged slopes too gentle to expose cliff rock (min_outer_ny=%.3f)" % min_outer_ny
	if max_outer_y < 14.0:
		return "Outer ridged crest height too low (max_outer_y=%.2fm)" % max_outer_y
	return ""


func test_multi_chunk_ridged_continuity_and_normals() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(2026)
	var builder: TerrainChunkBuilder = TerrainChunkBuilder.new(2026)
	var prev_chunk: TerrainChunkData = null
	var max_seam_gap: float = 0.0

	# Check chunks 0..4 (0..500m) plus biome-transition seam (chunks 14..15 around 1500m)
	for cid: int in [0, 1, 2, 3, 4, 14, 15]:
		var chunk: TerrainChunkData = builder.build_chunk(cid, spline)
		if chunk.collision_faces.size() != chunk.indices.size():
			return "Chunk %d collision face count mismatch (%d vs %d)" % [cid, chunk.collision_faces.size(), chunk.indices.size()]

		for k: int in range(chunk.indices.size()):
			var vi: int = chunk.indices[k]
			if not chunk.collision_faces[k].is_equal_approx(chunk.vertices[vi]):
				return "Chunk %d collision face %d diverged from visual vertex" % [cid, k]

		for n: Vector3 in chunk.normals:
			if not is_finite(n.x) or not is_finite(n.y) or not is_finite(n.z):
				return "Chunk %d has non-finite normal" % cid
			if absf(n.length() - 1.0) > 1e-2 or n.y <= 0.0:
				return "Chunk %d invalid normal vector: %s" % [cid, str(n)]

		if prev_chunk != null and cid == prev_chunk.chunk_index + 1:
			var last_row: int = (prev_chunk.rows - 1) * prev_chunk.cols
			for c: int in range(chunk.cols):
				var gap: float = prev_chunk.vertices[last_row + c].distance_to(chunk.vertices[c])
				if gap > max_seam_gap:
					max_seam_gap = gap
		prev_chunk = chunk

	if max_seam_gap > 1e-4:
		return "Multi-chunk ridged terrain seam crack detected: %.6f m" % max_seam_gap
	return ""


func test_seamless_biome_transition_relief_and_seam() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(2026)
	var builder: TerrainChunkBuilder = TerrainChunkBuilder.new(2026)

	var scale_before: float = TerrainChunkBuilder.get_blended_elevation_scale(spline, 1300.0)
	var scale_mid: float = TerrainChunkBuilder.get_blended_elevation_scale(spline, 1500.0)
	var scale_after: float = TerrainChunkBuilder.get_blended_elevation_scale(spline, 1700.0)

	if not (scale_before < scale_mid and scale_mid < scale_after):
		return "Expected monotonic elevation scale ramp across FOREST->ALPINE transition (%.2f, %.2f, %.2f)" % [scale_before, scale_mid, scale_after]
	if absf(scale_mid - 22.0) > 2.5:
		return "Expected blended midpoint elevation scale near 22.0m, got %.2fm" % scale_mid

	var c14: TerrainChunkData = builder.build_chunk(14, spline)
	var c15: TerrainChunkData = builder.build_chunk(15, spline)
	var last_row: int = (c14.rows - 1) * c14.cols
	var max_seam_gap: float = 0.0
	for col: int in range(c14.cols):
		max_seam_gap = maxf(max_seam_gap, c14.vertices[last_row + col].distance_to(c15.vertices[col]))
	if max_seam_gap > 1e-4:
		return "Biome transition seam gap detected between chunks 14 and 15: %.6fm" % max_seam_gap

	# Check outer hillside height continuity right across the 1500m biome boundary (row 0 -> row 1 of chunk 15)
	var outer_col: int = TerrainChunkBuilder.LATERAL_OFFSETS_M.find(104.0)
	var h_step: float = absf(c15.vertices[c15.cols + outer_col].y - c15.vertices[outer_col].y)
	if h_step > 6.0:
		return "Abrupt vertical relief cliff detected at biome boundary (1500m): %.2fm in 5m" % h_step
	return ""


func test_eroded_glacial_geology_snowline_and_vista_rings() -> String:
	# 1. Verify >42 deg cliff strata threshold & Alpine snowline shedding on steep cliffs (S3.1.1)
	if absf(TerrainChunkBuilder.CLIFF_STRATA_COS_THRESHOLD - cos(deg_to_rad(42.0))) > 0.002:
		return "CLIFF_STRATA_COS_THRESHOLD does not match cos(42 deg)"
	var snow_flat: float = TerrainChunkBuilder.compute_alpine_snowline_weight(58.0, 0.92, RallyEnums.BiomeType.ALPINE_PASS)
	var snow_cliff: float = TerrainChunkBuilder.compute_alpine_snowline_weight(58.0, 0.55, RallyEnums.BiomeType.ALPINE_PASS)
	if snow_flat < 0.75 or snow_cliff > 0.10:
		return "Alpine snowline should hold on gentle high slopes (%.2f) and shed on >42 deg cliffs (%.2f)" % [snow_flat, snow_cliff]

	# 2. Verify fog-matched distant vista rings span 1.2 km to 3.5 km
	var vista: ArrayMesh = EnvironmentPropMeshBuilder.build_horizon_mountain_ring(2026)
	if vista == null or vista.get_surface_count() == 0:
		return "Distant vista ring mesh failed to build"
	var verts: PackedVector3Array = vista.surface_get_arrays(0)[Mesh.ARRAY_VERTEX] as PackedVector3Array
	var min_r: float = INF
	var max_r: float = 0.0
	for v: Vector3 in verts:
		var r: float = Vector2(v.x, v.z).length()
		min_r = minf(min_r, r)
		max_r = maxf(max_r, r)
	if min_r < 1000.0 or max_r < 3200.0 or max_r > 3700.0:
		return "Distant vista ring radius out of 1.2-3.5 km envelope (min=%.0fm, max=%.0fm)" % [min_r, max_r]
	return ""
