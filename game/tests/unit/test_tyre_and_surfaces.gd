extends RefCounted


func test_surface_grip_hierarchy_and_wetness() -> String:
	var types: Array[RallyEnums.SurfaceType] = [
		RallyEnums.SurfaceType.TARMAC,
		RallyEnums.SurfaceType.GRAVEL,
		RallyEnums.SurfaceType.MUD,
		RallyEnums.SurfaceType.SNOW,
		RallyEnums.SurfaceType.ICE,
	]
	var prev_mu: float = 99.0
	for st: RallyEnums.SurfaceType in types:
		var p: Dictionary = SurfacePhysicsTable.get_params(st)
		var mu_dry: float = SurfacePhysicsTable.effective_grip(float(p["mu_long"]), 0.0, float(p["wet_penalty"]), 1.0)
		var mu_wet: float = SurfacePhysicsTable.effective_grip(float(p["mu_long"]), 1.0, float(p["wet_penalty"]), 1.0)
		if mu_dry >= prev_mu:
			return "Surface grip hierarchy violated at %d (dry=%s >= prev=%s)" % [st, str(mu_dry), str(prev_mu)]
		if mu_wet >= mu_dry:
			return "Wet grip (%s) must be lower than dry grip (%s) for surface %d" % [str(mu_wet), str(mu_dry), st]
		prev_mu = mu_dry
	return ""


func test_pacejka_peak_and_symmetry() -> String:
	var p_tarmac: Dictionary = SurfacePhysicsTable.get_params(RallyEnums.SurfaceType.TARMAC)
	var b: float = float(p_tarmac["b_lat"])
	var c: float = float(p_tarmac["c_shape"])
	var e: float = float(p_tarmac["e_curv"])
	var f_pos: float = TyreModel.pacejka_normalized(0.15, b, c, e)
	var f_neg: float = TyreModel.pacejka_normalized(-0.15, b, c, e)
	if not is_equal_approx(f_pos, -f_neg):
		return "Pacejka curve must be antisymmetric (pos=%s, neg=%s)" % [str(f_pos), str(f_neg)]
	if f_pos <= 0.7 or f_pos > 1.01:
		return "Expected strong normalized peak near slip 0.15, got %s" % str(f_pos)
	return ""


func test_handbrake_drift_reduces_rear_lateral_grip() -> String:
	var cfg: VehicleConfig = VehicleConfig.new()
	var model: TyreModel = TyreModel.new()
	var w_rear: SuspensionWheel = SuspensionWheel.new()
	w_rear.setup(2, Vector3(-0.83, 0.0, 1.28))
	w_rear.grounded = true
	w_rear.normal_load_n = 3100.0
	w_rear.surface = SurfacePhysicsTable.create_sample(RallyEnums.SurfaceType.GRAVEL, 0.0)
	w_rear.angular_vel_rad_s = 20.0 / cfg.wheel_radius_m

	var inp_normal: InputState = InputState.new()
	var f_normal: Vector3 = model.solve_wheel_forces(w_rear, 20.0, 4.0, 0.0, 0.0, inp_normal, 1.0 / 120.0, cfg)

	w_rear.angular_vel_rad_s = 20.0 / cfg.wheel_radius_m
	var inp_hb: InputState = InputState.new()
	inp_hb.handbrake = 1.0
	var f_hb: Vector3 = model.solve_wheel_forces(w_rear, 20.0, 4.0, 0.0, cfg.handbrake_torque_nm, inp_hb, 1.0 / 120.0, cfg)

	if absf(f_hb.y) >= absf(f_normal.y):
		return "Handbrake lock should reduce rear lateral grip for drifting (hb_fy=%s vs normal_fy=%s)" % [str(f_hb.y), str(f_normal.y)]
	return ""


func test_low_speed_stability_no_nan() -> String:
	var cfg: VehicleConfig = VehicleConfig.new()
	var model: TyreModel = TyreModel.new()
	var w: SuspensionWheel = SuspensionWheel.new()
	w.setup(0, Vector3(-0.83, 0.0, -1.28))
	w.grounded = true
	w.normal_load_n = 3200.0
	w.surface = SurfacePhysicsTable.create_sample(RallyEnums.SurfaceType.TARMAC, 0.2)

	var inp: InputState = InputState.new()
	for _i: int in range(60):
		var f: Vector3 = model.solve_wheel_forces(w, 0.01, 0.01, 0.0, 0.0, inp, 1.0 / 120.0, cfg)
		if is_nan(f.x) or is_nan(f.y) or is_inf(f.x) or is_inf(f.y):
			return "NaN/Inf detected at low speed"
	return ""


func test_vehicle_uses_pacejka_tyre_model_by_default() -> String:
	var car: RallyVehicleBody = RallyVehicleBody.new()
	car._initialize_vehicle()
	var valid: bool = car.tyre_force_callback.is_valid()
	car.free()
	if not valid:
		return "RallyVehicleBody must wire TyreModel.solve_wheel_forces by default"
	return ""


func test_friction_ellipse_and_load_sensitivity() -> String:
	var mu_base: float = 1.0
	var f_low: float = TyreModel.load_sensitive_force(2000.0, mu_base)
	var f_high: float = TyreModel.load_sensitive_force(6000.0, mu_base)
	if (f_high / 6000.0) >= (f_low / 2000.0):
		return "Load sensitivity must reduce effective mu at higher vertical load"

	var cfg: VehicleConfig = VehicleConfig.new()
	var model: TyreModel = TyreModel.new()
	var w: SuspensionWheel = SuspensionWheel.new()
	w.setup(2, Vector3(-0.83, 0.0, 1.28))
	w.grounded = true
	w.normal_load_n = 3200.0
	w.surface = SurfacePhysicsTable.create_sample(RallyEnums.SurfaceType.TARMAC, 0.0)
	w.angular_vel_rad_s = 15.0 / cfg.wheel_radius_m

	var p: Dictionary = SurfacePhysicsTable.get_params(RallyEnums.SurfaceType.TARMAC)
	var peak_fx: float = TyreModel.load_sensitive_force(w.normal_load_n, float(p["mu_long"]))
	var peak_fy: float = TyreModel.load_sensitive_force(w.normal_load_n, float(p["mu_lat"]))

	var inp_heavy: InputState = InputState.new()
	inp_heavy.brake = 1.0
	var f_comb: Vector3 = model.solve_wheel_forces(w, 22.0, 6.0, 0.0, cfg.max_brake_torque_nm, inp_heavy, 1.0 / 120.0, cfg)
	var ellipse_mag: float = sqrt(pow(f_comb.x / peak_fx, 2.0) + pow(f_comb.y / peak_fy, 2.0))
	if ellipse_mag > 1.08:
		return "Combined tyre force exceeded friction ellipse (mag=%.3f)" % ellipse_mag

	# Progressive analog handbrake blend (0.4 reduces grip moderately, 1.0 more strongly)
	w.angular_vel_rad_s = 20.0 / cfg.wheel_radius_m
	var inp_mid: InputState = InputState.new()
	inp_mid.handbrake = 0.4
	var f_mid: Vector3 = model.solve_wheel_forces(w, 20.0, 4.0, 0.0, 0.0, inp_mid, 1.0 / 120.0, cfg)
	w.angular_vel_rad_s = 20.0 / cfg.wheel_radius_m
	var inp_full: InputState = InputState.new()
	inp_full.handbrake = 1.0
	var f_full: Vector3 = model.solve_wheel_forces(w, 20.0, 4.0, 0.0, 0.0, inp_full, 1.0 / 120.0, cfg)
	if absf(f_full.y) >= absf(f_mid.y):
		return "Analog handbrake should progressively reduce rear lateral grip (mid=%.1f, full=%.1f)" % [f_mid.y, f_full.y]
	return ""


func test_surface_dependent_drag_and_hydroplaning() -> String:
	var cfg: VehicleConfig = VehicleConfig.new()
	var model: TyreModel = TyreModel.new()
	var inp: InputState = InputState.new()

	# Compare coasting drag at 20 m/s: mud must exert noticeably more plowing drag than tarmac
	var w_t: SuspensionWheel = SuspensionWheel.new()
	w_t.setup(0, Vector3(-0.83, 0.0, -1.28)); w_t.grounded = true; w_t.normal_load_n = 3200.0
	w_t.surface = SurfacePhysicsTable.create_sample(RallyEnums.SurfaceType.TARMAC, 0.0)
	w_t.angular_vel_rad_s = 20.0 / cfg.wheel_radius_m
	var f_tarmac: Vector3 = model.solve_wheel_forces(w_t, 20.0, 0.0, 0.0, 0.0, inp, 1.0 / 120.0, cfg)

	var w_m: SuspensionWheel = SuspensionWheel.new()
	w_m.setup(0, Vector3(-0.83, 0.0, -1.28)); w_m.grounded = true; w_m.normal_load_n = 3200.0
	w_m.surface = SurfacePhysicsTable.create_sample(RallyEnums.SurfaceType.MUD, 0.0)
	w_m.angular_vel_rad_s = 20.0 / cfg.wheel_radius_m
	var f_mud: Vector3 = model.solve_wheel_forces(w_m, 20.0, 0.0, 0.0, 0.0, inp, 1.0 / 120.0, cfg)

	if f_mud.x >= f_tarmac.x:
		return "Mud plowing drag must exceed tarmac rolling drag (mud=%.1f, tarmac=%.1f)" % [f_mud.x, f_tarmac.x]

	# High-speed wet tarmac hydroplaning must reduce lateral grip compared to low-speed wet tarmac
	var w_low: SuspensionWheel = SuspensionWheel.new()
	w_low.setup(0, Vector3(-0.83, 0.0, -1.28)); w_low.grounded = true; w_low.normal_load_n = 3200.0
	w_low.surface = SurfacePhysicsTable.create_sample(RallyEnums.SurfaceType.TARMAC, 1.0)
	w_low.angular_vel_rad_s = 12.0 / cfg.wheel_radius_m
	var f_low: Vector3 = model.solve_wheel_forces(w_low, 12.0, 1.8, 0.0, 0.0, inp, 1.0 / 120.0, cfg)

	var w_hi: SuspensionWheel = SuspensionWheel.new()
	w_hi.setup(0, Vector3(-0.83, 0.0, -1.28)); w_hi.grounded = true; w_hi.normal_load_n = 3200.0
	w_hi.surface = SurfacePhysicsTable.create_sample(RallyEnums.SurfaceType.TARMAC, 1.0)
	w_hi.angular_vel_rad_s = 40.0 / cfg.wheel_radius_m
	# Same slip angle (atan2(6.0, 40.0) == atan2(1.8, 12.0))
	var f_hi: Vector3 = model.solve_wheel_forces(w_hi, 40.0, 6.0, 0.0, 0.0, inp, 1.0 / 120.0, cfg)

	if absf(f_hi.y) >= absf(f_low.y):
		return "Wet high-speed hydroplaning should reduce peak lateral grip (hi=%.1f, low=%.1f)" % [f_hi.y, f_low.y]
	return ""


func test_weather_effects_on_surface_grip_and_drag() -> String:
	var s_clear: SurfaceSample = SurfacePhysicsTable.create_sample(RallyEnums.SurfaceType.TARMAC, 0.0)
	SurfacePhysicsTable.apply_weather_effects(s_clear, WeatherState.create_preset(WeatherState.WeatherType.CLEAR))

	var s_snow: SurfaceSample = SurfacePhysicsTable.create_sample(RallyEnums.SurfaceType.GRAVEL, 0.0)
	var base_rr: float = s_snow.rolling_resistance
	SurfacePhysicsTable.apply_weather_effects(s_snow, WeatherState.create_preset(WeatherState.WeatherType.SNOWFALL))

	var s_dust: SurfaceSample = SurfacePhysicsTable.create_sample(RallyEnums.SurfaceType.TARMAC, 0.0)
	SurfacePhysicsTable.apply_weather_effects(s_dust, WeatherState.create_preset(WeatherState.WeatherType.DUST_STORM))

	if s_clear.grip_multiplier != 1.0:
		return "Clear weather must not penalize tarmac grip"
	if s_snow.grip_multiplier >= 0.95 or s_snow.rolling_resistance <= base_rr:
		return "Snowfall should reduce gravel grip and add rolling resistance (grip=%.2f, rr=%.3f)" % [s_snow.grip_multiplier, s_snow.rolling_resistance]
	if s_dust.grip_multiplier >= 0.98:
		return "Dust storm grit should reduce tarmac grip (grip=%.2f)" % s_dust.grip_multiplier
	return ""
