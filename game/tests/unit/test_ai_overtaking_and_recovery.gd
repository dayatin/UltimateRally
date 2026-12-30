extends RefCounted


func test_ai_overtaking_selects_open_passing_lane() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(1337)
	var planner: AiTacticalPlanner = AiTacticalPlanner.new()
	var s_self: SplineSample = spline.sample_at_distance(50.0)
	var s_opp: SplineSample = spline.sample_at_distance(68.0)

	# Slower opponent blocking the right side (+1.5m) -> planner should shift LEFT (< 0)
	var opps: Array[Dictionary] = [
		{"pos": s_opp.position + s_opp.right * 1.5, "spline_dist": 68.0, "speed_mps": 12.0}
	]
	var lat: float = 0.0
	for _i: int in range(30):
		lat = planner.evaluate_lateral_offset(s_self.position, 50.0, 26.0, spline, opps, [], 0.05)

	if lat >= -0.6:
		return "Expected AI to shift to left passing lane (< -0.6m), got %.2fm" % lat
	return ""


func test_ai_hazard_avoidance_and_stuck_recovery() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(1337)
	var planner: AiTacticalPlanner = AiTacticalPlanner.new()
	var s0: SplineSample = spline.sample_at_distance(40.0)
	var s_hz: SplineSample = spline.sample_at_distance(60.0)

	# Hazard on centerline/slightly left (-0.3m) -> planner should shift RIGHT (> 0.5m)
	var hazards: Array[Vector3] = [s_hz.position - s_hz.right * 0.3]
	var lat: float = 0.0
	for _i: int in range(30):
		lat = planner.evaluate_lateral_offset(s0.position, 40.0, 20.0, spline, [], hazards, 0.05)
	if lat <= 0.5:
		return "Expected hazard avoidance shift right (> 0.5m), got %.2fm" % lat

	# Simulate stalled car for 3.0s -> recovery must activate
	for _i: int in range(30):
		planner.update_recovery_state(0.1, 1.0, 0.1)
	if not planner.is_recovering:
		return "Expected stuck recovery to trigger after 3.0s stalled"
	var rec_in: InputState = planner.apply_recovery_override(InputState.new())
	if rec_in.brake < 0.5:
		return "Recovery override must engage brake/reverse"
	return ""


func test_multi_car_race_coordinator_standings() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(2026)
	var coord: AiRaceCoordinator = AiRaceCoordinator.new()
	coord.setup(spline)
	coord.register_ai(&"ai_1", AiDifficultyProfile.SkillTier.PRO, 420.0)
	coord.register_ai(&"ai_2", AiDifficultyProfile.SkillTier.CLUBMAN, 290.0)
	coord.register_ai(&"ai_3", AiDifficultyProfile.SkillTier.LEGEND, 510.0)

	var board: Array[Dictionary] = coord.get_standings(360.0)
	coord.free()
	if board.size() != 4:
		return "Expected 4 racers in standings, got %d" % board.size()
	if board[0]["id"] != &"ai_3" or board[1]["id"] != &"ai_1" or board[2]["id"] != &"player":
		return "Standings order incorrect: %s" % str(board)
	return ""


func test_ai_defensive_line_leaves_fair_room() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(1337)
	var planner: AiTacticalPlanner = AiTacticalPlanner.new()
	var s_self: SplineSample = spline.sample_at_distance(120.0)
	var s_rear: SplineSample = spline.sample_at_distance(106.0)

	# Faster rival closing from 14m behind on the RIGHT (+1.8m)
	var opps: Array[Dictionary] = [
		{"pos": s_rear.position + s_rear.right * 1.8, "spline_dist": 106.0, "speed_mps": 32.0}
	]
	var lat: float = 0.0
	for _i: int in range(30):
		lat = planner.evaluate_lateral_offset(s_self.position, 120.0, 24.0, spline, opps, [], 0.05)

	if not planner.is_defending:
		return "Expected AI defensive flag to activate when faster rival closes from behind"
	var max_fair_lat: float = maxf(s_self.road_half_width - 1.2, 1.0) * 0.55 + 0.05
	if lat <= 0.2 or lat > max_fair_lat:
		return "Defensive offset out of fair bounds (0.2..%.2fm), got %.2fm" % [max_fair_lat, lat]
	return ""


func test_adaptive_difficulty_easing_and_recovery_escalation() -> String:
	var profile: AiDifficultyProfile = AiDifficultyProfile.create_for_tier(AiDifficultyProfile.SkillTier.CLUBMAN)
	var base_pace: float = profile.effective_pace_factor()
	for _i: int in range(30):
		profile.update_adaptive_pace(400.0, 0.1) # AI far ahead -> ease off
	if profile.effective_pace_factor() >= base_pace or profile.get_adaptive_multiplier() < 0.78:
		return "Adaptive easing out of bounds: mult=%.3f pace=%.3f" % [profile.get_adaptive_multiplier(), profile.effective_pace_factor()]
	profile.reset_adaptive()
	if not is_equal_approx(profile.get_adaptive_multiplier(), 1.0):
		return "reset_adaptive() failed to restore multiplier to 1.0"

	var planner: AiTacticalPlanner = AiTacticalPlanner.new()
	# Simulate 3 consecutive far-offroad recovery triggers -> respawn escalation flag
	for _attempt: int in range(3):
		for _t: int in range(28):
			planner.update_recovery_state(4.0, 18.0, 0.1)
		for _r: int in range(16):
			planner.update_recovery_state(0.5, 18.0, 0.1)
	if not planner.needs_respawn_reset:
		return "Expected needs_respawn_reset after %d failed recoveries (got %d)" % [AiTacticalPlanner.MAX_RECOVERY_ATTEMPTS_BEFORE_RESPAWN, planner.recovery_attempts]
	return ""


func test_ai_coordinator_full_stage_soak_and_career_progression() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(20261042)
	var coord: AiRaceCoordinator = AiRaceCoordinator.new()
	coord.setup(spline)
	coord.register_ai(&"nov", AiDifficultyProfile.SkillTier.NOVICE, 40.0)
	coord.register_ai(&"clb", AiDifficultyProfile.SkillTier.CLUBMAN, 50.0)
	coord.register_ai(&"leg", AiDifficultyProfile.SkillTier.LEGEND, 60.0)

	var hazards: Array[Vector3] = [spline.sample_at_distance(120.0).position]
	var agent_dists: Array[float] = [40.0, 50.0, 60.0]
	for _frame: int in range(200):
		for i: int in range(3):
			var s: SplineSample = spline.sample_at_distance(agent_dists[i])
			var inp: InputState = coord.step_agent_input(i, s.position, s.forward, s.right, 22.0, 55.0, hazards, 0.3, 0.05)
			if not is_finite(inp.steer) or not is_finite(inp.throttle) or not is_finite(inp.brake):
				coord.free()
				return "AI agent %d produced non-finite input during 200-frame soak" % i
			agent_dists[i] += 1.1 + float(i) * 0.15

	var board: Array[Dictionary] = coord.get_standings(180.0)
	coord.free()
	if board.size() != 4 or float(board[0]["spline_dist"]) < float(board[3]["spline_dist"]):
		return "Coordinator standings invalid after soak: %s" % str(board)

	# Full 4-tier Championship progression -> unlock all vehicles & achievements
	var prof: SaveProfileData = SaveProfileData.new()
	prof.credits = 25000
	var events: Array[Dictionary] = CareerManager.get_championship_events()
	for ev: Dictionary in events:
		var eid: StringName = ev["id"] as StringName
		if not CareerManager.is_event_unlocked(prof, eid):
			return "Event %s did not unlock in sequence" % String(eid)
		CareerManager.record_event_result(prof, eid, 1, {"finished": true, "distance_m": float(ev["length_m"]), "total_time_s": 90.0})
	prof.best_endless_distance_m = 6000.0
	prof.total_distance_km = 30.0
	for vid: StringName in [&"rally_rwd_classic", &"rally_awd_group_a", &"rally_awd_wrc"]:
		CareerManager.purchase_vehicle(prof, vid)

	var achs: Array[Dictionary] = CareerManager.evaluate_and_unlock_achievements(prof)
	for core_id: String in ["first_finish", "endless_5km", "distance_25km", "first_gold", "season_champion", "collector"]:
		if not (core_id in prof.unlocked_achievements):
			return "Missing core achievement after full season: %s" % core_id
	if achs.size() < 6 or prof.unlocked_achievements.size() < 6:
		return "Expected >= 6 achievements unlocked after full season (got %d)" % prof.unlocked_achievements.size()
	return ""
