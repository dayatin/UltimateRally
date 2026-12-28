class_name RoadSplineGenerator
extends RefCounted

const SAMPLE_STEP_M: float = 5.0
const MAX_HEADING_DRIFT_RAD: float = 1.22 # ~70 deg around -Z prevents self-intersection
const MAX_BANK_ANGLE_RAD: float = 0.18 # ~10.3 deg max WRC super-elevation

var world_seed: int = 1337
var biome_length_m: float = 1500.0
var biomes: Array[BiomeDefinition] = []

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


func get_generated_end_distance() -> float:
	return _cursor_dist_m


func get_cached_sample_count() -> int:
	return _samples.size()


func ensure_generated_to(target_distance_m: float) -> void:
	while _cursor_dist_m < target_distance_m:
		_step_forward()


func sample_at_distance(dist_m: float) -> SplineSample:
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
