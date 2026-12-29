extends RefCounted

## S2.3.3 — Nitrous (N2O), Drift/Assists, Jump Air-Pitch/Bump-Stop Sparks,
## Knockable Roadside Props & Car-to-Car Collision Physics Test.

var _tree: SceneTree


func set_scene_tree(tree: SceneTree) -> void:
	_tree = tree


func test_nitrous_charge_surge_cooldown_and_camera_fov_kick() -> String:
	var n2o: NitrousSystem = NitrousSystem.new()
	n2o.configure_level(2)
	n2o.reset(0.20)
	# Earn charge via drift, airtime, slipstream & near-miss
	var c0: float = n2o.charge
	n2o.step(false, 25.0, 0.35, false, 1.0) # drift
	var c_drift: float = n2o.charge
	n2o.step(false, 25.0, 0.0, true, 1.0) # airtime
	var c_air: float = n2o.charge
	n2o.is_slipstreaming = true
	n2o.step(false, 25.0, 0.0, false, 1.0) # slipstream
	var c_slip: float = n2o.charge
	n2o.award_near_miss()
	var c_miss: float = n2o.charge

	if not (c_drift > c0 and c_air > c_drift and c_slip > c_air and c_miss > c_slip):
		return "Nitrous charge failed to accumulate across drift/airtime/slipstream/near-miss"

	# Fire N2O -> torque surge > 1.35x and charge drains
	var mult_on: float = n2o.step(true, 30.0, 0.0, false, 0.5)
	if not n2o.is_active or mult_on < 1.35 or n2o.charge >= c_miss:
		return "Nitrous failed to fire torque surge (active=%s, mult=%.2f)" % [str(n2o.is_active), mult_on]

	# Verify camera FOV kick when nitrous_active == true vs false
	var cam_rig: RallyCameraRig = RallyCameraRig.new()
	_tree.root.add_child(cam_rig)
	var tel_off: VehicleTelemetry = VehicleTelemetry.new()
	tel_off.speed_mps = 35.0
	tel_off.nitrous_active = false
	for _i: int in range(30):
		cam_rig.update_camera(Transform3D.IDENTITY, tel_off, 0.05)
	var fov_off: float = cam_rig.camera.fov

	var tel_on: VehicleTelemetry = VehicleTelemetry.new()
	tel_on.speed_mps = 35.0
	tel_on.nitrous_active = true
	for _j: int in range(30):
		cam_rig.update_camera(Transform3D.IDENTITY, tel_on, 0.05)
	var fov_on: float = cam_rig.camera.fov
	cam_rig.queue_free()
	await _tree.physics_frame

	if fov_on < fov_off + 4.5:
		return "Expected >= +4.5 deg camera FOV kick during Nitrous (off=%.1f, on=%.1f)" % [fov_off, fov_on]

	# Deplete tank -> verify full depletion cooldown activates
	for _k: int in range(40):
		n2o.step(true, 30.0, 0.0, false, 0.25)
		if n2o.charge <= 0.001 and n2o.cooldown_s > 0.0:
			break
	if n2o.is_active or n2o.cooldown_s < 1.0:
		return "Expected thermal cooldown after full N2O depletion (cd=%.2f)" % n2o.cooldown_s
	return ""


func test_driving_assists_jump_sparks_and_knockable_props() -> String:
	var car: RallyVehicleBody = RallyVehicleBody.new()
	_tree.root.add_child(car)
	await _tree.physics_frame

	# 1. Verify toggleable driving assists (ABS/TCS/Stability/Counter-steer)
	car.configure_driving_assists(false, false, false, 0.0)
	if car.config.abs_enabled or car.config.traction_control_enabled or car.config.stability_control_enabled or car.config.countersteer_assist > 0.001:
		car.queue_free()
		return "Failed to disable all 4 driving assists"
	car.configure_driving_assists(true, true, true, 0.45)
	if not (car.config.abs_enabled and car.config.traction_control_enabled and car.config.stability_control_enabled and is_equal_approx(car.config.countersteer_assist, 0.45)):
		car.queue_free()
		return "Failed to enable all 4 driving assists"

	# 2. Verify air-pitch stabilization runs cleanly while airborne & bump-stop sparks trigger on hard touchdown
	car.global_position = Vector3(0.0, 6.0, 0.0)
	car.linear_velocity = Vector3(0.0, 0.0, -24.0)
	car.rotation = Vector3(0.35, 0.0, 0.0) # nose pitched up mid-jump
	var inp: InputState = InputState.new()
	for _a: int in range(20):
		car.step_vehicle_physics(inp, 1.0 / 60.0)
	var was_air: bool = car.telemetry.is_airborne

	# Simulate hard bump-stop touchdown
	car.wheels[0].grounded = true
	car.wheels[0].compression_m = car.config.suspension_travel_m * 0.96
	car._was_airborne = true
	car._airborne_time_s = 0.45
	# Step once with a flat floor collider under the car
	var floor_body: StaticBody3D = StaticBody3D.new()
	var floor_col: CollisionShape3D = CollisionShape3D.new()
	var floor_box: BoxShape3D = BoxShape3D.new()
	floor_box.size = Vector3(40.0, 1.0, 40.0)
	floor_col.shape = floor_box
	floor_col.position = Vector3(0.0, -0.5, 0.0)
	floor_body.add_child(floor_col)
	_tree.root.add_child(floor_body)
	car.global_position = Vector3(0.0, 0.42, 0.0)
	car.linear_velocity = Vector3(0.0, -4.5, -18.0)
	await _tree.physics_frame
	await _tree.physics_frame
	var spark_val: float = car.telemetry.bump_stop_spark_intensity

	# 3. Verify all 4 knockable roadside prop archetypes instantiate & respond to impact impulse
	var knocked_count: int = 0
	for k: StringName in KnockableProp.VALID_KINDS:
		var prop: KnockableProp = KnockableProp.create_prop(k, Vector3(5.0, 0.0, 0.0), 0.0)
		_tree.root.add_child(prop)
		prop.apply_knock_impulse(Vector3(0.0, 0.0, -18.0))
		if prop.is_knocked and not prop.sleeping:
			knocked_count += 1
		prop.queue_free()

	car.queue_free()
	floor_body.queue_free()
	await _tree.physics_frame

	if not was_air:
		return "Expected vehicle to report is_airborne during jump"
	if spark_val <= 0.0:
		return "Expected bump_stop_spark_intensity > 0 after hard jump landing (got %.3f)" % spark_val
	if knocked_count != 4:
		return "Expected all 4 knockable prop archetypes to knock cleanly (got %d/4)" % knocked_count
	return ""
