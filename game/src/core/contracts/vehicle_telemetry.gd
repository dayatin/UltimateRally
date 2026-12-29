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
var slip_angle_rad: float = 0.0
var wheel_states: Array[WheelTelemetry] = []
var is_airborne: bool = false
var impact_impulse: float = 0.0


func _init() -> void:
	for _i: int in range(4):
		wheel_states.append(WheelTelemetry.new())
