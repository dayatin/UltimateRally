class_name RallyCameraRig
extends Node3D

signal camera_mode_changed(mode: CameraMode)

enum CameraMode {
	CHASE_NEAR,
	CHASE_FAR,
	HOOD,
	BUMPER,
	COCKPIT,
	CINEMATIC_DRONE,
	DASHBOARD_TCAM,
	FRONT,
	REAR_LOOKBACK,
	SIDE_ORBIT,
	HELICOPTER,
}

@export var active_mode: CameraMode = CameraMode.CHASE_NEAR
@export_range(0.0, 1.0, 0.05) var camera_shake_scale: float = 1.0
@export var base_fov_deg: float = 68.0
@export var max_speed_fov_bonus_deg: float = 18.0
@export_range(-0.6, 1.2, 0.05) var chase_height_offset_m: float = 0.0

const SPEED_BLUR_SHADER_PATH: String = "res://src/rendering/shaders/speed_motion_blur.gdshader"

var camera: Camera3D
var shake_trauma: float = 0.0
var speed_blur_strength: float = 0.0
var _blur_layer: CanvasLayer
var _blur_rect: ColorRect
var _blur_mat: ShaderMaterial

var _smoothed_cam_pos: Vector3 = Vector3(0.0, 2.4, 5.5)
var _smoothed_look_target: Vector3 = Vector3(0.0, 0.75, -4.5)
var _drone_angle_rad: float = 0.0
var _shake_time: float = 0.0
var _collision_dist_scale: float = 1.0


func _init() -> void:
	camera = Camera3D.new()
	camera.name = "RallyCamera3D"
	camera.fov = base_fov_deg
	camera.near = 0.08
	camera.far = 4200.0
	add_child(camera)

	if ResourceLoader.exists(SPEED_BLUR_SHADER_PATH):
		_blur_layer = CanvasLayer.new()
		_blur_layer.name = "SpeedBlurLayer"
		_blur_layer.layer = 1
		_blur_rect = ColorRect.new()
		_blur_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		_blur_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_blur_mat = ShaderMaterial.new()
		_blur_mat.shader = load(SPEED_BLUR_SHADER_PATH) as Shader
		_blur_mat.set_shader_parameter("blur_strength", 0.0)
		_blur_rect.material = _blur_mat
		_blur_rect.visible = false
		_blur_layer.add_child(_blur_rect)
		add_child(_blur_layer)


func _ready() -> void:
	if WorldOrigin != null and not WorldOrigin.origin_shifted.is_connected(_on_origin_shifted):
		WorldOrigin.origin_shifted.connect(_on_origin_shifted)


func _exit_tree() -> void:
	if WorldOrigin != null and WorldOrigin.origin_shifted.is_connected(_on_origin_shifted):
		WorldOrigin.origin_shifted.disconnect(_on_origin_shifted)


func _on_origin_shifted(offset: Vector3) -> void:
	_smoothed_cam_pos += offset
	_smoothed_look_target += offset
	camera.position += offset


## Instantly snaps smoothed camera state behind vehicle_xf (used after teleports/resets/audit jumps).
func snap_to_target(vehicle_xf: Transform3D) -> void:
	_collision_dist_scale = 1.0
	var target_pos: Vector3 = vehicle_xf.origin + vehicle_xf.basis.z * 5.05 + Vector3(0.0, 1.88 + chase_height_offset_m, 0.0)
	var look_target: Vector3 = vehicle_xf.origin - vehicle_xf.basis.z * 5.8 + Vector3(0.0, 0.82, 0.0)
	if active_mode == CameraMode.CHASE_FAR:
		target_pos = vehicle_xf.origin + vehicle_xf.basis.z * 7.2 + Vector3(0.0, 2.65 + chase_height_offset_m, 0.0)
		look_target = vehicle_xf.origin - vehicle_xf.basis.z * 6.2 + Vector3(0.0, 0.90, 0.0)
	_smoothed_cam_pos = target_pos
	_smoothed_look_target = look_target
	var view_dir: Vector3 = look_target - target_pos
	if view_dir.length_squared() > 1e-4:
		camera.transform = Transform3D(Basis.looking_at(view_dir.normalized(), Vector3.UP), target_pos)
	else:
		camera.position = target_pos


func cycle_mode() -> CameraMode:
	var next_idx: int = (int(active_mode) + 1) % CameraMode.size()
	set_mode(next_idx as CameraMode)
	return active_mode


func get_mode_name() -> String:
	match active_mode:
		CameraMode.CHASE_NEAR:
			return "CHASE NEAR"
		CameraMode.CHASE_FAR:
			return "CHASE FAR"
		CameraMode.HOOD:
			return "HOOD"
		CameraMode.BUMPER:
			return "BUMPER"
		CameraMode.COCKPIT:
			return "COCKPIT"
		CameraMode.CINEMATIC_DRONE:
			return "CINEMATIC TV"
		CameraMode.DASHBOARD_TCAM:
			return "DASH / T-CAM"
		CameraMode.FRONT:
			return "FRONT"
		CameraMode.REAR_LOOKBACK:
			return "REAR"
		CameraMode.SIDE_ORBIT:
			return "SIDE ORBIT"
		CameraMode.HELICOPTER:
			return "HELICOPTER"
		_:
			return "CHASE"


## S8.1.1 — Persistable camera FOV, chase height, shake scale, and preferred view.
func to_settings_dict() -> Dictionary:
	return {
		"active_mode": int(active_mode),
		"base_fov_deg": clampf(base_fov_deg, 50.0, 92.0),
		"chase_height_offset_m": clampf(chase_height_offset_m, -0.6, 1.2),
		"camera_shake_scale": clampf(camera_shake_scale, 0.0, 1.0),
	}


func apply_settings_dict(data: Dictionary) -> void:
	if data.has("active_mode"):
		var mi: int = clampi(int(data["active_mode"]), 0, CameraMode.size() - 1)
		set_mode(mi as CameraMode)
	if data.has("base_fov_deg"):
		base_fov_deg = clampf(float(data["base_fov_deg"]), 50.0, 92.0)
	if data.has("chase_height_offset_m"):
		chase_height_offset_m = clampf(float(data["chase_height_offset_m"]), -0.6, 1.2)
	if data.has("camera_shake_scale"):
		camera_shake_scale = clampf(float(data["camera_shake_scale"]), 0.0, 1.0)


func set_mode(new_mode: CameraMode) -> void:
	active_mode = new_mode
	camera_mode_changed.emit(active_mode)


func add_impact_trauma(impulse_ns: float) -> void:
	if impulse_ns < 1400.0 or camera_shake_scale <= 0.0:
		return
	var add_t: float = clampf((impulse_ns - 1400.0) / 14000.0, 0.05, 0.95)
	shake_trauma = clampf(shake_trauma + add_t, 0.0, 1.0)


func update_camera(
	vehicle_xf: Transform3D,
	telemetry: VehicleTelemetry,
	delta: float
) -> void:
	var dt: float = maxf(delta, 0.001)
	_shake_time += dt

	if telemetry != null and telemetry.impact_impulse > 1400.0:
		add_impact_trauma(telemetry.impact_impulse)
	shake_trauma = maxf(shake_trauma - dt * 1.8, 0.0)

	var speed: float = telemetry.speed_mps if telemetry != null else 0.0
	var slip: float = telemetry.slip_angle_rad if telemetry != null else 0.0

	# Speed-scaled dynamic FOV + turbo boost punch across 0..280+ km/h
	var speed_t: float = clampf(speed / 68.0, 0.0, 1.0)
	var boost_bar: float = telemetry.boost_bar if telemetry != null else 0.0
	var boost_fov_bonus: float = clampf((boost_bar - 0.5) / 1.1, 0.0, 1.0) * 3.0 * speed_t
	var n2o_fov_kick: float = 7.5 if (telemetry != null and telemetry.nitrous_active) else 0.0
	var target_fov: float = base_fov_deg + max_speed_fov_bonus_deg * speed_t + boost_fov_bonus + n2o_fov_kick
	if active_mode == CameraMode.COCKPIT:
		target_fov -= 4.0
	elif active_mode == CameraMode.CHASE_FAR:
		target_fov += 4.0
	elif active_mode == CameraMode.CINEMATIC_DRONE:
		target_fov -= 6.0
	var fov_alpha: float = 1.0 - exp(-6.0 * dt)
	camera.fov = lerpf(camera.fov, target_fov, fov_alpha)

	# Cross-platform peripheral radial speed blur ramping smoothly across ~80..225 km/h
	var target_blur: float = clampf((speed - 22.0) / 40.0, 0.0, 1.0)
	if active_mode == CameraMode.CINEMATIC_DRONE:
		target_blur *= 0.35
	speed_blur_strength = lerpf(speed_blur_strength, target_blur, 1.0 - exp(-8.0 * dt))
	if _blur_mat != null and _blur_rect != null:
		_blur_rect.visible = speed_blur_strength > 0.02
		if _blur_rect.visible:
			_blur_mat.set_shader_parameter("blur_strength", speed_blur_strength)

	var target_pos: Vector3
	var look_target: Vector3
	var smooth_rate: float = 10.0

	match active_mode:
		CameraMode.CHASE_NEAR:
			var drift_pan: Vector3 = vehicle_xf.basis.x * clampf(slip * 1.45, -1.25, 1.25)
			var look_ahead: Vector3 = vehicle_xf.basis.x * clampf(slip * 2.35, -2.1, 2.1)
			var speed_pull: float = speed_t * 0.85
			target_pos = vehicle_xf.origin + vehicle_xf.basis.z * (5.05 + speed_pull) + Vector3(0.0, 1.88 + chase_height_offset_m + speed_t * 0.22, 0.0) - drift_pan
			look_target = vehicle_xf.origin - vehicle_xf.basis.z * (5.8 + speed_t * 2.6) + Vector3(0.0, 0.82, 0.0) + look_ahead
			if telemetry != null and telemetry.is_airborne:
				smooth_rate = 5.5
		CameraMode.CHASE_FAR:
			var drift_pan: Vector3 = vehicle_xf.basis.x * clampf(slip * 1.85, -1.65, 1.65)
			var look_ahead: Vector3 = vehicle_xf.basis.x * clampf(slip * 2.75, -2.5, 2.5)
			var speed_pull: float = speed_t * 1.15
			target_pos = vehicle_xf.origin + vehicle_xf.basis.z * (7.2 + speed_pull) + Vector3(0.0, 2.65 + chase_height_offset_m + speed_t * 0.30, 0.0) - drift_pan
			look_target = vehicle_xf.origin - vehicle_xf.basis.z * (6.2 + speed_t * 3.0) + Vector3(0.0, 0.90, 0.0) + look_ahead
			smooth_rate = 5.5 if (telemetry != null and telemetry.is_airborne) else 8.0
		CameraMode.HOOD:
			target_pos = vehicle_xf * Vector3(0.0, 0.96, -0.78)
			look_target = vehicle_xf * Vector3(0.0, 0.86, -20.0)
			smooth_rate = 60.0
		CameraMode.BUMPER:
			target_pos = vehicle_xf * Vector3(0.0, 0.52, -2.20)
			look_target = vehicle_xf * Vector3(0.0, 0.48, -24.0)
			smooth_rate = 60.0
		CameraMode.COCKPIT:
			var eye_look_x: float = clampf(slip * 2.2, -1.6, 1.6)
			var g_setback_z: float = clampf(boost_bar * 0.025, 0.0, 0.04)
			target_pos = vehicle_xf * Vector3(-0.34, 0.88, -0.02 + g_setback_z)
			look_target = vehicle_xf * Vector3(-0.34 + eye_look_x, 0.80, -18.0)
			smooth_rate = 60.0
		CameraMode.DASHBOARD_TCAM:
			target_pos = vehicle_xf * Vector3(0.0, 1.38 + chase_height_offset_m * 0.25, 0.12)
			look_target = vehicle_xf * Vector3(0.0, 0.95, -20.0)
			smooth_rate = 60.0
		CameraMode.FRONT:
			target_pos = vehicle_xf * Vector3(0.0, 1.15 + chase_height_offset_m * 0.4, -4.8)
			look_target = vehicle_xf * Vector3(0.0, 0.72, 1.2)
			smooth_rate = 18.0
		CameraMode.REAR_LOOKBACK:
			target_pos = vehicle_xf * Vector3(0.0, 1.42 + chase_height_offset_m * 0.4, 1.25)
			look_target = vehicle_xf * Vector3(0.0, 0.88, 22.0)
			smooth_rate = 24.0
		CameraMode.SIDE_ORBIT:
			_drone_angle_rad = fposmod(_drone_angle_rad + dt * 0.55, TAU)
			var side_r: float = 5.6 + speed_t * 0.8
			var side_h: float = 1.45 + chase_height_offset_m + sin(_drone_angle_rad) * 0.35
			target_pos = vehicle_xf.origin + vehicle_xf.basis.x * (cos(_drone_angle_rad) * side_r) + vehicle_xf.basis.z * (sin(_drone_angle_rad) * side_r * 0.45) + Vector3(0.0, side_h, 0.0)
			look_target = vehicle_xf.origin + Vector3(0.0, 0.62, 0.0)
			smooth_rate = 8.0
		CameraMode.HELICOPTER:
			target_pos = vehicle_xf.origin + vehicle_xf.basis.z * (12.5 + speed_t * 3.0) + vehicle_xf.basis.x * 5.2 + Vector3(0.0, 14.5 + chase_height_offset_m * 1.5, 0.0)
			look_target = vehicle_xf.origin - vehicle_xf.basis.z * (8.0 + speed_t * 4.0) + Vector3(0.0, 0.4, 0.0)
			smooth_rate = 4.2
		CameraMode.CINEMATIC_DRONE:
			_drone_angle_rad = fposmod(_drone_angle_rad + dt * 0.35, TAU)
			var orbit_r: float = 10.5 + speed_t * 2.8 + cos(_drone_angle_rad) * 1.4
			var orbit_h: float = 5.8 + speed_t * 0.8 + sin(_drone_angle_rad * 2.0) * 1.1
			var orbit: Vector3 = Vector3(sin(_drone_angle_rad) * orbit_r, orbit_h, cos(_drone_angle_rad) * orbit_r)
			target_pos = vehicle_xf.origin + orbit
			look_target = vehicle_xf.origin - vehicle_xf.basis.z * (2.4 + speed_t * 3.0) + Vector3(0.0, 0.65, 0.0)
			smooth_rate = 4.5

	if smooth_rate >= 50.0:
		_smoothed_cam_pos = target_pos
		_smoothed_look_target = look_target
	else:
		# Frame-rate-independent exponential smoothing with gentler vertical damping over gravel ruts
		var alpha_xz: float = 1.0 - exp(-smooth_rate * dt)
		var alpha_y: float = 1.0 - exp(-(smooth_rate * 0.65) * dt)
		var alpha_look: float = 1.0 - exp(-(smooth_rate + 2.5) * dt)
		_smoothed_cam_pos.x = lerpf(_smoothed_cam_pos.x, target_pos.x, alpha_xz)
		_smoothed_cam_pos.z = lerpf(_smoothed_cam_pos.z, target_pos.z, alpha_xz)
		_smoothed_cam_pos.y = lerpf(_smoothed_cam_pos.y, target_pos.y, alpha_y)
		_smoothed_look_target = _smoothed_look_target.lerp(look_target, alpha_look)

	# Trauma-based decaying shake + subtle high-speed chassis chatter
	var speed_chatter: float = speed_t * speed_t * 0.018 * camera_shake_scale
	var shake_amp: float = (shake_trauma * shake_trauma * 0.35 * camera_shake_scale) + speed_chatter
	var shake_offset: Vector3 = Vector3(
		sin(_shake_time * 43.0) * shake_amp,
		cos(_shake_time * 57.0) * shake_amp * 0.8,
		0.0
	)

	var final_pos: Vector3 = _smoothed_cam_pos + shake_offset
	if is_inside_tree() and active_mode in [CameraMode.CHASE_NEAR, CameraMode.CHASE_FAR, CameraMode.CINEMATIC_DRONE, CameraMode.FRONT, CameraMode.REAR_LOOKBACK, CameraMode.SIDE_ORBIT, CameraMode.HELICOPTER]:
		final_pos = _resolve_collision_and_clearance(vehicle_xf.origin + Vector3(0.0, 0.9, 0.0), final_pos, dt)
	var view_dir: Vector3 = _smoothed_look_target - final_pos
	if view_dir.length_squared() > 1e-4:
		var cam_up: Vector3 = Vector3.UP
		if active_mode in [CameraMode.HOOD, CameraMode.BUMPER, CameraMode.COCKPIT, CameraMode.DASHBOARD_TCAM]:
			cam_up = vehicle_xf.basis.y.lerp(Vector3.UP, 0.35).normalized()
		camera.transform = Transform3D(Basis.looking_at(view_dir.normalized(), cam_up), final_pos)
	else:
		camera.position = final_pos


static func enforce_min_ground_clearance(cam_pos: Vector3, ground_y: float, min_clearance: float = 0.85) -> Vector3:
	if cam_pos.y < ground_y + min_clearance:
		return Vector3(cam_pos.x, ground_y + min_clearance, cam_pos.z)
	return cam_pos


func _resolve_collision_and_clearance(anchor: Vector3, desired_pos: Vector3, dt: float = 0.016) -> Vector3:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state if get_world_3d() != null else null
	if space == null:
		return desired_pos

	var to_cam: Vector3 = desired_pos - anchor
	var full_dist: float = to_cam.length()
	var target_scale: float = 1.0

	# 1. Line-of-sight pull-in if a cliff, bank, or wall occludes the vehicle (fast in, smooth ease out)
	var los_q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(anchor, desired_pos, 1)
	var los_hit: Dictionary = space.intersect_ray(los_q)
	if not los_hit.is_empty() and full_dist > 0.5:
		var hit_pt: Vector3 = los_hit["position"] as Vector3
		var safe_dist: float = maxf(anchor.distance_to(hit_pt) - 0.40, minf(2.0, full_dist))
		target_scale = clampf(safe_dist / full_dist, 0.25, 1.0)

	var rate: float = 22.0 if target_scale < _collision_dist_scale else 6.0
	_collision_dist_scale = lerpf(_collision_dist_scale, target_scale, 1.0 - exp(-rate * maxf(dt, 0.001)))
	var out_pos: Vector3 = anchor + to_cam * _collision_dist_scale

	# 2. Vertical ground clearance guard so camera never dips below terrain crests
	var down_q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		Vector3(out_pos.x, out_pos.y + 8.0, out_pos.z),
		Vector3(out_pos.x, out_pos.y - 4.0, out_pos.z),
		1
	)
	var down_hit: Dictionary = space.intersect_ray(down_q)
	if not down_hit.is_empty():
		var g_y: float = (down_hit["position"] as Vector3).y
		out_pos = enforce_min_ground_clearance(out_pos, g_y, 0.85)
	return out_pos
