class_name DrivetrainModel
extends RefCounted

var rpm: float = 1000.0
var gear: int = 1
var boost_bar: float = 0.0
var shift_timer_s: float = 0.0
var _pending_gear: int = 1


func reset(config: VehicleConfig) -> void:
	rpm = config.idle_rpm
	gear = 1
	_pending_gear = 1
	boost_bar = 0.0
	shift_timer_s = 0.0


func request_shift_up(config: VehicleConfig) -> void:
	if shift_timer_s > 0.0:
		return
	var target: int = mini(gear + 1, config.get_max_forward_gear())
	if target != gear:
		_begin_shift(target, config)


func request_shift_down(_config: VehicleConfig) -> void:
	if shift_timer_s > 0.0:
		return
	var target: int = maxi(gear - 1, -1)
	if target != gear:
		_begin_shift(target, _config)


func _begin_shift(target_gear: int, config: VehicleConfig) -> void:
	_pending_gear = target_gear
	shift_timer_s = config.shift_duration_s


func step(
	input: InputState,
	wheel_angular_vels: Array[float],
	forward_speed_mps: float,
	delta: float,
	config: VehicleConfig
) -> Array[float]:
	var dt: float = maxf(delta, 0.0)

	if input.shift_up:
		request_shift_up(config)
	elif input.shift_down:
		if not (gear == 0 and forward_speed_mps > 2.0):
			request_shift_down(config)

	if shift_timer_s > 0.0:
		shift_timer_s = maxf(shift_timer_s - dt, 0.0)
		if is_zero_approx(shift_timer_s):
			gear = _pending_gear

	if config.automatic_gearbox and shift_timer_s <= 0.0:
		_update_automatic_gearbox(input, forward_speed_mps, config)

	var driven_omega: float = _compute_driven_wheel_omega(wheel_angular_vels, config)
	var ratio: float = config.get_gear_ratio(gear)
	var total_ratio: float = absf(ratio) * config.final_drive_ratio

	# Update RPM from driven wheel speed when clutch engaged, or free-rev when clutched/neutral
	var clutch_engaged: float = 1.0 - clampf(input.clutch, 0.0, 1.0)
	if shift_timer_s > 0.0 or gear == 0:
		clutch_engaged = 0.0

	var wheel_rpm: float = absf(driven_omega) * 60.0 / TAU * total_ratio
	var free_target_rpm: float = lerpf(config.idle_rpm, config.redline_rpm * 0.95, input.throttle)
	# Realistic launch clutch slip in 1st/Reverse so engine stays in torque band off the line
	var launch_floor_rpm: float = config.idle_rpm
	if absf(forward_speed_mps) < 10.0 and (gear == 1 or gear == -1) and input.throttle > 0.15:
		var launch_blend: float = 1.0 - clampf(absf(forward_speed_mps) / 10.0, 0.0, 1.0)
		launch_floor_rpm = lerpf(config.idle_rpm, 4400.0 * input.throttle, launch_blend)
	var target_rpm: float = lerpf(free_target_rpm, maxf(wheel_rpm, launch_floor_rpm), clutch_engaged)
	rpm = clampf(lerpf(rpm, target_rpm, clampf(dt * 20.0, 0.0, 1.0)), config.idle_rpm, config.redline_rpm)

	# Responsive rally turbo anti-lag spool model (spools early from 1400 RPM, holds brief residual pressure on lift)
	var rpm_norm: float = clampf((rpm - 1400.0) / maxf(config.redline_rpm - 1400.0, 1.0), 0.0, 1.0)
	var target_boost: float = config.max_boost_bar * input.throttle * clampf(rpm_norm * 1.15, 0.0, 1.0) * (1.0 if shift_timer_s <= 0.0 else 0.45)
	if input.throttle < 0.05 and rpm > 2600.0:
		target_boost = config.max_boost_bar * 0.14 # WRC anti-lag residual manifold pressure
	var spool_rate: float = 11.5 if target_boost > boost_bar else 5.5
	boost_bar = move_toward(boost_bar, target_boost, spool_rate * dt)

	var wheel_torques: Array[float] = [0.0, 0.0, 0.0, 0.0]
	if gear == 0 or shift_timer_s > 0.0 or clutch_engaged <= 0.01:
		return wheel_torques

	var engine_torque: float = 0.0
	if input.throttle > 0.01:
		engine_torque = config.sample_engine_torque(rpm, boost_bar) * input.throttle
		if rpm >= config.redline_rpm * 0.99:
			engine_torque *= 0.78
	else:
		engine_torque = -config.engine_braking_nm * clampf((rpm - config.idle_rpm) / 4000.0, 0.0, 1.0)

	var total_wheel_torque: float = engine_torque * ratio * config.final_drive_ratio * config.drivetrain_efficiency * clutch_engaged

	var omega_fl: float = wheel_angular_vels[0] if wheel_angular_vels.size() >= 4 else 0.0
	var omega_fr: float = wheel_angular_vels[1] if wheel_angular_vels.size() >= 4 else 0.0
	var omega_rl: float = wheel_angular_vels[2] if wheel_angular_vels.size() >= 4 else 0.0
	var omega_rr: float = wheel_angular_vels[3] if wheel_angular_vels.size() >= 4 else 0.0

	match config.drivetrain:
		VehicleConfig.DrivetrainType.AWD:
			var front_axle: float = total_wheel_torque * config.awd_front_torque_split
			var rear_axle: float = total_wheel_torque * (1.0 - config.awd_front_torque_split)
			# Real WRC center diff decouples rear axle when pulling handbrake so engine doesn't fight locked rears
			if input.handbrake > 0.1:
				var hb_decouple: float = clampf(1.0 - (input.handbrake - 0.1) / 0.5, 0.0, 1.0)
				rear_axle *= hb_decouple
			var f_split: Vector2 = _split_axle_lsd(front_axle, omega_fl, omega_fr, config.lsd_lock_ratio)
			var r_split: Vector2 = _split_axle_lsd(rear_axle, omega_rl, omega_rr, config.lsd_lock_ratio)
			wheel_torques[0] = f_split.x
			wheel_torques[1] = f_split.y
			wheel_torques[2] = r_split.x
			wheel_torques[3] = r_split.y
		VehicleConfig.DrivetrainType.RWD:
			var r_split: Vector2 = _split_axle_lsd(total_wheel_torque, omega_rl, omega_rr, config.lsd_lock_ratio)
			wheel_torques[2] = r_split.x
			wheel_torques[3] = r_split.y
		VehicleConfig.DrivetrainType.FWD:
			var f_split: Vector2 = _split_axle_lsd(total_wheel_torque, omega_fl, omega_fr, config.lsd_lock_ratio)
			wheel_torques[0] = f_split.x
			wheel_torques[1] = f_split.y

	return wheel_torques


func _split_axle_lsd(axle_torque: float, omega_l: float, omega_r: float, lock_ratio: float) -> Vector2:
	if is_zero_approx(axle_torque) or lock_ratio <= 0.001:
		return Vector2(axle_torque * 0.5, axle_torque * 0.5)
	var denom: float = maxf(maxf(absf(omega_l), absf(omega_r)), 4.0)
	var slip_diff: float = clampf((omega_l - omega_r) / denom, -1.0, 1.0)
	# Transfer torque away from the faster-spinning wheel toward the slower, gripping wheel (preserves sum)
	var bias: float = slip_diff * clampf(lock_ratio, 0.0, 1.0) * 0.35
	var frac_l: float = clampf(0.5 - bias, 0.15, 0.85)
	var frac_r: float = 1.0 - frac_l
	return Vector2(axle_torque * frac_l, axle_torque * frac_r)


func _update_automatic_gearbox(input: InputState, forward_speed_mps: float, config: VehicleConfig) -> void:
	if gear >= 1 and forward_speed_mps < 0.8 and input.brake > 0.35 and input.throttle < 0.05:
		_begin_shift(-1, config)
		return
	if gear == -1 and forward_speed_mps > -0.8 and input.throttle > 0.25:
		_begin_shift(1, config)
		return
	if gear >= 1:
		var road_omega: float = absf(forward_speed_mps) / maxf(config.wheel_radius_m, 0.1)
		var road_rpm: float = road_omega * 60.0 / TAU * absf(config.get_gear_ratio(gear)) * config.final_drive_ratio
		# Throttle-adaptive shift schedule: natural early upshifts when cruising, peak-power upshifts at WOT.
		# Only fall back to engine RPM when pinned near redline so a wheelspinning car never gets stuck in 1st.
		var upshift_frac: float = lerpf(0.68, 0.85, clampf((input.throttle - 0.2) / 0.8, 0.0, 1.0))
		var near_redline_spin: bool = (rpm >= config.redline_rpm * 0.96 and road_rpm >= config.shift_up_rpm * 0.55)
		if (road_rpm >= config.shift_up_rpm * upshift_frac or near_redline_spin) and gear < config.get_max_forward_gear() and input.throttle > 0.2:
			_begin_shift(gear + 1, config)
		elif road_rpm <= config.shift_down_rpm and rpm <= config.shift_down_rpm and gear > 1:
			var lower_rpm: float = road_omega * 60.0 / TAU * absf(config.get_gear_ratio(gear - 1)) * config.final_drive_ratio
			if lower_rpm < config.shift_up_rpm * 0.82:
				_begin_shift(gear - 1, config)


func _compute_driven_wheel_omega(wheel_angular_vels: Array[float], config: VehicleConfig) -> float:
	if wheel_angular_vels.size() < 4:
		return 0.0
	match config.drivetrain:
		VehicleConfig.DrivetrainType.AWD:
			return 0.25 * (wheel_angular_vels[0] + wheel_angular_vels[1] + wheel_angular_vels[2] + wheel_angular_vels[3])
		VehicleConfig.DrivetrainType.RWD:
			return 0.5 * (wheel_angular_vels[2] + wheel_angular_vels[3])
		VehicleConfig.DrivetrainType.FWD:
			return 0.5 * (wheel_angular_vels[0] + wheel_angular_vels[1])
	return 0.0
