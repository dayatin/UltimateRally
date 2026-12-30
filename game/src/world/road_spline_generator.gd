class_name RoadSplineGenerator
extends RefCounted

const SAMPLE_STEP_M: float = 5.0
const MAX_HEADING_DRIFT_RAD: float = 1.22 # ~70 deg around -Z prevents self-intersection
const MAX_BANK_ANGLE_RAD: float = 0.18 # ~10.3 deg max WRC super-elevation

var world_seed: int = 1337
var biome_length_m: float = 1500.0
var biomes: Array[BiomeDefinition] = []

# Closed-loop circuit mode (mathematically periodic C1-continuous spline)
var closed_loop: bool = false
var loop_length_m: float = 0.0
var _loop_samples: Array[SplineSample] = []

var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _samples: Array[SplineSample] = []
var _first_sample_index: int = 0

# Generator cursor state (continuous across infinite segments)
var _cursor_pos: Vector3 = Vector3.ZERO
var _cursor_dist_m: float = 0.0
var _cursor_yaw: float = 0.0
var _cursor_curvature: float = 0.0
var _target_curvature: float = 0.0
var _corner_remaining_m: float = 0.0
var _cursor_grade: float = 0.0
var _target_grade: float = 0.0
var _grade_remaining_m: float = 0.0
var _cursor_half_width: float = 4.6
var _cursor_banking_factor: float = 1.8
var _pattern_queue: Array[Dictionary] = []
var _surface_patch_remaining_m: float = 0.0
var _use_secondary_surface: bool = false


func _init(seed_value: int = 1337, custom_biomes: Array[BiomeDefinition] = []) -> void:
	world_seed = seed_value
	biomes = custom_biomes if not custom_biomes.is_empty() else BiomeDefinition.get_all_defaults()
	reset(seed_value)


func reset(seed_value: int = world_seed) -> void:
	world_seed = seed_value
	closed_loop = false
	loop_length_m = 0.0
	_loop_samples.clear()
	_rng = RandomNumberGenerator.new()
	_rng.seed = world_seed
	_samples.clear()
	_first_sample_index = 0

	_cursor_pos = Vector3.ZERO
	_cursor_dist_m = 0.0
	_cursor_yaw = 0.0
	_cursor_curvature = 0.0
	_target_curvature = 0.0
	_corner_remaining_m = 80.0 # Clean straight launch pad
	_cursor_grade = 0.0
	_target_grade = 0.0
	_grade_remaining_m = 100.0
	_cursor_half_width = _biome_at_distance(0.0).road_half_width_m
	_cursor_banking_factor = _biome_at_distance(0.0).banking_factor
	_pattern_queue.clear()
	_surface_patch_remaining_m = 200.0
	_use_secondary_surface = false

	_samples.append(_make_sample(0.0, _cursor_pos, _cursor_yaw, 0.0, 0.0, _biome_at_distance(0.0), false))


## Builds a geographically unique, non-self-intersecting, mathematically periodic C1-continuous closed-loop circuit.
## loop_length_m is rounded to an exact multiple of 100.0 m (TerrainChunkBuilder.CHUNK_LENGTH_M) so chunks align identically across laps.
func configure_closed_loop(
	seed_value: int,
	target_length_m: float,
	biome_override: Array[BiomeDefinition] = []
) -> void:
	world_seed = seed_value
	if not biome_override.is_empty():
		biomes = biome_override
	elif biomes.is_empty():
		biomes = BiomeDefinition.get_all_defaults()

	closed_loop = true
	_samples.clear()
	_first_sample_index = 0
	_loop_samples.clear()

	# Enforce exact multiple of 100m chunk length (minimum 1200m so radii stay wide & rally-realistic)
	var snapped_len: float = maxf(round(target_length_m / 100.0) * 100.0, 1200.0)
	loop_length_m = snapped_len
	var sample_count: int = int(round(loop_length_m / SAMPLE_STEP_M))

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = world_seed ^ 0x5A3C9E17

	var primary_biome: BiomeDefinition = biomes[0]
	var max_harm_amp: float = 0.24
	var elev_amp_scale: float = 0.55
	var max_k_harm: int = 6
	var chicane_boost: float = 0.0
	var crest_amp: float = 0.0
	match primary_biome.biome_type:
		RallyEnums.BiomeType.ALPINE_PASS, RallyEnums.BiomeType.NIGHT_MOUNTAIN:
			max_harm_amp = 0.30
			elev_amp_scale = 0.88
			max_k_harm = 8
			crest_amp = 10.5
		RallyEnums.BiomeType.VOLCANIC_ASH:
			max_harm_amp = 0.28
			elev_amp_scale = 0.82
			max_k_harm = 7
			crest_amp = 9.0
		RallyEnums.BiomeType.FOREST_GRAVEL, RallyEnums.BiomeType.AUTUMN_HIGHLAND, RallyEnums.BiomeType.COASTAL_CLIFF:
			max_harm_amp = 0.26
			elev_amp_scale = 0.68
			max_k_harm = 7
			crest_amp = 7.5
		RallyEnums.BiomeType.NEW_YORK_CITY, RallyEnums.BiomeType.DESERT_CITY, RallyEnums.BiomeType.RUSSIAN_CITY:
			max_harm_amp = 0.22
			elev_amp_scale = 0.42
			max_k_harm = 8
			chicane_boost = 0.032
		RallyEnums.BiomeType.DESERT_CANYON:
			max_harm_amp = 0.22
			elev_amp_scale = 0.52
			max_k_harm = 7
			crest_amp = 6.0
		RallyEnums.BiomeType.NORDIC_SNOW:
			max_harm_amp = 0.24
			elev_amp_scale = 0.48
			max_k_harm = 7
			crest_amp = 5.5
		_:
			max_harm_amp = 0.24
			elev_amp_scale = 0.55
			max_k_harm = 6

	# Star-shaped radial Fourier perturbation: min(r) >= 0.48 * R0 guarantees zero self-intersection
	# S7.1.1: k = 6..7 adds technical mountain hairpins & varied urban GP chicanes/sectors
	var base_r: float = loop_length_m / TAU
	var a_coeffs: Array[float] = [0.0, 0.0]
	var b_coeffs: Array[float] = [0.0, 0.0]
	for k: int in range(2, max_k_harm):
		var decay: float = 1.0 / (float(k) * 0.72)
		var amp: float = max_harm_amp * decay + (chicane_boost if k >= 6 else 0.0)
		a_coeffs.append(rng.randf_range(-amp, amp))
		b_coeffs.append(rng.randf_range(-amp, amp))

	# Normalize radial perturbation so minimum radius never collapses or self-intersects
	var min_factor: float = 1.0
	for probe_i: int in range(512):
		var th: float = TAU * float(probe_i) / 512.0
		var fac: float = 1.0
		for k: int in range(2, max_k_harm):
			fac += a_coeffs[k] * cos(float(k) * th) + b_coeffs[k] * sin(float(k) * th)
		if fac < min_factor:
			min_factor = fac
	if min_factor < 0.50:
		var scale_down: float = 0.48 / maxf(1.0 - min_factor, 0.001)
		for k: int in range(2, max_k_harm):
			a_coeffs[k] *= scale_down
			b_coeffs[k] *= scale_down

	# Periodic Fourier elevation harmonics (guaranteed y(0)==y(2pi) and smooth slope across seam)
	# S7.1.1: m = 5..6 adds steep 10%-16% climbs/descents and blind crest jump undulations
	var elev_base: float = primary_biome.elevation_scale_m * elev_amp_scale
	var c_elev: Array[float] = [0.0]
	var d_elev: Array[float] = [0.0]
	for m: int in range(1, 7):
		var e_decay: float = 1.0 / float(m * m)
		var e_amp: float = elev_base * e_decay + (crest_amp / float(m * 0.72) if m >= 5 else 0.0)
		var c_val: float = rng.randf_range(-e_amp, e_amp)
		var d_val: float = rng.randf_range(-e_amp, e_amp)
		# Guarantee authentic steep 10%-16% climbs & blind crest jumps on rally/mountain stages
		if m >= 5 and crest_amp >= 6.0 and absf(c_val) < crest_amp * 0.55:
			c_val = crest_amp * 0.75 * (1.0 if c_val >= 0.0 else -1.0)
		c_elev.append(c_val)
		d_elev.append(d_val)

	# Sample dense raw closed curve and compute cumulative arc length
	var dense_n: int = maxi(sample_count * 4, 1024)
	var raw_pts: Array[Vector3] = []
	raw_pts.resize(dense_n + 1)
	var raw_arc: PackedFloat64Array = PackedFloat64Array()
	raw_arc.resize(dense_n + 1)
	raw_arc[0] = 0.0

	for i: int in range(dense_n + 1):
		var th: float = TAU * float(i % dense_n) / float(dense_n)
		var r_fac: float = 1.0
		for k: int in range(2, max_k_harm):
			r_fac += a_coeffs[k] * cos(float(k) * th) + b_coeffs[k] * sin(float(k) * th)
		var rad: float = base_r * r_fac
		var py: float = 0.0
		for m: int in range(1, 7):
			py += c_elev[m] * cos(float(m) * th) + d_elev[m] * sin(float(m) * th)
		raw_pts[i] = Vector3(cos(th) * rad, py, sin(th) * rad)
		if i > 0:
			raw_arc[i] = raw_arc[i - 1] + raw_pts[i].distance_to(raw_pts[i - 1])

	# Scale uniformly in XYZ so the true measured perimeter equals exact loop_length_m!
	var raw_total: float = maxf(float(raw_arc[dense_n]), 1.0)
	var len_scale: float = loop_length_m / raw_total
	for i: int in range(dense_n + 1):
		raw_pts[i] *= len_scale
		raw_arc[i] *= len_scale

	# Translate start point to origin and rotate around Y so start tangent points along (0, 0, -1)
	var p0: Vector3 = raw_pts[0]
	var t0_vec: Vector3 = raw_pts[1] - raw_pts[dense_n - 1]
	var t0_xz: Vector2 = Vector2(t0_vec.x, t0_vec.z)
	var start_angle: float = atan2(t0_xz.x, t0_xz.y) if t0_xz.length_squared() > 1e-6 else 0.0
	var align_yaw: float = PI - start_angle # Maps start heading to (0, 0, -1)
	var align_basis: Basis = Basis(Vector3.UP, align_yaw)

	for i: int in range(dense_n + 1):
		raw_pts[i] = align_basis * (raw_pts[i] - p0)

	# Arc-length resample onto exactly sample_count periodic points (0, 5, 10, ..., loop_length_m - 5)
	var resampled_pos: Array[Vector3] = []
	resampled_pos.resize(sample_count)
	var raw_idx: int = 0
	for i: int in range(sample_count):
		var target_s: float = float(i) * SAMPLE_STEP_M
		while raw_idx < dense_n - 1 and float(raw_arc[raw_idx + 1]) < target_s:
			raw_idx += 1
		var s0: float = float(raw_arc[raw_idx])
		var s1: float = float(raw_arc[raw_idx + 1])
		var seg_t: float = clampf((target_s - s0) / maxf(s1 - s0, 1e-6), 0.0, 1.0)
		resampled_pos[i] = raw_pts[raw_idx].lerp(raw_pts[raw_idx + 1], seg_t)

	# Construct periodic C1-continuous SplineSample ring using wrapped central differences
	_loop_samples.resize(sample_count)
	for i: int in range(sample_count):
		var prev_i: int = (i - 1 + sample_count) % sample_count
		var next_i: int = (i + 1) % sample_count
		var dist_m: float = float(i) * SAMPLE_STEP_M
		var biome: BiomeDefinition = _biome_at_distance(dist_m)
		var pos: Vector3 = resampled_pos[i]
		var prev_pos: Vector3 = resampled_pos[prev_i]
		var next_pos: Vector3 = resampled_pos[next_i]

		var seg_in: Vector3 = pos - prev_pos
		var seg_out: Vector3 = next_pos - pos
		var fwd: Vector3 = (next_pos - prev_pos).normalized()
		if fwd.length_squared() < 1e-6:
			fwd = Vector3(0.0, 0.0, -1.0)

		var in_xz: Vector2 = Vector2(seg_in.x, seg_in.z).normalized()
		var out_xz: Vector2 = Vector2(seg_out.x, seg_out.z).normalized()
		var cross_y: float = in_xz.x * out_xz.y - in_xz.y * out_xz.x
		var dot_xz: float = clampf(in_xz.dot(out_xz), -1.0, 1.0)
		# Negative cross_y in Godot XZ corresponds to left turn (positive curvature convention)
		var turn_rad: float = atan2(-cross_y, dot_xz)
		var curv: float = clampf(turn_rad / SAMPLE_STEP_M, -biome.max_curvature, biome.max_curvature)
		var grade: float = clampf(asin(clampf(fwd.y, -0.5, 0.5)), -biome.max_grade_rad, biome.max_grade_rad)

		var flat_right: Vector3 = fwd.cross(Vector3.UP).normalized()
		if flat_right.length_squared() < 1e-6:
			flat_right = Vector3.RIGHT
		var camber: float = clampf(-curv * biome.banking_factor * 2.6, -MAX_BANK_ANGLE_RAD, MAX_BANK_ANGLE_RAD)
		var banked_right: Vector3 = flat_right.rotated(fwd, camber).normalized()
		var banked_up: Vector3 = banked_right.cross(fwd).normalized()

		var s: SplineSample = SplineSample.new()
		s.distance_m = dist_m
		s.position = pos
		s.forward = fwd
		s.right = banked_right
		s.up = banked_up
		s.curvature = curv
		s.grade_rad = grade
		s.camber_rad = camber
		var curv_norm: float = clampf(absf(curv) / maxf(biome.max_curvature, 0.005), 0.0, 1.0)
		var is_urban_paved: bool = (
			biome.biome_type == RallyEnums.BiomeType.NEW_YORK_CITY
			or biome.biome_type == RallyEnums.BiomeType.DESERT_CITY
			or biome.biome_type == RallyEnums.BiomeType.RUSSIAN_CITY
		)
		var pinch_m: float = 0.35 if is_urban_paved else 0.72
		s.road_half_width = maxf(3.6, biome.road_half_width_m - curv_norm * pinch_m)
		s.biome_id = biome.biome_type
		# S2.2.1: Urban asphalt avenues (NYC, Desert City, Russian City) stay paved TARMAC across the entire roadbed
		var patch_wave: float = sin(TAU * float(i) / maxf(float(sample_count) * 0.25, 1.0) + float(world_seed % 17))
		s.surface_type = biome.primary_surface if is_urban_paved else (biome.secondary_surface if patch_wave > 0.72 else biome.primary_surface)
		_loop_samples[i] = s

	_cursor_dist_m = loop_length_m


## S7.1.1 — Quantitative geometry telemetry for hairpins, steep grades, crests, chicanes & road width.
func get_track_feature_summary() -> Dictionary:
	var list: Array[SplineSample] = _loop_samples if closed_loop else _samples
	var max_grade: float = 0.0
	var min_hw: float = 99.0
	var hairpins: int = 0
	var chicanes: int = 0
	var crests: int = 0
	var last_hp_i: int = -20
	var last_crest_i: int = -20
	var prev_sign: int = 0
	for i: int in range(list.size()):
		var s: SplineSample = list[i]
		max_grade = maxf(max_grade, absf(s.grade_rad))
		min_hw = minf(min_hw, s.road_half_width)
		if absf(s.curvature) >= 0.0065 and (i - last_hp_i) >= 24:
			hairpins += 1
			last_hp_i = i
		var cur_sign: int = 1 if s.curvature > 0.0035 else (-1 if s.curvature < -0.0035 else 0)
		if cur_sign != 0 and prev_sign != 0 and cur_sign != prev_sign:
			chicanes += 1
		if cur_sign != 0:
			prev_sign = cur_sign
		if i >= 8 and i < list.size() - 8:
			if list[i - 8].grade_rad > 0.025 and list[i + 8].grade_rad < -0.020 and (i - last_crest_i) >= 28:
				crests += 1
				last_crest_i = i
	return {
		"max_grade_pct": tan(max_grade) * 100.0,
		"hairpin_count": hairpins,
		"chicane_sector_count": chicanes,
		"blind_crest_count": crests,
		"min_road_half_width_m": min_hw if not list.is_empty() else 0.0,
	}


## Returns mathematical closure continuity metrics across the seam (d = loop_length_m -> d = 0.0).
func get_closure_metrics() -> Dictionary:
	if not closed_loop or _loop_samples.size() < 3:
		return {"closed": false}
	var s0: SplineSample = sample_at_distance(0.0)
	var s_end: SplineSample = sample_at_distance(loop_length_m)
	var s_pre: SplineSample = sample_at_distance(loop_length_m - SAMPLE_STEP_M)
	return {
		"closed": true,
		"loop_length_m": loop_length_m,
		"sample_count": _loop_samples.size(),
		"pos_gap_m": s0.position.distance_to(s_end.position),
		"elev_gap_m": absf(s0.position.y - s_end.position.y),
		"tangent_dot": s0.forward.dot(s_end.forward),
		"step_tangent_dot": s0.forward.dot(s_pre.forward),
		"curvature_delta": absf(s0.curvature - s_end.curvature),
		"step_dist_m": s0.position.distance_to(s_pre.position),
		"width_delta": absf(s0.road_half_width - s_end.road_half_width),
	}


func get_generated_end_distance() -> float:
	return loop_length_m if closed_loop else _cursor_dist_m


func get_cached_sample_count() -> int:
	return _loop_samples.size() if closed_loop else _samples.size()


func ensure_generated_to(target_distance_m: float) -> void:
	if closed_loop:
		return
	while _cursor_dist_m < target_distance_m:
		_step_forward()


func sample_at_distance(dist_m: float) -> SplineSample:
	if closed_loop and not _loop_samples.is_empty():
		var wrapped_d: float = fposmod(dist_m, loop_length_m)
		var idx_f: float = wrapped_d / SAMPLE_STEP_M
		var n: int = _loop_samples.size()
		var i0: int = int(floor(idx_f)) % n
		var i1: int = (i0 + 1) % n
		var lt: float = clampf(idx_f - floor(idx_f), 0.0, 1.0)
		return _lerp_sample(_loop_samples[i0], _loop_samples[i1], lt, dist_m)

	var d: float = maxf(dist_m, 0.0)
	ensure_generated_to(d + SAMPLE_STEP_M)

	var global_idx_f: float = d / SAMPLE_STEP_M
	var idx0_global: int = int(floor(global_idx_f))
	var local0: int = clampi(idx0_global - _first_sample_index, 0, _samples.size() - 1)
	var local1: int = clampi(local0 + 1, 0, _samples.size() - 1)
	var t: float = clampf(global_idx_f - float(idx0_global), 0.0, 1.0)

	if local0 == local1:
		return _samples[local0]
	return _lerp_sample(_samples[local0], _samples[local1], t, d)


func get_samples_in_range(start_m: float, end_m: float) -> Array[SplineSample]:
	if closed_loop and not _loop_samples.is_empty():
		var out_loop: Array[SplineSample] = []
		var i_start: int = int(floor(start_m / SAMPLE_STEP_M))
		var i_end: int = int(ceil(maxf(end_m, start_m) / SAMPLE_STEP_M))
		var n: int = _loop_samples.size()
		for gi: int in range(i_start, i_end + 1):
			var wi: int = ((gi % n) + n) % n
			var src: SplineSample = _loop_samples[wi]
			var copy_s: SplineSample = SplineSample.new()
			copy_s.distance_m = float(gi) * SAMPLE_STEP_M
			copy_s.position = src.position
			copy_s.forward = src.forward
			copy_s.right = src.right
			copy_s.up = src.up
			copy_s.curvature = src.curvature
			copy_s.grade_rad = src.grade_rad
			copy_s.camber_rad = src.camber_rad
			copy_s.road_half_width = src.road_half_width
			copy_s.biome_id = src.biome_id
			copy_s.surface_type = src.surface_type
			out_loop.append(copy_s)
		return out_loop

	var s_m: float = maxf(start_m, 0.0)
	var e_m: float = maxf(end_m, s_m)
	ensure_generated_to(e_m + SAMPLE_STEP_M)

	var out: Array[SplineSample] = []
	var start_idx: int = maxi(int(floor(s_m / SAMPLE_STEP_M)) - _first_sample_index, 0)
	var end_idx: int = mini(int(ceil(e_m / SAMPLE_STEP_M)) - _first_sample_index, _samples.size() - 1)
	for i: int in range(start_idx, end_idx + 1):
		out.append(_samples[i])
	return out


func project_position_to_distance(world_pos: Vector3, hint_dist_m: float, search_window_m: float = 120.0) -> float:
	if closed_loop and not _loop_samples.is_empty():
		var i_start: int = int(floor((hint_dist_m - search_window_m) / SAMPLE_STEP_M))
		var i_end: int = int(ceil((hint_dist_m + search_window_m) / SAMPLE_STEP_M))
		var n: int = _loop_samples.size()
		var best_gi: int = i_start
		var best_d_sq: float = INF
		for gi: int in range(i_start, i_end + 1):
			var wi: int = ((gi % n) + n) % n
			var diff_l: Vector3 = _loop_samples[wi].position - world_pos
			var sq_l: float = diff_l.x * diff_l.x + diff_l.z * diff_l.z
			if sq_l < best_d_sq:
				best_d_sq = sq_l
				best_gi = gi
		var best_wi: int = ((best_gi % n) + n) % n
		var bs: SplineSample = _loop_samples[best_wi]
		var along_l: float = (world_pos - bs.position).dot(bs.forward)
		return float(best_gi) * SAMPLE_STEP_M + along_l

	var min_d: float = maxf(hint_dist_m - search_window_m, float(_first_sample_index) * SAMPLE_STEP_M)
	var max_d: float = maxf(hint_dist_m + search_window_m, min_d + SAMPLE_STEP_M)
	ensure_generated_to(max_d + SAMPLE_STEP_M)

	var start_i: int = maxi(int(floor(min_d / SAMPLE_STEP_M)) - _first_sample_index, 0)
	var end_i: int = mini(int(ceil(max_d / SAMPLE_STEP_M)) - _first_sample_index, _samples.size() - 1)

	var best_idx: int = start_i
	var best_sq: float = INF
	for i: int in range(start_i, end_i + 1):
		var diff: Vector3 = _samples[i].position - world_pos
		var d_sq: float = diff.x * diff.x + diff.z * diff.z
		if d_sq < best_sq:
			best_sq = d_sq
			best_idx = i

	var best_sample: SplineSample = _samples[best_idx]
	var delta_pos: Vector3 = world_pos - best_sample.position
	var along: float = delta_pos.dot(best_sample.forward)
	return maxf(best_sample.distance_m + along, 0.0)


func prune_before(min_distance_m: float) -> void:
	if closed_loop:
		return
	var target_global_idx: int = int(floor(maxf(min_distance_m, 0.0) / SAMPLE_STEP_M))
	var drop_count: int = target_global_idx - _first_sample_index
	if drop_count <= 0 or drop_count >= _samples.size() - 2:
		return
	_samples = _samples.slice(drop_count)
	_first_sample_index += drop_count


func _step_forward() -> void:
	var biome: BiomeDefinition = _biome_at_distance(_cursor_dist_m)

	# 1. Update corner curvature plan
	_corner_remaining_m -= SAMPLE_STEP_M
	if _corner_remaining_m <= 0.0:
		_pick_next_corner(biome)

	# Softly steer back toward forward corridor if approaching MAX_HEADING_DRIFT_RAD
	var desired_curv: float = _target_curvature
	if _cursor_yaw > MAX_HEADING_DRIFT_RAD * 0.72:
		desired_curv = -absf(biome.max_curvature * 0.65)
	elif _cursor_yaw < -MAX_HEADING_DRIFT_RAD * 0.72:
		desired_curv = absf(biome.max_curvature * 0.65)

	var cur_step_rate: float = clampf(absf(desired_curv - _cursor_curvature) * 0.42 + 0.0014, 0.0014, 0.0044)
	_cursor_curvature = move_toward(_cursor_curvature, desired_curv, cur_step_rate)
	_cursor_yaw = clampf(_cursor_yaw + _cursor_curvature * SAMPLE_STEP_M, -MAX_HEADING_DRIFT_RAD, MAX_HEADING_DRIFT_RAD)

	# 1b. Smooth dynamic road half-width (subtle tightening on technical hairpins + seamless biome transitions)
	var curv_norm: float = clampf(absf(_cursor_curvature) / maxf(biome.max_curvature, 0.005), 0.0, 1.0)
	var target_half_w: float = maxf(3.8, biome.road_half_width_m - curv_norm * 0.35)
	_cursor_half_width = move_toward(_cursor_half_width, target_half_w, 0.08)
	_cursor_banking_factor = move_toward(_cursor_banking_factor, biome.banking_factor, 0.06)

	# 2. Smooth rolling elevation grade plan (avoids sharp crest/compression kinks)
	_grade_remaining_m -= SAMPLE_STEP_M
	if _grade_remaining_m <= 0.0:
		_target_grade = _rng.randf_range(-biome.max_grade_rad, biome.max_grade_rad)
		_grade_remaining_m = _rng.randf_range(50.0, 145.0)
	var grade_step: float = clampf(absf(_target_grade - _cursor_grade) * 0.25 + 0.004, 0.004, 0.014)
	_cursor_grade = move_toward(_cursor_grade, _target_grade, grade_step)
	_cursor_grade = clampf(_cursor_grade, -biome.max_grade_rad, biome.max_grade_rad)

	# 3. Update surface patch variation
	_surface_patch_remaining_m -= SAMPLE_STEP_M
	if _surface_patch_remaining_m <= 0.0:
		_use_secondary_surface = _rng.randf() < 0.25
		_surface_patch_remaining_m = _rng.randf_range(80.0, 260.0)

	# 4. Integrate 3D centerline position
	var cos_pitch: float = cos(_cursor_grade)
	var sin_pitch: float = sin(_cursor_grade)
	var fwd: Vector3 = Vector3(-sin(_cursor_yaw) * cos_pitch, sin_pitch, -cos(_cursor_yaw) * cos_pitch).normalized()

	_cursor_pos += fwd * SAMPLE_STEP_M
	_cursor_dist_m += SAMPLE_STEP_M

	var sample: SplineSample = _make_sample(
		_cursor_dist_m,
		_cursor_pos,
		_cursor_yaw,
		_cursor_curvature,
		_cursor_grade,
		biome,
		_use_secondary_surface
	)
	_samples.append(sample)


func _pick_next_corner(biome: BiomeDefinition) -> void:
	if not _pattern_queue.is_empty():
		var seg: Dictionary = _pattern_queue.pop_front() as Dictionary
		_target_curvature = clampf(float(seg["curv"]), -biome.max_curvature, biome.max_curvature)
		_corner_remaining_m = float(seg["len"])
		return

	var roll: float = _rng.randf()
	var sign_dir: float = -1.0 if _rng.randf() < 0.5 else 1.0
	if roll < 0.22:
		# Fast straight / gentle kink
		_target_curvature = sign_dir * _rng.randf_range(0.0, 0.0022)
		_corner_remaining_m = _rng.randf_range(50.0, 125.0)
	elif roll < 0.54:
		# Medium sweeping rally corner
		_target_curvature = sign_dir * _rng.randf_range(0.005, biome.max_curvature * 0.65) * biome.corner_aggressiveness
		_corner_remaining_m = _rng.randf_range(45.0, 110.0)
	elif roll < 0.72:
		# Tight technical corner
		_target_curvature = sign_dir * _rng.randf_range(biome.max_curvature * 0.65, biome.max_curvature) * biome.corner_aggressiveness
		_corner_remaining_m = _rng.randf_range(30.0, 75.0)
	elif roll < 0.90:
		# Linked S-bend / chicane (opposing left-right rally sequence)
		var mag: float = _rng.randf_range(0.007, biome.max_curvature * 0.78) * biome.corner_aggressiveness
		var seg_len: float = _rng.randf_range(32.0, 58.0)
		_target_curvature = sign_dir * mag
		_corner_remaining_m = seg_len
		_pattern_queue.append({"curv": -sign_dir * mag * _rng.randf_range(0.85, 1.15), "len": seg_len})
	else:
		# Tightening switchback sequence: sweeping entry -> tight apex -> exit straight
		var entry_c: float = sign_dir * biome.max_curvature * 0.42
		var apex_c: float = sign_dir * biome.max_curvature * 0.95
		_target_curvature = entry_c
		_corner_remaining_m = _rng.randf_range(30.0, 48.0)
		_pattern_queue.append({"curv": apex_c, "len": _rng.randf_range(28.0, 44.0)})
		_pattern_queue.append({"curv": 0.0, "len": _rng.randf_range(40.0, 65.0)})
	_target_curvature = clampf(_target_curvature, -biome.max_curvature, biome.max_curvature)


func _biome_at_distance(dist_m: float) -> BiomeDefinition:
	var idx: int = int(floor(maxf(dist_m, 0.0) / maxf(biome_length_m, 100.0))) % biomes.size()
	return biomes[idx]


func _make_sample(
	dist_m: float,
	pos: Vector3,
	yaw: float,
	curv: float,
	grade: float,
	biome: BiomeDefinition,
	secondary_surface: bool
) -> SplineSample:
	var s: SplineSample = SplineSample.new()
	s.distance_m = dist_m
	s.position = pos
	var cos_p: float = cos(grade)
	var sin_p: float = sin(grade)
	var fwd: Vector3 = Vector3(-sin(yaw) * cos_p, sin_p, -cos(yaw) * cos_p).normalized()
	var flat_right: Vector3 = fwd.cross(Vector3.UP).normalized()
	# Inward corner banking (super-elevation): in Godot +X right / -Z fwd, turning LEFT (curv > 0)
	# requires negative roll around fwd so the outer (+X) edge rises above the inner (-X) apex.
	var camber: float = clampf(-curv * _cursor_banking_factor * 2.6, -MAX_BANK_ANGLE_RAD, MAX_BANK_ANGLE_RAD)
	var banked_right: Vector3 = flat_right.rotated(fwd, camber).normalized()
	var banked_up: Vector3 = banked_right.cross(fwd).normalized()

	s.forward = fwd
	s.right = banked_right
	s.up = banked_up
	s.curvature = curv
	s.grade_rad = grade
	s.camber_rad = camber
	s.road_half_width = _cursor_half_width
	s.biome_id = biome.biome_type
	s.surface_type = biome.secondary_surface if secondary_surface else biome.primary_surface
	return s


func _lerp_sample(a: SplineSample, b: SplineSample, t: float, dist_m: float) -> SplineSample:
	var s: SplineSample = SplineSample.new()
	s.distance_m = dist_m
	s.position = a.position.lerp(b.position, t)
	s.forward = a.forward.lerp(b.forward, t).normalized()
	s.right = a.right.lerp(b.right, t).normalized()
	s.up = s.right.cross(s.forward).normalized()
	s.curvature = lerpf(a.curvature, b.curvature, t)
	s.grade_rad = lerpf(a.grade_rad, b.grade_rad, t)
	s.camber_rad = lerpf(a.camber_rad, b.camber_rad, t)
	s.road_half_width = lerpf(a.road_half_width, b.road_half_width, t)
	s.biome_id = a.biome_id if t < 0.5 else b.biome_id
	s.surface_type = a.surface_type if t < 0.5 else b.surface_type
	return s
