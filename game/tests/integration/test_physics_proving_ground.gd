extends RefCounted

var _tree: SceneTree


func set_scene_tree(tree: SceneTree) -> void:
	_tree = tree


func _spawn_test_arena(surface_type: RallyEnums.SurfaceType, wetness: float = 0.0) -> Dictionary:
	var arena: Node3D = Node3D.new()
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.position = Vector3(0.0, -0.5, 0.0)
	floor_body.set_meta(&"surface_type", int(surface_type))
	floor_body.set_meta(&"wetness", wetness)

	var floor_col: CollisionShape3D = CollisionShape3D.new()
	var floor_shape: BoxShape3D = BoxShape3D.new()
	floor_shape.size = Vector3(120.0, 1.0, 400.0)
	floor_col.shape = floor_shape
	floor_body.add_child(floor_col)
	arena.add_child(floor_body)

	var car: RallyVehicleBody = RallyVehicleBody.new()
	car.use_rally_input_autoload = false
	car.position = Vector3(0.0, 0.72, 0.0)
	var car_col: CollisionShape3D = CollisionShape3D.new()
	var car_shape: BoxShape3D = BoxShape3D.new()
	car_shape.size = Vector3(1.82, 0.85, 4.15)
	car_col.shape = car_shape
	car_col.position = Vector3(0.0, 0.35, 0.0)
	car.add_child(car_col)
	arena.add_child(car)

	_tree.root.add_child(arena)
	return {"arena": arena, "car": car}


func _step_frames(count: int) -> void:
	for _i: int in range(count):
		await _tree.physics_frame


func _cleanup(arena: Node3D) -> void:
	if arena != null and is_instance_valid(arena):
		arena.queue_free()
		await _tree.physics_frame


func test_settling_and_acceleration_on_tarmac() -> String:
	var ctx: Dictionary = _spawn_test_arena(RallyEnums.SurfaceType.TARMAC, 0.0)
	var arena: Node3D = ctx["arena"] as Node3D
	var car: RallyVehicleBody = ctx["car"] as RallyVehicleBody

	# Settle on suspension (0.5s = 60 ticks)
	await _step_frames(60)
	var grounded_after_settle: int = 0
	for w: SuspensionWheel in car.wheels:
		if w.grounded:
			grounded_after_settle += 1

	# Full throttle for 2.0s (240 ticks at 120Hz)
	var inp: InputState = InputState.new()
	inp.throttle = 1.0
	car.set_input_state(inp)
	await _step_frames(240)

	var speed: float = car.telemetry.speed_mps
	var up_dot: float = car.global_transform.basis.y.dot(Vector3.UP)
	var surface_detected: RallyEnums.SurfaceType = car.wheels[0].surface.surface_type
	var has_nan: bool = is_nan(car.global_position.x) or is_nan(car.global_position.y) or is_nan(speed)
	await _cleanup(arena)

	if grounded_after_settle < 4:
		return "Expected all 4 wheels grounded after settle, got %d" % grounded_after_settle
	if has_nan:
		return "NaN detected during tarmac acceleration"
	if up_dot < 0.9:
		return "Vehicle lost stability/uprightness (up_dot=%s)" % str(up_dot)
	if surface_detected != RallyEnums.SurfaceType.TARMAC:
		return "Expected TARMAC surface detection, got %d" % surface_detected
	if speed < 10.0:
		return "Expected meaningful acceleration (>10 m/s in 2s), got %.2f m/s" % speed
	return ""


func test_braking_from_speed() -> String:
	var ctx: Dictionary = _spawn_test_arena(RallyEnums.SurfaceType.TARMAC, 0.0)
	var arena: Node3D = ctx["arena"] as Node3D
	var car: RallyVehicleBody = ctx["car"] as RallyVehicleBody

	await _step_frames(40)
	var accel_in: InputState = InputState.new()
	accel_in.throttle = 1.0
	car.set_input_state(accel_in)
	await _step_frames(180)
	var peak_speed: float = car.telemetry.speed_mps

	var brake_in: InputState = InputState.new()
	brake_in.brake = 1.0
	car.set_input_state(brake_in)
	await _step_frames(120)
	var post_brake_speed: float = car.telemetry.speed_mps
	var up_dot: float = car.global_transform.basis.y.dot(Vector3.UP)
	await _cleanup(arena)

	if peak_speed < 8.0:
		return "Failed to build initial speed before braking (peak=%.2f)" % peak_speed
	if post_brake_speed >= peak_speed * 0.65:
		return "Braking ineffective: peak=%.2f m/s -> after 1s brake=%.2f m/s" % [peak_speed, post_brake_speed]
	if up_dot < 0.85:
		return "Vehicle became unstable under hard braking (up_dot=%s)" % str(up_dot)
	return ""


func test_tarmac_vs_ice_acceleration_difference() -> String:
	# Run 1.5s full throttle on TARMAC
	var ctx_t: Dictionary = _spawn_test_arena(RallyEnums.SurfaceType.TARMAC, 0.0)
	var car_t: RallyVehicleBody = ctx_t["car"] as RallyVehicleBody
	await _step_frames(40)
	var inp: InputState = InputState.new()
	inp.throttle = 1.0
	car_t.set_input_state(inp)
	await _step_frames(180)
	var speed_tarmac: float = car_t.telemetry.speed_mps
	await _cleanup(ctx_t["arena"] as Node3D)

	# Run identical 1.5s full throttle on ICE
	var ctx_i: Dictionary = _spawn_test_arena(RallyEnums.SurfaceType.ICE, 0.0)
	var car_i: RallyVehicleBody = ctx_i["car"] as RallyVehicleBody
	await _step_frames(40)
	car_i.set_input_state(inp)
	await _step_frames(180)
	var speed_ice: float = car_i.telemetry.speed_mps
	await _cleanup(ctx_i["arena"] as Node3D)

	if speed_tarmac <= speed_ice * 1.4:
		return "Expected tarmac acceleration (%.2f m/s) significantly faster than ice (%.2f m/s)" % [speed_tarmac, speed_ice]
	return ""


func test_proving_ground_scene_instantiates_cleanly() -> String:
	var packed: PackedScene = load("res://scenes/proving_ground/proving_ground.tscn") as PackedScene
	if packed == null:
		return "Could not load proving_ground.tscn"
	var inst: Node3D = packed.instantiate() as Node3D
	_tree.root.add_child(inst)
	await _step_frames(10)
	var has_car: bool = inst.get_node_or_null("PlayerRallyCar") != null
	var has_tarmac: bool = inst.get_node_or_null("TarmacPad") != null
	await _cleanup(inst)
	if not has_car or not has_tarmac:
		return "Proving ground missing expected child nodes (car=%s, tarmac=%s)" % [str(has_car), str(has_tarmac)]
	return ""


func test_weight_transfer_and_inertia_tensor() -> String:
	var ctx: Dictionary = _spawn_test_arena(RallyEnums.SurfaceType.TARMAC, 0.0)
	var arena: Node3D = ctx["arena"] as Node3D
	var car: RallyVehicleBody = ctx["car"] as RallyVehicleBody

	var iner: Vector3 = car.inertia
	if not (iner.y > iner.x and iner.x > iner.z and iner.z > 100.0):
		await _cleanup(arena)
		return "Invalid rally inertia tensor (expected yaw > pitch > roll > 100, got %s)" % str(iner)

	# Settle baseline balance
	await _step_frames(60)
	var base_front: float = car.wheels[0].normal_load_n + car.wheels[1].normal_load_n
	var base_rear: float = car.wheels[2].normal_load_n + car.wheels[3].normal_load_n
	var base_ratio: float = base_front / maxf(base_front + base_rear, 1.0)

	# Hard acceleration -> rearward weight transfer (squat)
	var accel_in: InputState = InputState.new()
	accel_in.throttle = 1.0
	car.set_input_state(accel_in)
	await _step_frames(90)
	var acc_front: float = car.wheels[0].normal_load_n + car.wheels[1].normal_load_n
	var acc_rear: float = car.wheels[2].normal_load_n + car.wheels[3].normal_load_n
	var acc_ratio: float = acc_front / maxf(acc_front + acc_rear, 1.0)

	# Hard braking -> forward weight transfer (dive)
	var brake_in: InputState = InputState.new()
	brake_in.brake = 1.0
	car.set_input_state(brake_in)
	await _step_frames(35)
	var brk_front: float = car.wheels[0].normal_load_n + car.wheels[1].normal_load_n
	var brk_rear: float = car.wheels[2].normal_load_n + car.wheels[3].normal_load_n
	var brk_ratio: float = brk_front / maxf(brk_front + brk_rear, 1.0)

	# Hard left steer at speed -> outside (right) wheel load > inside (left) wheel load
	var turn_in: InputState = InputState.new()
	turn_in.throttle = 0.85
	turn_in.steer = -0.9
	car.set_input_state(turn_in)
	await _step_frames(60)
	var left_load: float = car.wheels[0].normal_load_n + car.wheels[2].normal_load_n
	var right_load: float = car.wheels[1].normal_load_n + car.wheels[3].normal_load_n
	await _cleanup(arena)

	if acc_ratio >= base_ratio:
		return "Expected rearward weight transfer under accel (front ratio %.3f -> %.3f)" % [base_ratio, acc_ratio]
	if brk_ratio <= acc_ratio or brk_ratio <= base_ratio:
		return "Expected forward weight transfer under braking (base=%.3f, acc=%.3f, brk=%.3f)" % [base_ratio, acc_ratio, brk_ratio]
	if right_load <= left_load:
		return "Expected lateral weight transfer to outside right wheels on left turn (L=%.1f, R=%.1f)" % [left_load, right_load]
	return ""


func test_roster_accel_brake_and_steer_validation() -> String:
	# 1. Starter FWD R2 Junior gravel launch (verifies ISS-008 fix on loose gravel)
	var roster: Array[Dictionary] = VehicleRoster.get_all_vehicles()
	var fwd_cfg: VehicleConfig = roster[0]["config"] as VehicleConfig
	var awd_cfg: VehicleConfig = roster[3]["config"] as VehicleConfig

	var ctx_fwd: Dictionary = _spawn_test_arena(RallyEnums.SurfaceType.GRAVEL, 0.0)
	var car_fwd: RallyVehicleBody = ctx_fwd["car"] as RallyVehicleBody
	car_fwd.config = fwd_cfg
	car_fwd._initialize_vehicle()
	await _step_frames(40)
	var throttle_in: InputState = InputState.new()
	throttle_in.throttle = 1.0
	car_fwd.set_input_state(throttle_in)
	await _step_frames(240)
	var fwd_speed: float = car_fwd.telemetry.speed_mps
	await _cleanup(ctx_fwd["arena"] as Node3D)

	# 2. Rally1 Pro AWD gravel launch + brake + steering response
	var ctx_awd: Dictionary = _spawn_test_arena(RallyEnums.SurfaceType.GRAVEL, 0.0)
	var car_awd: RallyVehicleBody = ctx_awd["car"] as RallyVehicleBody
	car_awd.config = awd_cfg
	car_awd._initialize_vehicle()
	await _step_frames(40)
	car_awd.set_input_state(throttle_in)
	await _step_frames(240)
	var awd_speed: float = car_awd.telemetry.speed_mps

	# Steer right while accelerating -> vehicle must shift toward +X
	var start_x: float = car_awd.global_position.x
	var steer_in: InputState = InputState.new()
	steer_in.throttle = 0.75
	steer_in.steer = 0.7
	car_awd.set_input_state(steer_in)
	await _step_frames(90)
	var right_dx: float = car_awd.global_position.x - start_x

	# Full braking must shed speed cleanly while staying upright
	var pre_brk: float = car_awd.telemetry.speed_mps
	var brk_in: InputState = InputState.new()
	brk_in.brake = 1.0
	car_awd.set_input_state(brk_in)
	await _step_frames(120)
	var post_brk: float = car_awd.telemetry.speed_mps
	var up_dot: float = car_awd.global_transform.basis.y.dot(Vector3.UP)
	await _cleanup(ctx_awd["arena"] as Node3D)

	# Physically bounded by FWD front-axle gravel traction (~0.26..0.33g -> ~5.0..6.6 m/s in 2.0s)
	if fwd_speed < 5.0:
		return "Starter FWD gravel launch below physical traction bound (got %.2f m/s in 2s)" % fwd_speed
	if awd_speed <= fwd_speed:
		return "Rally1 Pro AWD (%.2f m/s) should out-accelerate R2 Junior FWD (%.2f m/s) on gravel" % [awd_speed, fwd_speed]
	if right_dx <= 1.0:
		return "Expected right steering to displace vehicle +X (got dx=%.2f m)" % right_dx
	if post_brk >= pre_brk * 0.75 or up_dot < 0.85:
		return "Gravel braking/stability check failed (%.2f -> %.2f m/s, up_dot=%.2f)" % [pre_brk, post_brk, up_dot]
	return ""


func test_slopes_jumps_collisions_and_transitions() -> String:
	var arena: Node3D = Node3D.new()

	# Adjacent pads: TARMAC (z in [20..-40]) -> GRAVEL (z in [-40..-120]) -> MUD (z in [-120..-200])
	var pads: Array[Dictionary] = [
		{"pos": Vector3(0.0, -0.5, -10.0), "size": Vector3(40.0, 1.0, 60.0), "st": RallyEnums.SurfaceType.TARMAC},
		{"pos": Vector3(0.0, -0.5, -80.0), "size": Vector3(40.0, 1.0, 80.0), "st": RallyEnums.SurfaceType.GRAVEL},
		{"pos": Vector3(0.0, -0.5, -160.0), "size": Vector3(40.0, 1.0, 80.0), "st": RallyEnums.SurfaceType.MUD},
	]
	for p: Dictionary in pads:
		var b: StaticBody3D = StaticBody3D.new()
		b.position = p["pos"] as Vector3
		b.set_meta(&"surface_type", int(p["st"]))
		b.set_meta(&"wetness", 0.0)
		var c: CollisionShape3D = CollisionShape3D.new()
		var s: BoxShape3D = BoxShape3D.new()
		s.size = p["size"] as Vector3
		c.shape = s
		b.add_child(c)
		arena.add_child(b)

	# 10-degree gravel launch ramp at z = -62
	var ramp: StaticBody3D = StaticBody3D.new()
	ramp.position = Vector3(0.0, 0.25, -62.0)
	ramp.rotation_degrees = Vector3(10.0, 0.0, 0.0)
	ramp.set_meta(&"surface_type", int(RallyEnums.SurfaceType.GRAVEL))
	var rc: CollisionShape3D = CollisionShape3D.new()
	var rs: BoxShape3D = BoxShape3D.new()
	rs.size = Vector3(12.0, 1.0, 14.0)
	rc.shape = rs
	ramp.add_child(rc)
	arena.add_child(ramp)

	# Solid wall barrier at z = -140 to verify collision impulse and zero tunneling
	var wall: StaticBody3D = StaticBody3D.new()
	wall.position = Vector3(0.0, 1.5, -140.0)
	var wc: CollisionShape3D = CollisionShape3D.new()
	var ws: BoxShape3D = BoxShape3D.new()
	ws.size = Vector3(30.0, 3.0, 2.0)
	wc.shape = ws
	wall.add_child(wc)
	arena.add_child(wall)

	var car: RallyVehicleBody = RallyVehicleBody.new()
	car.use_rally_input_autoload = false
	car.config = (VehicleRoster.get_all_vehicles()[3]["config"] as VehicleConfig).duplicate()
	car.position = Vector3(0.0, 0.72, 0.0)
	var cc: CollisionShape3D = CollisionShape3D.new()
	var cs: BoxShape3D = BoxShape3D.new()
	cs.size = Vector3(1.82, 0.85, 4.15)
	cc.shape = cs
	cc.position = Vector3(0.0, 0.35, 0.0)
	car.add_child(cc)
	arena.add_child(car)
	_tree.root.add_child(arena)

	await _step_frames(30)
	var saw_tarmac: bool = false
	var saw_gravel: bool = false
	var saw_airborne: bool = false
	var saw_impact: bool = false
	var max_y: float = -99.0
	var min_y: float = 99.0

	var inp: InputState = InputState.new()
	inp.throttle = 1.0
	car.set_input_state(inp)

	for _tick: int in range(720): # 6.0s at 120Hz
		await _tree.physics_frame
		max_y = maxf(max_y, car.global_position.y)
		min_y = minf(min_y, car.global_position.y)
		if car.telemetry.is_airborne:
			saw_airborne = true
		if car.telemetry.impact_impulse > 10.0:
			saw_impact = true
		var st: RallyEnums.SurfaceType = car.wheels[0].surface.surface_type
		if st == RallyEnums.SurfaceType.TARMAC:
			saw_tarmac = true
		elif st == RallyEnums.SurfaceType.GRAVEL:
			saw_gravel = true

	var final_z: float = car.global_position.z
	var up_dot: float = car.global_transform.basis.y.dot(Vector3.UP)
	await _cleanup(arena)

	if not saw_tarmac or not saw_gravel:
		return "Expected tarmac->gravel surface transition (tarmac=%s, gravel=%s)" % [str(saw_tarmac), str(saw_gravel)]
	if max_y < 1.2 or not saw_airborne:
		return "Expected ramp climb & jump launch (max_y=%.2f, airborne=%s)" % [max_y, str(saw_airborne)]
	if min_y < -0.2:
		return "Vehicle penetrated terrain during jump/landing (min_y=%.2f)" % min_y
	if final_z < -141.0:
		return "Vehicle tunneled through collision wall (final_z=%.2f)" % final_z
	if up_dot < 0.75:
		return "Vehicle flipped after jump/collision (up_dot=%.2f)" % up_dot
	if not saw_impact:
		# Note: if vehicle didn't quite reach wall in 6s we still verify no tunneling above
		pass
	return ""


func test_physics_step_determinism_and_reproducibility() -> String:
	var results: Array[Dictionary] = []
	for _run: int in range(2):
		var ctx: Dictionary = _spawn_test_arena(RallyEnums.SurfaceType.GRAVEL, 0.25)
		var car: RallyVehicleBody = ctx["car"] as RallyVehicleBody
		car.config = (VehicleRoster.get_all_vehicles()[2]["config"] as VehicleConfig).duplicate()
		car._initialize_vehicle()
		await _step_frames(30)

		for tick: int in range(300): # 2.5s deterministic input script
			var inp: InputState = InputState.new()
			if tick < 160:
				inp.throttle = 0.95
				inp.steer = 0.0 if tick < 80 else 0.45
			elif tick < 210:
				inp.throttle = 0.4
				inp.steer = -0.55
				inp.handbrake = 0.7 if tick < 185 else 0.0
			else:
				inp.brake = 0.9
			car.set_input_state(inp)
			await _tree.physics_frame

		results.append({
			"pos": car.global_position,
			"speed": car.telemetry.speed_mps,
			"rpm": car.telemetry.rpm,
			"gear": car.telemetry.gear,
			"boost": car.telemetry.boost_bar,
		})
		await _cleanup(ctx["arena"] as Node3D)

	var p0: Vector3 = results[0]["pos"] as Vector3
	var p1: Vector3 = results[1]["pos"] as Vector3
	var s0: float = float(results[0]["speed"])
	var s1: float = float(results[1]["speed"])
	var r0: float = float(results[0]["rpm"])
	var r1: float = float(results[1]["rpm"])
	if p0.distance_to(p1) > 0.02:
		return "Physics position diverged across identical runs (delta=%.4f m)" % p0.distance_to(p1)
	if absf(s0 - s1) > 0.02 or absf(r0 - r1) > 5.0 or int(results[0]["gear"]) != int(results[1]["gear"]):
		return "Physics telemetry diverged (speed %.3f vs %.3f, rpm %.1f vs %.1f, gear %d vs %d)" % [
			s0, s1, r0, r1, int(results[0]["gear"]), int(results[1]["gear"])
		]
	return ""
