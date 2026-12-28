extends RefCounted


func test_camera_modes_cycle_and_fov_scaling() -> String:
	var rig: RallyCameraRig = RallyCameraRig.new()
	var seen_modes: Array[int] = []
	for _i: int in range(6):
		seen_modes.append(int(rig.active_mode))
		rig.cycle_mode()

	var tel_slow: VehicleTelemetry = VehicleTelemetry.new()
	tel_slow.speed_mps = 0.0
	rig.set_mode(RallyCameraRig.CameraMode.CHASE_NEAR)
	for _i: int in range(25):
		rig.update_camera(Transform3D.IDENTITY, tel_slow, 0.05)
	var fov_slow: float = rig.camera.fov

	var tel_fast: VehicleTelemetry = VehicleTelemetry.new()
	tel_fast.speed_mps = 48.0
	for _i: int in range(25):
		rig.update_camera(Transform3D.IDENTITY, tel_fast, 0.05)
	var fov_fast: float = rig.camera.fov
	rig.free()

	if seen_modes.size() != 6:
		return "Expected 6 camera modes"
	if fov_fast <= fov_slow + 8.0:
		return "Expected dynamic speed FOV increase (slow=%.1f -> fast=%.1f)" % [fov_slow, fov_fast]
	return ""


func test_camera_shake_and_origin_shift() -> String:
	var rig: RallyCameraRig = RallyCameraRig.new()
	rig.camera_shake_scale = 1.0
	rig.add_impact_trauma(12000.0)
	var trauma_peak: float = rig.shake_trauma
	rig.update_camera(Transform3D.IDENTITY, VehicleTelemetry.new(), 0.2)
	var trauma_decayed: float = rig.shake_trauma

	var before_x: float = rig.camera.position.x
	rig._on_origin_shifted(Vector3(-500.0, 0.0, 0.0))
	var after_x: float = rig.camera.position.x
	rig.free()

	if trauma_peak <= 0.4 or trauma_decayed >= trauma_peak:
		return "Camera trauma shake did not spike and decay cleanly (%.2f -> %.2f)" % [trauma_peak, trauma_decayed]
	if not is_equal_approx(after_x, before_x - 500.0):
		return "Camera rig did not shift cleanly on floating-origin rebase"
	return ""


func test_chase_camera_pullback_and_drift_lookahead() -> String:
	var rig: RallyCameraRig = RallyCameraRig.new()
	rig.set_mode(RallyCameraRig.CameraMode.CHASE_NEAR)
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 0.0
	for _i: int in range(30):
		rig.update_camera(Transform3D.IDENTITY, tel, 0.05)
	var z_slow: float = rig.camera.position.z

	tel.speed_mps = 46.0
	tel.slip_angle_rad = 0.45
	for _i: int in range(30):
		rig.update_camera(Transform3D.IDENTITY, tel, 0.05)
	var z_fast: float = rig.camera.position.z
	var look_x: float = rig._smoothed_look_target.x
	rig.free()

	if z_fast <= z_slow + 0.5:
		return "Expected speed-sensitive chase pullback (slow_z=%.2f -> fast_z=%.2f)" % [z_slow, z_fast]
	if look_x <= 0.4:
		return "Expected drift apex look-ahead +X when sliding right (look_x=%.2f)" % look_x
	return ""


func test_cockpit_hood_bumper_framing_and_bank_tilt() -> String:
	var rig: RallyCameraRig = RallyCameraRig.new()
	var banked_xf: Transform3D = Transform3D(Basis().rotated(Vector3.FORWARD, 0.25), Vector3.ZERO)
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 20.0
	tel.slip_angle_rad = 0.25

	rig.set_mode(RallyCameraRig.CameraMode.COCKPIT)
	rig.update_camera(banked_xf, tel, 0.05)
	var cock_pos: Vector3 = rig.camera.position
	var cock_up_x: float = rig.camera.transform.basis.y.x

	rig.set_mode(RallyCameraRig.CameraMode.HOOD)
	rig.update_camera(banked_xf, tel, 0.05)
	var hood_z: float = rig.camera.position.z

	rig.set_mode(RallyCameraRig.CameraMode.BUMPER)
	rig.update_camera(banked_xf, tel, 0.05)
	var bumper_z: float = rig.camera.position.z
	rig.free()

	if bumper_z >= hood_z or hood_z >= cock_pos.z:
		return "Mounted camera order invalid (bumper=%.2f, hood=%.2f, cockpit=%.2f)" % [bumper_z, hood_z, cock_pos.z]
	if absf(cock_up_x) < 0.05:
		return "Expected cockpit camera to partially roll with banked chassis (up_x=%.3f)" % cock_up_x
	return ""


func test_wide_chase_and_cinematic_drone_motion() -> String:
	var rig: RallyCameraRig = RallyCameraRig.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 25.0

	rig.set_mode(RallyCameraRig.CameraMode.CHASE_NEAR)
	for _i: int in range(30):
		rig.update_camera(Transform3D.IDENTITY, tel, 0.05)
	var fov_near: float = rig.camera.fov

	rig.set_mode(RallyCameraRig.CameraMode.CHASE_FAR)
	for _i: int in range(30):
		rig.update_camera(Transform3D.IDENTITY, tel, 0.05)
	var fov_far: float = rig.camera.fov

	rig.set_mode(RallyCameraRig.CameraMode.CINEMATIC_DRONE)
	rig.update_camera(Transform3D.IDENTITY, tel, 0.1)
	var p0: Vector3 = rig.camera.position
	for _i: int in range(30):
		rig.update_camera(Transform3D.IDENTITY, tel, 0.1)
	var p1: Vector3 = rig.camera.position
	rig.free()

	if fov_far <= fov_near + 1.5:
		return "Expected wider FOV in CHASE_FAR (near=%.1f, far=%.1f)" % [fov_near, fov_far]
	if p0.distance_to(p1) < 2.0:
		return "Expected cinematic drone camera to orbit dynamically (delta=%.2fm)" % p0.distance_to(p1)
	return ""


func test_framerate_independent_camera_smoothing() -> String:
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 20.0
	var target_xf: Transform3D = Transform3D(Basis.IDENTITY, Vector3(12.0, 3.0, -40.0))

	# Compare 30 FPS (15 steps * 1/30) vs 120 FPS (60 steps * 1/120) over identical 0.5s
	var rig30: RallyCameraRig = RallyCameraRig.new()
	rig30.set_mode(RallyCameraRig.CameraMode.CHASE_NEAR)
	for _i: int in range(15):
		rig30.update_camera(target_xf, tel, 1.0 / 30.0)
	var pos30: Vector3 = rig30.camera.position

	var rig120: RallyCameraRig = RallyCameraRig.new()
	rig120.set_mode(RallyCameraRig.CameraMode.CHASE_NEAR)
	for _i: int in range(60):
		rig120.update_camera(target_xf, tel, 1.0 / 120.0)
	var pos120: Vector3 = rig120.camera.position
	rig30.free()
	rig120.free()

	if pos30.distance_to(pos120) > 0.08:
		return "Exponential smoothing diverged between 30 FPS and 120 FPS (delta=%.4fm)" % pos30.distance_to(pos120)
	return ""


func test_camera_terrain_clearance_guard() -> String:
	var below: Vector3 = RallyCameraRig.enforce_min_ground_clearance(Vector3(4.0, 1.2, -10.0), 2.0, 0.85)
	var above: Vector3 = RallyCameraRig.enforce_min_ground_clearance(Vector3(4.0, 5.0, -10.0), 2.0, 0.85)
	if not is_equal_approx(below.y, 2.85):
		return "Expected underground camera lifted to ground+0.85m (got %.2f)" % below.y
	if not is_equal_approx(above.y, 5.0):
		return "Expected clear camera height unchanged (got %.2f)" % above.y
	return ""


func test_boost_fov_punch_and_speed_chatter() -> String:
	var rig: RallyCameraRig = RallyCameraRig.new()
	rig.set_mode(RallyCameraRig.CameraMode.CHASE_NEAR)
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 40.0
	tel.boost_bar = 0.0
	for _i: int in range(30):
		rig.update_camera(Transform3D.IDENTITY, tel, 0.05)
	var fov_no_boost: float = rig.camera.fov

	tel.boost_bar = 1.6
	for _i: int in range(30):
		rig.update_camera(Transform3D.IDENTITY, tel, 0.05)
	var fov_boost: float = rig.camera.fov
	rig.free()

	if fov_boost <= fov_no_boost + 1.0:
		return "Expected turbo boost FOV punch (no_boost=%.2f, boost=%.2f)" % [fov_no_boost, fov_boost]
	return ""


func test_camera_all_modes_soak_and_budget() -> String:
	var rig: RallyCameraRig = RallyCameraRig.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	var t0_us: int = Time.get_ticks_usec()
	for frame: int in range(600):
		var mode_idx: int = (frame / 100) % 6
		rig.set_mode(mode_idx as RallyCameraRig.CameraMode)
		var t: float = float(frame) * (1.0 / 60.0)
		tel.speed_mps = 24.0 + sin(t * 1.7) * 20.0
		tel.slip_angle_rad = sin(t * 2.5) * 0.45
		tel.boost_bar = 1.4 if (frame % 120) < 60 else 0.2
		var xf: Transform3D = Transform3D(Basis().rotated(Vector3.UP, sin(t) * 0.4), Vector3(sin(t) * 6.0, 0.5, -t * 22.0))
		rig.update_camera(xf, tel, 1.0 / 60.0)
	var mean_us: float = float(Time.get_ticks_usec() - t0_us) / 600.0
	var fov: float = rig.camera.fov
	var pos_ok: bool = is_finite(rig.camera.position.x) and is_finite(rig.camera.position.y) and is_finite(rig.camera.position.z)
	rig.free()

	if not pos_ok or fov < 50.0 or fov > 95.0:
		return "Camera soak produced invalid transform/FOV (ok=%s, fov=%.1f)" % [str(pos_ok), fov]
	if mean_us > 250.0:
		return "Camera update exceeded 250 us/frame budget (mean=%.1f us)" % mean_us
	return ""
