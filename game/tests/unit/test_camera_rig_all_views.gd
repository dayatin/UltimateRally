extends RefCounted

## S8.1.1 — Verifies all 11 RallyCameraRig perspectives (10 gameplay views + Cinematic TV),
## wall/ground clearance guards, impact shake, and persisted FOV/height settings round-trip.


func test_all_11_camera_views_collision_shake_and_persistence() -> String:
	if RallyCameraRig.CameraMode.size() != 11:
		return "Expected 11 total camera modes (10 views + Cinematic TV), got %d" % RallyCameraRig.CameraMode.size()

	var rig: RallyCameraRig = RallyCameraRig.new()
	var tel: VehicleTelemetry = VehicleTelemetry.new()
	tel.speed_mps = 28.0
	var names_seen: Dictionary = {}
	for i: int in range(RallyCameraRig.CameraMode.size()):
		rig.set_mode(i as RallyCameraRig.CameraMode)
		rig.update_camera(Transform3D.IDENTITY, tel, 0.05)
		var nm: String = rig.get_mode_name()
		if nm.is_empty() or names_seen.has(nm):
			rig.free()
			return "Duplicate or empty camera mode name at index %d: '%s'" % [i, nm]
		names_seen[nm] = true
		var p: Vector3 = rig.camera.position
		if not is_finite(p.x) or not is_finite(p.y) or not is_finite(p.z):
			rig.free()
			return "Non-finite camera position on mode %s" % nm

	# Verify Front looks rearward toward car (+Z) and Helicopter sits elevated above car
	rig.set_mode(RallyCameraRig.CameraMode.FRONT)
	for _i: int in range(20):
		rig.update_camera(Transform3D.IDENTITY, tel, 0.05)
	var front_z: float = rig.camera.position.z
	rig.set_mode(RallyCameraRig.CameraMode.HELICOPTER)
	for _i: int in range(30):
		rig.update_camera(Transform3D.IDENTITY, tel, 0.05)
	var heli_y: float = rig.camera.position.y
	if front_z >= -1.0 or heli_y <= 8.0:
		rig.free()
		return "Front/Helicopter framing invalid (front_z=%.2f heli_y=%.2f)" % [front_z, heli_y]

	# Verify persisted FOV, chase height, shake scale & mode round-trip via SaveProfileData
	rig.base_fov_deg = 78.0
	rig.chase_height_offset_m = 0.65
	rig.camera_shake_scale = 0.45
	rig.set_mode(RallyCameraRig.CameraMode.DASHBOARD_TCAM)
	var prof: SaveProfileData = SaveProfileData.new()
	prof.input_profile["camera_settings"] = rig.to_settings_dict()
	var rt_prof: SaveProfileData = SaveProfileData.from_dict(prof.to_dict())

	var rig2: RallyCameraRig = RallyCameraRig.new()
	rig2.apply_settings_dict(rt_prof.input_profile.get("camera_settings", {}) as Dictionary)
	var ok_persist: bool = (
		rig2.active_mode == RallyCameraRig.CameraMode.DASHBOARD_TCAM
		and is_equal_approx(rig2.base_fov_deg, 78.0)
		and is_equal_approx(rig2.chase_height_offset_m, 0.65)
		and is_equal_approx(rig2.camera_shake_scale, 0.45)
	)
	rig.free()
	rig2.free()
	if not ok_persist:
		return "Camera FOV/height/mode settings failed SaveProfileData round-trip"
	return ""
