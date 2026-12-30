class_name AiTacticalPlanner
extends RefCounted

const OVERTAKE_LOOKAHEAD_M: float = 38.0
const DEFEND_LOOKAHEAD_M: float = 24.0
const HAZARD_LOOKAHEAD_M: float = 45.0
const PACK_SEPARATION_LAT_M: float = 3.2
const PACK_SEPARATION_LON_M: float = 6.8
const STUCK_SPEED_THRESHOLD_MPS: float = 1.2
const STUCK_TRIGGER_TIME_S: float = 1.8
const RECOVERY_DURATION_S: float = 1.4
const MAX_RECOVERY_ATTEMPTS_BEFORE_RESPAWN: int = 3
const FAR_OFFROAD_M: float = 14.0

var current_lateral_offset_m: float = 0.0
var is_recovering: bool = false
var is_defending: bool = false
var recovery_attempts: int = 0
var needs_respawn_reset: bool = false
var _stuck_timer_s: float = 0.0
var _recovery_timer_s: float = 0.0
var _recovery_steer_dir: float = 1.0


func reset() -> void:
	current_lateral_offset_m = 0.0
	is_recovering = false
	is_defending = false
	recovery_attempts = 0
	needs_respawn_reset = false
	_stuck_timer_s = 0.0
	_recovery_timer_s = 0.0


func evaluate_lateral_offset(
	self_pos: Vector3,
	self_dist_m: float,
	self_speed_mps: float,
	spline: RoadSplineGenerator,
	opponents: Array[Dictionary],
	hazards: Array[Vector3],
	delta: float
) -> float:
	var dt: float = maxf(delta, 0.0)
	var sample: SplineSample = spline.sample_at_distance(self_dist_m)
	var max_safe_lat: float = maxf(sample.road_half_width - 1.2, 1.0)
	var desired_lat: float = 0.0

	# 1. Check slower opponents ahead (and alongside) for safe overtaking lane selection
	var closest_gap: float = OVERTAKE_LOOKAHEAD_M + 1.0
	var side_by_side_locked: bool = false
	for opp: Dictionary in opponents:
		var opp_dist: float = float(opp.get("spline_dist", -9999.0))
		var gap: float = opp_dist - self_dist_m
		# Maintain lateral clearance while drawing alongside a rival to prevent sideswiping
		if gap >= -3.5 and gap <= 2.5:
			var opp_pos_side: Vector3 = opp.get("pos", Vector3.ZERO) as Vector3
			var opp_s_side: SplineSample = spline.sample_at_distance(opp_dist)
			var opp_lat_side: float = (opp_pos_side - opp_s_side.position).dot(opp_s_side.right)
			var side_sign: float = -1.0 if opp_lat_side >= current_lateral_offset_m else 1.0
			desired_lat = clampf(opp_lat_side + side_sign * 2.8, -max_safe_lat, max_safe_lat)
			closest_gap = minf(closest_gap, absf(gap))
			side_by_side_locked = true
			continue
		if not side_by_side_locked and gap > 2.5 and gap < closest_gap:
			var opp_speed: float = float(opp.get("speed_mps", 0.0))
			if opp_speed < self_speed_mps + 2.0:
				var opp_pos: Vector3 = opp.get("pos", Vector3.ZERO) as Vector3
				var opp_s: SplineSample = spline.sample_at_distance(opp_dist)
				var opp_lat: float = (opp_pos - opp_s.position).dot(opp_s.right)
				var left_cand: float = clampf(opp_lat - 2.6, -max_safe_lat, max_safe_lat)
				var right_cand: float = clampf(opp_lat + 2.6, -max_safe_lat, max_safe_lat)
				var left_clear: float = absf(left_cand - opp_lat)
				var right_clear: float = absf(right_cand - opp_lat)
				# Prefer the side with greater road room; break ties away from opponent's side
				if absf(left_clear - right_clear) < 0.25:
					desired_lat = left_cand if opp_lat >= 0.0 else right_cand
				else:
					desired_lat = left_cand if left_clear > right_clear else right_cand
				closest_gap = gap

	# 1b. Defensive line protection when a faster rival is closing from behind (leaves fair room, calmer mid-corner)
	is_defending = false
	if not side_by_side_locked and closest_gap > OVERTAKE_LOOKAHEAD_M:
		var closest_rear: float = DEFEND_LOOKAHEAD_M + 1.0
		for opp: Dictionary in opponents:
			var opp_dist: float = float(opp.get("spline_dist", -9999.0))
			var rear_gap: float = self_dist_m - opp_dist
			if rear_gap > 2.5 and rear_gap < closest_rear:
				var opp_speed: float = float(opp.get("speed_mps", 0.0))
				if opp_speed > self_speed_mps + 1.5:
					var opp_pos: Vector3 = opp.get("pos", Vector3.ZERO) as Vector3
					var opp_s: SplineSample = spline.sample_at_distance(opp_dist)
					var opp_lat: float = (opp_pos - opp_s.position).dot(opp_s.right)
					var corner_damp: float = 0.6 if absf(sample.curvature) > 0.015 else 1.0
					var max_def_lat: float = max_safe_lat * 0.55 * corner_damp
					desired_lat = clampf(opp_lat * 0.55, -max_def_lat, max_def_lat)
					closest_rear = rear_gap
					is_defending = true

	# 1c. Pack separation force prevents 8-12 car packs from pinching into one lane (S7.2.1)
	var sep_push: float = 0.0
	for opp: Dictionary in opponents:
		var opp_d_sep: float = float(opp.get("spline_dist", -9999.0))
		if absf(opp_d_sep - self_dist_m) <= PACK_SEPARATION_LON_M:
			var opp_p_sep: Vector3 = opp.get("pos", Vector3.ZERO) as Vector3
			var d_lat: float = (self_pos - opp_p_sep).dot(sample.right)
			if absf(d_lat) < PACK_SEPARATION_LAT_M:
				var push_dir: float = 1.0 if d_lat >= 0.0 else -1.0
				sep_push += push_dir * (PACK_SEPARATION_LAT_M - absf(d_lat)) * 0.55
	desired_lat = clampf(desired_lat + sep_push, -max_safe_lat, max_safe_lat)

	# 2. Check road hazards ahead and steer away from closest blocking hazard
	for hz_pos: Vector3 in hazards:
		var to_hz: Vector3 = hz_pos - self_pos
		var ahead: float = to_hz.dot(sample.forward)
		if ahead > 1.5 and ahead < HAZARD_LOOKAHEAD_M:
			var hz_lat: float = (hz_pos - sample.position).dot(sample.right)
			if absf(hz_lat - desired_lat) < 2.2:
				var avoid_sign: float = -1.0 if hz_lat >= 0.0 else 1.0
				desired_lat = clampf(hz_lat + avoid_sign * 2.8, -max_safe_lat, max_safe_lat)

	current_lateral_offset_m = move_toward(current_lateral_offset_m, desired_lat, 3.8 * dt)
	return current_lateral_offset_m


func update_recovery_state(speed_mps: float, self_lat_error_m: float, delta: float) -> void:
	var dt: float = maxf(delta, 0.0)
	if is_recovering:
		_recovery_timer_s -= dt
		if _recovery_timer_s <= 0.0:
			is_recovering = false
			_stuck_timer_s = 0.0
		return

	if absf(speed_mps) < STUCK_SPEED_THRESHOLD_MPS or absf(self_lat_error_m) > FAR_OFFROAD_M:
		_stuck_timer_s += dt
		if _stuck_timer_s >= STUCK_TRIGGER_TIME_S:
			is_recovering = true
			_recovery_timer_s = RECOVERY_DURATION_S
			_recovery_steer_dir = -1.0 if self_lat_error_m >= 0.0 else 1.0
			recovery_attempts += 1
			if recovery_attempts >= MAX_RECOVERY_ATTEMPTS_BEFORE_RESPAWN:
				needs_respawn_reset = true
	else:
		_stuck_timer_s = maxf(_stuck_timer_s - dt * 2.0, 0.0)
		if absf(speed_mps) > 8.0 and absf(self_lat_error_m) < 6.0:
			recovery_attempts = 0
			needs_respawn_reset = false


func apply_recovery_override(base_input: InputState) -> InputState:
	if not is_recovering:
		return base_input
	var rec: InputState = InputState.new()
	rec.brake = 0.85 # Auto-gearbox engages reverse when speed ~ 0
	rec.throttle = 0.0
	rec.steer = _recovery_steer_dir * 0.8
	return rec
