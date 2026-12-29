class_name VehicleConfig
extends Resource

enum DrivetrainType {
	AWD,
	RWD,
	FWD,
}

@export var vehicle_id: StringName = &"rally_wrc_default"
@export var display_name: String = "Apex RS-4 Rally"
@export var body_style: StringName = &"wrc_hatch"

# Chassis mass & dimensions (WRC Rally1-inspired)
@export var mass_kg: float = 1280.0
@export var center_of_mass_offset: Vector3 = Vector3(0.0, -0.22, -0.05)
@export var wheelbase_m: float = 2.56
@export var track_width_m: float = 1.66
@export var wheel_radius_m: float = 0.33
@export var wheel_inertia: float = 1.05

# Suspension (long-travel rally setup)
@export var suspension_rest_length_m: float = 0.38
@export var suspension_travel_m: float = 0.24
@export var spring_stiffness_front: float = 42000.0
@export var spring_stiffness_rear: float = 38000.0
@export var damper_bump_front: float = 4200.0
@export var damper_rebound_front: float = 5400.0
@export var damper_bump_rear: float = 3900.0
@export var damper_rebound_rear: float = 5000.0
@export var anti_roll_front: float = 9500.0
@export var anti_roll_rear: float = 8200.0

# Engine & Turbo
@export var idle_rpm: float = 1000.0
@export var redline_rpm: float = 8600.0
@export var shift_up_rpm: float = 7900.0
@export var shift_down_rpm: float = 3400.0
@export var peak_torque_nm: float = 580.0
@export var max_boost_bar: float = 1.85
@export var engine_braking_nm: float = 75.0

# Gearbox & Drivetrain
@export var drivetrain: DrivetrainType = DrivetrainType.AWD
@export_range(0.0, 1.0, 0.05) var awd_front_torque_split: float = 0.42
@export_range(0.0, 1.0, 0.05) var lsd_lock_ratio: float = 0.55
@export var final_drive_ratio: float = 4.05
@export var gear_ratios: Array[float] = [-3.25, 0.0, 3.15, 2.22, 1.62, 1.22, 0.94, 0.72]
@export_range(0.75, 1.0, 0.01) var drivetrain_efficiency: float = 0.94
@export var shift_duration_s: float = 0.06
@export var automatic_gearbox: bool = true

# Steering & Brakes
@export var max_steer_angle_deg: float = 38.0
@export var ackermann_factor: float = 0.18
@export_range(0.0, 1.0, 0.05) var countersteer_assist: float = 0.28
@export var abs_enabled: bool = true
@export var traction_control_enabled: bool = true
@export var stability_control_enabled: bool = true
@export var max_brake_torque_nm: float = 4200.0
@export_range(0.3, 0.85, 0.02) var brake_bias_front: float = 0.62
@export var handbrake_torque_nm: float = 4800.0

# Aerodynamics
@export var drag_coefficient: float = 0.22
@export var frontal_area_m2: float = 1.98
@export var downforce_coefficient: float = 0.55


func sample_engine_torque(rpm: float, boost_bar: float = 0.0) -> float:
	var r: float = clampf(rpm, idle_rpm, redline_rpm)
	var norm: float = (r - idle_rpm) / maxf(redline_rpm - idle_rpm, 1.0)
	# Rally turbo torque curve: strong midrange, holds power cleanly to redline
	var shape: float = 0.62 + 0.56 * sin(clampf(norm * 1.15, 0.0, 1.0) * PI * 0.72)
	if norm > 0.88:
		shape *= lerpf(1.0, 0.94, (norm - 0.88) / 0.12)
	var boost_factor: float = 1.0 + 0.36 * clampf(boost_bar / maxf(max_boost_bar, 0.1), 0.0, 1.0)
	return peak_torque_nm * clampf(shape, 0.45, 1.12) * boost_factor


func get_gear_ratio(gear: int) -> float:
	# gear: -1 = Reverse (index 0), 0 = Neutral (index 1), 1..6 = Forward (index 2..7)
	var idx: int = clampi(gear + 1, 0, gear_ratios.size() - 1)
	return gear_ratios[idx]


func get_max_forward_gear() -> int:
	return maxi(gear_ratios.size() - 2, 1)


func get_wheel_local_positions() -> Array[Vector3]:
	var half_w: float = track_width_m * 0.5
	var half_l: float = wheelbase_m * 0.5
	return [
		Vector3(-half_w, 0.0, -half_l), # 0: Front-Left
		Vector3(half_w, 0.0, -half_l),  # 1: Front-Right
		Vector3(-half_w, 0.0, half_l),  # 2: Rear-Left
		Vector3(half_w, 0.0, half_l),   # 3: Rear-Right
	]


func compute_inertia_tensor() -> Vector3:
	# Physically scaled rally chassis moments of inertia (kg*m^2) about local X(pitch), Y(yaw), Z(roll)
	var body_l: float = maxf(wheelbase_m * 1.56, 3.6)
	var body_w: float = maxf(track_width_m * 1.08, 1.65)
	var body_h: float = 0.86
	var ixx: float = (mass_kg / 12.0) * (body_l * body_l + body_h * body_h) * 1.08
	var iyy: float = (mass_kg / 12.0) * (body_w * body_w + body_l * body_l) * 1.04
	var izz: float = (mass_kg / 12.0) * (body_w * body_w + body_h * body_h) * 1.15
	return Vector3(ixx, iyy, izz)
