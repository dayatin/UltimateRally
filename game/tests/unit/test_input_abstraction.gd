extends RefCounted


func test_deadzone_rescaling() -> String:
	if InputProcessor.apply_axis_deadzone(0.05, 0.1) != 0.0:
		return "Value inside deadzone must be 0.0"
	if InputProcessor.apply_axis_deadzone(-0.09, 0.1) != 0.0:
		return "Negative value inside deadzone must be 0.0"
	var mid: float = InputProcessor.apply_axis_deadzone(0.55, 0.1)
	if not is_equal_approx(mid, 0.5):
		return "Expected midpoint 0.5 after deadzone rescale, got %s" % str(mid)
	var neg: float = InputProcessor.apply_axis_deadzone(-1.0, 0.1)
	if not is_equal_approx(neg, -1.0):
		return "Expected -1.0 at negative full deflection, got %s" % str(neg)
	return ""


func test_steer_gamma_curve() -> String:
	var half: float = InputProcessor.apply_steer_curve(0.5, 2.0)
	if not is_equal_approx(half, 0.25):
		return "Expected 0.5^2 == 0.25, got %s" % str(half)
	var neg_half: float = InputProcessor.apply_steer_curve(-0.5, 2.0)
	if not is_equal_approx(neg_half, -0.25):
		return "Expected negative sign preservation (-0.25), got %s" % str(neg_half)
	return ""


func test_speed_sensitive_steering() -> String:
	var profile: InputProfile = InputProfile.new()
	profile.speed_sensitivity = 0.6
	profile.speed_sensitivity_ref_mps = 50.0
	var low_speed: float = InputProcessor.apply_speed_sensitivity(1.0, 0.0, profile)
	var high_speed: float = InputProcessor.apply_speed_sensitivity(1.0, 50.0, profile)
	if not is_equal_approx(low_speed, 1.0):
		return "Expected full steer authority at 0 m/s, got %s" % str(low_speed)
	if high_speed >= low_speed or high_speed <= 0.4:
		return "Expected moderated steer at 50 m/s, got %s" % str(high_speed)
	return ""


func test_keyboard_smoothing_and_fast_return() -> String:
	var profile: InputProfile = InputProfile.new()
	profile.keyboard_steer_rise_rate = 4.0
	profile.keyboard_steer_return_rate = 8.0
	var proc: InputProcessor = InputProcessor.new()

	var step1: Vector3 = proc.step_keyboard_smoothing(1.0, 1.0, 0.0, 0.1, profile)
	if not is_equal_approx(step1.x, 0.4):
		return "Expected steer ramp to 0.4 in 0.1s, got %s" % str(step1.x)

	var step2: Vector3 = proc.step_keyboard_smoothing(0.0, 0.0, 0.0, 0.05, profile)
	if not is_equal_approx(step2.x, 0.0):
		return "Expected fast return to 0.0 in 0.05s at rate 8.0, got %s" % str(step2.x)
	return ""


func test_touch_and_tilt_arbitration() -> String:
	var profile: InputProfile = InputProfile.new()
	profile.steer_gamma = 1.0
	profile.speed_sensitivity = 0.0
	var proc: InputProcessor = InputProcessor.new()

	var state_touch: InputState = proc.build_input_state(
		{"steer": -1.0, "throttle": 0.0},
		{},
		{"active": true, "steer": 0.75, "throttle": 0.9, "brake": 0.0, "handbrake": 0.5},
		0.0,
		0.0,
		0.016,
		profile
	)
	if not is_equal_approx(state_touch.steer, 0.75) or not is_equal_approx(state_touch.throttle, 0.9):
		return "Touch input should take priority when active"
	if not is_equal_approx(state_touch.handbrake, 0.5):
		return "Expected touch handbrake 0.5"

	profile.active_scheme = InputProfile.ControlScheme.TILT_STEER
	profile.tilt_deadzone_rad = 0.05
	profile.tilt_max_angle_rad = 0.55
	profile.invert_tilt = true
	var state_tilt: InputState = proc.build_input_state(
		{},
		{},
		{"active": false, "throttle": 1.0},
		0.30,
		0.0,
		0.016,
		profile
	)
	if not is_equal_approx(state_tilt.steer, -0.5):
		return "Expected inverted tilt steer -0.5, got %s" % str(state_tilt.steer)
	return ""


func test_profile_serialization_roundtrip() -> String:
	var orig: InputProfile = InputProfile.new()
	orig.steer_deadzone = 0.15
	orig.steer_gamma = 1.8
	orig.invert_tilt = true
	orig.key_bindings["handbrake"] = KEY_H

	var raw: Dictionary = orig.to_dict()
	raw["steer_deadzone"] = 9.0 # Should clamp safely on load
	var loaded: InputProfile = InputProfile.from_dict(raw)

	if not is_equal_approx(loaded.steer_deadzone, 0.4):
		return "Expected clamped deadzone 0.4, got %s" % str(loaded.steer_deadzone)
	if not is_equal_approx(loaded.steer_gamma, 1.8):
		return "Expected steer_gamma 1.8, got %s" % str(loaded.steer_gamma)
	if not loaded.invert_tilt:
		return "Expected invert_tilt true"
	if int(loaded.key_bindings["handbrake"]) != KEY_H:
		return "Expected remapped handbrake KEY_H"
	return ""


func test_runtime_key_remapping() -> String:
	var mgr: InputManager = InputManager.new()
	mgr.apply_profile_to_input_map(InputProfile.new())
	var ok: bool = mgr.remap_key(&"handbrake", KEY_B)
	var bad: bool = mgr.remap_key(&"nonexistent_action", KEY_Z)
	var found_b: bool = false
	for ev: InputEvent in InputMap.action_get_events(&"handbrake"):
		if ev is InputEventKey and (ev as InputEventKey).keycode == KEY_B:
			found_b = true
	mgr.free()
	if not ok or bad:
		return "remap_key return values incorrect (ok=%s, bad=%s)" % [str(ok), str(bad)]
	if not found_b:
		return "KEY_B not found in InputMap after remap_key"
	return ""
