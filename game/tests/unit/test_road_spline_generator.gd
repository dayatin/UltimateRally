extends RefCounted


func test_spline_seed_determinism_and_uniqueness() -> String:
	var gen_a: RoadSplineGenerator = RoadSplineGenerator.new(424242)
	var gen_b: RoadSplineGenerator = RoadSplineGenerator.new(424242)
	var gen_c: RoadSplineGenerator = RoadSplineGenerator.new(999999)

	for dist: float in [0.0, 250.0, 750.0, 1600.0, 2950.0]:
		var sa: SplineSample = gen_a.sample_at_distance(dist)
		var sb: SplineSample = gen_b.sample_at_distance(dist)
		if not sa.position.is_equal_approx(sb.position):
			return "Identical seeds diverged in position at %.1fm" % dist
		if not is_equal_approx(sa.curvature, sb.curvature) or sa.biome_id != sb.biome_id or sa.surface_type != sb.surface_type:
			return "Identical seeds diverged in metadata at %.1fm" % dist

	var sc: SplineSample = gen_c.sample_at_distance(1600.0)
	var sa_ref: SplineSample = gen_a.sample_at_distance(1600.0)
	if sa_ref.position.distance_to(sc.position) < 5.0:
		return "Different seeds produced nearly identical routes"
	return ""


func test_spline_grade_and_orthonormal_frames() -> String:
	var gen: RoadSplineGenerator = RoadSplineGenerator.new(777)
	var samples: Array[SplineSample] = gen.get_samples_in_range(0.0, 2000.0)
	if samples.size() < 400:
		return "Expected >= 400 samples across 2000m, got %d" % samples.size()

	for s: SplineSample in samples:
		if absf(s.grade_rad) > 0.17:
			return "Grade exceeded safe rally bound: %s rad at %.1fm" % [str(s.grade_rad), s.distance_m]
		if absf(s.forward.length() - 1.0) > 0.01 or absf(s.right.length() - 1.0) > 0.01 or absf(s.up.length() - 1.0) > 0.01:
			return "Non-unit basis vectors at %.1fm" % s.distance_m
		if absf(s.forward.dot(s.right)) > 0.02 or absf(s.forward.dot(s.up)) > 0.02:
			return "Non-orthogonal frame at %.1fm" % s.distance_m
	return ""


func test_spline_biome_transitions_and_projection() -> String:
	var gen: RoadSplineGenerator = RoadSplineGenerator.new(12345)
	var s0: SplineSample = gen.sample_at_distance(100.0)
	var s1: SplineSample = gen.sample_at_distance(1600.0)
	var s2: SplineSample = gen.sample_at_distance(3100.0)
	if s0.biome_id == s1.biome_id or s1.biome_id == s2.biome_id:
		return "Expected biome transitions every 1500m (got %d, %d, %d)" % [s0.biome_id, s1.biome_id, s2.biome_id]

	# Project offset position near 1237m back onto spline
	var target_s: SplineSample = gen.sample_at_distance(1237.0)
	var offset_pos: Vector3 = target_s.position + target_s.right * 3.0
	var proj_d: float = gen.project_position_to_distance(offset_pos, 1200.0)
	if absf(proj_d - 1237.0) > 3.5:
		return "Expected projected distance near 1237.0m, got %.2fm" % proj_d
	return ""


func test_spline_pruning_bounds_memory() -> String:
	var gen: RoadSplineGenerator = RoadSplineGenerator.new(555)
	gen.ensure_generated_to(5000.0)
	var before_count: int = gen.get_cached_sample_count()
	gen.prune_before(4000.0)
	var after_count: int = gen.get_cached_sample_count()
	var s_active: SplineSample = gen.sample_at_distance(4500.0)
	if after_count >= before_count * 0.35:
		return "Expected pruning to significantly reduce cached samples (%d -> %d)" % [before_count, after_count]
	if absf(s_active.distance_m - 4500.0) > 0.1:
		return "Active sample query broken after prune"
	return ""


func test_road_patterns_and_smooth_width_transitions() -> String:
	var gen: RoadSplineGenerator = RoadSplineGenerator.new(2026)
	var samples: Array[SplineSample] = gen.get_samples_in_range(0.0, 3200.0)

	var sign_flips: int = 0
	var prev_sign: int = 0
	var max_width_step: float = 0.0
	var max_curv_step: float = 0.0

	for i: int in range(1, samples.size()):
		var prev: SplineSample = samples[i - 1]
		var curr: SplineSample = samples[i]
		max_width_step = maxf(max_width_step, absf(curr.road_half_width - prev.road_half_width))
		max_curv_step = maxf(max_curv_step, absf(curr.curvature - prev.curvature))
		if absf(curr.curvature) > 0.005:
			var sg: int = 1 if curr.curvature > 0.0 else -1
			if prev_sign != 0 and sg != prev_sign:
				sign_flips += 1
			prev_sign = sg

	if max_width_step > 0.12:
		return "Abrupt road half-width jump across biome transition: %.3fm/step" % max_width_step
	if max_curv_step > 0.005:
		return "Curvature jerk exceeded clothoid ramp bound: %.5f/step" % max_curv_step
	if sign_flips < 6:
		return "Expected varied opposing rally corners/S-bends over 3.2km, got %d sign flips" % sign_flips
	return ""


func test_inward_corner_banking_and_shoulders() -> String:
	var gen: RoadSplineGenerator = RoadSplineGenerator.new(2026)
	var samples: Array[SplineSample] = gen.get_samples_in_range(0.0, 1500.0)
	var checked_left: bool = false
	var checked_right: bool = false

	for s: SplineSample in samples:
		if absf(s.camber_rad) > RoadSplineGenerator.MAX_BANK_ANGLE_RAD + 1e-4:
			return "Camber exceeded MAX_BANK_ANGLE_RAD: %.4f" % s.camber_rad
		if s.curvature > 0.008:
			# Turning LEFT (curv > 0): outside (+right) edge must sit HIGHER than inside (-right) edge
			if s.right.y <= 0.01:
				return "Left turn at %.1fm is OFF-CAMBER (right.y=%.4f, curv=%.4f)" % [s.distance_m, s.right.y, s.curvature]
			checked_left = true
		elif s.curvature < -0.008:
			# Turning RIGHT (curv < 0): outside (-right) edge must sit HIGHER -> right.y < 0
			if s.right.y >= -0.01:
				return "Right turn at %.1fm is OFF-CAMBER (right.y=%.4f, curv=%.4f)" % [s.distance_m, s.right.y, s.curvature]
			checked_right = true

	if not checked_left or not checked_right:
		return "Expected both left and right corners to verify banking (L=%s, R=%s)" % [str(checked_left), str(checked_right)]

	# Verify raised outer berm vs inner drainage ditch on a curved sample
	var builder: TerrainChunkBuilder = TerrainChunkBuilder.new(2026)
	var chunk: TerrainChunkData = builder.build_chunk(1, gen)
	var sh_l: int = TerrainChunkBuilder.LATERAL_OFFSETS_M.find(-6.2)
	var sh_r: int = TerrainChunkBuilder.LATERAL_OFFSETS_M.find(6.2)
	var c_col: int = TerrainChunkBuilder.LATERAL_OFFSETS_M.find(0.0)
	var found_asymmetric_shoulder: bool = false
	for r: int in range(chunk.rows):
		var cy: float = chunk.vertices[r * chunk.cols + c_col].y
		var ly: float = chunk.vertices[r * chunk.cols + sh_l].y - cy
		var ry: float = chunk.vertices[r * chunk.cols + sh_r].y - cy
		if absf(ly - ry) > 0.08:
			found_asymmetric_shoulder = true
			break
	if not found_asymmetric_shoulder:
		return "Expected asymmetric outer safety berm vs inner ditch on banked corners"
	return ""


func test_continuous_road_and_biome_cycling_10km() -> String:
	var gen: RoadSplineGenerator = RoadSplineGenerator.new(20260912)
	var samples: Array[SplineSample] = gen.get_samples_in_range(0.0, 10000.0)
	if samples.size() < 2000:
		return "Expected >= 2000 samples over 10km, got %d" % samples.size()

	var seen_biomes: Dictionary = {}
	var max_pos_err: float = 0.0
	var max_camber_step: float = 0.0
	var max_grade_step: float = 0.0
	var max_width_step: float = 0.0
	var biome_transitions: int = 0

	for i: int in range(samples.size()):
		var s: SplineSample = samples[i]
		seen_biomes[int(s.biome_id)] = true
		if not is_finite(s.position.x) or not is_finite(s.position.y) or not is_finite(s.position.z):
			return "Non-finite position at %.1fm" % s.distance_m
		if i > 0:
			var prev: SplineSample = samples[i - 1]
			var seg_len: float = prev.position.distance_to(s.position)
			max_pos_err = maxf(max_pos_err, absf(seg_len - RoadSplineGenerator.SAMPLE_STEP_M))
			max_camber_step = maxf(max_camber_step, absf(s.camber_rad - prev.camber_rad))
			max_grade_step = maxf(max_grade_step, absf(s.grade_rad - prev.grade_rad))
			max_width_step = maxf(max_width_step, absf(s.road_half_width - prev.road_half_width))
			if s.biome_id != prev.biome_id:
				biome_transitions += 1

	if seen_biomes.size() < 4:
		return "Expected all 4 biomes visited across 10km, got %d" % seen_biomes.size()
	if biome_transitions < 6:
		return "Expected >= 6 continuous biome transitions over 10km (1.5km/biome), got %d" % biome_transitions
	if max_pos_err > 0.05:
		return "Road centerline step discontinuity detected: max_pos_err=%.4fm" % max_pos_err
	if max_camber_step > 0.03:
		return "Abrupt camber jump across biome transition: %.4f rad/step" % max_camber_step
	if max_grade_step > 0.02:
		return "Abrupt grade jump detected: %.4f rad/step" % max_grade_step
	if max_width_step > 0.12:
		return "Abrupt road half-width jump detected: %.4fm/step" % max_width_step
	return ""
