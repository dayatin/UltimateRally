class_name VehicleTelemetry
extends RefCounted

var speed_mps: float = 0.0
var rpm: float = 900.0
var gear: int = 1
var boost_bar: float = 0.0
var nitrous_charge: float = 0.50
var nitrous_active: bool = false
var nitrous_cooldown_s: float = 0.0
var throttle_load: float = 0.0
var braking_active: bool = false
var slip_angle_rad: float = 0.0
var wheel_states: Array[WheelTelemetry] = []
var is_airborne: bool = false
var impact_impulse: float = 0.0
var bump_stop_spark_intensity: float = 0.0
var scrape_intensity: float = 0.0
var last_collision_was_vehicle: bool = false


func _init() -> void:
	for _i: int in range(4):
		wheel_states.append(WheelTelemetry.new())
