extends RefCounted


func test_vehicle_config_torque_and_gears() -> String:
	var cfg: VehicleConfig = VehicleConfig.new()
	var t_idle: float = cfg.sample_engine_torque(cfg.idle_rpm, 0.0)
	var t_mid: float = cfg.sample_engine_torque(4800.0, 0.0)
	var t_boost: float = cfg.sample_engine_torque(4800.0, cfg.max_boost_bar)
	if t_mid <= t_idle:
		return "Expected midrange torque (%s) > idle torque (%s)" % [str(t_mid), str(t_idle)]
	if t_boost <= t_mid:
		return "Expected boosted torque (%s) > unboosted (%s)" % [str(t_boost), str(t_mid)]
	if cfg.get_max_forward_gear() != 6:
		return "Expected 6 forward gears, got %d" % cfg.get_max_forward_gear()
	if cfg.get_gear_ratio(-1) >= 0.0 or cfg.get_gear_ratio(1) <= 0.0:
		return "Reverse gear must be negative and 1st gear positive"
	return ""


func test_drivetrain_awd_rwd_fwd_distribution() -> String:
	var cfg: VehicleConfig = VehicleConfig.new()
	cfg.automatic_gearbox = false
	var input: InputState = InputState.new()
	input.throttle = 1.0
	var omegas: Array[float] = [20.0, 20.0, 20.0, 20.0]

	# AWD
	cfg.drivetrain = VehicleConfig.DrivetrainType.AWD
	cfg.awd_front_torque_split = 0.4
	var dt_awd: DrivetrainModel = DrivetrainModel.new()
	dt_awd.reset(cfg)
	var t_awd: Array[float] = dt_awd.step(input, omegas, 10.0, 0.0083, cfg)
	if t_awd[0] <= 0.0 or t_awd[2] <= t_awd[0]:
		return "AWD 40/60 split should deliver positive torque with rear > front: %s" % str(t_awd)

	# RWD
	cfg.drivetrain = VehicleConfig.DrivetrainType.RWD
	var dt_rwd: DrivetrainModel = DrivetrainModel.new()
	dt_rwd.reset(cfg)
	var t_rwd: Array[float] = dt_rwd.step(input, omegas, 10.0, 0.0083, cfg)
	if t_rwd[0] != 0.0 or t_rwd[1] != 0.0 or t_rwd[2] <= 0.0:
		return "RWD must deliver 0 front torque and >0 rear torque: %s" % str(t_rwd)

	# FWD
	cfg.drivetrain = VehicleConfig.DrivetrainType.FWD
	var dt_fwd: DrivetrainModel = DrivetrainModel.new()
	dt_fwd.reset(cfg)
	var t_fwd: Array[float] = dt_fwd.step(input, omegas, 10.0, 0.0083, cfg)
	if t_fwd[2] != 0.0 or t_fwd[3] != 0.0 or t_fwd[0] <= 0.0:
		return "FWD must deliver 0 rear torque and >0 front torque: %s" % str(t_fwd)
	return ""


func test_drivetrain_auto_upshift_and_boost_spool() -> String:
	var cfg: VehicleConfig = VehicleConfig.new()
	cfg.automatic_gearbox = true
	var dt_model: DrivetrainModel = DrivetrainModel.new()
	dt_model.reset(cfg)

	var input: InputState = InputState.new()
	input.throttle = 1.0
	# Wheel omega high enough to exceed shift_up_rpm in 1st gear
	var high_omega: Array[float] = [62.0, 62.0, 62.0, 62.0]
	for _i: int in range(60):
		dt_model.step(input, high_omega, 20.0, 1.0 / 120.0, cfg)

	if dt_model.gear < 2:
		return "Expected automatic upshift to >= 2nd gear, still in gear %d (rpm=%s)" % [dt_model.gear, str(dt_model.rpm)]
	if dt_model.boost_bar <= 0.2:
		return "Expected turbo boost to spool under full throttle, got %s" % str(dt_model.boost_bar)
	return ""


func test_suspension_wheel_spring_damper_and_arb() -> String:
	var cfg: VehicleConfig = VehicleConfig.new()
	var w: SuspensionWheel = SuspensionWheel.new()
	w.setup(0, Vector3(-0.83, 0.0, -1.28))

	var air_load: float = w.solve_suspension(2.0, false, Vector3.ZERO, Vector3.UP, 0.0, 1.0 / 120.0, cfg)
	if air_load != 0.0 or w.grounded:
		return "Ungrounded wheel must produce 0 load"

	var max_ray: float = cfg.suspension_rest_length_m + cfg.wheel_radius_m
	# Touchdown frame: ground contact seeds prev_compression_m (no artificial velocity spike)
	var load_touch: float = w.solve_suspension(max_ray - 0.06, true, Vector3.ZERO, Vector3.UP, 0.06, 1.0 / 120.0, cfg)
	# Step 1: compress to 0.10m (moving inward -> bump damping > 0)
	var load_bump: float = w.solve_suspension(max_ray - 0.10, true, Vector3.ZERO, Vector3.UP, 0.10, 1.0 / 120.0, cfg)
	# Step 2: hold at 0.10m (velocity == 0 -> pure spring)
	var load_static: float = w.solve_suspension(max_ray - 0.10, true, Vector3.ZERO, Vector3.UP, 0.10, 1.0 / 120.0, cfg)
	# Step 3: hold at 0.10m while opposite wheel is at 0.0m -> ARB adds force
	var load_arb: float = w.solve_suspension(max_ray - 0.10, true, Vector3.ZERO, Vector3.UP, 0.0, 1.0 / 120.0, cfg)

	if not is_equal_approx(load_touch, cfg.spring_stiffness_front * 0.06):
		return "Touchdown frame must not trigger artificial damper spike (got %.1f)" % load_touch
	if load_bump <= load_static:
		return "Bump compression load (%s) must exceed static load (%s)" % [str(load_bump), str(load_static)]
	if load_arb <= load_static:
		return "Anti-roll bar load (%s) must exceed symmetric load (%s)" % [str(load_arb), str(load_static)]
	return ""


func test_digressive_damper_and_bump_stop() -> String:
	var cfg: VehicleConfig = VehicleConfig.new()
	var w: SuspensionWheel = SuspensionWheel.new()
	w.setup(0, Vector3(-0.83, 0.0, -1.28))
	var max_ray: float = cfg.suspension_rest_length_m + cfg.wheel_radius_m
	var dt: float = 0.01

	# Seed wheel grounded at 0.05m compression
	w.solve_suspension(max_ray - 0.05, true, Vector3.ZERO, Vector3.UP, 0.05, dt, cfg)
	# High-speed bump: +0.02m in 0.01s = 2.0 m/s (> 0.35 m/s digressive knee)
	var f_hs: float = w.solve_suspension(max_ray - 0.07, true, Vector3.ZERO, Vector3.UP, 0.07, dt, cfg)
	var linear_hs: float = cfg.spring_stiffness_front * 0.07 + cfg.damper_bump_front * 2.0
	if f_hs >= linear_hs:
		return "Digressive high-speed damper should blow off below linear curve (got %.1f vs linear %.1f)" % [f_hs, linear_hs]

	# Bump-stop engagement above 85% travel (0.98 * travel)
	var c_bs: float = cfg.suspension_travel_m * 0.98
	w.solve_suspension(max_ray - c_bs, true, Vector3.ZERO, Vector3.UP, c_bs, dt, cfg)
	var f_bs: float = w.solve_suspension(max_ray - c_bs, true, Vector3.ZERO, Vector3.UP, c_bs, dt, cfg)
	var pure_spring: float = cfg.spring_stiffness_front * c_bs
	if f_bs <= pure_spring * 1.15:
		return "Progressive bump-stop should add significant resistance above 85%% travel (got %.1f vs %.1f)" % [f_bs, pure_spring]
	return ""


func test_rally_vehicle_body_initialization_and_steering() -> String:
	var car: RallyVehicleBody = RallyVehicleBody.new()
	car._initialize_vehicle()

	if car.wheels.size() != 4:
		car.free()
		return "Expected 4 suspension wheels initialized"

	var inp: InputState = InputState.new()
	inp.steer = -1.0 # Turn left -> positive yaw steer angle (left wheel is inner -> larger angle via Ackermann)
	inp.throttle = 0.8
	car.step_vehicle_physics(inp, 1.0 / 120.0)

	var fl_steer: float = car.wheels[0].steer_angle_rad
	var fr_steer: float = car.wheels[1].steer_angle_rad
	var rpm: float = car.telemetry.rpm
	var is_air: bool = car.telemetry.is_airborne
	car.free()

	if fl_steer <= 0.0 or fr_steer <= 0.0:
		return "Expected positive steer angles when steering left (fl=%s, fr=%s)" % [str(fl_steer), str(fr_steer)]
	if fl_steer <= fr_steer:
		return "Expected Ackermann inner wheel (FL=%s) > outer wheel (FR=%s)" % [str(fl_steer), str(fr_steer)]
	if is_nan(rpm) or is_inf(rpm) or not is_air:
		return "Invalid telemetry state (rpm=%s, airborne=%s)" % [str(rpm), str(is_air)]
	return ""


func test_torque_curve_and_transmission_progression() -> String:
	var roster: Array[Dictionary] = VehicleRoster.get_all_vehicles()
	if roster.size() < 4:
		return "Expected 4 rally roster vehicles"

	var prev_tq: float = 0.0
	for entry: Dictionary in roster:
		var c: VehicleConfig = entry["config"] as VehicleConfig
		if not entry.has("external_glb_path"):
			if c.peak_torque_nm <= prev_tq:
				return "Roster torque must progress monotonically (failed on %s: %.1f <= %.1f)" % [String(c.vehicle_id), c.peak_torque_nm, prev_tq]
			prev_tq = c.peak_torque_nm

		# Verify strictly decreasing gear ratios with realistic close-ratio rally spacing
		var max_g: int = c.get_max_forward_gear()
		for g: int in range(1, max_g):
			var r_cur: float = c.get_gear_ratio(g)
			var r_nxt: float = c.get_gear_ratio(g + 1)
			var step_r: float = r_cur / maxf(r_nxt, 0.01)
			if r_nxt <= 0.0 or step_r < 1.15 or step_r > 1.55:
				return "Gear spacing out of rally bounds on %s gear %d->%d (step=%.2f)" % [String(c.vehicle_id), g, g + 1, step_r]

	# Starter FWD R2 Junior should have snappy overdrive-capable rally final drive & torque (ISS-008)
	var starter: VehicleConfig = roster[0]["config"] as VehicleConfig
	if starter.final_drive_ratio < 3.80 or starter.peak_torque_nm < 280.0:
		return "Starter FWD tuning too conservative (final_drive=%.2f, torque=%.1f)" % [starter.final_drive_ratio, starter.peak_torque_nm]

	# Automatic gearbox should downshift cleanly on deceleration and never shift into reverse at speed
	var dt_model: DrivetrainModel = DrivetrainModel.new()
	dt_model.reset(starter)
	dt_model.gear = 4
	dt_model.rpm = 2600.0
	var brake_inp: InputState = InputState.new()
	brake_inp.brake = 0.6
	for _i: int in range(30):
		dt_model.step(brake_inp, [28.0, 28.0, 28.0, 28.0], 9.0, 1.0 / 120.0, starter)
	if dt_model.gear >= 4 or dt_model.gear < 1:
		return "Expected clean downshift from 4th without hitting reverse (got gear=%d)" % dt_model.gear

	return ""


func test_awd_handbrake_decouple_and_steering_symmetry() -> String:
	var cfg: VehicleConfig = VehicleConfig.new()
	cfg.drivetrain = VehicleConfig.DrivetrainType.AWD
	cfg.automatic_gearbox = false
	cfg.awd_front_torque_split = 0.42
	var dt_model: DrivetrainModel = DrivetrainModel.new()
	dt_model.reset(cfg)

	var inp: InputState = InputState.new()
	inp.throttle = 0.9
	inp.handbrake = 0.0
	var omegas: Array[float] = [25.0, 25.0, 25.0, 25.0]
	var t_norm: Array[float] = dt_model.step(inp, omegas, 12.0, 1.0 / 120.0, cfg)

	inp.handbrake = 1.0
	var t_hb: Array[float] = dt_model.step(inp, omegas, 12.0, 1.0 / 120.0, cfg)
	if t_hb[2] > 0.01 or t_hb[3] > 0.01:
		return "AWD handbrake must decouple rear axle torque (got rear=%.2f, %.2f)" % [t_hb[2], t_hb[3]]
	if t_hb[0] <= 0.0 or t_norm[2] <= 0.0:
		return "AWD front torque should remain active during handbrake turn"

	# Verify Ackermann symmetry on right turn (steer = +1.0 -> negative yaw -> FR is inner wheel)
	var car: RallyVehicleBody = RallyVehicleBody.new()
	car._initialize_vehicle()
	var r_inp: InputState = InputState.new()
	r_inp.steer = 1.0
	car.step_vehicle_physics(r_inp, 1.0 / 120.0)
	var fl_r: float = car.wheels[0].steer_angle_rad
	var fr_r: float = car.wheels[1].steer_angle_rad
	car.free()

	if fr_r >= 0.0 or fl_r >= 0.0 or absf(fr_r) <= absf(fl_r):
		return "Right turn Ackermann failed (fl=%.3f, fr=%.3f)" % [fl_r, fr_r]
	return ""


func test_lsd_transfers_torque_to_gripping_wheel() -> String:
	var cfg: VehicleConfig = VehicleConfig.new()
	cfg.drivetrain = VehicleConfig.DrivetrainType.RWD
	cfg.automatic_gearbox = false
	cfg.lsd_lock_ratio = 0.65
	var dt_model: DrivetrainModel = DrivetrainModel.new()
	dt_model.reset(cfg)
	var inp: InputState = InputState.new()
	inp.throttle = 1.0

	# Rear-left spinning freely on loose gravel/ice (50 rad/s) while rear-right has grip (20 rad/s)
	var t_lsd: Array[float] = dt_model.step(inp, [20.0, 20.0, 50.0, 20.0], 10.0, 1.0 / 120.0, cfg)
	if t_lsd[3] <= t_lsd[2]:
		return "LSD must bias more torque to slower gripping wheel (RL=%.1f, RR=%.1f)" % [t_lsd[2], t_lsd[3]]

	# Open diff (lsd_lock_ratio = 0.0) must deliver equal 50/50 split and preserve identical axle sum
	cfg.lsd_lock_ratio = 0.0
	dt_model.reset(cfg)
	var t_open: Array[float] = dt_model.step(inp, [20.0, 20.0, 50.0, 20.0], 10.0, 1.0 / 120.0, cfg)
	if not is_equal_approx(t_open[2], t_open[3]):
		return "Open diff must split 50/50 (RL=%.1f, RR=%.1f)" % [t_open[2], t_open[3]]
	if not is_equal_approx(t_lsd[2] + t_lsd[3], t_open[2] + t_open[3]):
		return "LSD must conserve total axle torque"
	return ""


func test_countersteer_assist_and_drift_recovery() -> String:
	var car: RallyVehicleBody = RallyVehicleBody.new()
	car._initialize_vehicle()
	car.config.countersteer_assist = 0.45
	var inp: InputState = InputState.new()

	# Sliding right (lateral +X > 0) while moving forward (-Z < 0) -> steer right (negative yaw)
	car.linear_velocity = Vector3(6.0, 0.0, -18.0)
	car.step_vehicle_physics(inp, 1.0 / 120.0)
	var steer_right_slide: float = car.wheels[0].steer_angle_rad

	# Sliding left (lateral -X < 0) -> steer left (positive yaw)
	car.linear_velocity = Vector3(-6.0, 0.0, -18.0)
	car.step_vehicle_physics(inp, 1.0 / 120.0)
	var steer_left_slide: float = car.wheels[0].steer_angle_rad

	# Disabled assist -> zero steering
	car.config.countersteer_assist = 0.0
	car.step_vehicle_physics(inp, 1.0 / 120.0)
	var steer_disabled: float = car.wheels[0].steer_angle_rad

	# Low speed -> zero assist even when enabled
	car.config.countersteer_assist = 0.45
	car.linear_velocity = Vector3(2.0, 0.0, -3.0)
	car.step_vehicle_physics(inp, 1.0 / 120.0)
	var steer_low_spd: float = car.wheels[0].steer_angle_rad
	car.free()

	if steer_right_slide >= 0.0 or steer_left_slide <= 0.0:
		return "Countersteer assist sign mismatch (right_slide=%.3f, left_slide=%.3f)" % [steer_right_slide, steer_left_slide]
	if not is_zero_approx(steer_disabled) or not is_zero_approx(steer_low_spd):
		return "Countersteer must be zero when disabled or at low speed (dis=%.3f, low=%.3f)" % [steer_disabled, steer_low_spd]
	return ""


func test_abs_tc_and_stability_assists() -> String:
	var car: RallyVehicleBody = RallyVehicleBody.new()
	car._initialize_vehicle()
	var b_inp: InputState = InputState.new()
	b_inp.brake = 1.0
	var t_inp: InputState = InputState.new()
	t_inp.throttle = 1.0

	# ABS: locked wheel (slip_ratio = -0.45) modulates brake torque below disabled
	car.config.abs_enabled = true
	var brk_abs_on: float = car.compute_assisted_torques(0.0, 2100.0, -0.45, 20.0, b_inp, car.config).y
	car.config.abs_enabled = false
	var brk_abs_off: float = car.compute_assisted_torques(0.0, 2100.0, -0.45, 20.0, b_inp, car.config).y

	# TC: spinning wheel (slip_ratio = +0.55) cuts drive torque below disabled
	car.config.traction_control_enabled = true
	var drv_tc_on: float = car.compute_assisted_torques(1200.0, 0.0, 0.55, 18.0, t_inp, car.config).x
	car.config.traction_control_enabled = false
	var drv_tc_off: float = car.compute_assisted_torques(1200.0, 0.0, 0.55, 18.0, t_inp, car.config).x
	car.free()

	if brk_abs_on >= brk_abs_off:
		return "ABS should reduce brake torque on locked wheel (on=%.1f, off=%.1f)" % [brk_abs_on, brk_abs_off]
	if drv_tc_on >= drv_tc_off:
		return "TC should reduce drive torque on spinning wheel (on=%.1f, off=%.1f)" % [drv_tc_on, drv_tc_off]
	return ""
