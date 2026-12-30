class_name AiRaceCoordinator
extends Node

const MAX_GRID_CARS_DESKTOP: int = 12
const MAX_GRID_CARS_MOBILE: int = 8
const GRID_LONGITUDINAL_SPACING_M: float = 7.5
const GRID_LATERAL_SEPARATION_M: float = 3.8
const GRID_EDGE_MARGIN_M: float = 1.35


static func get_max_grid_cars(tier: RallyEnums.QualityTier) -> int:
	if tier == RallyEnums.QualityTier.LOW or tier == RallyEnums.QualityTier.MEDIUM:
		return MAX_GRID_CARS_MOBILE
	return MAX_GRID_CARS_DESKTOP

var spline: RoadSplineGenerator
var agents: Array[Dictionary] = [] # [{id, driver, planner, pos, forward, right, speed_mps, spline_dist}]
var start_grid_slots: Array[Dictionary] = []
var _opponents_buf: Array[Dictionary] = []


func setup(road_spline: RoadSplineGenerator) -> void:
	spline = road_spline
	agents.clear()
	start_grid_slots.clear()


static func compute_start_grid_slots(
	road_spline: RoadSplineGenerator,
	total_cars: int,
	base_distance_m: float = 10.0
) -> Array[Dictionary]:
	var slots: Array[Dictionary] = []
	if road_spline == null or total_cars <= 0:
		return slots
	for k: int in range(total_cars):
		var dist_m: float = base_distance_m + float(k) * GRID_LONGITUDINAL_SPACING_M
		var sample: SplineSample = road_spline.sample_at_distance(dist_m)
		var max_half_lat: float = maxf(sample.road_half_width - GRID_EDGE_MARGIN_M, 0.0)
		var half_lat: float = minf(GRID_LATERAL_SEPARATION_M * 0.5, max_half_lat)
		var col_sign: float = 1.0 if (k % 2) == 0 else -1.0
		var lat_off: float = col_sign * half_lat
		var world_pos: Vector3 = sample.position + sample.right * lat_off
		slots.append({
			"slot_index": k,
			"spline_dist": dist_m,
			"lateral_offset": lat_off,
			"position": world_pos,
			"forward": sample.forward,
			"right": sample.right,
			"sample": sample,
		})
	return slots


func build_start_grid(total_cars: int, base_distance_m: float = 10.0) -> Array[Dictionary]:
	start_grid_slots = compute_start_grid_slots(spline, total_cars, base_distance_m)
	return start_grid_slots


func get_start_grid_slot(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= start_grid_slots.size():
		return {}
	return start_grid_slots[slot_index]


func register_ai(agent_id: StringName, skill: AiDifficultyProfile.SkillTier, start_dist_m: float = 0.0, start_lat_m: float = 0.0, slot_idx: int = -1) -> void:
	var profile: AiDifficultyProfile = AiDifficultyProfile.create_driver_persona(slot_idx if slot_idx >= 0 else agents.size(), skill)
	var driver: AiDriverController = AiDriverController.new(profile)
	driver.current_spline_distance_m = start_dist_m
	var planner: AiTacticalPlanner = AiTacticalPlanner.new()
	planner.current_lateral_offset_m = start_lat_m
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
	var base_in: InputState = driver.compute_input(pos, forward, right, speed_mps, spline, wetness, lat_offset, _opponents_buf)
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
