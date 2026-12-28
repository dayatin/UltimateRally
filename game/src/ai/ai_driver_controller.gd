class_name AiDriverController
extends RefCounted

const MAX_CRUISE_SPEED_MPS: float = 52.0 # ~187 km/h rally top speed

var difficulty: AiDifficultyProfile
var current_spline_distance_m: float = 0.0
var lateral_lane_offset_m: float = 0.0
var last_target_speed_mps: float = 0.0
var last_heading_error_rad: float = 0.0
var last_braking_decel_mps2: float = 7.5


func _init(profile: AiDifficultyProfile = null) -> void:
	difficulty = profile if profile != null else AiDifficultyProfile.create_for_tier(AiDifficultyProfile.SkillTier.CLUBMAN)


static func compute_corner_target_speed(
	curvature: float,
	surface_type: RallyEnums.SurfaceType,
	wetness: float,
	pace_factor: float
) -> float:
	var abs_k: float = absf(curvature)
	if abs_k < 0.0015:
		return MAX_CRUISE_SPEED_MPS * clampf(pace_factor, 0.5, 1.02)
	var params: Dictionary = SurfacePhysicsTable.get_params(surface_type)
	var mu_lat: float = SurfacePhysicsTable.effective_grip(
		float(params["mu_lat"]),
		wetness,
		float(params["wet_penalty"]),
		1.0
	)
	var radius_m: float = 1.0 / abs_k
	var physical_limit: float = sqrt(maxf(mu_lat * 9.81 * radius_m, 16.0))
	return clampf(physical_limit * clampf(pace_factor, 0.5, 1.02), 8.0, MAX_CRUISE_SPEED_MPS)


func compute_input(
	vehicle_pos: Vector3,
	vehicle_forward: Vector3,
	vehicle_right: Vector3,
	speed_mps: float,
	spline: RoadSplineGenerator,
	wetness: float = 0.0,
	extra_lateral_offset_m: float = 0.0
) -> InputState:
	var out: InputState = InputState.new()
	if spline == null:
		return out

	current_spline_distance_m = spline.project_position_to_distance(vehicle_pos, current_spline_distance_m, 140.0)
	var pace: float = difficulty.effective_pace_factor()

	# 1. Lookahead steering target with hairpin-capped horizon and apex hugging
	var cur_sample: SplineSample = spline.sample_at_distance(current_spline_distance_m)
	var lookahead_m: float = difficulty.lookahead_min_m + speed_mps * difficulty.lookahead_speed_gain
	var ahead_preview: SplineSample = spline.sample_at_distance(current_spline_distance_m + minf(lookahead_m, 22.0))
	if absf(ahead_preview.curvature) > 0.018 or absf(cur_sample.curvature) > 0.018:
		lookahead_m = minf(lookahead_m, 26.0)
	var target_sample: SplineSample = spline.sample_at_distance(current_spline_distance_m + lookahead_m)
	var apex_bias: float = clampf(-target_sample.curvature * 65.0, -0.45, 0.45) * target_sample.road_half_width
	var desired_total_lat: float = clampf(
		lateral_lane_offset_m + extra_lateral_offset_m + apex_bias,
		-(target_sample.road_half_width - 1.1),
		target_sample.road_half_width - 1.1
	)
	var target_world: Vector3 = target_sample.position + target_sample.right * desired_total_lat

	var to_target: Vector3 = target_world - vehicle_pos
	to_target.y = 0.0
	var horiz_fwd: Vector3 = Vector3(vehicle_forward.x, 0.0, vehicle_forward.z).normalized()
	var horiz_right: Vector3 = Vector3(vehicle_right.x, 0.0, vehicle_right.z).normalized()

	var fwd_dot: float = to_target.dot(horiz_fwd)
	var right_dot: float = to_target.dot(horiz_right)
	var heading_err_rad: float = atan2(right_dot, maxf(fwd_dot, 0.5))
	# Mild cross-track error damping keeps the car centered relative to its desired lane
	var cur_lat_err: float = (vehicle_pos - cur_sample.position).dot(cur_sample.right) - (lateral_lane_offset_m + extra_lateral_offset_m)
	var cte_steer: float = clampf(-atan2(cur_lat_err * 0.45, maxf(speed_mps, 6.0)), -0.22, 0.22)
	heading_err_rad = clampf(heading_err_rad + cte_steer, -PI * 0.5, PI * 0.5)
	last_heading_error_rad = heading_err_rad
	out.steer = clampf(heading_err_rad * difficulty.steering_gain, -1.0, 1.0)

	# 2. Scan upcoming corridor for sharpest curvature, grade & surface/wetness-aware braking distance
	var cur_params: Dictionary = SurfacePhysicsTable.get_params(cur_sample.surface_type)
	var cur_mu: float = SurfacePhysicsTable.effective_grip(
		float(cur_params["mu_lat"]),
		wetness,
		float(cur_params["wet_penalty"]),
		1.0
	)
	var road_grade_sin: float = clampf(cur_sample.forward.y, -0.35, 0.35)
	var brake_decel_mps2: float = clampf(cur_mu * 9.81 * 0.85 + road_grade_sin * 9.81 * 0.65, 2.0, 9.5)
	last_braking_decel_mps2 = brake_decel_mps2

	var min_target_speed: float = MAX_CRUISE_SPEED_MPS * pace
	var prev_slope_y: float = cur_sample.forward.y
	var scan_d: float = 8.0
	while scan_d <= 120.0:
		var s: SplineSample = spline.sample_at_distance(current_spline_distance_m + scan_d)
		var v_lim: float = compute_corner_target_speed(s.curvature, s.surface_type, wetness, pace)
		# Trim speed gently over blind crests where slope pitches downward sharply
		var crest_drop: float = prev_slope_y - s.forward.y
		if crest_drop > 0.08:
			v_lim = minf(v_lim, maxf(24.0, MAX_CRUISE_SPEED_MPS * pace * (1.0 - minf(crest_drop * 1.4, 0.35))))
		prev_slope_y = s.forward.y
		# Account for surface- and grade-dependent braking distance ahead of tighter corners
		var safe_entry: float = sqrt(v_lim * v_lim + 2.0 * brake_decel_mps2 * scan_d)
		min_target_speed = minf(min_target_speed, safe_entry)
		scan_d += 8.0

	last_target_speed_mps = min_target_speed
	var speed_err: float = min_target_speed - speed_mps

	if speed_err >= 0.0:
		out.throttle = clampf(0.25 + speed_err * 0.14, 0.0, 1.0)
		out.brake = 0.0
	else:
		out.throttle = 0.0
		out.brake = clampf((-speed_err) * 0.18 * difficulty.brake_aggressiveness, 0.0, 1.0)
		# Use handbrake briefly only on very tight hairpins when speed is high
		if absf(target_sample.curvature) > 0.024 and absf(heading_err_rad) > 0.45 and speed_mps > 12.0:
			out.handbrake = 0.75

	return out
