class_name RallyVehicleBody
extends RigidBody3D

@export var config: VehicleConfig = VehicleConfig.new()
@export var use_rally_input_autoload: bool = false
@export var collision_mask_wheels: int = 1

var drivetrain: DrivetrainModel = DrivetrainModel.new()
var nitrous: NitrousSystem = NitrousSystem.new()
var tyre_model: TyreModel = TyreModel.new()
var wheels: Array[SuspensionWheel] = []
var telemetry: VehicleTelemetry = VehicleTelemetry.new()
var current_input: InputState = InputState.new()

# Pluggable tyre force solver (upgraded to Pacejka/brush multi-surface model in 01.1.3)
var tyre_force_callback: Callable = Callable()
# Optional per-wheel world-space surface resolver: (world_hit_pt: Vector3) -> SurfaceSample
var surface_query_callback: Callable = Callable()
var damage_modifiers: Dictionary = {}

var _last_impact_impulse: float = 0.0
var _was_airborne: bool = false
var _airborne_time_s: float = 0.0
var _bump_stop_spark_intensity: float = 0.0
var _scrape_intensity: float = 0.0
var _last_collision_was_vehicle: bool = false


func configure_driving_assists(
	abs_on: bool,
	tcs_on: bool,
	stability_on: bool,
	countersteer_strength: float = 0.25
) -> void:
	if config == null:
		config = VehicleConfig.new()
	config.abs_enabled = abs_on
	config.traction_control_enabled = tcs_on
	config.stability_control_enabled = stability_on
	config.countersteer_assist = clampf(countersteer_strength, 0.0, 1.0)


func set_damage_modifiers(mods: Dictionary) -> void:
	damage_modifiers = mods.duplicate(true)


func _ready() -> void:
	_initialize_vehicle()


func _initialize_vehicle() -> void:
	if config == null:
		config = VehicleConfig.new()
	mass = config.mass_kg
	inertia = config.compute_inertia_tensor()
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = config.center_of_mass_offset
	linear_damp = 0.02
	angular_damp = 0.15
	continuous_cd = true
	contact_monitor = true
	max_contacts_reported = 4

	wheels.clear()
	var mounts: Array[Vector3] = config.get_wheel_local_positions()
	for i: int in range(4):
		var w: SuspensionWheel = SuspensionWheel.new()
		w.setup(i, mounts[i])
		wheels.append(w)

	drivetrain.reset(config)
	if not tyre_force_callback.is_valid():
		tyre_force_callback = Callable(tyre_model, "solve_wheel_forces")


func set_input_state(input: InputState) -> void:
	current_input = input.clamped_copy()


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	_last_impact_impulse = 0.0
	_last_collision_was_vehicle = false
	var max_scrape: float = 0.0
	for i: int in range(state.get_contact_count()):
		var imp: float = state.get_contact_impulse(i).length()
		if imp > _last_impact_impulse:
			_last_impact_impulse = imp
		var other: Object = state.get_contact_collider_object(i)
		if other is RallyVehicleBody:
			_last_collision_was_vehicle = true
			max_scrape = maxf(max_scrape, clampf(imp / 4500.0 + 0.25, 0.25, 1.0))
			# Clean car-to-car side-rub elastic separation impulse prevents bumper-locking
			var normal_in: Vector3 = state.get_contact_local_normal(i)
			if normal_in.length_squared() > 0.01:
				state.apply_central_impulse(normal_in.normalized() * clampf(imp * 0.12, 120.0, 1400.0))
		elif other != null and other.has_meta(&"is_guardrail_barrier"):
			max_scrape = maxf(max_scrape, clampf(imp / 3500.0 + 0.20, 0.20, 1.0))
	if max_scrape > _scrape_intensity:
		_scrape_intensity = max_scrape


func _physics_process(delta: float) -> void:
	if wheels.size() != 4:
		_initialize_vehicle()

	var forward_dir: Vector3 = -global_transform.basis.z
	var forward_speed: float = linear_velocity.dot(forward_dir)

	if use_rally_input_autoload and RallyInput != null:
		current_input = RallyInput.poll_input(forward_speed, delta)

	step_vehicle_physics(current_input, delta)


func step_vehicle_physics(input: InputState, delta: float) -> void:
	var dt: float = maxf(delta, 1e-4)
	var clamped_in: InputState = input.clamped_copy()

	var body_xf: Transform3D = global_transform if is_inside_tree() else transform
	var forward_dir: Vector3 = -body_xf.basis.z
	var right_dir: Vector3 = body_xf.basis.x
	var up_dir: Vector3 = body_xf.basis.y
	var forward_speed: float = linear_velocity.dot(forward_dir)
	var lateral_speed: float = linear_velocity.dot(right_dir)

	# 1. Steering angles with Ackermann bias, self-aligning countersteer assist, and damage pull
	var steer_pull: float = float(damage_modifiers.get("steering_pull_bias", 0.0))
	var countersteer_bias: float = 0.0
	if config.countersteer_assist > 0.001 and forward_speed > 5.0:
		var slip_rad: float = atan2(lateral_speed, maxf(forward_speed, 1.0))
		if absf(slip_rad) > 0.06:
			var speed_blend: float = clampf((forward_speed - 5.0) / 10.0, 0.0, 1.0)
			countersteer_bias = clampf(slip_rad * 0.55, -0.35, 0.35) * config.countersteer_assist * speed_blend
	var eff_steer: float = clampf(clamped_in.steer + steer_pull + countersteer_bias, -1.0, 1.0)
	var base_steer: float = -eff_steer * deg_to_rad(config.max_steer_angle_deg)
	var inner_boost: float = 1.0 + config.ackermann_factor * absf(eff_steer)
	wheels[0].steer_angle_rad = base_steer * (inner_boost if base_steer > 0.0 else 1.0)
	wheels[1].steer_angle_rad = base_steer * (inner_boost if base_steer < 0.0 else 1.0)
	wheels[2].steer_angle_rad = 0.0
	wheels[3].steer_angle_rad = 0.0

	# 2. Raycast suspension solve (start ray slightly above mount inside chassis to prevent bottom-out miss)
	var space_state: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if is_inside_tree() else null
	var ray_lift_m: float = 0.25
	var ray_len: float = config.suspension_rest_length_m + config.wheel_radius_m
	var prev_comps: Array[float] = [
		wheels[0].compression_m,
		wheels[1].compression_m,
		wheels[2].compression_m,
		wheels[3].compression_m,
	]

	var grounded_count: int = 0
	for i: int in range(4):
		var w: SuspensionWheel = wheels[i]
		var opp_idx: int = i + 1 if (i % 2) == 0 else i - 1
		var world_mount: Vector3 = body_xf * w.local_mount
		var world_origin: Vector3 = world_mount + up_dir * ray_lift_m
		var world_end: Vector3 = world_mount - up_dir * ray_len

		var hit_valid: bool = false
		var hit_dist: float = ray_len + 1.0
		var hit_pt: Vector3 = world_end
		var hit_norm: Vector3 = Vector3.UP

		if space_state != null:
			var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
				world_origin,
				world_end,
				collision_mask_wheels,
				[get_rid()]
			)
			var hit: Dictionary = space_state.intersect_ray(query)
			if not hit.is_empty():
				hit_valid = true
				hit_pt = hit["position"] as Vector3
				hit_norm = hit["normal"] as Vector3
				hit_dist = maxf(world_origin.distance_to(hit_pt) - ray_lift_m, 0.0)
				var resolved_surface: SurfaceSample = null
				var col: Object = hit.get("collider")
				if col != null and col.has_meta(&"override_surface_type"):
					var ov_st: RallyEnums.SurfaceType = int(col.get_meta(&"override_surface_type")) as RallyEnums.SurfaceType
					var ov_wet: float = float(col.get_meta(&"wetness", 0.0))
					resolved_surface = SurfacePhysicsTable.create_sample(ov_st, ov_wet)
				elif surface_query_callback.is_valid():
					resolved_surface = surface_query_callback.call(hit_pt) as SurfaceSample
				if resolved_surface != null:
					w.surface = resolved_surface
				elif col != null and col.has_meta(&"surface_type"):
					var st: RallyEnums.SurfaceType = int(col.get_meta(&"surface_type")) as RallyEnums.SurfaceType
					var wet: float = float(col.get_meta(&"wetness", 0.0))
					w.surface = SurfacePhysicsTable.create_sample(st, wet)

		var load_n: float = w.solve_suspension(hit_dist, hit_valid, hit_pt, hit_norm, prev_comps[opp_idx], dt, config)
		if w.grounded:
			grounded_count += 1
			var force_offset: Vector3 = w.contact_point - global_position
			apply_force(w.contact_normal * load_n, force_offset)

	# 3. Drivetrain torque allocation
	var wheel_omegas: Array[float] = [
		wheels[0].angular_vel_rad_s,
		wheels[1].angular_vel_rad_s,
		wheels[2].angular_vel_rad_s,
		wheels[3].angular_vel_rad_s,
	]
	var drive_torques: Array[float] = drivetrain.step(clamped_in, wheel_omegas, forward_speed, dt, config)
	var pre_slip_angle: float = atan2(lateral_speed, maxf(absf(forward_speed), 1.0))
	var n2o_mult: float = nitrous.step(clamped_in.nitrous, linear_velocity.length(), pre_slip_angle, grounded_count == 0, dt)
	var engine_mult: float = clampf(float(damage_modifiers.get("engine_power_mult", 1.0)), 0.35, 1.0) * n2o_mult
	if not is_equal_approx(engine_mult, 1.0):
		for ti: int in range(drive_torques.size()):
			drive_torques[ti] *= engine_mult
	if nitrous.is_active and grounded_count > 0:
		apply_central_force(forward_dir * config.mass_kg * 2.4 * (n2o_mult - 1.0))

	var grip_mults: Array = damage_modifiers.get("wheel_grip_mults", []) as Array

	# 4. Per-wheel longitudinal & lateral traction forces
	for i: int in range(4):
		var w: SuspensionWheel = wheels[i]
		var wt: WheelTelemetry = telemetry.wheel_states[i]
		var wheel_basis: Basis = body_xf.basis.rotated(up_dir, w.steer_angle_rad)
		var wheel_fwd: Vector3 = -wheel_basis.z
		var wheel_right: Vector3 = wheel_basis.x

		if not w.grounded:
			var air_decay: float = 2.5 + clamped_in.brake * 18.0
			if not w.is_front and clamped_in.handbrake > 0.1:
				air_decay += clamped_in.handbrake * 32.0
			w.angular_vel_rad_s = move_toward(w.angular_vel_rad_s, 0.0, air_decay * dt)
			_write_wheel_telemetry(wt, w, 0.0, 0.0)
			continue

		var offset: Vector3 = w.contact_point - global_position
		var point_vel: Vector3 = linear_velocity + angular_velocity.cross(offset)
		var v_long: float = point_vel.dot(wheel_fwd)
		var v_lat: float = point_vel.dot(wheel_right)

		var raw_brake_t: float = config.max_brake_torque_nm * clamped_in.brake * (
			config.brake_bias_front if w.is_front else (1.0 - config.brake_bias_front)
		)
		var assisted: Vector2 = compute_assisted_torques(drive_torques[i], raw_brake_t, wt.slip_ratio, v_long, clamped_in, config)
		var eff_drive_t: float = assisted.x
		var brake_t: float = assisted.y
		if not w.is_front and clamped_in.handbrake > 0.05:
			brake_t += config.handbrake_torque_nm * clamped_in.handbrake

		var forces: Vector3
		if tyre_force_callback.is_valid():
			forces = tyre_force_callback.call(w, v_long, v_lat, eff_drive_t, brake_t, clamped_in, dt, config)
		else:
			forces = _solve_baseline_tyre(w, v_long, v_lat, eff_drive_t, brake_t, dt)

		var g_mult: float = float(grip_mults[i]) if i < grip_mults.size() else 1.0
		var fx: float = forces.x * g_mult # longitudinal force (N)
		var fy: float = forces.y * g_mult # lateral force (N)
		var slip_ratio: float = forces.z
		var slip_angle: float = atan2(v_lat, maxf(absf(v_long), 1.0))

		# Project forces onto contact plane
		var plane_fwd: Vector3 = (wheel_fwd - w.contact_normal * wheel_fwd.dot(w.contact_normal)).normalized()
		var plane_right: Vector3 = (wheel_right - w.contact_normal * wheel_right.dot(w.contact_normal)).normalized()
		var total_tyre_force: Vector3 = plane_fwd * fx + plane_right * fy
		apply_force(total_tyre_force, offset)
		_write_wheel_telemetry(wt, w, slip_ratio, slip_angle)

	# 5. Aerodynamic drag & downforce
	var speed_sq: float = linear_velocity.length_squared()
	if speed_sq > 0.01:
		var air_density: float = 1.225
		var drag_mag: float = 0.5 * air_density * config.drag_coefficient * config.frontal_area_m2 * speed_sq
		var downforce_mag: float = 0.5 * air_density * config.downforce_coefficient * config.frontal_area_m2 * speed_sq
		apply_central_force(-linear_velocity.normalized() * drag_mag - up_dir * downforce_mag)

	# 5b. Airborne attitude & pitch-horizon stabilization + jump bump-stop sparks (S2.3.3)
	if grounded_count == 0:
		_airborne_time_s += dt
		if linear_velocity.length() > 4.0:
			var pitch_rad: float = asin(clampf(forward_dir.y, -1.0, 1.0))
			var roll_rad: float = asin(clampf(right_dir.y, -1.0, 1.0))
			# Subtle horizon-leveling torque + angular damping prevents nose-dives & chaotic tumbling off crests
			apply_torque(
				-right_dir * (angular_velocity.dot(right_dir) * config.mass_kg * 0.70 + pitch_rad * config.mass_kg * 1.45)
				- forward_dir * (angular_velocity.dot(forward_dir) * config.mass_kg * 0.50 + roll_rad * config.mass_kg * 1.15)
			)
	else:
		var max_comp_ratio: float = 0.0
		for w_c: SuspensionWheel in wheels:
			if w_c.grounded:
				max_comp_ratio = maxf(max_comp_ratio, w_c.compression_m / maxf(config.suspension_travel_m, 0.05))
		if (_was_airborne and _airborne_time_s >= 0.18) or max_comp_ratio > 0.90:
			_bump_stop_spark_intensity = maxf(_bump_stop_spark_intensity, clampf(max_comp_ratio, 0.45, 1.0))
		_airborne_time_s = 0.0
	_was_airborne = (grounded_count == 0)
	_bump_stop_spark_intensity = maxf(_bump_stop_spark_intensity - dt * 2.8, 0.0)
	_scrape_intensity = maxf(_scrape_intensity - dt * 3.2, 0.0)
	var yaw_slip: float = absf(atan2(lateral_speed, maxf(absf(forward_speed), 1.0)))
	if grounded_count >= 2 and forward_speed > 6.0 and yaw_slip > 0.72:
		var spin_excess: float = clampf((yaw_slip - 0.72) / 0.55, 0.0, 1.0)
		apply_torque(-up_dir * angular_velocity.y * config.mass_kg * 0.45 * spin_excess)
	elif config.stability_control_enabled and grounded_count >= 3 and forward_speed > 10.0 and yaw_slip > 0.38 and clamped_in.handbrake < 0.15:
		var esc_excess: float = clampf((yaw_slip - 0.38) / 0.40, 0.0, 1.0)
		apply_torque(-up_dir * angular_velocity.y * config.mass_kg * 0.22 * esc_excess)

	# 6. Populate VehicleTelemetry
	telemetry.speed_mps = linear_velocity.length()
	telemetry.rpm = drivetrain.rpm
	telemetry.gear = drivetrain.gear
	telemetry.boost_bar = drivetrain.boost_bar
	telemetry.nitrous_charge = nitrous.charge
	telemetry.nitrous_active = nitrous.is_active
	telemetry.nitrous_cooldown_s = nitrous.cooldown_s
	telemetry.throttle_load = clamped_in.throttle
	telemetry.braking_active = clamped_in.brake > 0.08 or clamped_in.handbrake > 0.08
	telemetry.slip_angle_rad = atan2(lateral_speed, maxf(absf(forward_speed), 1.0))
	telemetry.is_airborne = grounded_count == 0
	telemetry.impact_impulse = _last_impact_impulse
	telemetry.bump_stop_spark_intensity = _bump_stop_spark_intensity
	telemetry.scrape_intensity = _scrape_intensity
	telemetry.last_collision_was_vehicle = _last_collision_was_vehicle


func _solve_baseline_tyre(
	w: SuspensionWheel,
	v_long: float,
	v_lat: float,
	drive_torque: float,
	brake_torque: float,
	dt: float
) -> Vector3:
	var mu: float = 1.05 * w.surface.grip_multiplier
	var max_grip: float = w.normal_load_n * mu

	var drive_force: float = drive_torque / maxf(config.wheel_radius_m, 0.1)
	var brake_force: float = brake_torque / maxf(config.wheel_radius_m, 0.1)
	var rolling_res: float = w.normal_load_n * w.surface.rolling_resistance

	var fx: float = drive_force
	if absf(v_long) > 0.15:
		fx -= signf(v_long) * (brake_force + rolling_res)
	elif brake_force > absf(drive_force):
		fx = -v_long * config.mass_kg * 2.0

	var fy: float = -v_lat * w.normal_load_n * 0.35
	var combined: Vector2 = Vector2(fx, fy)
	if combined.length() > max_grip and max_grip > 0.0:
		combined = combined.normalized() * max_grip

	var wheel_linear_v: float = v_long
	w.angular_vel_rad_s = wheel_linear_v / maxf(config.wheel_radius_m, 0.1)
	var slip_ratio: float = clampf((w.angular_vel_rad_s * config.wheel_radius_m - v_long) / maxf(absf(v_long), 1.0), -1.0, 1.0)
	return Vector3(combined.x, combined.y, slip_ratio)


func compute_assisted_torques(
	drive_torque: float,
	brake_torque: float,
	prev_slip_ratio: float,
	v_long: float,
	input: InputState,
	cfg: VehicleConfig
) -> Vector2:
	var eff_drive: float = drive_torque
	var eff_brake: float = brake_torque
	# ABS: modulate service brake torque when wheel slip indicates imminent lock-up
	if cfg.abs_enabled and input.brake > 0.15 and absf(v_long) > 3.5 and prev_slip_ratio < -0.22:
		eff_brake *= 0.35
	# Traction Control: only intervene on extreme wheelspin while preserving strong acceleration
	if cfg.traction_control_enabled and input.throttle > 0.2 and input.handbrake < 0.1 and v_long > 2.5 and prev_slip_ratio > 0.50:
		eff_drive *= 0.88
	return Vector2(eff_drive, eff_brake)


func _write_wheel_telemetry(wt: WheelTelemetry, w: SuspensionWheel, slip_ratio: float, slip_angle: float) -> void:
	wt.compression = w.compression_m / maxf(config.suspension_travel_m, 0.05)
	wt.slip_ratio = slip_ratio
	wt.slip_angle_rad = slip_angle
	wt.grounded = w.grounded
	wt.contact_point = w.contact_point
	wt.surface_type = w.surface.surface_type
	wt.angular_vel_rad_s = w.angular_vel_rad_s
	wt.steer_angle_rad = w.steer_angle_rad


## S7.3.2 — Toggle between automatic and manual/sequential gearbox.
func set_manual_transmission(enabled: bool) -> void:
	if config != null:
		config.automatic_gearbox = not enabled


func is_manual_transmission() -> bool:
	return config != null and not config.automatic_gearbox


## S7.3.2 — Live front/rear brake bias adjustment clamped to safe rally bounds [0.45, 0.78].
func adjust_brake_bias(delta_bias: float) -> float:
	if config == null:
		return 0.62
	config.brake_bias_front = clampf(config.brake_bias_front + delta_bias, 0.45, 0.78)
	return config.brake_bias_front
