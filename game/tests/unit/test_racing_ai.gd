extends RefCounted


func test_ai_difficulty_tiers_and_adaptive_bounds() -> String:
	var nov: AiDifficultyProfile = AiDifficultyProfile.create_for_tier(AiDifficultyProfile.SkillTier.NOVICE)
	var pro: AiDifficultyProfile = AiDifficultyProfile.create_for_tier(AiDifficultyProfile.SkillTier.PRO)
	var leg: AiDifficultyProfile = AiDifficultyProfile.create_for_tier(AiDifficultyProfile.SkillTier.LEGEND)
	if not (nov.pace_factor < pro.pace_factor and pro.pace_factor < leg.pace_factor):
		return "AI difficulty pace factors must increase monotonically"

	# Adaptive rubber-band must stay bounded and never cheat physics
	for _i: int in range(100):
		pro.update_adaptive_pace(-900.0, 0.1)
	if pro.effective_pace_factor() > 1.021:
		return "Adaptive pace exceeded physical cap 1.02: %.3f" % pro.effective_pace_factor()
	return ""


func test_corner_speed_respects_curvature_and_surface_grip() -> String:
	var v_straight: float = AiDriverController.compute_corner_target_speed(0.0, RallyEnums.SurfaceType.TARMAC, 0.0, 0.9)
	var v_tight_tarmac: float = AiDriverController.compute_corner_target_speed(0.025, RallyEnums.SurfaceType.TARMAC, 0.0, 0.9)
	var v_tight_ice: float = AiDriverController.compute_corner_target_speed(0.025, RallyEnums.SurfaceType.ICE, 0.0, 0.9)
	if v_tight_tarmac >= v_straight:
		return "Tight corner speed must be lower than straight speed"
	if v_tight_ice >= v_tight_tarmac * 0.75:
		return "Ice corner speed (%.1f) must be much lower than tarmac (%.1f)" % [v_tight_ice, v_tight_tarmac]
	return ""


func test_ai_steers_back_toward_spline_centerline() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(1337)
	var ai: AiDriverController = AiDriverController.new(AiDifficultyProfile.create_for_tier(AiDifficultyProfile.SkillTier.PRO))
	var s0: SplineSample = spline.sample_at_distance(20.0)

	# Place car 3m to the RIGHT of centerline -> AI must steer LEFT (negative steer)
	var off_right_pos: Vector3 = s0.position + s0.right * 3.0
	var inp_right: InputState = ai.compute_input(off_right_pos, s0.forward, s0.right, 15.0, spline, 0.0)

	# Place car 3m to the LEFT of centerline -> AI must steer RIGHT (positive steer)
	var off_left_pos: Vector3 = s0.position - s0.right * 3.0
	var inp_left: InputState = ai.compute_input(off_left_pos, s0.forward, s0.right, 15.0, spline, 0.0)

	if inp_right.steer >= -0.05:
		return "Car offset right should steer left (<0), got %.3f" % inp_right.steer
	if inp_left.steer <= 0.05:
		return "Car offset left should steer right (>0), got %.3f" % inp_left.steer
	return ""


func test_ai_navigation_surface_aware_braking_and_hairpin_scan() -> String:
	var spline: RoadSplineGenerator = RoadSplineGenerator.new(2026)
	var ai_dry: AiDriverController = AiDriverController.new(AiDifficultyProfile.create_for_tier(AiDifficultyProfile.SkillTier.PRO))
	var ai_wet: AiDriverController = AiDriverController.new(AiDifficultyProfile.create_for_tier(AiDifficultyProfile.SkillTier.PRO))

	# Sample an active curved section inside Forest Gravel
	var s0: SplineSample = spline.sample_at_distance(220.0)
	ai_dry.current_spline_distance_m = 220.0
	ai_wet.current_spline_distance_m = 220.0

	var in_dry: InputState = ai_dry.compute_input(s0.position, s0.forward, s0.right, 34.0, spline, 0.0)
	var in_wet: InputState = ai_wet.compute_input(s0.position, s0.forward, s0.right, 34.0, spline, 0.9)

	if ai_wet.last_braking_decel_mps2 >= ai_dry.last_braking_decel_mps2:
		return "Wet braking decel (%.2f) must be lower than dry (%.2f)" % [ai_wet.last_braking_decel_mps2, ai_dry.last_braking_decel_mps2]
	if ai_wet.last_target_speed_mps >= ai_dry.last_target_speed_mps:
		return "Wet target speed (%.2f) must be lower than dry (%.2f)" % [ai_wet.last_target_speed_mps, ai_dry.last_target_speed_mps]
	if not is_finite(in_dry.steer) or not is_finite(in_wet.steer):
		return "AI navigation produced non-finite steering output"
	return ""
