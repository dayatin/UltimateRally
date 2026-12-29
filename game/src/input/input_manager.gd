class_name InputManager
extends Node

signal scheme_changed(new_scheme: InputProfile.ControlScheme)
signal gamepad_connection_changed(device_id: int, connected: bool)

const REQUIRED_ACTIONS: Array[StringName] = [
	&"steer_left",
	&"steer_right",
	&"throttle",
	&"brake",
	&"handbrake",
	&"clutch",
	&"nitrous",
	&"shift_up",
	&"shift_down",
	&"camera_cycle",
	&"reset_vehicle",
	&"pause",
]

var profile: InputProfile = InputProfile.new()
var processor: InputProcessor = InputProcessor.new()
var current_state: InputState = InputState.new()
var connected_gamepads: Array[int] = []

var _touch_raw: Dictionary = {
	"active": false,
	"steer": 0.0,
	"throttle": 0.0,
	"brake": 0.0,
	"handbrake": 0.0,
	"shift_up": false,
	"shift_down": false,
	"camera_cycle": false,
	"reset_vehicle": false,
	"pause": false,
}
var _tilt_rad: float = 0.0


func _ready() -> void:
	apply_profile_to_input_map(profile)
	Input.joy_connection_changed.connect(_on_joy_connection_changed)
	for dev_id: int in Input.get_connected_joypads():
		connected_gamepads.append(dev_id)


func _on_joy_connection_changed(device_id: int, connected: bool) -> void:
	if connected:
		if not (device_id in connected_gamepads):
			connected_gamepads.append(device_id)
		set_control_scheme(InputProfile.ControlScheme.GAMEPAD)
	else:
		connected_gamepads.erase(device_id)
		if connected_gamepads.is_empty() and profile.active_scheme == InputProfile.ControlScheme.GAMEPAD:
			set_control_scheme(InputProfile.ControlScheme.KEYBOARD)
	gamepad_connection_changed.emit(device_id, connected)


func set_control_scheme(new_scheme: InputProfile.ControlScheme) -> void:
	if profile.active_scheme == new_scheme:
		return
	profile.active_scheme = new_scheme
	scheme_changed.emit(new_scheme)


func set_touch_input(
	active: bool,
	steer: float = 0.0,
	throttle: float = 0.0,
	brake: float = 0.0,
	handbrake: float = 0.0
) -> void:
	_touch_raw["active"] = active
	_touch_raw["steer"] = clampf(steer, -1.0, 1.0)
	_touch_raw["throttle"] = clampf(throttle, 0.0, 1.0)
	_touch_raw["brake"] = clampf(brake, 0.0, 1.0)
	_touch_raw["handbrake"] = clampf(handbrake, 0.0, 1.0)


func set_tilt_radians(tilt_rad: float) -> void:
	_tilt_rad = tilt_rad


func apply_profile_to_input_map(target_profile: InputProfile) -> void:
	profile = target_profile
	for action: StringName in REQUIRED_ACTIONS:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		else:
			InputMap.action_erase_events(action)

		var action_key: String = String(action)
		if profile.key_bindings.has(action_key):
			var ev: InputEventKey = InputEventKey.new()
			ev.keycode = int(profile.key_bindings[action_key]) as Key
			InputMap.action_add_event(action, ev)
		if profile.alt_key_bindings.has(action_key):
			var alt_ev: InputEventKey = InputEventKey.new()
			alt_ev.keycode = int(profile.alt_key_bindings[action_key]) as Key
			InputMap.action_add_event(action, alt_ev)

	_bind_default_gamepad_events()


func remap_key(action_name: StringName, new_keycode: Key) -> bool:
	if not (action_name in REQUIRED_ACTIONS):
		return false
	profile.key_bindings[String(action_name)] = int(new_keycode)
	apply_profile_to_input_map(profile)
	return true


func poll_input(speed_mps: float, delta: float) -> InputState:
	var kb_raw: Dictionary = {
		"steer": Input.get_action_strength(&"steer_right") - Input.get_action_strength(&"steer_left"),
		"throttle": Input.get_action_strength(&"throttle"),
		"brake": Input.get_action_strength(&"brake"),
		"handbrake": Input.get_action_strength(&"handbrake"),
		"clutch": Input.get_action_strength(&"clutch"),
		"nitrous": Input.is_action_pressed(&"nitrous"),
		"shift_up": Input.is_action_just_pressed(&"shift_up"),
		"shift_down": Input.is_action_just_pressed(&"shift_down"),
		"camera_cycle": Input.is_action_just_pressed(&"camera_cycle"),
		"reset_vehicle": Input.is_action_just_pressed(&"reset_vehicle"),
		"pause": Input.is_action_just_pressed(&"pause"),
	}

	var pad_raw: Dictionary = _sample_primary_gamepad()
	current_state = processor.build_input_state(
		kb_raw,
		pad_raw,
		_touch_raw,
		_tilt_rad,
		speed_mps,
		delta,
		profile
	)
	return current_state


func trigger_rumble(weak_magnitude: float, strong_magnitude: float, duration_s: float) -> void:
	if not profile.vibration_enabled or connected_gamepads.is_empty():
		return
	var dev_id: int = connected_gamepads[0]
	var scale: float = profile.vibration_strength
	Input.start_joy_vibration(
		dev_id,
		clampf(weak_magnitude * scale, 0.0, 1.0),
		clampf(strong_magnitude * scale, 0.0, 1.0),
		maxf(duration_s, 0.0)
	)


func _sample_primary_gamepad() -> Dictionary:
	if connected_gamepads.is_empty():
		return {}
	var dev_id: int = connected_gamepads[0]
	return {
		"steer": Input.get_joy_axis(dev_id, JOY_AXIS_LEFT_X),
		"throttle": Input.get_joy_axis(dev_id, JOY_AXIS_TRIGGER_RIGHT),
		"brake": Input.get_joy_axis(dev_id, JOY_AXIS_TRIGGER_LEFT),
		"handbrake": 1.0 if Input.is_joy_button_pressed(dev_id, JOY_BUTTON_B) else 0.0,
		"clutch": 1.0 if Input.is_joy_button_pressed(dev_id, JOY_BUTTON_LEFT_SHOULDER) else 0.0,
		"nitrous": Input.is_joy_button_pressed(dev_id, JOY_BUTTON_A),
		"shift_up": Input.is_joy_button_pressed(dev_id, JOY_BUTTON_RIGHT_SHOULDER),
		"shift_down": Input.is_joy_button_pressed(dev_id, JOY_BUTTON_X),
		"camera_cycle": Input.is_joy_button_pressed(dev_id, JOY_BUTTON_Y),
		"reset_vehicle": Input.is_joy_button_pressed(dev_id, JOY_BUTTON_BACK),
		"pause": Input.is_joy_button_pressed(dev_id, JOY_BUTTON_START),
	}


func _bind_default_gamepad_events() -> void:
	var btn_map: Dictionary = {
		&"handbrake": JOY_BUTTON_B,
		&"nitrous": JOY_BUTTON_A,
		&"shift_up": JOY_BUTTON_RIGHT_SHOULDER,
		&"shift_down": JOY_BUTTON_LEFT_SHOULDER,
		&"camera_cycle": JOY_BUTTON_Y,
		&"reset_vehicle": JOY_BUTTON_BACK,
		&"pause": JOY_BUTTON_START,
	}
	for action: StringName in btn_map.keys():
		var ev: InputEventJoypadButton = InputEventJoypadButton.new()
		ev.button_index = int(btn_map[action]) as JoyButton
		InputMap.action_add_event(action, ev)
