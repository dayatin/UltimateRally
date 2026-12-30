extends RefCounted


func test_endless_mode_countdown_checkpoints_and_timer_finish() -> String:
	var ctrl: RaceModeController = RaceModeController.new()
	ctrl.configure_race(RaceModeController.RaceMode.ENDLESS_HORIZON)
	ctrl.start_countdown()

	# Step 3.2s countdown -> should enter RACING
	ctrl.step_race(0.0, Vector3.ZERO, 0.0, 0.0, 0.0, 3.2)
	if ctrl.state != RallyEnums.RaceState.RACING:
		ctrl.free()
		return "Expected RACING after countdown, got %d" % ctrl.state

	# Pause and resume cleanly
	ctrl.set_paused(true)
	var paused_ok: bool = ctrl.state == RallyEnums.RaceState.PAUSED
	ctrl.set_paused(false)

	# Cross 1000m checkpoint -> timer should extend
	var timer_before: float = ctrl.endless_timer_s
	ctrl.step_race(1050.0, Vector3(0.0, 0.0, -1050.0), 0.0, 0.35, 28.0, 1.0)
	var cp_count: int = ctrl.checkpoints_cleared
	var timer_after: float = ctrl.endless_timer_s

	# Drain remaining timer -> should finish
	ctrl.step_race(1500.0, Vector3(0.0, 0.0, -1500.0), 0.0, 0.0, 20.0, timer_after + 2.0)
	var final_state: RallyEnums.RaceState = ctrl.state
	var finished_flag: bool = bool(ctrl.last_result.get("finished", false))
	ctrl.free()

	if not paused_ok or cp_count != 1 or timer_after <= timer_before:
		return "Pause/checkpoint extension failed (paused=%s, cp=%d, timer %.1f->%.1f)" % [str(paused_ok), cp_count, timer_before, timer_after]
	if final_state != RallyEnums.RaceState.FINISHED or not finished_flag:
		return "Endless mode failed to finish cleanly on timer expiry"
	return ""


func test_time_trial_ghost_recording_penalties_and_finish() -> String:
	var ctrl: RaceModeController = RaceModeController.new()
	ctrl.configure_race(RaceModeController.RaceMode.TIME_TRIAL, 2000.0, &"tt_alpine_01")
	ctrl.start_countdown()
	ctrl.step_race(0.0, Vector3.ZERO, 0.0, 0.0, 0.0, 3.1)

	for i: int in range(1, 21):
		var d: float = float(i) * 100.0
		ctrl.step_race(d, Vector3(0.0, 0.0, -d), 0.0, 0.0, 30.0, 2.0)
		if i == 10:
			ctrl.add_time_penalty(5.0)

	var total_t: float = float(ctrl.last_result.get("total_time_s", 0.0))
	var ghost_mid: Dictionary = ctrl.ghost_recorder.sample_at_time(10.0)
	var final_state: RallyEnums.RaceState = ctrl.state
	ctrl.free()

	if final_state != RallyEnums.RaceState.FINISHED:
		return "Time trial did not finish at 2000m"
	if not is_equal_approx(total_t, 45.0):
		return "Expected 40s raw + 5s penalty = 45.0s, got %.2f" % total_t
	if not bool(ghost_mid["valid"]) or float(ghost_mid["d"]) < 400.0:
		return "Ghost recorder interpolation failed: %s" % str(ghost_mid)
	return ""


func test_free_roam_mode_unlimited_exploration_and_manual_exit() -> String:
	var ctrl: RaceModeController = RaceModeController.new()
	ctrl.configure_race(RaceModeController.RaceMode.FREE_ROAM, 1000.0, &"freeroam_01")
	ctrl.start_countdown()
	if ctrl.state != RallyEnums.RaceState.RACING:
		ctrl.free()
		return "FREE_ROAM should enter RACING immediately without countdown"

	# Drive well past stage_length_m and past ENDLESS_INITIAL_TIME_S -> must stay RACING
	ctrl.step_race(2600.0, Vector3(0.0, 0.0, -2600.0), 0.0, 0.42, 26.0, 120.0)
	if ctrl.state != RallyEnums.RaceState.RACING:
		var bad_state: int = ctrl.state
		ctrl.free()
		return "FREE_ROAM ended prematurely (state=%d)" % bad_state

	ctrl.finish_session()
	var finished_ok: bool = ctrl.state == RallyEnums.RaceState.FINISHED and bool(ctrl.last_result.get("finished", false))
	var dist_ok: bool = float(ctrl.last_result.get("distance_m", 0.0)) >= 2600.0
	var drift_ok: bool = int(ctrl.last_result.get("drift_score", 0)) > 0
	ctrl.free()

	if not finished_ok or not dist_ok or not drift_ok:
		return "FREE_ROAM session summary invalid (finished=%s, dist_ok=%s, drift_ok=%s)" % [str(finished_ok), str(dist_ok), str(drift_ok)]
	return ""


func test_drift_attack_and_hill_climb_modes() -> String:
	var drift_ctrl: RaceModeController = RaceModeController.new()
	drift_ctrl.configure_race(RaceModeController.RaceMode.DRIFT_ATTACK, 1000.0, &"drift_01")
	drift_ctrl.start_countdown()
	drift_ctrl.step_race(0.0, Vector3.ZERO, 0.0, 0.0, 0.0, 3.1)
	for i: int in range(1, 11):
		drift_ctrl.step_race(float(i) * 100.0, Vector3(0.0, 0.0, -float(i) * 100.0), 0.0, 0.55, 24.0, 0.8)
	var drift_ok: bool = (
		drift_ctrl.state == RallyEnums.RaceState.FINISHED
		and drift_ctrl.drift_combo_multiplier > 2.0
		and int(drift_ctrl.last_result.get("score", 0)) == int(drift_ctrl.last_result.get("drift_score", -1))
	)
	drift_ctrl.free()
	if not drift_ok:
		return "DRIFT_ATTACK combo/scoring validation failed"

	var hill_ctrl: RaceModeController = RaceModeController.new()
	hill_ctrl.configure_race(RaceModeController.RaceMode.HILL_CLIMB, 1000.0, &"hill_01")
	hill_ctrl.start_countdown()
	hill_ctrl.step_race(0.0, Vector3.ZERO, 0.0, 0.0, 0.0, 3.1)
	for i: int in range(0, 11):
		var d: float = float(i) * 100.0
		hill_ctrl.step_race(d, Vector3(0.0, float(i) * 12.0, -d), 0.0, 0.0, 26.0, 1.0)
	var elev_gain: float = float(hill_ctrl.last_result.get("elevation_gain_m", 0.0))
	var hill_ok: bool = hill_ctrl.state == RallyEnums.RaceState.FINISHED and is_equal_approx(elev_gain, 120.0)
	hill_ctrl.free()
	if not hill_ok:
		return "HILL_CLIMB elevation tracking failed (gain=%.1fm)" % elev_gain
	return ""


func test_race_rules_dnf_penalties_pause_and_scoring_matrix() -> String:
	var ctrl: RaceModeController = RaceModeController.new()
	ctrl.configure_race(RaceModeController.RaceMode.STAGE_RALLY, 2000.0, &"rules_check")
	ctrl.start_countdown()
	ctrl.step_race(0.0, Vector3.ZERO, 0.0, 0.0, 0.0, 3.1)

	# Negative penalty must be rejected (clamped to 0)
	ctrl.add_time_penalty(-10.0)
	ctrl.add_time_penalty(3.5)
	if not is_equal_approx(ctrl.penalty_time_s, 3.5):
		ctrl.free()
		return "Penalty clamping failed: expected 3.5s, got %.2f" % ctrl.penalty_time_s

	# Pause must freeze elapsed time and drift score
	ctrl.step_race(500.0, Vector3(0.0, 0.0, -500.0), 0.0, 0.4, 25.0, 10.0)
	var t_before_pause: float = ctrl.elapsed_time_s
	var d_before_pause: float = ctrl.drift_score
	ctrl.set_paused(true)
	ctrl.step_race(900.0, Vector3(0.0, 0.0, -900.0), 0.0, 0.8, 35.0, 5.0)
	if not is_equal_approx(ctrl.elapsed_time_s, t_before_pause) or not is_equal_approx(ctrl.drift_score, d_before_pause):
		ctrl.free()
		return "Paused race mutated elapsed time or drift score"
	ctrl.set_paused(false)

	# DNF must lock state and prevent post-DNF mutation
	ctrl.trigger_dnf("Rolled Vehicle")
	var dnf_time: float = ctrl.elapsed_time_s
	ctrl.step_race(1500.0, Vector3(0.0, 0.0, -1500.0), 0.0, 0.0, 20.0, 4.0)
	ctrl.add_time_penalty(9.0)
	if ctrl.state != RallyEnums.RaceState.DNF or bool(ctrl.last_result.get("finished", true)) or not is_equal_approx(ctrl.elapsed_time_s, dnf_time):
		ctrl.free()
		return "DNF lock check failed"

	# restart_race() must cleanly reset every counter
	ctrl.restart_race()
	if ctrl.state != RallyEnums.RaceState.PRE_STAGE or ctrl.elapsed_time_s != 0.0 or ctrl.penalty_time_s != 0.0 or ctrl.drift_score != 0.0 or not is_equal_approx(ctrl.drift_combo_multiplier, 1.0) or ctrl.elevation_gain_m != 0.0:
		ctrl.free()
		return "restart_race() failed to reset all counters"

	ctrl.free()
	return ""


func test_5_light_start_sector_deltas_track_limits_ghost_and_podium() -> String:
	var ctrl: RaceModeController = RaceModeController.new()
	ctrl.configure_circuit(2400.0, 2, &"s731_test_circuit")
	ctrl.start_countdown()

	# 1. 5-light FIA start gantry lights up 1..5 sequentially and extinguishes at launch
	var l_start: int = ctrl.get_start_lights_lit()
	ctrl.step_race(0.0, Vector3.ZERO, 0.0, 0.0, 0.0, 2.5)
	var l_late: int = ctrl.get_start_lights_lit()
	ctrl.step_race(0.0, Vector3.ZERO, 0.0, 0.0, 0.0, 0.6)
	var l_go: int = ctrl.get_start_lights_lit()
	if l_start < 1 or l_late != 5 or l_go != 0 or ctrl.state != RallyEnums.RaceState.RACING:
		ctrl.free()
		return "5-light gantry sequence invalid (start=%d late=%d go=%d)" % [l_start, l_late, l_go]

	# 2. Sector splits + live PB delta + best-lap ghost recording
	ctrl.step_race(820.0, Vector3(0.0, 0.0, -820.0), 0.0, 0.45, 32.0, 22.0)
	ctrl.step_race(1620.0, Vector3(0.0, 0.0, -1620.0), 0.0, 0.0, 34.0, 18.0)
	var delta_valid: bool = ctrl.last_sector_delta_valid
	var delta_val: float = ctrl.last_sector_delta_s
	ctrl.step_race(1900.0, Vector3(0.0, 0.0, -1900.0), 0.0, 0.0, 34.0, 6.0)
	ctrl.step_race(2420.0, Vector3(0.0, 0.0, -2420.0), 0.0, 0.0, 34.0, 10.0)
	var has_ghost: bool = ctrl.best_lap_ghost != null and not ctrl.best_lap_ghost.samples.is_empty()

	# 3. Track-limits strike 1 warns, strike 2 issues +1.5 s penalty
	var pen1: float = ctrl.step_track_limits(9.5, 5.0, 22.0, 1.4)
	ctrl.step_track_limits(0.0, 5.0, 22.0, 2.6)
	var pen2: float = ctrl.step_track_limits(-9.8, 5.0, 22.0, 1.4)

	# 4. Podium breakdown + RallyHud widgets
	var bd: Dictionary = ctrl.build_podium_breakdown(1, 12, 15000, "GOLD")
	var hud: RallyHud = RallyHud.new()
	hud.update_telemetry(VehicleTelemetry.new(), ctrl, DamageState.new(), 1, 12, 0.0)
	hud.show_podium_breakdown(bd)
	var hud_ok: bool = (
		hud.start_lights_panel != null
		and hud.finish_overlay != null and hud.finish_overlay.visible
		and hud.finish_title_label.text.contains("P1")
	)
	hud.free()
	ctrl.free()

	if not delta_valid or delta_val >= 0.0:
		return "Expected faster second sector PB delta (<0), got valid=%s val=%.2f" % [str(delta_valid), delta_val]
	if not has_ghost:
		return "Expected best_lap_ghost snapshot after completing lap 1"
	if pen1 != 0.0 or not is_equal_approx(pen2, RaceModeController.TRACK_LIMITS_PENALTY_S):
		return "Track-limits warning/penalty invalid (pen1=%.2f pen2=%.2f)" % [pen1, pen2]
	if str(bd["title"]) != "P1 • CHAMPION" or int(bd["credits_earned"]) < 15000 or not hud_ok:
		return "Podium breakdown / HUD overlay invalid: %s hud_ok=%s" % [str(bd), str(hud_ok)]
	return ""
