class_name TyreModel
extends RefCounted

const NOMINAL_WHEEL_LOAD_N: float = 3200.0
const LOAD_SENSITIVITY: float = 0.08


static func pacejka_normalized(slip: float, b_stiff: float, c_shape: float, e_curv: float) -> float:
	var bx: float = b_stiff * slip
	return sin(c_shape * atan(bx - e_curv * (bx - atan(bx))))


static func load_sensitive_force(normal_load_n: float, mu: float) -> float:
	if normal_load_n <= 0.0:
		return 0.0
	var load_ratio: float = normal_load_n / NOMINAL_WHEEL_LOAD_N
	var eff_mu: float = mu * clampf(1.0 - LOAD_SENSITIVITY * (load_ratio - 1.0), 0.72, 1.12)
	return normal_load_n * eff_mu


func solve_wheel_forces(
	w: SuspensionWheel,
	v_long: float,
	v_lat: float,
	drive_torque: float,
	brake_torque: float,
	input: InputState,
	dt: float,
	config: VehicleConfig
) -> Vector3:
	if not w.grounded or w.normal_load_n <= 1.0:
		w.angular_vel_rad_s = move_toward(w.angular_vel_rad_s, 0.0, 2.5 * dt)
		return Vector3.ZERO

	var params: Dictionary = SurfacePhysicsTable.get_params(w.surface.surface_type)
	var mu_long: float = SurfacePhysicsTable.effective_grip(
		float(params["mu_long"]),
		w.surface.wetness,
		float(params["wet_penalty"]),
		w.surface.grip_multiplier
	)
	var mu_lat: float = SurfacePhysicsTable.effective_grip(
		float(params["mu_lat"]),
		w.surface.wetness,
		float(params["wet_penalty"]),
		w.surface.grip_multiplier
	)

	# High-speed wet hydroplaning grip loss (tarmac/gravel/mud standing water above ~18 m/s)
	var hydro_sens: float = float(params.get("hydroplane_sens", 0.0))
	if w.surface.wetness > 0.35 and absf(v_long) > 18.0 and hydro_sens > 0.0:
		var speed_t: float = clampf((absf(v_long) - 18.0) / 28.0, 0.0, 1.0)
		var wet_t: float = clampf((w.surface.wetness - 0.35) / 0.65, 0.0, 1.0)
		var hydro_mult: float = 1.0 - hydro_sens * speed_t * wet_t
		mu_long = maxf(mu_long * hydro_mult, 0.08)
		mu_lat = maxf(mu_lat * hydro_mult, 0.08)

	var r: float = maxf(config.wheel_radius_m, 0.1)
	# Effective rotational inertia includes reflected axle/drivetrain inertia for numerical stability
	var inertia: float = maxf(config.wheel_inertia, 0.2) + 2.2

	# Integrate wheel angular velocity with drive & brake torque
	var omega: float = w.angular_vel_rad_s
	var handbrake_locked: bool = (not w.is_front) and input.handbrake > 0.65

	if handbrake_locked:
		# Handbrake sharply locks rear wheels to initiate rally drift
		omega = move_toward(omega, 0.0, 120.0 * dt)
	else:
		var brake_sign: float = -signf(omega) if absf(omega) > 0.2 else -signf(v_long)
		var net_torque: float = drive_torque + brake_sign * brake_torque
		var prev_omega: float = omega
		omega += (net_torque / inertia) * dt
		# Prevent brake torque from reversing wheel spin direction when braking to stop
		if brake_torque > absf(drive_torque) and signf(omega) != signf(prev_omega) and absf(prev_omega) > 0.05:
			omega = 0.0

	# Compute longitudinal slip ratio (kappa) & lateral slip angle (alpha)
	var wheel_v: float = omega * r
	var speed_denom: float = maxf(absf(v_long), 3.0)
	var slip_ratio: float = clampf((wheel_v - v_long) / speed_denom, -1.0, 1.0)
	var slip_angle: float = atan2(v_lat, maxf(absf(v_long), 1.5))

	# Pacejka Magic Formula forces
	var peak_fx: float = load_sensitive_force(w.normal_load_n, mu_long)
	var peak_fy: float = load_sensitive_force(w.normal_load_n, mu_lat)

	var fx_raw: float = peak_fx * pacejka_normalized(
		slip_ratio,
		float(params["b_long"]),
		float(params["c_shape"]),
		float(params["e_curv"])
	)
	# Prevent excessive post-peak thrust collapse during wheelspin on loose/icy surfaces (studded rally tyres)
	if absf(slip_ratio) > 0.22 and drive_torque * signf(slip_ratio) > 0.0 and w.surface.surface_type != RallyEnums.SurfaceType.TARMAC:
		var floor_fx: float = peak_fx * 0.90 * signf(slip_ratio)
		if absf(fx_raw) < absf(floor_fx):
			fx_raw = floor_fx
	var fy_raw: float = -peak_fy * pacejka_normalized(
		slip_angle,
		float(params["b_lat"]),
		float(params["c_shape"]),
		float(params["e_curv"])
	)

	# Handbrake rear lateral grip reduction for authentic progressive loose-surface drift initiation
	if not w.is_front and input.handbrake > 0.15:
		var hb_blend: float = clampf((input.handbrake - 0.15) / 0.50, 0.0, 1.0)
		fy_raw *= lerpf(1.0, 0.42, hb_blend)

	# Combined-slip friction ellipse clamping
	var norm_x: float = fx_raw / maxf(peak_fx, 1.0)
	var norm_y: float = fy_raw / maxf(peak_fy, 1.0)
	var combined_mag: float = sqrt(norm_x * norm_x + norm_y * norm_y)
	var fx: float = fx_raw
	var fy: float = fy_raw
	if combined_mag > 1.0:
		fx /= combined_mag
		fy /= combined_mag

	# Apply rolling resistance + speed-dependent surface plowing drag (mud/snow/grass verge pull)
	var viscous_c: float = float(params.get("viscous_drag", 0.0))
	var rolling_res: float = w.normal_load_n * (float(params["rolling_res"]) + viscous_c * absf(v_long))
	if absf(v_long) > 0.15:
		fx -= signf(v_long) * rolling_res
	elif brake_torque > 200.0 and absf(drive_torque) < brake_torque * 0.5:
		fx = clampf(-v_long * w.normal_load_n * 0.65, -peak_fx, peak_fx)

	# Low-speed lateral damping to prevent rest micro-oscillation
	var total_speed: float = sqrt(v_long * v_long + v_lat * v_lat)
	if total_speed < 1.2:
		var damp_blend: float = clampf(total_speed / 1.2, 0.0, 1.0)
		fy = lerpf(-v_lat * w.normal_load_n * 0.25, fy, damp_blend)

	# Road reaction torque back onto wheel angular velocity
	if not handbrake_locked:
		var reaction_torque: float = -fx * r
		omega += (reaction_torque / inertia) * dt
		# Keep wheel omega physically bounded
		var max_omega: float = 110.0 / r
		omega = clampf(omega, -max_omega, max_omega)

	w.angular_vel_rad_s = omega
	return Vector3(fx, fy, clampf(slip_ratio, -1.0, 1.0))
