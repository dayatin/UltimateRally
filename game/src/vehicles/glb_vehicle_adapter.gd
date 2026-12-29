class_name GlbVehicleAdapter
extends Node3D

## Plug-in adapter binding an external CC0/commercial .glb vehicle scene to
## Ultimate Rally's existing VehicleTelemetry / RallyVehicleBody physics without
## altering drivetrain, turbo, TC, or suspension calculations.

const WHEEL_PATTERNS: Dictionary = {
	0: ["wheel_fl", "front_left", "frontleft", "fl_wheel", "wheelfl"],
	1: ["wheel_fr", "front_right", "frontright", "fr_wheel", "wheelfr"],
	2: ["wheel_rl", "rear_left", "rearleft", "back_left", "backleft", "rl_wheel", "wheelrl"],
	3: ["wheel_rr", "rear_right", "rearright", "back_right", "backright", "rr_wheel", "wheelrr"],
}

var glb_path: String = ""
var _model_root: Node3D = null
var _body_pivot: Node3D = null
var _wheel_nodes: Array[Node3D] = [null, null, null, null]
var _wheel_rest_y: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _wheel_spin_rad: PackedFloat32Array = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
var _is_loaded: bool = false


func load_glb_vehicle(res_path: String, scale_factor: float = 1.0, yaw_offset_deg: float = 0.0) -> bool:
	clear_model()
	glb_path = res_path
	if res_path.is_empty() or not ResourceLoader.exists(res_path):
		return false

	var packed: PackedScene = load(res_path) as PackedScene
	if packed == null:
		return false

	_body_pivot = Node3D.new()
	_body_pivot.name = "BodyPivot"
	add_child(_body_pivot)

	var inst: Node = packed.instantiate()
	var root3d: Node3D = inst as Node3D
	if root3d == null:
		inst.queue_free()
		return false

	_model_root = root3d
	_model_root.name = "ExternalGlbModel"
	_model_root.scale = Vector3.ONE * maxf(scale_factor, 0.05)
	_model_root.rotation_degrees = Vector3(0.0, yaw_offset_deg, 0.0)
	_body_pivot.add_child(_model_root)

	_discover_wheels(_model_root)
	_is_loaded = true
	return true


func is_loaded() -> bool:
	return _is_loaded


func get_bound_wheel_count() -> int:
	var count: int = 0
	for w: Node3D in _wheel_nodes:
		if w != null:
			count += 1
	return count


func clear_model() -> void:
	if _body_pivot != null and is_instance_valid(_body_pivot):
		_body_pivot.queue_free()
	_body_pivot = null
	_model_root = null
	_wheel_nodes = [null, null, null, null]
	_wheel_rest_y = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	_wheel_spin_rad = PackedFloat32Array([0.0, 0.0, 0.0, 0.0])
	_is_loaded = false


func update_from_telemetry(telemetry: VehicleTelemetry, config: VehicleConfig, delta: float) -> void:
	if not _is_loaded or telemetry == null or _body_pivot == null:
		return

	var travel_m: float = config.suspension_travel_m if config != null else 0.24
	var fl_comp: float = telemetry.wheel_states[0].compression if telemetry.wheel_states.size() >= 4 else 0.0
	var fr_comp: float = telemetry.wheel_states[1].compression if telemetry.wheel_states.size() >= 4 else 0.0
	var rl_comp: float = telemetry.wheel_states[2].compression if telemetry.wheel_states.size() >= 4 else 0.0
	var rr_comp: float = telemetry.wheel_states[3].compression if telemetry.wheel_states.size() >= 4 else 0.0

	# Drive chassis roll, pitch & vertical heave bounce from actual suspension compression differentials
	var avg_comp: float = (fl_comp + fr_comp + rl_comp + rr_comp) * 0.25
	var heave_m: float = clampf((avg_comp - 0.55) * travel_m * 0.35, -0.08, 0.08)
	var roll_rad: float = clampf(((fl_comp + rl_comp) - (fr_comp + rr_comp)) * 0.055, -0.09, 0.09)
	var pitch_rad: float = clampf(((rl_comp + rr_comp) - (fl_comp + fr_comp)) * 0.045, -0.07, 0.07)
	var blend: float = clampf(delta * 14.0, 0.0, 1.0)
	_body_pivot.position.y = lerpf(_body_pivot.position.y, heave_m, blend)
	_body_pivot.rotation.z = lerpf(_body_pivot.rotation.z, roll_rad, blend)
	_body_pivot.rotation.x = lerpf(_body_pivot.rotation.x, pitch_rad, blend)

	for i: int in range(mini(4, telemetry.wheel_states.size())):
		var wn: Node3D = _wheel_nodes[i]
		if wn == null:
			continue
		var wt: WheelTelemetry = telemetry.wheel_states[i]
		_wheel_spin_rad[i] = fmod(_wheel_spin_rad[i] + wt.angular_vel_rad_s * delta, TAU)
		wn.position.y = _wheel_rest_y[i] + wt.compression * travel_m * 0.72
		wn.rotation = Vector3(-_wheel_spin_rad[i], wt.steer_angle_rad, 0.0)


func _discover_wheels(node: Node) -> void:
	for child: Node in node.get_children():
		var c3d: Node3D = child as Node3D
		if c3d != null:
			var lname: String = c3d.name.to_lower().replace("-", "_").replace(" ", "_")
			for idx: int in range(4):
				if _wheel_nodes[idx] != null:
					continue
				var patterns: Array = WHEEL_PATTERNS[idx] as Array
				for pat: String in patterns:
					if lname.contains(pat):
						_wheel_nodes[idx] = c3d
						_wheel_rest_y[idx] = c3d.position.y
						break
		_discover_wheels(child)
