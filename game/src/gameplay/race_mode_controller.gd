class_name RaceModeController
extends Node

signal state_changed(new_state: RallyEnums.RaceState)
signal checkpoint_reached(checkpoint_index: int, bonus_time_s: float, split_time_s: float)
signal lap_completed(lap_number: int, lap_time_s: float, best_lap_time_s: float)
signal race_finished(result: Dictionary)

enum RaceMode {
	ENDLESS_HORIZON,
	TIME_TRIAL,
	STAGE_RALLY,
	FREE_ROAM,
	DRIFT_ATTACK,
	HILL_CLIMB,
	CIRCUIT_LOOP,
}

const COUNTDOWN_DURATION_S: float = 3.0
const CHECKPOINT_INTERVAL_M: float = 800.0
const ENDLESS_INITIAL_TIME_S: float = 75.0
const ENDLESS_CHECKPOINT_BONUS_S: float = 35.0
const ENDLESS_MIN_CHECKPOINT_BONUS_S: float = 22.0
const ENDLESS_MAX_TIMER_S: float = 120.0
const REQUIRED_LAP_SECTOR_MASK: int = 0b111 # 25%, 50%, 75% anti-cheat gates
const TRACK_LIMITS_MARGIN_M: float = 2.8
const TRACK_LIMITS_GRACE_S: float = 1.25
const TRACK_LIMITS_PENALTY_S: float = 1.5

var mode: RaceMode = RaceMode.ENDLESS_HORIZON
var state: RallyEnums.RaceState = RallyEnums.RaceState.PRE_STAGE
var stage_length_m: float = 3000.0
var circuit_length_m: float = 0.0
var target_laps: int = 0 # 0 = unlimited consecutive laps
var stage_id: StringName = &"endless_default"

var countdown_remaining_s: float = COUNTDOWN_DURATION_S
var elapsed_time_s: float = 0.0
var penalty_time_s: float = 0.0
var endless_timer_s: float = ENDLESS_INITIAL_TIME_S
var current_distance_m: float = 0.0
var checkpoints_cleared: int = 0
var current_lap: int = 1
var completed_laps: int = 0
var lap_times_s: Array[float] = []
var best_lap_time_s: float = 0.0
var sector_splits_s: Array[float] = []
var drift_score: float = 0.0
var drift_combo_multiplier: float = 1.0
var best_drift_combo: float = 1.0
var total_drift_time_s: float = 0.0
var elevation_gain_m: float = 0.0
var peak_speed_mps: float = 0.0
var _drift_combo_grace_s: float = 0.0
var _prev_pos_y: float = 0.0
var _has_prev_pos_y: bool = false
var _last_sector_elapsed_s: float = 0.0
var _best_sector_time_s: float = 0.0
var last_sector_delta_s: float = 0.0
var last_sector_delta_valid: bool = false
var track_limits_warnings: int = 0
var _off_track_timer_s: float = 0.0
var _track_limits_cooldown_s: float = 0.0
var _lap_start_elapsed_s: float = 0.0
var _lap_sector_mask: int = 0

var ghost_recorder: GhostRecorder = GhostRecorder.new()
var best_lap_ghost: GhostRecorder = null
var last_result: Dictionary = {}


func configure_race(
	race_mode: RaceMode,
	length_m: float = 3000.0,
	id: StringName = &"stage_01"
) -> void:
	mode = race_mode
	stage_length_m = maxf(length_m, 500.0)
	if race_mode == RaceMode.CIRCUIT_LOOP:
		circuit_length_m = maxf(length_m, 1200.0)
		target_laps = 0
	else:
		circuit_length_m = 0.0
		target_laps = 0
	stage_id = id
	restart_race()


## Configures a closed-loop multi-lap circuit. Pass laps=0 for unlimited consecutive laps.
func configure_circuit(
	length_m: float,
	laps: int = 0,
	id: StringName = &"circuit_01",
	race_mode: RaceMode = RaceMode.CIRCUIT_LOOP
) -> void:
	mode = race_mode
	circuit_length_m = maxf(length_m, 1200.0)
	target_laps = maxi(laps, 0)
	stage_length_m = circuit_length_m * float(maxi(target_laps, 1))
	stage_id = id
	restart_race()


func restart_race() -> void:
	countdown_remaining_s = COUNTDOWN_DURATION_S
	elapsed_time_s = 0.0
	penalty_time_s = 0.0
	endless_timer_s = ENDLESS_INITIAL_TIME_S
	current_distance_m = 0.0
	checkpoints_cleared = 0
	current_lap = 1
	completed_laps = 0
	lap_times_s.clear()
	best_lap_time_s = 0.0
	sector_splits_s.clear()
	drift_score = 0.0
	drift_combo_multiplier = 1.0
	best_drift_combo = 1.0
	total_drift_time_s = 0.0
	elevation_gain_m = 0.0
	peak_speed_mps = 0.0
	_drift_combo_grace_s = 0.0
	_prev_pos_y = 0.0
	_has_prev_pos_y = false
	_last_sector_elapsed_s = 0.0
	_best_sector_time_s = 0.0
	last_sector_delta_s = 0.0
	last_sector_delta_valid = false
	track_limits_warnings = 0
	_off_track_timer_s = 0.0
	_track_limits_cooldown_s = 0.0
	_lap_start_elapsed_s = 0.0
	_lap_sector_mask = 0
	last_result.clear()
	ghost_recorder.reset()
	best_lap_ghost = null
	_set_state(RallyEnums.RaceState.PRE_STAGE)


func start_countdown() -> void:
	if state == RallyEnums.RaceState.PRE_STAGE:
		if mode == RaceMode.FREE_ROAM:
			countdown_remaining_s = 0.0
			_set_state(RallyEnums.RaceState.RACING)
		else:
			countdown_remaining_s = COUNTDOWN_DURATION_S
			_set_state(RallyEnums.RaceState.COUNTDOWN)


func set_paused(paused: bool) -> void:
	if paused and state == RallyEnums.RaceState.RACING:
		_set_state(RallyEnums.RaceState.PAUSED)
	elif not paused and state == RallyEnums.RaceState.PAUSED:
		_set_state(RallyEnums.RaceState.RACING)


func add_time_penalty(seconds: float) -> void:
	if state == RallyEnums.RaceState.RACING:
		penalty_time_s += maxf(seconds, 0.0)


func trigger_dnf(reason: String = "Terminal Damage") -> void:
	if state == RallyEnums.RaceState.RACING:
		last_result = {
			"mode": mode,
			"stage_id": stage_id,
			"finished": false,
			"dnf_reason": reason,
			"distance_m": current_distance_m,
			"total_time_s": elapsed_time_s + penalty_time_s,
			"checkpoints": checkpoints_cleared,
			"score": int(round(current_distance_m + drift_score)),
		}
		_set_state(RallyEnums.RaceState.DNF)
		race_finished.emit(last_result)


func step_race(
	distance_m: float,
	vehicle_pos: Vector3,
	vehicle_yaw: float,
	slip_angle_rad: float,
	speed_mps: float,
	delta: float
) -> void:
	var dt: float = maxf(delta, 0.0)
	if state == RallyEnums.RaceState.COUNTDOWN:
		countdown_remaining_s -= dt
		if countdown_remaining_s <= 0.0:
			countdown_remaining_s = 0.0
			_set_state(RallyEnums.RaceState.RACING)
		return

	if state != RallyEnums.RaceState.RACING:
		return

	elapsed_time_s += dt
	current_distance_m = maxf(current_distance_m, distance_m)
	peak_speed_mps = maxf(peak_speed_mps, absf(speed_mps))

	# Accumulate elevation gain for Hill Climb mode
	if _has_prev_pos_y:
		var dy: float = vehicle_pos.y - _prev_pos_y
		if dy > 0.0:
			elevation_gain_m += dy
	_prev_pos_y = vehicle_pos.y
	_has_prev_pos_y = true

	# Accumulate drift style score & combo multiplier when sliding fast
	if absf(slip_angle_rad) > 0.22 and speed_mps > 8.0:
		drift_combo_multiplier = minf(drift_combo_multiplier + dt * 0.45, 4.0)
		best_drift_combo = maxf(best_drift_combo, drift_combo_multiplier)
		total_drift_time_s += dt
		_drift_combo_grace_s = 1.8
		var mult: float = drift_combo_multiplier if mode == RaceMode.DRIFT_ATTACK else 1.0
		drift_score += absf(slip_angle_rad) * speed_mps * dt * 4.5 * mult
	else:
		_drift_combo_grace_s = maxf(_drift_combo_grace_s - dt, 0.0)
		if _drift_combo_grace_s <= 0.0:
			drift_combo_multiplier = 1.0

	if mode == RaceMode.TIME_TRIAL or mode == RaceMode.CIRCUIT_LOOP or mode == RaceMode.STAGE_RALLY:
		ghost_recorder.record_frame(elapsed_time_s, current_distance_m, vehicle_pos, vehicle_yaw)

	# Checkpoints / Sector Splits every 800m with live PB split deltas (S7.3.1)
	var next_cp_dist: float = float(checkpoints_cleared + 1) * CHECKPOINT_INTERVAL_M
	if current_distance_m >= next_cp_dist:
		checkpoints_cleared += 1
		var sector_dur: float = elapsed_time_s - _last_sector_elapsed_s
		_last_sector_elapsed_s = elapsed_time_s
		if _best_sector_time_s > 0.0 and sector_dur > 0.0:
			last_sector_delta_s = sector_dur - _best_sector_time_s
			last_sector_delta_valid = true
		else:
			last_sector_delta_s = 0.0
			last_sector_delta_valid = false
		if sector_dur > 0.0 and (_best_sector_time_s <= 0.0 or sector_dur < _best_sector_time_s):
			_best_sector_time_s = sector_dur
		sector_splits_s.append(elapsed_time_s)
		var bonus: float = 0.0
		if mode == RaceMode.ENDLESS_HORIZON:
			bonus = maxf(ENDLESS_MIN_CHECKPOINT_BONUS_S, ENDLESS_CHECKPOINT_BONUS_S - float(checkpoints_cleared - 1) * 1.2)
			endless_timer_s = minf(endless_timer_s + bonus, ENDLESS_MAX_TIMER_S)
		checkpoint_reached.emit(checkpoints_cleared, bonus, elapsed_time_s)

	# Anti-cheat lap sector tracking (25%, 50%, 75%) and unlimited consecutive lap counting
	if circuit_length_m > 0.0:
		var lap_base_m: float = float(completed_laps) * circuit_length_m
		var lap_progress: float = (current_distance_m - lap_base_m) / circuit_length_m
		if lap_progress >= 0.25 and lap_progress < 0.55:
			_lap_sector_mask |= 0b001
		elif lap_progress >= 0.50 and lap_progress < 0.80:
			_lap_sector_mask |= 0b010
		elif lap_progress >= 0.75 and lap_progress < 1.15:
			_lap_sector_mask |= 0b100

		var next_lap_line: float = float(completed_laps + 1) * circuit_length_m
		if current_distance_m >= next_lap_line and _lap_sector_mask == REQUIRED_LAP_SECTOR_MASK:
			var lap_dur: float = elapsed_time_s - _lap_start_elapsed_s
			_lap_start_elapsed_s = elapsed_time_s
			_lap_sector_mask = 0
			completed_laps += 1
			current_lap = completed_laps + 1
			lap_times_s.append(lap_dur)
			if best_lap_time_s <= 0.0 or lap_dur < best_lap_time_s:
				best_lap_time_s = lap_dur
				var snap: GhostRecorder = GhostRecorder.new()
				snap.samples = ghost_recorder.samples.duplicate(true)
				best_lap_ghost = snap
			lap_completed.emit(completed_laps, lap_dur, best_lap_time_s)

	# Mode-specific finish conditions
	if mode == RaceMode.ENDLESS_HORIZON:
		endless_timer_s -= dt
		if endless_timer_s <= 0.0:
			endless_timer_s = 0.0
			_complete_race()
	elif mode == RaceMode.FREE_ROAM:
		pass # Unlimited exploration until player exits or calls finish_session()
	elif mode == RaceMode.CIRCUIT_LOOP or (circuit_length_m > 0.0 and target_laps == 0):
		if target_laps > 0 and completed_laps >= target_laps:
			_complete_race()
	else:
		if current_distance_m >= stage_length_m:
			_complete_race()


func finish_session() -> void:
	if state == RallyEnums.RaceState.RACING or state == RallyEnums.RaceState.PAUSED:
		_complete_race()


func get_effective_time_s() -> float:
	return elapsed_time_s + penalty_time_s


func get_result_summary() -> Dictionary:
	return last_result.duplicate(true)


func get_start_lights_lit() -> int:
	if state != RallyEnums.RaceState.COUNTDOWN:
		return 0
	var prog: float = clampf(1.0 - (countdown_remaining_s / maxf(COUNTDOWN_DURATION_S, 0.1)), 0.0, 1.0)
	return clampi(int(ceil(prog * 5.0)), 1, 5)


func step_track_limits(lateral_offset_m: float, road_half_width_m: float, speed_mps: float, delta: float) -> float:
	if state != RallyEnums.RaceState.RACING or mode == RaceMode.FREE_ROAM:
		return 0.0
	var dt: float = maxf(delta, 0.0)
	_track_limits_cooldown_s = maxf(_track_limits_cooldown_s - dt, 0.0)
	var limit_m: float = maxf(road_half_width_m, 3.0) + TRACK_LIMITS_MARGIN_M
	if absf(lateral_offset_m) > limit_m and speed_mps > 10.0 and _track_limits_cooldown_s <= 0.0:
		_off_track_timer_s += dt
		if _off_track_timer_s >= TRACK_LIMITS_GRACE_S:
			_off_track_timer_s = 0.0
			_track_limits_cooldown_s = 2.5
			track_limits_warnings += 1
			if track_limits_warnings >= 2:
				add_time_penalty(TRACK_LIMITS_PENALTY_S)
				return TRACK_LIMITS_PENALTY_S
	else:
		_off_track_timer_s = maxf(_off_track_timer_s - dt * 1.5, 0.0)
	return 0.0


func build_podium_breakdown(position_rank: int, total_racers: int, credits_earned: int, medal: String = "") -> Dictionary:
	var clean_bonus: int = 1000 if (track_limits_warnings == 0 and penalty_time_s <= 0.01) else 0
	var drift_bonus: int = int(round(drift_score * 0.25))
	var podium_title: String = "CHECKERED FLAG"
	if position_rank == 1:
		podium_title = "P1 • CHAMPION"
	elif position_rank == 2:
		podium_title = "P2 • RUNNER-UP"
	elif position_rank == 3:
		podium_title = "P3 • PODIUM"
	return {
		"title": podium_title,
		"position_rank": position_rank,
		"total_racers": total_racers,
		"medal": medal,
		"total_time_s": get_effective_time_s(),
		"penalty_time_s": penalty_time_s,
		"best_lap_time_s": best_lap_time_s,
		"drift_score": int(round(drift_score)),
		"best_drift_combo": best_drift_combo,
		"clean_bonus_cr": clean_bonus,
		"drift_bonus_cr": drift_bonus,
		"credits_earned": credits_earned + clean_bonus + drift_bonus,
	}


func get_drift_combo_fraction() -> float:
	return clampf(_drift_combo_grace_s / 1.8, 0.0, 1.0)


func get_time_trial_delta_s(reference_ghost: GhostRecorder) -> Dictionary:
	if reference_ghost == null or mode != RaceMode.TIME_TRIAL:
		return {"valid": false, "delta_s": 0.0}
	var ghost_t: float = reference_ghost.get_time_at_distance(current_distance_m)
	if ghost_t < 0.0:
		return {"valid": false, "delta_s": 0.0}
	return {"valid": true, "delta_s": get_effective_time_s() - ghost_t}


func _complete_race() -> void:
	var final_score: int = int(round(current_distance_m * 1.5 + drift_score))
	if mode == RaceMode.DRIFT_ATTACK:
		final_score = int(round(drift_score))
	elif mode == RaceMode.HILL_CLIMB:
		final_score = int(round(current_distance_m + elevation_gain_m * 10.0 + drift_score * 0.5))

	last_result = {
		"mode": mode,
		"stage_id": stage_id,
		"finished": true,
		"distance_m": current_distance_m,
		"raw_time_s": elapsed_time_s,
		"penalty_time_s": penalty_time_s,
		"total_time_s": get_effective_time_s(),
		"checkpoints": checkpoints_cleared,
		"completed_laps": completed_laps,
		"current_lap": current_lap,
		"lap_times_s": lap_times_s.duplicate(),
		"best_lap_time_s": best_lap_time_s,
		"sector_splits_s": sector_splits_s.duplicate(),
		"drift_score": int(round(drift_score)),
		"best_drift_combo": best_drift_combo,
		"total_drift_time_s": total_drift_time_s,
		"ghost_samples": ghost_recorder.samples.size(),
		"elevation_gain_m": elevation_gain_m,
		"peak_speed_mps": peak_speed_mps,
		"best_sector_time_s": _best_sector_time_s,
		"score": final_score,
	}
	_set_state(RallyEnums.RaceState.FINISHED)
	race_finished.emit(last_result)


func _set_state(new_state: RallyEnums.RaceState) -> void:
	if state == new_state:
		return
	state = new_state
	state_changed.emit(state)
