class_name AiDriverController
extends RefCounted

const MAX_CRUISE_SPEED_MPS: float = 52.0 # ~187 km/h rally top speed

var difficulty: AiDifficultyProfile
var current_spline_distance_m: float = 0.0
var lateral_lane_offset_m: float = 0.0
var last_target_speed_mps: float = 0.0
var last_heading_error_rad: float = 0.0
var last_braking_decel_mps2: float = 7.5
var is_slipstreaming: bool = false
var strategic_nitrous_requested: bool = false
var _nitrous_reserve_est: float = 1.0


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
	extra_lateral_offset_m: float = 0.0,
	opponents: Array[Dictionary] = [],
	nitrous_charge_norm: float = -1.0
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
	var late_apex_shift: float = lerpf(60.0, 74.0, clampf(difficulty.aggression, 0.0, 1.0))
	var apex_bias: float = clampf(-target_sample.curvature * late_apex_shift, -0.45, 0.45) * target_sample.road_half_width
	var persona_lat: float = difficulty.preferred_line_bias * target_sample.road_half_width * 0.42
	var desired_total_lat: float = clampf(
		lateral_lane_offset_m + extra_lateral_offset_m + apex_bias + persona_lat,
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
	var brake_decel_mps2: float = clampf((cur_mu * 9.81 * 0.85 + road_grade_sin * 9.81 * 0.65) * difficulty.late_braking_factor, 2.0, 10.8)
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

	# 3. Slipstreaming draft detection & strategic straight-line Nitrous (S7.2.1)
	is_slipstreaming = false
	for opp: Dictionary in opponents:
		var opp_d: float = float(opp.get("spline_dist", -9999.0))
		var gap_ahead: float = opp_d - current_spline_distance_m
		if gap_ahead >= 4.0 and gap_ahead <= 26.0 and speed_mps > 16.0:
			var opp_pos: Vector3 = opp.get("pos", Vector3.ZERO) as Vector3
			var lat_sep: float = absf((opp_pos - vehicle_pos).dot(horiz_right))
			if lat_sep <= 2.1:
				is_slipstreaming = true
				break

	var charge_n: float = nitrous_charge_norm if nitrous_charge_norm >= 0.0 else _nitrous_reserve_est
	var straight_corridor: bool = absf(cur_sample.curvature) < 0.0045 and absf(ahead_preview.curvature) < 0.0055
	strategic_nitrous_requested = (
		straight_corridor
		and out.throttle > 0.75
		and out.brake < 0.05
		and speed_mps > 15.0
		and (is_slipstreaming or (speed_err > 5.0 and charge_n >= difficulty.nitrous_reserve_threshold))
	)
	out.nitrous = strategic_nitrous_requested

	return out
