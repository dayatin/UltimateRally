extends RefCounted

## S2.1.2 — Non-Rideable Guardrail Deflection Barrier Unit & Physics Test (EC-15 / QG-15).

var _tree: SceneTree


func set_scene_tree(tree: SceneTree) -> void:
	_tree = tree


func test_guardrail_ribbon_collider_properties_and_non_rideable_deflection() -> String:
	var pdata: PropScatterData = PropScatterData.new()
	# Build a 32 m continuous guardrail run offset +6.5 m to the right of X=0 along -Z
	for i: int in range(11):
		var z_pos: float = -float(i) * 3.2
		var xf: Transform3D = Transform3D(Basis.IDENTITY, Vector3(6.5, 0.0, z_pos))
		pdata.guardrail_transforms.append(xf)

	var barrier: StaticBody3D = pdata.build_guardrail_collider_body()
	if barrier == null:
		return "GuardrailBarrierBody was not generated for continuous guardrail run"
	if not bool(barrier.get_meta(&"is_guardrail_barrier", false)):
		barrier.free()
		return "GuardrailBarrierBody missing is_guardrail_barrier metadata"
	var h_m: float = float(barrier.get_meta(&"barrier_height_m", 0.0))
	if h_m < 1.1 or h_m > 1.4:
		barrier.free()
		return "Guardrail barrier height out of 1.1-1.4m spec: %.2fm" % h_m
	if barrier.physics_material_override == null or not is_equal_approx(barrier.physics_material_override.friction, 0.08):
		barrier.free()
		return "Guardrail barrier friction must be 0.08 for smooth deflection"

	# Attach to live PhysicsServer3D world and verify bumper-height & hood-height rays hit
	# while center roadbed stays 100% clear
	var holder: Node3D = Node3D.new()
	_tree.root.add_child(holder)
	holder.add_child(barrier)
	await _tree.physics_frame
	await _tree.physics_frame

	var space: PhysicsDirectSpaceState3D = holder.get_world_3d().direct_space_state
	# Bumper height (+0.55 m) & upper rail height (+1.10 m) lateral rays must be blocked
	var q_bumper: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		Vector3(0.0, 0.55, -12.0), Vector3(10.0, 0.55, -12.0)
	)
	var hit_bumper: Dictionary = space.intersect_ray(q_bumper)

	var q_high: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		Vector3(0.0, 1.10, -16.0), Vector3(10.0, 1.10, -16.0)
	)
	var hit_high: Dictionary = space.intersect_ray(q_high)

	# Center racing lane ray along -Z must remain completely unobstructed
	var q_lane: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		Vector3(0.0, 0.60, 0.0), Vector3(0.0, 0.60, -32.0)
	)
	var hit_lane: Dictionary = space.intersect_ray(q_lane)

	holder.queue_free()
	await _tree.physics_frame

	if hit_bumper.is_empty():
		return "Guardrail ribbon failed to block bumper-height (+0.55m) impact ray"
	if hit_high.is_empty():
		return "Guardrail ribbon failed to block upper-chassis (+1.10m) ride-over ray"
	if not hit_lane.is_empty():
		return "Guardrail ribbon obstructed center racing lane"
	return ""
