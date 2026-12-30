class_name UrbanTrafficController
extends Node3D

## S4.4.1: Living urban civilian traffic controller (MultiMesh-batched, 2 draw calls total).
## - Free Roam / traffic_enabled=true: Active two-way spline-lane civilian traffic synced to
##   TrackLandmarkLibrary traffic lights (0=Green, 1=Amber, 2=Red) with headway spacing.
## - Closed GP circuits (traffic_enabled=false): Main racing lanes stay 100% clear; runs
##   perpendicular cross-street traffic (synced opposite signal phase) + varied parked cars.

enum SignalPhase {
	GREEN = 0,
	AMBER = 1,
	RED = 2,
}

const INTERSECTION_FIRST_M: float = 34.0
const INTERSECTION_STEP_M: float = 140.0
const SIGNAL_CYCLE_S: float = 9.0
const LANE_OFFSET_M: float = 2.65
const CROSS_STOP_LAT_OFFSET_M: float = 7.35
const CROSS_MAX_LAT_M: float = 42.0
const MIN_HEADWAY_M: float = 11.5

var biome: RallyEnums.BiomeType = RallyEnums.BiomeType.NEW_YORK_CITY
var traffic_enabled: bool = false
var closed_loop: bool = true
var stage_length_m: float = 4800.0
var road_half_width_m: float = 6.0

var _spline: RoadSplineGenerator = null
var _cars_mmi: MultiMeshInstance3D = null
var _cars_mm: MultiMesh = null
var _parked_mmi: MultiMeshInstance3D = null
var _parked_mm: MultiMesh = null

var _main_lane_agents: Array[Dictionary] = [] # {dist_m, lane_sign, speed_mps, max_speed_mps, scale, color, stopped}
var _cross_agents: Array[Dictionary] = [] # {inter_d_m, side_sign, lat_m, dir_sign, speed_mps, max_speed_mps, scale, color, stopped}
var _parked_entries: Array[Dictionary] = [] # {xf, color}
var _current_phase: SignalPhase = SignalPhase.GREEN
var _sim_time_s: float = 0.0
var _near_miss_cooldowns: Dictionary = {} # int -> float

static var _shared_car_mesh: ArrayMesh = null


static func get_signal_phase_at_time(time_s: float) -> SignalPhase:
	var idx: int = int(floor(fposmod(time_s, SIGNAL_CYCLE_S) / (SIGNAL_CYCLE_S / 3.0)))
	return clampi(idx, 0, 2) as SignalPhase


static func _get_city_palette(b: RallyEnums.BiomeType) -> Array[Color]:
	match b:
		RallyEnums.BiomeType.NEW_YORK_CITY:
			return [
				Color(0.92, 0.72, 0.12), # Yellow cab
				Color(0.92, 0.72, 0.12), # Yellow cab (higher weight)
				Color(0.18, 0.22, 0.28), # Charcoal sedan
				Color(0.76, 0.78, 0.80), # Silver SUV
				Color(0.14, 0.26, 0.44), # Navy cruiser
				Color(0.62, 0.14, 0.14), # Burgundy coupe
				Color(0.84, 0.84, 0.82), # White van
			]
		RallyEnums.BiomeType.DESERT_CITY:
			return [
				Color(0.86, 0.84, 0.80), # Pearl white SUV
				Color(0.80, 0.74, 0.62), # Champagne sand
				Color(0.72, 0.75, 0.78), # Metallic silver
				Color(0.16, 0.18, 0.22), # Obsidian black
				Color(0.16, 0.34, 0.48), # Coastal blue
				Color(0.66, 0.22, 0.16), # Terracotta sport
			]
		RallyEnums.BiomeType.RUSSIAN_CITY:
			return [
				Color(0.22, 0.26, 0.30), # Slate gray
				Color(0.72, 0.76, 0.80), # Winter silver
				Color(0.56, 0.16, 0.16), # Deep crimson
				Color(0.16, 0.30, 0.26), # Pine green
				Color(0.20, 0.28, 0.42), # Steel blue
				Color(0.80, 0.82, 0.84), # Frost white
			]
		_:
			return [Color(0.72, 0.74, 0.76), Color(0.22, 0.30, 0.42), Color(0.58, 0.18, 0.16)]


func setup(
	spline: RoadSplineGenerator,
	biome_type: RallyEnums.BiomeType,
	length_m: float,
	enable_main_lane_traffic: bool,
	world_seed: int = 2026
) -> void:
	name = "UrbanTrafficController"
	_spline = spline
	biome = biome_type
	stage_length_m = maxf(length_m, 600.0)
	closed_loop = spline != null and spline.closed_loop
	traffic_enabled = enable_main_lane_traffic
	set_meta(&"full_loop_mesh", true)

	if _spline != null:
		road_half_width_m = _spline.sample_at_distance(0.0).road_half_width

	_main_lane_agents.clear()
	_cross_agents.clear()
	_parked_entries.clear()
	_near_miss_cooldowns.clear()
	_sim_time_s = 0.0

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = world_seed ^ 0x4A77C31
	var palette: Array[Color] = _get_city_palette(biome)

	var is_city: bool = (
		biome == RallyEnums.BiomeType.NEW_YORK_CITY
		or biome == RallyEnums.BiomeType.DESERT_CITY
		or biome == RallyEnums.BiomeType.RUSSIAN_CITY
	)
	if not is_city or _spline == null:
		return

	# 1. Active main-avenue spline-lane civilian traffic (Free Roam / Traffic toggle ON)
	if traffic_enabled:
		var num_main: int = clampi(int(round(stage_length_m / 240.0)), 12, 26)
		for i: int in range(num_main):
			var lane_sign: float = 1.0 if (i % 2 == 0) else -1.0
			var start_d: float = fposmod(float(i) * (stage_length_m / float(num_main)) + rng.randf_range(0.0, 28.0), stage_length_m)
			var is_suv: bool = (i % 3 == 0)
			var max_spd: float = rng.randf_range(12.5, 18.5)
			var col: Color = palette[rng.randi() % palette.size()]
			_main_lane_agents.append({
				"dist_m": start_d,
				"lane_sign": lane_sign,
				"speed_mps": max_spd * 0.75,
				"max_speed_mps": max_spd,
				"scale": Vector3(1.08, 1.24, 1.08) if is_suv else Vector3(1.0, 0.96, 1.0),
				"color": col,
				"stopped": false,
			})

	# 2. Cross-street traffic on perpendicular 140m intersections (active in BOTH GP & Free Roam,
	# strictly outside roadbed curbs so closed GP racing lanes stay 100% clear)
	var d_int: float = INTERSECTION_FIRST_M
	var ci: int = 0
	while d_int < stage_length_m:
		var side_sign: float = -1.0 if (ci % 2 == 0) else 1.0
		var is_suv_c: bool = (ci % 3 == 1)
		_cross_agents.append({
			"inter_d_m": d_int,
			"side_sign": side_sign,
			"lat_m": side_sign * rng.randf_range(road_half_width_m + CROSS_STOP_LAT_OFFSET_M + 4.0, CROSS_MAX_LAT_M - 6.0),
			"dir_sign": -side_sign, # approaches intersection curb line
			"speed_mps": 0.0,
			"max_speed_mps": rng.randf_range(9.5, 13.5),
			"scale": Vector3(1.06, 1.22, 1.05) if is_suv_c else Vector3(0.98, 0.96, 1.0),
			"color": palette[rng.randi() % palette.size()],
			"stopped": false,
		})
		d_int += INTERSECTION_STEP_M
		ci += 1

	# 3. Varied parked civilian vehicles along urban kerb bays (outside active racing surface)
	var d_pk: float = 28.0
	var pi: int = 0
	while d_pk < stage_length_m - 12.0:
		# Avoid blocking 140m crosswalk intersection stubs
		var xw_phase: float = absf(fposmod(d_pk - INTERSECTION_FIRST_M + 70.0, INTERSECTION_STEP_M) - 70.0)
		if xw_phase > 14.0:
			var s_pk: SplineSample = _spline.sample_at_distance(fposmod(d_pk, stage_length_m))
			var fwd_p: Vector3 = Vector3(s_pk.forward.x, 0.0, s_pk.forward.z).normalized()
			var right_p: Vector3 = fwd_p.cross(Vector3.UP).normalized()
			var pk_side: float = -1.0 if (pi % 2 == 0) else 1.0
			# Seat parked cars flush on the widened NYC concrete plaza apron (y=0.20) or Desert/Russian apron (y=-0.02).
			var pk_lat: float = pk_side * (road_half_width_m + 6.15 + rng.randf_range(0.0, 0.45))
			var pk_y: float = 0.16 if (biome == RallyEnums.BiomeType.NEW_YORK_CITY or biome == RallyEnums.BiomeType.RUSSIAN_CITY) else -0.02
			var is_suv_p: bool = (rng.randi() % 3 == 0)
			var b_pk: Basis = Basis.looking_at(fwd_p if pk_side > 0.0 else -fwd_p, Vector3.UP)
			b_pk = b_pk.scaled(Vector3(1.06, 1.22, 1.06) if is_suv_p else Vector3(0.98, 0.95, 1.0))
			_parked_entries.append({
				"xf": Transform3D(b_pk, s_pk.position + right_p * pk_lat + Vector3(0.0, pk_y, 0.0)),
				"color": palette[rng.randi() % palette.size()],
			})
		d_pk += rng.randf_range(34.0, 52.0)
		pi += 1

	_build_multimesh_pools()
	step(0.0, 0.0)


func _build_multimesh_pools() -> void:
	for child: Node in get_children():
		child.queue_free()

	var mesh: ArrayMesh = _get_civilian_car_mesh()
	var total_moving: int = _main_lane_agents.size() + _cross_agents.size()
	if total_moving > 0:
		_cars_mm = MultiMesh.new()
		_cars_mm.transform_format = MultiMesh.TRANSFORM_3D
		_cars_mm.use_colors = true
		_cars_mm.mesh = mesh
		_cars_mm.instance_count = total_moving
		_cars_mmi = MultiMeshInstance3D.new()
		_cars_mmi.name = "ActiveTrafficMMI"
		_cars_mmi.multimesh = _cars_mm
		_cars_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_cars_mmi.visibility_range_end = 0.0
		_cars_mmi.set_meta(&"full_loop_mesh", true)
		add_child(_cars_mmi)

	if not _parked_entries.is_empty():
		_parked_mm = MultiMesh.new()
		_parked_mm.transform_format = MultiMesh.TRANSFORM_3D
		_parked_mm.use_colors = true
		_parked_mm.mesh = mesh
		_parked_mm.instance_count = _parked_entries.size()
		for i: int in range(_parked_entries.size()):
			var e: Dictionary = _parked_entries[i]
			_parked_mm.set_instance_transform(i, e["xf"] as Transform3D)
			_parked_mm.set_instance_color(i, e["color"] as Color)
		_parked_mmi = MultiMeshInstance3D.new()
		_parked_mmi.name = "VariedParkedCarsMMI"
		_parked_mmi.multimesh = _parked_mm
		_parked_mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_parked_mmi.visibility_range_end = 0.0
		_parked_mmi.set_meta(&"full_loop_mesh", true)
		add_child(_parked_mmi)


func step(delta: float, world_time_s: float) -> void:
	if _spline == null or _cars_mm == null:
		return
	var dt: float = clampf(delta, 0.0, 0.1)
	_sim_time_s = world_time_s
	_current_phase = get_signal_phase_at_time(world_time_s)

	# Decay near-miss cooldowns
	var expired_keys: Array[int] = []
	for k: Variant in _near_miss_cooldowns.keys():
		var rem: float = float(_near_miss_cooldowns[k]) - dt
		if rem <= 0.0:
			expired_keys.append(int(k))
		else:
			_near_miss_cooldowns[k] = rem
	for ek: int in expired_keys:
		_near_miss_cooldowns.erase(ek)

	var must_stop_main: bool = (_current_phase != SignalPhase.GREEN)
	var must_stop_cross: bool = (_current_phase != SignalPhase.RED)
	var mm_idx: int = 0

	# 1. Step main-avenue spline-lane traffic
	for i: int in range(_main_lane_agents.size()):
		var ag: Dictionary = _main_lane_agents[i]
		var d: float = float(ag["dist_m"])
		var lane_sign: float = float(ag["lane_sign"])
		var spd: float = float(ag["speed_mps"])
		var max_spd: float = float(ag["max_speed_mps"])
		var should_brake: bool = false

		# Check upcoming intersection stop line (12m ahead)
		if must_stop_main:
			var dist_to_int: float = _distance_to_next_intersection(d, lane_sign)
			if dist_to_int >= 1.5 and dist_to_int <= 16.0:
				should_brake = true

		# Maintain safe headway behind lead car in the same lane
		if not should_brake:
			for j: int in range(_main_lane_agents.size()):
				if i == j:
					continue
				var other: Dictionary = _main_lane_agents[j]
				if not is_equal_approx(float(other["lane_sign"]), lane_sign):
					continue
				var gap: float = fposmod((float(other["dist_m"]) - d) * lane_sign, stage_length_m)
				if gap > 0.1 and gap < MIN_HEADWAY_M:
					should_brake = true
					break

		var target_spd: float = 0.0 if should_brake else max_spd
		spd = move_toward(spd, target_spd, (14.0 if should_brake else 6.5) * dt)
		d = fposmod(d + spd * lane_sign * dt, stage_length_m)
		ag["speed_mps"] = spd
		ag["dist_m"] = d
		ag["stopped"] = spd < 0.25

		var s: SplineSample = _spline.sample_at_distance(d)
		var fwd: Vector3 = Vector3(s.forward.x, 0.0, s.forward.z).normalized()
		var right: Vector3 = fwd.cross(Vector3.UP).normalized()
		var b: Basis = Basis.looking_at(fwd * lane_sign, Vector3.UP).scaled(ag["scale"] as Vector3)
		var pos: Vector3 = s.position + right * (lane_sign * LANE_OFFSET_M)
		_cars_mm.set_instance_transform(mm_idx, Transform3D(b, pos))
		_cars_mm.set_instance_color(mm_idx, ag["color"] as Color)
		mm_idx += 1

	# 2. Step perpendicular cross-street traffic (stays strictly outside active track surface!)
	var min_stop_abs: float = road_half_width_m + CROSS_STOP_LAT_OFFSET_M
	for j: int in range(_cross_agents.size()):
		var cg: Dictionary = _cross_agents[j]
		var inter_d: float = float(cg["inter_d_m"])
		var side_sign: float = float(cg["side_sign"])
		var lat_m: float = float(cg["lat_m"])
		var dir_sign: float = float(cg["dir_sign"])
		var spd_c: float = float(cg["speed_mps"])
		var max_spd_c: float = float(cg["max_speed_mps"])

		var stop_line_abs: float = min_stop_abs
		var approaching_curb: bool = (signf(dir_sign) == -signf(side_sign))
		var brake_c: bool = approaching_curb and (must_stop_cross or absf(lat_m) <= stop_line_abs + 1.2)
		var target_c: float = 0.0 if brake_c else max_spd_c
		spd_c = move_toward(spd_c, target_c, (12.0 if brake_c else 5.5) * dt)
		lat_m += spd_c * dir_sign * dt

		# Oscillate smoothly along side-street stub without ever entering racing tarmac
		if absf(lat_m) < min_stop_abs:
			lat_m = side_sign * min_stop_abs
			dir_sign = side_sign # reverse away from racing road
		elif absf(lat_m) > CROSS_MAX_LAT_M:
			lat_m = side_sign * CROSS_MAX_LAT_M
			dir_sign = -side_sign # approach back toward intersection

		cg["lat_m"] = lat_m
		cg["dir_sign"] = dir_sign
		cg["speed_mps"] = spd_c
		cg["stopped"] = spd_c < 0.25

		var sc: SplineSample = _spline.sample_at_distance(fposmod(inter_d, stage_length_m))
		var fwdc: Vector3 = Vector3(sc.forward.x, 0.0, sc.forward.z).normalized()
		var rightc: Vector3 = fwdc.cross(Vector3.UP).normalized()
		var bc: Basis = Basis.looking_at(rightc * dir_sign, Vector3.UP).scaled(cg["scale"] as Vector3)
		var pos_c: Vector3 = sc.position + rightc * lat_m + fwdc * (2.6 * dir_sign) + Vector3(0.0, -0.02, 0.0)
		_cars_mm.set_instance_transform(mm_idx, Transform3D(bc, pos_c))
		_cars_mm.set_instance_color(mm_idx, cg["color"] as Color)
		mm_idx += 1


func _distance_to_next_intersection(cur_d: float, dir_sign: float) -> float:
	var best: float = INF
	var d_int: float = INTERSECTION_FIRST_M
	while d_int < stage_length_m:
		var delta: float = fposmod((d_int - cur_d) * dir_sign, stage_length_m)
		if delta < best:
			best = delta
		d_int += INTERSECTION_STEP_M
	return best


func get_signal_phase() -> SignalPhase:
	return _current_phase


func get_main_lane_agent_count() -> int:
	return _main_lane_agents.size()


func get_cross_street_agent_count() -> int:
	return _cross_agents.size()


func get_parked_car_count() -> int:
	return _parked_entries.size()


func get_stopped_main_lane_count() -> int:
	var cnt: int = 0
	for ag: Dictionary in _main_lane_agents:
		if bool(ag.get("stopped", false)):
			cnt += 1
	return cnt


func check_near_miss(player_world_pos: Vector3, player_speed_mps: float) -> bool:
	if not traffic_enabled or player_speed_mps < 20.0 or _cars_mm == null:
		return false
	for i: int in range(_main_lane_agents.size()):
		if _near_miss_cooldowns.has(i):
			continue
		var xf: Transform3D = _cars_mm.get_instance_transform(i)
		var d: float = player_world_pos.distance_to(xf.origin)
		if d >= 2.2 and d <= 4.4:
			_near_miss_cooldowns[i] = 4.0
			return true
	return false


static func _get_civilian_car_mesh() -> ArrayMesh:
	if _shared_car_mesh != null:
		return _shared_car_mesh
	var mesh: ArrayMesh = ArrayMesh.new()

	# Surface 0: Painted body shell (white base multiplied by MultiMesh.instance_color)
	var st_body: SurfaceTool = SurfaceTool.new()
	st_body.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box(st_body, Vector3(0.0, 0.56, 0.0), Vector3(1.82, 0.56, 4.18))   # lower body
	_append_box(st_body, Vector3(0.0, 1.06, -0.14), Vector3(1.56, 0.46, 2.08)) # cabin roof frame
	st_body.generate_normals()
	st_body.commit(mesh)
	var body_mat: StandardMaterial3D = StandardMaterial3D.new()
	body_mat.albedo_color = Color(1.0, 1.0, 1.0)
	body_mat.vertex_color_use_as_albedo = true
	body_mat.roughness = 0.28
	body_mat.metallic = 0.45
	mesh.surface_set_material(0, body_mat)

	# Surface 1: Tinted glass band, dark tyres & subtle lights (excluded from instance paint tint!)
	var st_trim: SurfaceTool = SurfaceTool.new()
	st_trim.begin(Mesh.PRIMITIVE_TRIANGLES)
	_append_box(st_trim, Vector3(0.0, 1.04, -0.14), Vector3(1.59, 0.34, 2.12)) # wraparound dark glass
	for wx: float in [-0.88, 0.88]:
		for wz: float in [-1.28, 1.28]:
			_append_box(st_trim, Vector3(wx, 0.30, wz), Vector3(0.26, 0.60, 0.60)) # wheels
	st_trim.generate_normals()
	st_trim.commit(mesh)
	var trim_mat: StandardMaterial3D = StandardMaterial3D.new()
	trim_mat.albedo_color = Color(0.14, 0.16, 0.19)
	trim_mat.roughness = 0.42
	trim_mat.metallic = 0.25
	trim_mat.vertex_color_use_as_albedo = false
	mesh.surface_set_material(1, trim_mat)

	_shared_car_mesh = mesh
	return mesh


static func _append_box(st: SurfaceTool, center: Vector3, size: Vector3) -> void:
	var hx: float = size.x * 0.5
	var hy: float = size.y * 0.5
	var hz: float = size.z * 0.5
	var c000: Vector3 = center + Vector3(-hx, -hy, -hz)
	var c100: Vector3 = center + Vector3(hx, -hy, -hz)
	var c110: Vector3 = center + Vector3(hx, hy, -hz)
	var c010: Vector3 = center + Vector3(-hx, hy, -hz)
	var c001: Vector3 = center + Vector3(-hx, -hy, hz)
	var c101: Vector3 = center + Vector3(hx, -hy, hz)
	var c111: Vector3 = center + Vector3(hx, hy, hz)
	var c011: Vector3 = center + Vector3(-hx, hy, hz)
	var quads: Array[Array] = [
		[c001, c101, c111, c011], [c100, c000, c010, c110],
		[c000, c001, c011, c010], [c101, c100, c110, c111],
		[c011, c111, c110, c010], [c000, c100, c101, c001],
	]
	for q: Array in quads:
		st.add_vertex(q[0] as Vector3)
		st.add_vertex(q[1] as Vector3)
		st.add_vertex(q[2] as Vector3)
		st.add_vertex(q[0] as Vector3)
		st.add_vertex(q[2] as Vector3)
		st.add_vertex(q[3] as Vector3)
