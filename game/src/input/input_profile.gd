class_name InputProfile
extends Resource

enum ControlScheme {
	KEYBOARD,
	GAMEPAD,
	TOUCH_BUTTONS,
	TOUCH_WHEEL,
	TILT_STEER,
}

@export var active_scheme: ControlScheme = ControlScheme.KEYBOARD
@export_range(0.0, 0.4, 0.01) var steer_deadzone: float = 0.08
@export_range(0.0, 0.3, 0.01) var trigger_deadzone: float = 0.05
@export_range(0.5, 3.0, 0.05) var steer_gamma: float = 1.05
@export_range(0.0, 1.0, 0.05) var speed_sensitivity: float = 0.34
@export var speed_sensitivity_ref_mps: float = 65.0
@export var keyboard_steer_rise_rate: float = 15.0
@export var keyboard_steer_return_rate: float = 22.0
@export var keyboard_pedal_rise_rate: float = 28.0
@export var keyboard_pedal_return_rate: float = 26.0
@export_range(0.0, 0.3, 0.01) var tilt_deadzone_rad: float = 0.05
@export_range(0.2, 1.2, 0.05) var tilt_max_angle_rad: float = 0.55
@export var invert_tilt: bool = false
@export var vibration_enabled: bool = true
@export_range(0.0, 1.0, 0.05) var vibration_strength: float = 0.8

# Action name -> primary Key / JoyButton / JoyAxis serialization dictionary
@export var key_bindings: Dictionary = {
	"steer_left": KEY_A,
	"steer_right": KEY_D,
	"throttle": KEY_W,
	"brake": KEY_S,
	"handbrake": KEY_SPACE,
	"clutch": KEY_SHIFT,
	"nitrous": KEY_N,
	"shift_up": KEY_E,
	"shift_down": KEY_Q,
	"camera_cycle": KEY_C,
	"reset_vehicle": KEY_R,
	"pause": KEY_ESCAPE,
}

@export var alt_key_bindings: Dictionary = {
	"steer_left": KEY_LEFT,
	"steer_right": KEY_RIGHT,
	"throttle": KEY_UP,
	"brake": KEY_DOWN,
}


func to_dict() -> Dictionary:
	return {
		"active_scheme": active_scheme,
		"steer_deadzone": steer_deadzone,
		"trigger_deadzone": trigger_deadzone,
		"steer_gamma": steer_gamma,
		"speed_sensitivity": speed_sensitivity,
		"speed_sensitivity_ref_mps": speed_sensitivity_ref_mps,
		"keyboard_steer_rise_rate": keyboard_steer_rise_rate,
		"keyboard_steer_return_rate": keyboard_steer_return_rate,
		"keyboard_pedal_rise_rate": keyboard_pedal_rise_rate,
		"keyboard_pedal_return_rate": keyboard_pedal_return_rate,
		"tilt_deadzone_rad": tilt_deadzone_rad,
		"tilt_max_angle_rad": tilt_max_angle_rad,
		"invert_tilt": invert_tilt,
		"vibration_enabled": vibration_enabled,
		"vibration_strength": vibration_strength,
		"key_bindings": key_bindings.duplicate(true),
		"alt_key_bindings": alt_key_bindings.duplicate(true),
	}


static func from_dict(data: Dictionary) -> InputProfile:
	var profile: InputProfile = InputProfile.new()
	if data.has("active_scheme"):
		profile.active_scheme = int(data["active_scheme"]) as ControlScheme
	if data.has("steer_deadzone"):
		profile.steer_deadzone = clampf(float(data["steer_deadzone"]), 0.0, 0.4)
	if data.has("trigger_deadzone"):
		profile.trigger_deadzone = clampf(float(data["trigger_deadzone"]), 0.0, 0.3)
	if data.has("steer_gamma"):
		profile.steer_gamma = clampf(float(data["steer_gamma"]), 0.5, 3.0)
	if data.has("speed_sensitivity"):
		profile.speed_sensitivity = clampf(float(data["speed_sensitivity"]), 0.0, 1.0)
	if data.has("speed_sensitivity_ref_mps"):
		profile.speed_sensitivity_ref_mps = maxf(float(data["speed_sensitivity_ref_mps"]), 5.0)
	if data.has("keyboard_steer_rise_rate"):
		profile.keyboard_steer_rise_rate = maxf(float(data["keyboard_steer_rise_rate"]), 0.5)
	if data.has("keyboard_steer_return_rate"):
		profile.keyboard_steer_return_rate = maxf(float(data["keyboard_steer_return_rate"]), 0.5)
	if data.has("tilt_deadzone_rad"):
		profile.tilt_deadzone_rad = clampf(float(data["tilt_deadzone_rad"]), 0.0, 0.3)
	if data.has("tilt_max_angle_rad"):
		profile.tilt_max_angle_rad = clampf(float(data["tilt_max_angle_rad"]), 0.2, 1.2)
	if data.has("invert_tilt"):
		profile.invert_tilt = bool(data["invert_tilt"])
	if data.has("vibration_enabled"):
		profile.vibration_enabled = bool(data["vibration_enabled"])
	if data.has("vibration_strength"):
		profile.vibration_strength = clampf(float(data["vibration_strength"]), 0.0, 1.0)
	if data.has("key_bindings") and data["key_bindings"] is Dictionary:
		for k: Variant in (data["key_bindings"] as Dictionary).keys():
			profile.key_bindings[str(k)] = int(data["key_bindings"][k])
	if data.has("alt_key_bindings") and data["alt_key_bindings"] is Dictionary:
		for k: Variant in (data["alt_key_bindings"] as Dictionary).keys():
			profile.alt_key_bindings[str(k)] = int(data["alt_key_bindings"][k])
	return profile
