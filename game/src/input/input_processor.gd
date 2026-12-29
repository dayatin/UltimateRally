class_name InputProcessor
extends RefCounted

var _smoothed_kb_steer: float = 0.0
var _smoothed_kb_throttle: float = 0.0
var _smoothed_kb_brake: float = 0.0


func reset_smoothing() -> void:
	_smoothed_kb_steer = 0.0
	_smoothed_kb_throttle = 0.0
	_smoothed_kb_brake = 0.0


static func apply_axis_deadzone(raw_value: float, deadzone: float) -> float:
	var dz: float = clampf(deadzone, 0.0, 0.95)
	var mag: float = absf(raw_value)
	if mag <= dz:
		return 0.0
	var rescaled: float = (mag - dz) / (1.0 - dz)
	return signf(raw_value) * clampf(rescaled, 0.0, 1.0)


static func apply_steer_curve(normalized_steer: float, gamma: float) -> float:
	var mag: float = clampf(absf(normalized_steer), 0.0, 1.0)
	return signf(normalized_steer) * pow(mag, maxf(gamma, 0.1))


static func apply_speed_sensitivity(steer_value: float, speed_mps: float, profile: InputProfile) -> float:
	var speed_ratio: float = clampf(absf(speed_mps) / maxf(profile.speed_sensitivity_ref_mps, 1.0), 0.0, 1.0)
	var scale_factor: float = lerpf(1.0, 1.0 - profile.speed_sensitivity * 0.65, speed_ratio)
	return clampf(steer_value * scale_factor, -1.0, 1.0)


static func process_tilt_radians(tilt_rad: float, profile: InputProfile) -> float:
	var signed_tilt: float = -tilt_rad if profile.invert_tilt else tilt_rad
	var mag: float = absf(signed_tilt)
	if mag <= profile.tilt_deadzone_rad:
		return 0.0
	var span: float = maxf(profile.tilt_max_angle_rad - profile.tilt_deadzone_rad, 0.05)
	var normalized: float = clampf((mag - profile.tilt_deadzone_rad) / span, 0.0, 1.0)
	return signf(signed_tilt) * normalized


func step_keyboard_smoothing(
	raw_steer: float,
	raw_throttle: float,
	raw_brake: float,
	delta: float,
	profile: InputProfile
) -> Vector3:
	var dt: float = maxf(delta, 0.0)
	var is_returning: bool = (
		is_zero_approx(raw_steer)
		or (not is_zero_approx(_smoothed_kb_steer) and signf(raw_steer) != signf(_smoothed_kb_steer))
	)
	var steer_rate: float = profile.keyboard_steer_return_rate if is_returning else profile.keyboard_steer_rise_rate
	_smoothed_kb_steer = move_toward(_smoothed_kb_steer, clampf(raw_steer, -1.0, 1.0), steer_rate * dt)

	var throttle_rate: float = (
		profile.keyboard_pedal_rise_rate if raw_throttle > _smoothed_kb_throttle else profile.keyboard_pedal_return_rate
	)
	_smoothed_kb_throttle = move_toward(_smoothed_kb_throttle, clampf(raw_throttle, 0.0, 1.0), throttle_rate * dt)

	var brake_rate: float = (
		profile.keyboard_pedal_rise_rate if raw_brake > _smoothed_kb_brake else profile.keyboard_pedal_return_rate
	)
	_smoothed_kb_brake = move_toward(_smoothed_kb_brake, clampf(raw_brake, 0.0, 1.0), brake_rate * dt)

	return Vector3(_smoothed_kb_steer, _smoothed_kb_throttle, _smoothed_kb_brake)


func build_input_state(
	kb_raw: Dictionary,
	pad_raw: Dictionary,
	touch_raw: Dictionary,
	tilt_rad: float,
	speed_mps: float,
	delta: float,
	profile: InputProfile
) -> InputState:
	var out: InputState = InputState.new()

	var kb_smoothed: Vector3 = step_keyboard_smoothing(
		float(kb_raw.get("steer", 0.0)),
		float(kb_raw.get("throttle", 0.0)),
		float(kb_raw.get("brake", 0.0)),
		delta,
		profile
	)

	var pad_steer_dz: float = apply_axis_deadzone(float(pad_raw.get("steer", 0.0)), profile.steer_deadzone)
	var pad_steer: float = apply_steer_curve(pad_steer_dz, profile.steer_gamma)
	var pad_throttle: float = apply_axis_deadzone(float(pad_raw.get("throttle", 0.0)), profile.trigger_deadzone)
	var pad_brake: float = apply_axis_deadzone(float(pad_raw.get("brake", 0.0)), profile.trigger_deadzone)

	var touch_active: bool = bool(touch_raw.get("active", false))
	var touch_steer: float = clampf(float(touch_raw.get("steer", 0.0)), -1.0, 1.0)
	var touch_throttle: float = clampf(float(touch_raw.get("throttle", 0.0)), 0.0, 1.0)
	var touch_brake: float = clampf(float(touch_raw.get("brake", 0.0)), 0.0, 1.0)
	var touch_handbrake: float = clampf(float(touch_raw.get("handbrake", 0.0)), 0.0, 1.0)

	var chosen_steer: float = 0.0
	var chosen_throttle: float = 0.0
	var chosen_brake: float = 0.0

	if profile.active_scheme == InputProfile.ControlScheme.TILT_STEER:
		chosen_steer = apply_steer_curve(process_tilt_radians(tilt_rad, profile), profile.steer_gamma)
		chosen_throttle = maxf(touch_throttle, maxf(pad_throttle, kb_smoothed.y))
		chosen_brake = maxf(touch_brake, maxf(pad_brake, kb_smoothed.z))
	elif touch_active:
		chosen_steer = apply_steer_curve(touch_steer, profile.steer_gamma)
		chosen_throttle = touch_throttle
		chosen_brake = touch_brake
	elif absf(pad_steer) > 0.001 or pad_throttle > 0.001 or pad_brake > 0.001:
		chosen_steer = pad_steer
		chosen_throttle = pad_throttle
		chosen_brake = pad_brake
	else:
		chosen_steer = apply_steer_curve(kb_smoothed.x, profile.steer_gamma)
		chosen_throttle = kb_smoothed.y
		chosen_brake = kb_smoothed.z

	out.steer = apply_speed_sensitivity(chosen_steer, speed_mps, profile)
	out.throttle = clampf(chosen_throttle, 0.0, 1.0)
	out.brake = clampf(chosen_brake, 0.0, 1.0)
	out.handbrake = clampf(
		maxf(float(kb_raw.get("handbrake", 0.0)), maxf(float(pad_raw.get("handbrake", 0.0)), touch_handbrake)),
		0.0,
		1.0
	)
	out.clutch = clampf(
		maxf(float(kb_raw.get("clutch", 0.0)), float(pad_raw.get("clutch", 0.0))),
		0.0,
		1.0
	)
	out.nitrous = bool(kb_raw.get("nitrous", false)) or bool(pad_raw.get("nitrous", false)) or bool(touch_raw.get("nitrous", false))
	out.shift_up = bool(kb_raw.get("shift_up", false)) or bool(pad_raw.get("shift_up", false)) or bool(touch_raw.get("shift_up", false))
	out.shift_down = bool(kb_raw.get("shift_down", false)) or bool(pad_raw.get("shift_down", false)) or bool(touch_raw.get("shift_down", false))
	out.camera_cycle = bool(kb_raw.get("camera_cycle", false)) or bool(pad_raw.get("camera_cycle", false)) or bool(touch_raw.get("camera_cycle", false))
	out.reset_vehicle = bool(kb_raw.get("reset_vehicle", false)) or bool(pad_raw.get("reset_vehicle", false)) or bool(touch_raw.get("reset_vehicle", false))
	out.pause = bool(kb_raw.get("pause", false)) or bool(pad_raw.get("pause", false)) or bool(touch_raw.get("pause", false))

	return out
