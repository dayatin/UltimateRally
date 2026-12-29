class_name InputState
extends RefCounted

var steer: float = 0.0
var throttle: float = 0.0
var brake: float = 0.0
var handbrake: float = 0.0
var clutch: float = 0.0
var nitrous: bool = false
var shift_up: bool = false
var shift_down: bool = false
var camera_cycle: bool = false
var reset_vehicle: bool = false
var pause: bool = false


func reset() -> void:
	steer = 0.0
	throttle = 0.0
	brake = 0.0
	handbrake = 0.0
	clutch = 0.0
	nitrous = false
	shift_up = false
	shift_down = false
	camera_cycle = false
	reset_vehicle = false
	pause = false


func clamped_copy() -> InputState:
	var copy: InputState = InputState.new()
	copy.steer = clampf(steer, -1.0, 1.0)
	copy.throttle = clampf(throttle, 0.0, 1.0)
	copy.brake = clampf(brake, 0.0, 1.0)
	copy.handbrake = clampf(handbrake, 0.0, 1.0)
	copy.clutch = clampf(clutch, 0.0, 1.0)
	copy.nitrous = nitrous
	copy.shift_up = shift_up
	copy.shift_down = shift_down
	copy.camera_cycle = camera_cycle
	copy.reset_vehicle = reset_vehicle
	copy.pause = pause
	return copy
