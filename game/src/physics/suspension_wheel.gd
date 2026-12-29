class_name SuspensionWheel
extends RefCounted

var index: int = 0
var is_front: bool = true
var is_left: bool = true
var local_mount: Vector3 = Vector3.ZERO

var grounded: bool = false
var compression_m: float = 0.0
var prev_compression_m: float = 0.0
var compression_vel_mps: float = 0.0
var normal_load_n: float = 0.0
var angular_vel_rad_s: float = 0.0
var steer_angle_rad: float = 0.0

var contact_point: Vector3 = Vector3.ZERO
var contact_normal: Vector3 = Vector3.UP
var surface: SurfaceSample = SurfaceSample.new()


func setup(wheel_index: int, mount_pos: Vector3) -> void:
	index = wheel_index
	is_front = wheel_index < 2
	is_left = (wheel_index % 2) == 0
	local_mount = mount_pos
	reset()


func reset() -> void:
	grounded = false
	compression_m = 0.0
	prev_compression_m = 0.0
	compression_vel_mps = 0.0
	normal_load_n = 0.0
	angular_vel_rad_s = 0.0
	steer_angle_rad = 0.0
	contact_point = Vector3.ZERO
	contact_normal = Vector3.UP


func solve_suspension(
	hit_distance_m: float,
	hit_valid: bool,
	hit_point: Vector3,
	hit_normal: Vector3,
	opposite_compression_m: float,
	delta: float,
	config: VehicleConfig
) -> float:
	var dt: float = maxf(delta, 1e-4)
	prev_compression_m = compression_m
	var max_ray_len: float = config.suspension_rest_length_m + config.wheel_radius_m

	if not hit_valid or hit_distance_m > max_ray_len:
		grounded = false
		compression_m = 0.0
		compression_vel_mps = 0.0
		normal_load_n = 0.0
		contact_normal = Vector3.UP
		return 0.0

	var was_grounded: bool = grounded
	grounded = true
	contact_point = hit_point
	contact_normal = hit_normal.normalized()

	var raw_comp: float = max_ray_len - hit_distance_m
	compression_m = clampf(raw_comp, 0.0, config.suspension_travel_m)
	# First frame after airborne: seed prev_compression_m to prevent artificial touchdown velocity spike
	if not was_grounded:
		prev_compression_m = compression_m
	# Clamp vertical compression velocity to prevent damper impulse spikes on sharp curbs/landings
	compression_vel_mps = clampf((compression_m - prev_compression_m) / dt, -8.0, 8.0)

	var k_spring: float = config.spring_stiffness_front if is_front else config.spring_stiffness_rear
	var c_damper: float = (
		(config.damper_bump_front if compression_vel_mps >= 0.0 else config.damper_rebound_front)
		if is_front
		else (config.damper_bump_rear if compression_vel_mps >= 0.0 else config.damper_rebound_rear)
	)
	var k_arb: float = config.anti_roll_front if is_front else config.anti_roll_rear

	var spring_force: float = k_spring * compression_m
	# Progressive bump-stop + extra compression damping when exceeding 85% travel (S2.3.1)
	var travel_ratio: float = compression_m / maxf(config.suspension_travel_m, 0.05)
	var bump_stop_damp: float = 0.0
	if travel_ratio > 0.85:
		var bump_pen: float = (travel_ratio - 0.85) / 0.15
		spring_force += k_spring * config.suspension_travel_m * 0.72 * bump_pen * bump_pen
		if compression_vel_mps > 0.0:
			bump_stop_damp = c_damper * 0.45 * bump_pen * compression_vel_mps

	# Digressive dual-slope rally damper: firm low-speed body control, softer high-speed blow-off for ruts/landings
	var knee_v: float = 0.35
	var abs_v: float = absf(compression_vel_mps)
	var eff_v: float = abs_v if abs_v <= knee_v else (knee_v + (abs_v - knee_v) * 0.38)
	var damper_force: float = c_damper * eff_v * signf(compression_vel_mps) + bump_stop_damp
	var arb_force: float = k_arb * (compression_m - opposite_compression_m)

	normal_load_n = clampf(spring_force + damper_force + arb_force, 0.0, config.mass_kg * 45.0)
	return normal_load_n
