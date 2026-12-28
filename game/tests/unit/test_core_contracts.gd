extends RefCounted


func test_input_state_clamping_and_reset() -> String:
	var state: InputState = InputState.new()
	state.steer = 2.5
	state.throttle = -0.3
	state.brake = 1.8
	state.handbrake = 0.6
	state.shift_up = true

	var clamped: InputState = state.clamped_copy()
	if not is_equal_approx(clamped.steer, 1.0):
		return "Expected clamped steer == 1.0, got %s" % str(clamped.steer)
	if not is_equal_approx(clamped.throttle, 0.0):
		return "Expected clamped throttle == 0.0, got %s" % str(clamped.throttle)
	if not is_equal_approx(clamped.brake, 1.0):
		return "Expected clamped brake == 1.0, got %s" % str(clamped.brake)
	if not clamped.shift_up:
		return "Expected shift_up preserved"

	state.reset()
	if state.steer != 0.0 or state.brake != 0.0 or state.shift_up:
		return "Expected reset() to zero all fields"
	return ""


func test_vehicle_telemetry_has_four_wheels() -> String:
	var telemetry: VehicleTelemetry = VehicleTelemetry.new()
	if telemetry.wheel_states.size() != 4:
		return "Expected 4 wheel states, got %d" % telemetry.wheel_states.size()
	for w: WheelTelemetry in telemetry.wheel_states:
		if w == null:
			return "WheelTelemetry element was null"
	return ""


func test_damage_state_overall_integrity() -> String:
	var dmg: DamageState = DamageState.new()
	if not is_equal_approx(dmg.overall_integrity(), 1.0):
		return "Expected fresh DamageState integrity == 1.0"
	dmg.engine = 0.0
	if dmg.overall_integrity() >= 1.0:
		return "Expected reduced integrity after engine damage"
	return ""


func test_world_origin_rebase_threshold() -> String:
	var controller: WorldOriginController = WorldOriginController.new()
	var emitted: Array[Vector3] = []
	controller.origin_shifted.connect(func(offset: Vector3) -> void: emitted.append(offset))

	var shift_small: Vector3 = controller.check_and_rebase(Vector3(100.0, 20.0, 100.0))
	if shift_small != Vector3.ZERO or not emitted.is_empty():
		controller.free()
		return "Should not rebase below 500m threshold"

	var shift_large: Vector3 = controller.check_and_rebase(Vector3(600.0, 42.0, 0.0))
	if not is_equal_approx(shift_large.x, -600.0) or not is_equal_approx(shift_large.y, 0.0):
		controller.free()
		return "Unexpected shift vector: %s" % str(shift_large)
	if emitted.size() != 1:
		controller.free()
		return "Expected 1 origin_shifted emission, got %d" % emitted.size()

	var reconstructed: Vector3 = controller.local_to_world(Vector3(10.0, 5.0, 0.0))
	var roundtrip_local: Vector3 = controller.world_to_local(reconstructed)
	var status: Dictionary = controller.get_status()
	controller.reset_origin()
	var after_reset: Dictionary = controller.get_status()
	controller.free()
	if not is_equal_approx(reconstructed.x, 610.0):
		return "Expected local_to_world x == 610.0, got %s" % str(reconstructed.x)
	if not roundtrip_local.is_equal_approx(Vector3(10.0, 5.0, 0.0)):
		return "world_to_local roundtrip mismatch: %s" % str(roundtrip_local)
	if int(status["rebase_count"]) != 1 or int(after_reset["rebase_count"]) != 0:
		return "rebase_count tracking/reset mismatch (%d -> %d)" % [int(status["rebase_count"]), int(after_reset["rebase_count"])]
	return ""


func test_project_settings_physics_and_landscape() -> String:
	var ticks: int = int(ProjectSettings.get_setting("physics/common/physics_ticks_per_second", 0))
	if ticks != 120:
		return "Expected 120Hz physics tick rate, got %d" % ticks
	var w: int = int(ProjectSettings.get_setting("display/window/size/viewport_width", 0))
	var h: int = int(ProjectSettings.get_setting("display/window/size/viewport_height", 0))
	if w <= h:
		return "Expected landscape-first viewport (width > height), got %dx%d" % [w, h]
	var orientation: int = int(ProjectSettings.get_setting("display/window/handheld/orientation", -1))
	if orientation != 0:
		return "Expected handheld orientation 0 (landscape), got %d" % orientation
	return ""
