class_name AiRaceCoordinator
extends Node

var spline: RoadSplineGenerator
var agents: Array[Dictionary] = [] # [{id, driver, planner, pos, forward, right, speed_mps, spline_dist}]
var _opponents_buf: Array[Dictionary] = []


func setup(road_spline: RoadSplineGenerator) -> void:
	spline = road_spline
	agents.clear()


func register_ai(agent_id: StringName, skill: AiDifficultyProfile.SkillTier, start_dist_m: float = 0.0) -> void:
	var profile: AiDifficultyProfile = AiDifficultyProfile.create_for_tier(skill)
	var driver: AiDriverController = AiDriverController.new(profile)
	driver.current_spline_distance_m = start_dist_m
	var planner: AiTacticalPlanner = AiTacticalPlanner.new()
	agents.append({
		"id": agent_id,
		"driver": driver,
		"planner": planner,
		"pos": Vector3.ZERO,
		"forward": Vector3.FORWARD,
		"right": Vector3.RIGHT,
		"speed_mps": 0.0,
		"spline_dist": start_dist_m,
	})


func step_agent_input(
	agent_index: int,
	pos: Vector3,
	forward: Vector3,
	right: Vector3,
	speed_mps: float,
	player_dist_m: float,
	hazards: Array[Vector3],
	wetness: float,
	delta: float
) -> InputState:
	if agent_index < 0 or agent_index >= agents.size() or spline == null:
		return InputState.new()

	var entry: Dictionary = agents[agent_index]
	var driver: AiDriverController = entry["driver"] as AiDriverController
	var planner: AiTacticalPlanner = entry["planner"] as AiTacticalPlanner

	entry["pos"] = pos
	entry["forward"] = forward
	entry["right"] = right
	entry["speed_mps"] = speed_mps

	_opponents_buf.clear()
	for i: int in range(agents.size()):
		if i != agent_index:
			_opponents_buf.append(agents[i])

	var lat_offset: float = planner.evaluate_lateral_offset(
		pos,
		driver.current_spline_distance_m,
		speed_mps,
		spline,
		_opponents_buf,
		hazards,
		delta
	)

	driver.difficulty.update_adaptive_pace(driver.current_spline_distance_m - player_dist_m, delta)
	var base_in: InputState = driver.compute_input(pos, forward, right, speed_mps, spline, wetness, lat_offset)
	entry["spline_dist"] = driver.current_spline_distance_m

	var s: SplineSample = spline.sample_at_distance(driver.current_spline_distance_m)
	var lat_err: float = (pos - s.position).dot(s.right)
	planner.update_recovery_state(speed_mps, lat_err, delta)
	return planner.apply_recovery_override(base_in)


func get_standings(player_dist_m: float, player_id: StringName = &"player") -> Array[Dictionary]:
	var board: Array[Dictionary] = [{"id": player_id, "spline_dist": player_dist_m, "is_player": true}]
	for entry: Dictionary in agents:
		board.append({"id": entry["id"], "spline_dist": float(entry["spline_dist"]), "is_player": false})
	board.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["spline_dist"]) > float(b["spline_dist"]))
	return board
